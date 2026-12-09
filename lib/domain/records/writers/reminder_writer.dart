import 'package:drift/drift.dart';

import 'package:dayspark/data/local/database/app_database.dart';
import 'package:dayspark/domain/records/record_scope.dart';
import 'package:dayspark/domain/sync/sync_outbox.dart';
import 'package:dayspark_contracts/dayspark_contracts.dart';

final class ReminderWriter {
  const ReminderWriter._();

  // 派生文物化：只把重排器算出的触发时刻写回行内值，不建行、不删行、不动父行。
  // tx 有意不登记——这条写不改变领域事实（reminder 行的生命周期仍归写入路径），
  // 登记会在总线上转一圈回到重排器自己；空批会被 publish 直接丢弃。
  static Future<void> materializeTrigger(
    AppDatabase db,
    RecordScope tx,
    int id,
    DateTime triggerTime,
  ) async {
    await (db.update(db.reminders)..where((t) => t.id.equals(id))).write(
      RemindersCompanion(triggerTime: Value(triggerTime)),
    );
  }

  // 父行参考时间变了：把挂在这个父上的提醒行按同一 Δ 平移一次。
  //
  // 提醒的语义是「相对父记录时间提前/延后多少」，行内值只是它此刻的绝对投影。
  // 平移必须与父行写入在同一个事务里完成：拆成「先提交父行、再让重排器补位移」
  // 会在两步之间留下崩溃窗口，重启后 previousReference 已不存在，提醒永久停在
  // 旧时刻。放在这里还有一个正确性好处：同一次保存里用户随后写下的提醒时刻
  //（updateTrigger）会覆盖平移结果，因此「同时改 due 和提醒」零二次偏移。
  //
  // 本地编辑把平移后的行入 outbox：否则另一台设备收到新的父行时间后，没有
  // 任何依据知道提醒该跟着移动。远端父行落地则相反——它只平移**从未同步过**
  // 的提醒行，已同步的行以远端提醒值为准，避免「提醒先到、父行后到」时把
  // 已经带位移的远端值再平移一次。
  static Future<void> shiftForReferenceChange(
    AppDatabase db, {
    required String parentType,
    required int parentId,
    required DateTime? previous,
    required DateTime? next,
    bool onlyUnsynced = false,
    bool enqueue = true,
  }) async {
    if (previous == null || next == null) return;
    final delta = next.difference(previous);
    if (delta == Duration.zero) return;
    final rows = await _rowsOfParent(db, parentType, parentId);
    for (final row in rows) {
      final offsetSeconds = row.offsetSeconds;
      if (offsetSeconds != null) {
        // 有显式规则的行：触发时刻 = 参考时间 − 提前量，重算即幂等。远端提醒
        // 先落地（已投影到旧参考时间）后父行才到，也不会漏掉这一次位移；
        // 同一批次重复投递也不会叠加两次。
        final projected = next.subtract(Duration(seconds: offsetSeconds));
        if (projected.isAtSameMomentAs(row.triggerTime)) continue;
        await (db.update(db.reminders)..where((t) => t.id.equals(row.id)))
            .write(RemindersCompanion(triggerTime: Value(projected)));
        if (enqueue) {
          await SyncOutbox.enqueueUpsert(db, RecordType.reminder, row.id);
        }
        continue;
      }
      if (onlyUnsynced && row.syncId != null && row.syncId!.isNotEmpty) {
        continue;
      }
      await (db.update(db.reminders)..where((t) => t.id.equals(row.id))).write(
        RemindersCompanion(triggerTime: Value(row.triggerTime.add(delta))),
      );
      if (enqueue) {
        await SyncOutbox.enqueueUpsert(db, RecordType.reminder, row.id);
      }
    }
  }

  static Future<int> add(
    AppDatabase db,
    RecordScope tx, {
    required String parentType,
    required int parentId,
    required DateTime triggerTime,
    // The moment the rule is relative to. Defaults to the parent row's
    // reference (due/start); an explicit value lets a caller keep the stored
    // projection on a specific reference (for example the series anchor when
    // the proposal was made from one occurrence).
    DateTime? reference,
  }) async {
    final parentReference =
        reference ?? await _referenceOf(db, parentType, parentId);
    final id = await db
        .into(db.reminders)
        .insert(
          RemindersCompanion.insert(
            parentType: parentType,
            parentId: parentId,
            triggerTime: triggerTime,
            offsetSeconds: Value(_offsetSeconds(parentReference, triggerTime)),
          ),
        );
    await SyncOutbox.enqueueUpsert(db, RecordType.reminder, id);
    tx.applied(
      _recordType(parentType),
      parentId,
      previousReference: parentReference,
      reminderIds: [id],
    );
    return id;
  }

  static Future<void> updateTrigger(
    AppDatabase db,
    RecordScope tx,
    int id,
    DateTime triggerTime,
  ) async {
    final row = await (db.select(
      db.reminders,
    )..where((t) => t.id.equals(id))).getSingle();
    final reference = await _referenceOf(db, row.parentType, row.parentId);
    await (db.update(db.reminders)..where((t) => t.id.equals(id))).write(
      RemindersCompanion(
        triggerTime: Value(triggerTime),
        offsetSeconds: Value(_offsetSeconds(reference, triggerTime)),
      ),
    );
    await SyncOutbox.enqueueUpsert(db, RecordType.reminder, id);
    tx.removed(_recordType(row.parentType), row.parentId, reminderIds: [id]);
    tx.applied(
      _recordType(row.parentType),
      row.parentId,
      previousReference: reference,
    );
  }

  /// Null when the parent has no reference: there is nothing to be relative to.
  static int? _offsetSeconds(DateTime? reference, DateTime triggerTime) {
    if (reference == null) return null;
    return reference.difference(triggerTime).inSeconds;
  }

  static Future<void> delete(AppDatabase db, RecordScope tx, int id) async {
    final row = await (db.select(
      db.reminders,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    final targets = await SyncOutbox.captureDeletes(db, RecordType.reminder, [
      id,
    ]);
    await (db.delete(db.reminders)..where((t) => t.id.equals(id))).go();
    await SyncOutbox.enqueueDeletes(db, targets);
    if (row == null) return;
    tx.removed(
      _recordType(row.parentType),
      row.parentId,
      reminderIds: <int>[id],
    );
  }

  static Future<void> clear(
    AppDatabase db,
    RecordScope tx,
    String parentType,
    int parentId,
  ) async {
    final ids = await idsOfParent(db, parentType, parentId);
    final targets = await SyncOutbox.captureDeletes(
      db,
      RecordType.reminder,
      ids,
    );
    await (db.delete(db.reminders)..where(
          (t) => t.parentType.equals(parentType) & t.parentId.equals(parentId),
        ))
        .go();
    await SyncOutbox.enqueueDeletes(db, targets);
    if (ids.isEmpty) return;
    tx.removed(_recordType(parentType), parentId, reminderIds: ids);
  }

  // 参考时间变了：只登记位移，行不动。重排器按 Δ = 现行参考 − previousReference
  // 搬移每条行内时刻并物化回写——自己先删旧建新会被重排器再叠一次位移（双倍），
  // 而且新行在同一批里注定被 removed 覆盖（拿不到调度）。落进过去的行留在库里
  // 当惰性数据（与清空参考时间同一条口径）。
  static Future<void> referenceChanged(
    AppDatabase db,
    RecordScope tx, {
    required String parentType,
    required int parentId,
    required DateTime previousReference,
  }) async {
    tx.applied(
      _recordType(parentType),
      parentId,
      previousReference: previousReference,
    );
  }

  static Future<List<int>> idsOfParent(
    AppDatabase db,
    String parentType,
    int parentId,
  ) async {
    final rows = await _rowsOfParent(db, parentType, parentId);
    return <int>[for (final row in rows) row.id];
  }

  static Future<Map<int, List<int>>> idsByParent(
    AppDatabase db,
    String parentType,
    List<int> parentIds,
  ) async {
    if (parentIds.isEmpty) return <int, List<int>>{};
    final rows =
        await (db.select(db.reminders)..where(
              (t) =>
                  t.parentType.equals(parentType) & t.parentId.isIn(parentIds),
            ))
            .get();
    final grouped = <int, List<int>>{};
    for (final row in rows) {
      grouped.putIfAbsent(row.parentId, () => <int>[]).add(row.id);
    }
    return grouped;
  }

  static Future<List<Reminder>> _rowsOfParent(
    AppDatabase db,
    String parentType,
    int parentId,
  ) {
    return (db.select(db.reminders)..where(
          (t) => t.parentType.equals(parentType) & t.parentId.equals(parentId),
        ))
        .get();
  }

  static Future<DateTime?> _referenceOf(
    AppDatabase db,
    String parentType,
    int parentId,
  ) async {
    if (parentType == 'event') {
      final row = await (db.select(
        db.events,
      )..where((t) => t.id.equals(parentId))).getSingleOrNull();
      return row?.startDt;
    }
    final row = await (db.select(
      db.todos,
    )..where((t) => t.id.equals(parentId))).getSingleOrNull();
    return row?.dueDate;
  }

  static RecordType _recordType(String parentType) =>
      parentType == 'event' ? RecordType.event : RecordType.todo;
}
