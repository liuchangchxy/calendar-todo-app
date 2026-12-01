import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dayspark/data/local/database/app_database.dart';
import 'package:dayspark/domain/providers/database_provider.dart';
import 'package:dayspark/domain/providers/events_provider.dart';

/// §23: every calendar mutation is a synced entity write. These cases pin the
/// outbox side of the four providers — the applier/engine cover the other
/// direction.
void main() {
  late AppDatabase db;
  late ProviderContainer container;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<List<SyncOutboxEntry>> calendarOps() async {
    final rows = await (db.select(db.syncOutbox)).get();
    return rows.where((op) => op.type == 'calendar').toList();
  }

  Map<String, dynamic> payloadOf(SyncOutboxEntry op) =>
      jsonDecode(op.payloadJson!) as Map<String, dynamic>;

  test(
    'creating a calendar queues the entity with its name and colour',
    () async {
      final id = await container.read(createCalendarProvider)(
        name: 'Study',
        color: '#9333EA',
      );

      final ops = await calendarOps();
      expect(ops, hasLength(1));
      expect(ops.single.op, 'upsert');
      expect(payloadOf(ops.single)['name'], 'Study');
      expect(payloadOf(ops.single)['color'], '#9333EA');
      final row = await (db.select(
        db.calendars,
      )..where((t) => t.id.equals(id))).getSingle();
      expect(row.syncId, ops.single.recordId);
    },
  );

  test('renaming queues an upsert carrying the new name', () async {
    final id = await container.read(createCalendarProvider)(name: 'Work');
    await db.delete(db.syncOutbox).go();

    await container.read(updateCalendarProvider)(
      id: id,
      name: 'Work 2026',
      color: '#16A34A',
    );

    final ops = await calendarOps();
    expect(ops, hasLength(1));
    expect(payloadOf(ops.single)['name'], 'Work 2026');
    expect(ops.single.baseRev, 0);
  });

  test(
    'moving the Default flag queues both the old and the new default',
    () async {
      final oldDefault = await (db.select(
        db.calendars,
      )..where((t) => t.isDefault.equals(true))).getSingle();
      final work = await container.read(createCalendarProvider)(name: 'Work');
      await db.delete(db.syncOutbox).go();

      await container.read(setDefaultCalendarProvider)(work);

      final ops = await calendarOps();
      expect(ops, hasLength(2));
      final byRecord = {
        for (final op in ops) op.recordId: payloadOf(op)['isDefault'],
      };
      final workSyncId = (await (db.select(
        db.calendars,
      )..where((t) => t.id.equals(work))).getSingle()).syncId;
      final oldSyncId = (await (db.select(
        db.calendars,
      )..where((t) => t.id.equals(oldDefault.id))).getSingle()).syncId;
      expect(byRecord[workSyncId], isTrue);
      expect(byRecord[oldSyncId], isFalse);
    },
  );

  test('deleting queues a tombstone and re-homes the contents', () async {
    // A second calendar with an event, so delete needs a destination.
    final work = await container.read(createCalendarProvider)(name: 'Work');
    final eventId = await db
        .into(db.events)
        .insert(
          EventsCompanion.insert(
            calendarId: work,
            summary: 'Standup',
            startDt: DateTime(2026, 9, 24, 10),
            endDt: DateTime(2026, 9, 24, 11),
          ),
        );
    await db.delete(db.syncOutbox).go();
    final workSyncId = (await (db.select(
      db.calendars,
    )..where((t) => t.id.equals(work))).getSingle()).syncId!;
    final fallback = await (db.select(
      db.calendars,
    )..where((t) => t.isDefault.equals(true))).getSingle();

    await container.read(deleteCalendarProvider)(
      work,
      moveContentsTo: fallback.id,
    );

    final rows = await (db.select(db.syncOutbox)).get();
    final tombstone = rows.singleWhere(
      (op) => op.type == 'calendar' && op.op == 'delete',
    );
    expect(tombstone.recordId, workSyncId);
    expect(
      await (db.select(
        db.calendars,
      )..where((t) => t.id.equals(work))).getSingleOrNull(),
      isNull,
    );
    final event = await (db.select(
      db.events,
    )..where((t) => t.id.equals(eventId))).getSingle();
    expect(event.calendarId, fallback.id);
    expect(
      (await (db.select(
        db.calendars,
      )..where((t) => t.isDefault.equals(true))).getSingle()).id,
      fallback.id,
    );
  });
}
