import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:dayspark/data/local/database/app_database.dart';
import 'package:dayspark/domain/records/record_scope.dart';
import 'package:dayspark_contracts/dayspark_contracts.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:flutter/foundation.dart';

import 'sync_api_client.dart';
import 'sync_applier.dart';
import 'sync_config.dart';
import 'sync_outbox.dart';
import 'sync_payload.dart';

enum SyncPhase { idle, pushing, pulling, error }

/// Why the last round failed, in the terms §17.3 asks the account screen to
/// speak: a dead network is not an error the user can fix, and a rejected
/// credential is not "offline".
enum SyncFailure {
  /// No usable connection: local work continues and will sync later.
  offline,

  /// The server refused the credential (401/403) — the user must sign in.
  authRequired,

  /// Anything else the user cannot act on from this screen.
  other,
}

class SyncStatus {
  const SyncStatus({
    this.phase = SyncPhase.idle,
    this.lastError,
    this.lastFailure,
    this.lastSyncAt,
    this.lastRejected = const [],
  });

  final SyncPhase phase;
  final String? lastError;
  final SyncFailure? lastFailure;
  final DateTime? lastSyncAt;

  /// Op verdict codes from the most recent push — `rejected` ops are
  /// dropped (and surfaced here) instead of failing the round.
  final List<String> lastRejected;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncStatus &&
          other.phase == phase &&
          other.lastError == lastError &&
          other.lastFailure == lastFailure &&
          other.lastSyncAt == lastSyncAt &&
          _listEq(other.lastRejected, lastRejected));

  @override
  int get hashCode => Object.hash(
        phase,
        lastError,
        lastFailure,
        lastSyncAt,
        Object.hashAll(lastRejected),
      );

  static bool _listEq(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// Serialized sync rounds: drain outbox → push → adopt watermark → pull
/// until hasMore. Errors back off 1s → 60s and retry; triggers (outbox
/// writes, remote cursor signals, connectivity regain) coalesce into one
/// queued round.
class SyncEngine {
  SyncEngine({
    required this.db,
    required this.api,
    required this.cursorStore,
    required this.tokenStore,
    required this.snapshots,
    required this.deviceId,
    SyncApplier? applier,
    Future<void> Function()? beforeRound,
  }) : _applier = applier ?? SyncApplier(db),
       _beforeRound = beforeRound {
    _statusController = StreamController<SyncStatus>.broadcast(
      onListen: () => _statusController.add(_status),
    );
  }

  final AppDatabase db;
  final SyncApiClient api;
  final SyncCursorStore cursorStore;
  final SyncTokenStore tokenStore;

  /// Last-known server payload per record — diffs push ops down to the
  /// fields this device actually changed (see [dirtyFields]).
  final SyncSnapshotStore snapshots;
  final String deviceId;
  final SyncApplier _applier;

  /// Runs before the outbox is read, so work it enqueues (attachment blob
  /// uploads) rides the same round instead of needing a follow-up. Must not
  /// throw — a round is not the place to surface side-work failures.
  final Future<void> Function()? _beforeRound;

  SyncStatus _status = const SyncStatus();
  late final StreamController<SyncStatus> _statusController;
  StreamSubscription? _outboxSub;
  Timer? _retryTimer;
  Timer? _outboxKickTimer;
  bool _started = false;
  bool _stopped = false;
  bool _roundRunning = false;
  bool _roundQueued = false;
  int _backoffSeconds = 1;

  SyncStatus get status => _status;

  Stream<SyncStatus> get statusStream => _statusController.stream;

  /// True between a successful start() and stop() — the foreground
  /// poller gates on this so a logged-out provider build never arms it.
  bool get isRunning => _started && !_stopped;

  /// Wires the outbox trigger and runs the first round. No-ops until
  /// tokens exist ("engine runs only when configured"): T6 login writes
  /// the token pair and invalidates the engine provider to (re)start.
  Future<void> start() async {
    if (_started || _stopped) return;
    if (!await tokenStore.isConfigured()) return;
    if (_stopped) return;
    _started = true;
    _outboxSub = db
        .tableUpdates(TableUpdateQuery.onTable(db.syncOutbox))
        .listen((_) => _onOutboxEvent());
    await requestRound();
  }

  Future<void> stop() async {
    _stopped = true;
    _retryTimer?.cancel();
    _outboxKickTimer?.cancel();
    await _outboxSub?.cancel();
    if (!_statusController.isClosed) await _statusController.close();
  }

  /// SSE / connectivity seam: run a round when the remote head moved past
  /// our stored watermark.
  Future<void> notifyRemoteCursor(int cursor) async {
    final stored = await cursorStore.read() ?? 0;
    if (cursor > stored) await requestRound();
  }

  /// SSE self-heal, called with the INITIAL head signal of each
  /// (re)connection. WHY: the server may have been restored from a backup
  /// OLDER than this client — its head then sits BELOW our stored
  /// watermark, and pull (which only returns seq > cursor) would return
  /// nothing forever: a silent permanent stall. Rewind the cursor to the
  /// server head and round from there so post-restore changes flow again.
  /// Later signals are forward advances and must never rewind — only the
  /// initial head of a connection may.
  Future<void> adoptServerHead(int serverHead) async {
    final stored = await cursorStore.read();
    if (stored == null || serverHead >= stored) return;
    await cursorStore.write(serverHead);
    await requestRound();
  }

  /// Coalesces concurrent triggers: one round runs, at most one follow-up
  /// is queued behind it.
  Future<void> requestRound() async {
    if (!_started || _stopped) return;
    if (_roundRunning) {
      _roundQueued = true;
      return;
    }
    _roundRunning = true;
    try {
      do {
        _roundQueued = false;
        final ok = await _runRound();
        if (!ok) break;
      } while (_roundQueued && !_stopped);
    } finally {
      _roundRunning = false;
    }
  }

  void _onOutboxEvent() {
    // Debounced so the round's own drain writes (baseline enqueue, op
    // drops) settle first: re-kick only when ops are still pending once
    // the burst goes quiet — fresh mid-round enqueues queue the next round.
    _outboxKickTimer?.cancel();
    _outboxKickTimer = Timer(const Duration(milliseconds: 50), () async {
      if (_stopped || !_started) return;
      final pending = await (db.select(db.syncOutbox)).get();
      if (pending.isNotEmpty) await requestRound();
    });
  }

  Future<bool> _runRound() async {
    try {
      final beforeRound = _beforeRound;
      if (beforeRound != null) {
        try {
          await beforeRound();
        } catch (e) {
          debugPrint('sync: pre-round work failed: $e');
        }
      }

      _emit(
        SyncStatus(
          phase: SyncPhase.pushing,
          lastSyncAt: _status.lastSyncAt,
          lastRejected: _status.lastRejected,
        ),
      );

      final storedCursor = await cursorStore.read();
      if (storedCursor == null) {
        // First configure: give pre-existing rows an identity + op so
        // local history reaches the server at least once.
        await _baselineSweep();
      }
      final cursor = storedCursor ?? 0;

      final serverCapabilities = (await api.fetchServerCapabilities())
          .capabilities
          .toSet();
      final taskAllocationEnabled = serverCapabilities.contains(
        SyncCapability.taskAllocationV1,
      );
      final todoRecurrenceEnabled = serverCapabilities.contains(
        SyncCapability.todoRecurrenceV1,
      );
      final taskInstanceStateEnabled = serverCapabilities.contains(
        SyncCapability.taskInstanceStateV1,
      );
      final reminderTagAttachmentEnabled = serverCapabilities.contains(
        SyncCapability.reminderTagAttachmentV1,
      );
      final priorTaskAllocationEnabled = await cursorStore
          .readTaskAllocationCapabilityState();
      final capabilityBackfill =
          taskAllocationEnabled && priorTaskAllocationEnabled != true;
      final priorTodoRecurrenceEnabled = await cursorStore
          .readTodoRecurrenceCapabilityState();
      final todoRecurrenceBackfill =
          todoRecurrenceEnabled && priorTodoRecurrenceEnabled != true;
      final priorTaskInstanceStateEnabled = await cursorStore
          .readTaskInstanceStateCapabilityState();
      final taskInstanceStateBackfill =
          taskInstanceStateEnabled && priorTaskInstanceStateEnabled != true;
      final priorReminderTagAttachmentEnabled = await cursorStore
          .readReminderTagAttachmentCapabilityState();
      final reminderTagAttachmentBackfill =
          reminderTagAttachmentEnabled &&
          priorReminderTagAttachmentEnabled != true;
      final calendarEntityEnabled = serverCapabilities.contains(
        SyncCapability.calendarV1,
      );
      final priorCalendarEntityEnabled = await cursorStore
          .readCalendarEntityState();
      if (calendarEntityEnabled && priorCalendarEntityEnabled != true) {
        // One-time push of the calendars that predate calendar sync. Their
        // events already reached the server (with a calendarSyncId), but the
        // calendars themselves never did — without this the other device has
        // no name, colour or Default flag to apply.
        await _calendarEntitySweep();
      }
      final roundCursor =
          capabilityBackfill ||
              todoRecurrenceBackfill ||
              taskInstanceStateBackfill ||
              reminderTagAttachmentBackfill
          ? 0
          : cursor;

      // --- push ---
      final entries = await (db.select(
        db.syncOutbox,
      )..orderBy([(t) => OrderingTerm.asc(t.createdAt)])).get();
      final (ops, converged) = await _buildOps(
        entries,
        serverCapabilities: serverCapabilities,
      );
      if (converged.isNotEmpty) {
        // Local row already equals the last-known server truth — nothing
        // to send (an empty upsert would be rejected by the server).
        await _dropOps(converged);
      }
      final push = await api.push(
        PushRequest(
          deviceId: deviceId,
          ops: ops,
          cursor: roundCursor,
          capabilities: const [
            SyncCapability.taskAllocationV1,
            SyncCapability.todoRecurrenceV1,
            SyncCapability.taskInstanceStateV1,
            SyncCapability.reminderTagAttachmentV1,
            SyncCapability.calendarV1,
          ],
        ),
      );

      final rejected = <String>[];
      await RecordScope.run(db, (tx) async {
        final recordIdByOp = {for (final e in entries) e.opId: e.recordId};
        for (final result in push.results) {
          switch (result.status) {
            case OpStatus.applied:
            case OpStatus.duplicate:
              if (result.serverRecord != null) {
                await _applyRemote(result.serverRecord!, tx);
              }
              await _dropOps([result.opId]);
            case OpStatus.conflict:
              // Server wins: overwrite local with serverRecord and drop
              // this record's pending ops from the push snapshot. Ops
              // enqueued after the snapshot (in-flight race) survive and
              // push their newer payload next round.
              if (result.serverRecord != null) {
                await _applyRemote(result.serverRecord!, tx);
              }
              final recordId =
                  recordIdByOp[result.opId] ?? result.serverRecord?.id;
              final snapshotIds = [
                if (recordId != null)
                  for (final e in entries)
                    if (e.recordId == recordId) e.opId,
              ];
              await _dropOps(
                snapshotIds.isNotEmpty ? snapshotIds : [result.opId],
              );
            case OpStatus.rejected:
              await _dropOps([result.opId]);
              rejected.add(result.code ?? 'rejected');
          }
        }
        // Watermark rule: piggyback covers everything (oldCursor, push.cursor];
        // applying it and adopting push.cursor together keeps no gap.
        for (final record in push.piggyback) {
          await _applyRemote(record, tx);
        }
        await cursorStore.write(push.cursor);
      });

      // --- pull ---
      _emit(
        SyncStatus(
          phase: SyncPhase.pulling,
          lastSyncAt: _status.lastSyncAt,
          lastRejected: rejected,
        ),
      );
      while (true) {
        final before = await cursorStore.read() ?? 0;
        final pull = await api.pull(before);
        await RecordScope.run(db, (tx) async {
          for (final change in pull.changes) {
            await _applyRemote(change, tx);
          }
          await cursorStore.write(pull.nextCursor);
        });
        if (!pull.hasMore) break;
        if (pull.nextCursor <= before) {
          debugPrint('sync: pull cursor did not advance, stopping');
          break;
        }
      }

      // Commit only after the complete push/pull round succeeds. If the
      // capability was newly enabled, the round started at zero and scanned
      // the server's current snapshot (including tombstones).
      await cursorStore.writeTaskAllocationCapabilityState(
        taskAllocationEnabled,
      );
      await cursorStore.writeTodoRecurrenceCapabilityState(
        todoRecurrenceEnabled,
      );
      await cursorStore.writeTaskInstanceStateCapabilityState(
        taskInstanceStateEnabled,
      );
      await cursorStore.writeReminderTagAttachmentCapabilityState(
        reminderTagAttachmentEnabled,
      );
      await cursorStore.writeCalendarEntityState(calendarEntityEnabled);

      _backoffSeconds = 1;
      _emit(
        SyncStatus(
          phase: SyncPhase.idle,
          lastSyncAt: DateTime.now(),
          lastRejected: rejected,
        ),
      );
      return true;
    } catch (e) {
      _emit(
        SyncStatus(
          phase: SyncPhase.error,
          lastError: '$e',
          lastFailure: _classifyFailure(e),
          lastSyncAt: _status.lastSyncAt,
          lastRejected: _status.lastRejected,
        ),
      );
      _scheduleRetry();
      return false;
    }
  }

  /// Classifies a round failure for the account screen. Status 0 is a
  /// connection-level failure (no response at all); 401/403 is the server
  /// refusing the credential.
  static SyncFailure _classifyFailure(Object error) {
    if (error is SyncTransportException) {
      return error.statusCode == 0
          ? SyncFailure.offline
          : SyncFailure.other;
    }
    if (error is SyncApiException) {
      return error.statusCode == 401 || error.statusCode == 403
          ? SyncFailure.authRequired
          : SyncFailure.other;
    }
    return SyncFailure.other;
  }

  Future<(List<PushOp>, List<String>)> _buildOps(
    List<SyncOutboxEntry> entries, {
    required Set<String> serverCapabilities,
  }) async {
    final ops = <PushOp>[];
    final converged = <String>[];
    for (final entry in entries) {
      final type = recordTypeFromJson(entry.type, 'outbox type');
      if (type == RecordType.taskAllocation &&
          !serverCapabilities.contains(SyncCapability.taskAllocationV1)) {
        continue;
      }
      if (type == RecordType.taskInstanceState &&
          !serverCapabilities.contains(SyncCapability.taskInstanceStateV1)) {
        continue;
      }
      if (_reminderTagAttachmentTypes.contains(type) &&
          !serverCapabilities.contains(
            SyncCapability.reminderTagAttachmentV1,
          )) {
        continue;
      }
      if (type == RecordType.calendar &&
          !serverCapabilities.contains(SyncCapability.calendarV1)) {
        continue;
      }
      var baseRev = entry.baseRev;
      var fields = entry.payloadJson == null
          ? null
          : jsonDecode(entry.payloadJson!) as Map<String, dynamic>;
      if (entry.op == OpType.upsert.name) {
        // baseRev is the record's CURRENT last-known server rev — the
        // applier may have advanced it after this op was enqueued.
        baseRev = await _liveServerRev(type, entry.recordId) ?? baseRev;
        final snapshot = await snapshots.read(entry.recordId);
        if (snapshot != null &&
            fields != null &&
            type != RecordType.taskInstanceState) {
          final dirty = dirtyFields(fields, snapshot.payload);
          if (dirty.isEmpty) {
            converged.add(entry.opId);
            continue;
          }
          fields = dirty;
        }
      }
      ops.add(
        PushOp(
          opId: entry.opId,
          op: OpType.values.byName(entry.op),
          recordId: entry.recordId,
          type: type,
          fields: fields,
          baseRev: baseRev,
        ),
      );
    }
    return (ops, converged);
  }

  /// Writes server truth onto the local row and records the payload as
  /// the diff base for this record's future pushes.
  Future<void> _applyRemote(SyncRecord record, RecordScope tx) async {
    final applied = await _applier.apply(record, tx);
    if (record.deleted) {
      await snapshots.remove(record.id);
    } else if (applied) {
      await snapshots.write(
        record.id,
        SyncSnapshot(rev: record.rev, payload: record.payload),
      );
    }
  }

  Future<int?> _liveServerRev(RecordType type, String recordId) async {
    if (type == RecordType.event) {
      final row = await (db.select(
        db.events,
      )..where((t) => t.syncId.equals(recordId))).getSingleOrNull();
      return row?.serverRev;
    }
    if (type == RecordType.taskAllocation) {
      final row = await (db.select(
        db.taskAllocations,
      )..where((t) => t.syncId.equals(recordId))).getSingleOrNull();
      return row?.serverRev;
    }
    if (type == RecordType.taskInstanceState) {
      final row = await (db.select(
        db.taskInstanceStates,
      )..where((t) => t.syncId.equals(recordId))).getSingleOrNull();
      return row?.serverRev;
    }
    if (type == RecordType.reminder) {
      final row = await (db.select(
        db.reminders,
      )..where((t) => t.syncId.equals(recordId))).getSingleOrNull();
      return row?.serverRev;
    }
    if (type == RecordType.tag) {
      final row = await (db.select(
        db.tags,
      )..where((t) => t.syncId.equals(recordId))).getSingleOrNull();
      return row?.serverRev;
    }
    if (type == RecordType.attachment) {
      final row = await (db.select(
        db.attachments,
      )..where((t) => t.syncId.equals(recordId))).getSingleOrNull();
      return row?.serverRev;
    }
    final row = await (db.select(
      db.todos,
    )..where((t) => t.syncId.equals(recordId))).getSingleOrNull();
    return row?.serverRev;
  }

  Future<void> _dropOps(List<String> opIds) async {
    if (opIds.isEmpty) return;
    await (db.delete(db.syncOutbox)..where((t) => t.opId.isIn(opIds))).go();
  }

  // 身份回填只改 syncId，参考时间与父状态都没变 → 有意空登记（空批被 publish
  // 丢弃，不发事件）。仍经 RecordScope 开事务：SPEC §3.5 规则 1 的口径是"一切
  // events/todos 行写入都在缝里"，与要不要发事件是两回事。
  /// Queues every calendar the server has never acknowledged. Runs once when
  /// the server first advertises calendar support (and again only if a later
  /// round finds a row that still has rev 0 — e.g. an offline-created one).
  Future<void> _calendarEntitySweep() => RecordScope.run(db, (_) async {
    final calendars = await (db.select(
      db.calendars,
    )..where((t) => t.serverRev.equals(0))).get();
    for (final row in calendars) {
      await SyncOutbox.enqueueUpsert(db, RecordType.calendar, row.id);
    }
  });

  Future<void> _baselineSweep() => RecordScope.run(db, (_) async {
    // Calendars first: building an event/todo payload below links its
    // calendar's sync identity, so a NULL-syncId scan afterwards would miss
    // the calendar that is about to be referenced.
    final calendars = await (db.select(
      db.calendars,
    )..where((t) => t.syncId.isNull())).get();
    for (final row in calendars) {
      await SyncOutbox.enqueueUpsert(db, RecordType.calendar, row.id);
    }
    final events = await (db.select(
      db.events,
    )..where((t) => t.syncId.isNull() & t.deletedAt.isNull())).get();
    for (final row in events) {
      await SyncOutbox.enqueueUpsert(db, RecordType.event, row.id);
    }
    final todos = await (db.select(
      db.todos,
    )..where((t) => t.syncId.isNull() & t.deletedAt.isNull())).get();
    for (final row in todos) {
      await SyncOutbox.enqueueUpsert(db, RecordType.todo, row.id);
    }
    final allocations = await (db.select(
      db.taskAllocations,
    )..where((t) => t.syncId.isNull())).get();
    for (final row in allocations) {
      await SyncOutbox.enqueueUpsert(db, RecordType.taskAllocation, row.id);
    }
  });

  void _scheduleRetry() {
    _retryTimer?.cancel();
    final delay = _backoffSeconds;
    _backoffSeconds = min(_backoffSeconds * 2, 60);
    _retryTimer = Timer(Duration(seconds: delay), () {
      if (!_stopped) unawaited(requestRound());
    });
  }

  void _emit(SyncStatus next) {
    _status = next;
    if (!_statusController.isClosed) _statusController.add(next);
  }
}

const _reminderTagAttachmentTypes = {
  RecordType.reminder,
  RecordType.tag,
  RecordType.tagAssociation,
  RecordType.attachment,
};
