import 'dart:convert';

import 'package:dayspark/data/local/database/app_database.dart';
import 'package:dayspark/domain/records/record_scope.dart';
import 'package:dayspark_contracts/dayspark_contracts.dart';
import 'package:drift/drift.dart' show BooleanExpressionOperators, Value;
import 'package:uuid/uuid.dart';

import 'sync_payload.dart';

const Uuid _uuid = Uuid();

/// Snapshot of a row captured before it is hard-deleted, so the tombstone
/// can still be enqueued once the row itself is gone.
class OutboxTarget {
  const OutboxTarget({
    required this.type,
    required this.recordId,
    required this.baseRev,
    this.fields,
  });

  final RecordType type;
  final String recordId;
  final int baseRev;
  final Map<String, Object?>? fields;
}

/// Explicit outbox write seam. Every event/todo mutation provider wraps its
/// writes in `db.transaction` and calls these helpers inside that same
/// transaction, so a row change and its pending sync op commit or roll back
/// together (a `tableUpdates`-only seam cannot give that atomicity — see
/// docs/superpowers/research/alliswell-outbox-comparison.md).
///
/// WHY merge — the outbox holds at most ONE op per recordId:
/// * successive upserts collapse to the newest payload, keeping the
///   OLDEST createdAt as a proxy for when the record first went dirty;
/// * a delete clears that record's pending upserts (the intent is now
///   "gone", shipping the stale upsert first would resurrect it);
/// * an upsert after a pending delete replaces the delete
///   (tombstone → resurrect intent);
/// * different records never interact.
/// Each enqueue mints a FRESH opId: the op it replaces may already be in
/// flight, and reusing its idempotency key would make the server replay a
/// stale verdict against newer intent.
class SyncOutbox {
  const SyncOutbox._();

  /// Queues an upsert for row [localId]. Must run inside the caller's
  /// Drift transaction. Assigns the row's UUIDv7 syncId on first enqueue;
  /// `syncId == NULL` therefore means "never enqueued / never pushed".
  static Future<void> enqueueUpsert(
    AppDatabase db,
    RecordType type,
    int localId,
  ) async {
    final String recordId;
    final String payloadJson;
    final int baseRev;
    if (type == RecordType.event) {
      final row = await (db.select(
        db.events,
      )..where((t) => t.id.equals(localId))).getSingleOrNull();
      if (row == null) return;
      recordId = await _ensureSyncId(db, RecordType.event, localId, row.syncId);
      payloadJson = jsonEncode(await eventToPayload(db, row));
      baseRev = row.serverRev;
    } else if (type == RecordType.todo) {
      final row = await (db.select(
        db.todos,
      )..where((t) => t.id.equals(localId))).getSingleOrNull();
      if (row == null) return;
      recordId = await _ensureSyncId(db, RecordType.todo, localId, row.syncId);
      final parentId = row.parentId;
      if (parentId != null) {
        final parent = await (db.select(
          db.todos,
        )..where((t) => t.id.equals(parentId))).getSingleOrNull();
        // Pre-configure parents never got an identity; queue one now so
        // this child's parentSyncId can resolve on other devices.
        if (parent != null && parent.syncId == null) {
          await enqueueUpsert(db, RecordType.todo, parent.id);
        }
      }
      payloadJson = jsonEncode(await todoToPayload(db, row));
      baseRev = row.serverRev;
    } else if (type == RecordType.taskAllocation) {
      final row = await (db.select(
        db.taskAllocations,
      )..where((t) => t.id.equals(localId))).getSingleOrNull();
      if (row == null) return;
      if (row.todoId != null) {
        await enqueueUpsert(db, RecordType.todo, row.todoId!);
      }
      final todo = row.todoId == null
          ? null
          : await (db.select(
              db.todos,
            )..where((t) => t.id.equals(row.todoId!))).getSingleOrNull();
      final parentSyncId = todo?.syncId ?? row.todoSyncId;
      if (parentSyncId == null || parentSyncId.isEmpty) {
        throw StateError('TaskAllocation has no parent Todo sync identity.');
      }
      if (row.todoSyncId != parentSyncId) {
        await (db.update(db.taskAllocations)
              ..where((t) => t.id.equals(localId)))
            .write(TaskAllocationsCompanion(todoSyncId: Value(parentSyncId)));
      }
      recordId = await _ensureSyncId(
        db,
        RecordType.taskAllocation,
        localId,
        row.syncId,
      );
      final refreshed = await (db.select(
        db.taskAllocations,
      )..where((t) => t.id.equals(localId))).getSingle();
      payloadJson = jsonEncode(taskAllocationToPayload(refreshed));
      baseRev = refreshed.serverRev;
    } else if (type == RecordType.taskInstanceState) {
      final row = await (db.select(
        db.taskInstanceStates,
      )..where((t) => t.id.equals(localId))).getSingleOrNull();
      if (row == null) return;
      recordId = row.syncId;
      payloadJson = jsonEncode(taskInstanceStateToPayload(row));
      baseRev = row.serverRev;
    } else if (type == RecordType.reminder) {
      final row = await (db.select(
        db.reminders,
      )..where((t) => t.id.equals(localId))).getSingleOrNull();
      if (row == null) return;
      var parentSyncId = row.parentSyncId;
      if (parentSyncId == null || parentSyncId.isEmpty) {
        if (row.parentType == 'event') {
          final parent = await (db.select(
            db.events,
          )..where((e) => e.id.equals(row.parentId))).getSingleOrNull();
          if (parent != null) {
            parentSyncId = await _ensureSyncId(
              db,
              RecordType.event,
              parent.id,
              parent.syncId,
            );
          }
        } else {
          final parent = await (db.select(
            db.todos,
          )..where((t) => t.id.equals(row.parentId))).getSingleOrNull();
          if (parent != null) {
            parentSyncId = await _ensureSyncId(
              db,
              RecordType.todo,
              parent.id,
              parent.syncId,
            );
          }
        }
        if (parentSyncId != null) {
          await (db.update(db.reminders)..where((t) => t.id.equals(localId)))
              .write(RemindersCompanion(parentSyncId: Value(parentSyncId)));
        }
      }
      recordId = await _ensureSyncId(
        db,
        RecordType.reminder,
        localId,
        row.syncId,
      );
      final refreshed = await (db.select(
        db.reminders,
      )..where((t) => t.id.equals(localId))).getSingle();
      payloadJson = jsonEncode(reminderToPayload(refreshed));
      baseRev = refreshed.serverRev;
    } else if (type == RecordType.tag) {
      final row = await (db.select(
        db.tags,
      )..where((t) => t.id.equals(localId))).getSingleOrNull();
      if (row == null) return;
      recordId = await _ensureSyncId(db, RecordType.tag, localId, row.syncId);
      final refreshed = await (db.select(
        db.tags,
      )..where((t) => t.id.equals(localId))).getSingle();
      payloadJson = jsonEncode(tagToPayload(refreshed));
      baseRev = refreshed.serverRev;
    } else if (type == RecordType.calendar) {
      final row = await (db.select(
        db.calendars,
      )..where((t) => t.id.equals(localId))).getSingleOrNull();
      if (row == null) return;
      recordId = await _ensureSyncId(
        db,
        RecordType.calendar,
        localId,
        row.syncId,
      );
      final refreshed = await (db.select(
        db.calendars,
      )..where((t) => t.id.equals(localId))).getSingle();
      payloadJson = jsonEncode(calendarToPayload(refreshed));
      baseRev = refreshed.serverRev;
    } else if (type == RecordType.attachment) {
      final row = await (db.select(
        db.attachments,
      )..where((t) => t.id.equals(localId))).getSingleOrNull();
      if (row == null) return;
      var parentSyncId = row.parentSyncId;
      if (parentSyncId == null || parentSyncId.isEmpty) {
        if (row.parentType == 'event') {
          final parent = await (db.select(
            db.events,
          )..where((e) => e.id.equals(row.parentId))).getSingleOrNull();
          if (parent != null) {
            parentSyncId = await _ensureSyncId(
              db,
              RecordType.event,
              parent.id,
              parent.syncId,
            );
          }
        } else {
          final parent = await (db.select(
            db.todos,
          )..where((t) => t.id.equals(row.parentId))).getSingleOrNull();
          if (parent != null) {
            parentSyncId = await _ensureSyncId(
              db,
              RecordType.todo,
              parent.id,
              parent.syncId,
            );
          }
        }
        if (parentSyncId != null) {
          await (db.update(db.attachments)..where((t) => t.id.equals(localId)))
              .write(AttachmentsCompanion(parentSyncId: Value(parentSyncId)));
        }
      }
      recordId = await _ensureSyncId(
        db,
        RecordType.attachment,
        localId,
        row.syncId,
      );
      final refreshed = await (db.select(
        db.attachments,
      )..where((t) => t.id.equals(localId))).getSingle();
      payloadJson = jsonEncode(attachmentToPayload(refreshed));
      baseRev = refreshed.serverRev;
    } else if (type == RecordType.tagAssociation) {
      // localId not used; enqueueTagAssociation handles tagAssociation directly.
      return;
    } else {
      return;
    }
    final oldest = await _existingCreatedAt(db, recordId);
    await _collapse(db, recordId);
    await db
        .into(db.syncOutbox)
        .insert(
          SyncOutboxCompanion.insert(
            opId: _uuid.v7(),
            recordId: recordId,
            type: type.wireName,
            op: OpType.upsert.name,
            payloadJson: Value(payloadJson),
            baseRev: Value(baseRev),
            createdAt: oldest ?? DateTime.now(),
          ),
        );
  }

  /// Enqueues upsert for a tag association.
  static Future<void> enqueueTagAssociationUpsert(
    AppDatabase db, {
    required String parentType,
    required int parentId,
    required int tagId,
  }) async {
    final tag = await (db.select(
      db.tags,
    )..where((t) => t.id.equals(tagId))).getSingleOrNull();
    if (tag == null) return;
    final tagSyncId = await _ensureSyncId(
      db,
      RecordType.tag,
      tag.id,
      tag.syncId,
    );

    String? parentSyncId;
    if (parentType == 'event') {
      final ev = await (db.select(
        db.events,
      )..where((e) => e.id.equals(parentId))).getSingleOrNull();
      if (ev == null) return;
      parentSyncId = await _ensureSyncId(
        db,
        RecordType.event,
        ev.id,
        ev.syncId,
      );
    } else {
      final td = await (db.select(
        db.todos,
      )..where((t) => t.id.equals(parentId))).getSingleOrNull();
      if (td == null) return;
      parentSyncId = await _ensureSyncId(db, RecordType.todo, td.id, td.syncId);
    }

    final recordId = 'tagassoc_${parentType}_${parentSyncId}_$tagSyncId';
    var baseRev = 0;
    if (parentType == 'event') {
      final row =
          await (db.select(db.eventTags)..where(
                (t) => t.eventId.equals(parentId) & t.tagId.equals(tagId),
              ))
              .getSingleOrNull();
      baseRev = row?.serverRev ?? 0;
      await (db.update(db.eventTags)
            ..where((t) => t.eventId.equals(parentId) & t.tagId.equals(tagId)))
          .write(EventTagsCompanion(syncId: Value(recordId)));
    } else {
      final row =
          await (db.select(db.todoTags)..where(
                (t) => t.todoId.equals(parentId) & t.tagId.equals(tagId),
              ))
              .getSingleOrNull();
      baseRev = row?.serverRev ?? 0;
      await (db.update(db.todoTags)
            ..where((t) => t.todoId.equals(parentId) & t.tagId.equals(tagId)))
          .write(TodoTagsCompanion(syncId: Value(recordId)));
    }

    final payload = tagAssociationToPayload(
      parentType: parentType,
      parentSyncId: parentSyncId,
      tagSyncId: tagSyncId,
    );
    final oldest = await _existingCreatedAt(db, recordId);
    await _collapse(db, recordId);
    await db
        .into(db.syncOutbox)
        .insert(
          SyncOutboxCompanion.insert(
            opId: _uuid.v7(),
            recordId: recordId,
            type: RecordType.tagAssociation.wireName,
            op: OpType.upsert.name,
            payloadJson: Value(jsonEncode(payload)),
            baseRev: Value(baseRev),
            createdAt: oldest ?? DateTime.now(),
          ),
        );
  }

  /// Enqueues delete for a tag association.
  static Future<void> enqueueTagAssociationDelete(
    AppDatabase db, {
    required String parentType,
    required int parentId,
    required int tagId,
  }) async {
    final tag = await (db.select(
      db.tags,
    )..where((t) => t.id.equals(tagId))).getSingleOrNull();
    final tagSyncId = tag?.syncId;

    String? parentSyncId;
    if (parentType == 'event') {
      final ev = await (db.select(
        db.events,
      )..where((e) => e.id.equals(parentId))).getSingleOrNull();
      parentSyncId = ev?.syncId;
    } else {
      final td = await (db.select(
        db.todos,
      )..where((t) => t.id.equals(parentId))).getSingleOrNull();
      parentSyncId = td?.syncId;
    }

    if (tagSyncId == null || parentSyncId == null) return;
    final recordId = 'tagassoc_${parentType}_${parentSyncId}_$tagSyncId';

    var baseRev = 0;
    if (parentType == 'event') {
      final row =
          await (db.select(db.eventTags)..where(
                (t) => t.eventId.equals(parentId) & t.tagId.equals(tagId),
              ))
              .getSingleOrNull();
      baseRev = row?.serverRev ?? 0;
    } else {
      final row =
          await (db.select(db.todoTags)..where(
                (t) => t.todoId.equals(parentId) & t.tagId.equals(tagId),
              ))
              .getSingleOrNull();
      baseRev = row?.serverRev ?? 0;
    }

    await enqueueDeletes(db, [
      OutboxTarget(
        type: RecordType.tagAssociation,
        recordId: recordId,
        baseRev: baseRev,
      ),
    ]);
  }

  /// Queues a delete for a row that still exists (soft-delete / trash
  /// paths). Rows with NULL syncId were never pushed, so there is no
  /// server-side record to tombstone — they are skipped.
  static Future<void> enqueueDelete(
    AppDatabase db,
    RecordType type,
    int localId,
  ) async {
    await enqueueDeletes(db, await captureDeletes(db, type, [localId]));
  }

  /// Reads recordId + baseRev while rows still exist. Hard-delete call
  /// sites must call this BEFORE dropping rows, then [enqueueDeletes]
  /// inside the same transaction.
  static Future<List<OutboxTarget>> captureDeletes(
    AppDatabase db,
    RecordType type,
    List<int> localIds, {
    bool hardDelete = false,
  }) async {
    if (localIds.isEmpty) return const [];
    if (type == RecordType.event) {
      final rows = await (db.select(
        db.events,
      )..where((t) => t.id.isIn(localIds))).get();
      return [
        for (final row in rows)
          if (row.syncId != null)
            OutboxTarget(
              type: RecordType.event,
              recordId: row.syncId!,
              baseRev: row.serverRev,
            ),
      ];
    }
    if (type == RecordType.taskAllocation) {
      final rows = await (db.select(
        db.taskAllocations,
      )..where((t) => t.id.isIn(localIds))).get();
      return [
        for (final row in rows)
          if (row.syncId != null)
            OutboxTarget(
              type: RecordType.taskAllocation,
              recordId: row.syncId!,
              baseRev: row.serverRev,
            ),
      ];
    }
    if (type == RecordType.taskInstanceState) {
      final rows = await (db.select(
        db.taskInstanceStates,
      )..where((t) => t.id.isIn(localIds))).get();
      return [
        for (final row in rows)
          OutboxTarget(
            type: RecordType.taskInstanceState,
            recordId: row.syncId,
            baseRev: row.serverRev,
          ),
      ];
    }
    if (type == RecordType.reminder) {
      final rows = await (db.select(
        db.reminders,
      )..where((t) => t.id.isIn(localIds))).get();
      return [
        for (final row in rows)
          if (row.syncId != null)
            OutboxTarget(
              type: RecordType.reminder,
              recordId: row.syncId!,
              baseRev: row.serverRev,
            ),
      ];
    }
    if (type == RecordType.tag) {
      final rows = await (db.select(
        db.tags,
      )..where((t) => t.id.isIn(localIds))).get();
      return [
        for (final row in rows)
          if (row.syncId != null)
            OutboxTarget(
              type: RecordType.tag,
              recordId: row.syncId!,
              baseRev: row.serverRev,
            ),
      ];
    }
    if (type == RecordType.calendar) {
      final rows = await (db.select(
        db.calendars,
      )..where((t) => t.id.isIn(localIds))).get();
      return [
        for (final row in rows)
          if (row.syncId != null)
            OutboxTarget(
              type: RecordType.calendar,
              recordId: row.syncId!,
              baseRev: row.serverRev,
            ),
      ];
    }
    if (type == RecordType.attachment) {
      final rows = await (db.select(
        db.attachments,
      )..where((t) => t.id.isIn(localIds))).get();
      return [
        for (final row in rows)
          if (row.syncId != null)
            OutboxTarget(
              type: RecordType.attachment,
              recordId: row.syncId!,
              baseRev: row.serverRev,
            ),
      ];
    }
    final rows = await (db.select(
      db.todos,
    )..where((t) => t.id.isIn(localIds))).get();
    return [
      for (final row in rows)
        if (row.syncId != null)
          OutboxTarget(
            type: RecordType.todo,
            recordId: row.syncId!,
            baseRev: row.serverRev,
            fields: hardDelete ? const {'hardDelete': true} : null,
          ),
    ];
  }

  static Future<void> enqueueDeletes(
    AppDatabase db,
    List<OutboxTarget> targets,
  ) async {
    for (final target in targets) {
      final oldest = await _existingCreatedAt(db, target.recordId);
      await _collapse(db, target.recordId);
      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              opId: _uuid.v7(),
              recordId: target.recordId,
              type: target.type.wireName,
              op: OpType.delete.name,
              payloadJson: Value(
                target.fields == null ? null : jsonEncode(target.fields),
              ),
              baseRev: Value(target.baseRev),
              createdAt: oldest ?? DateTime.now(),
            ),
          );
    }
  }

  static Future<String> _ensureSyncId(
    AppDatabase db,
    RecordType type,
    int localId,
    String? current,
  ) async {
    if (current != null) return current;
    final syncId = _uuid.v7();
    if (type == RecordType.event) {
      await (db.update(db.events)..where((t) => t.id.equals(localId))).write(
        EventsCompanion(syncId: Value(syncId)),
      );
    } else if (type == RecordType.todo) {
      await (db.update(db.todos)..where((t) => t.id.equals(localId))).write(
        TodosCompanion(syncId: Value(syncId)),
      );
    } else if (type == RecordType.taskAllocation) {
      await (db.update(db.taskAllocations)..where((t) => t.id.equals(localId)))
          .write(TaskAllocationsCompanion(syncId: Value(syncId)));
    } else if (type == RecordType.reminder) {
      await (db.update(db.reminders)..where((t) => t.id.equals(localId))).write(
        RemindersCompanion(syncId: Value(syncId)),
      );
    } else if (type == RecordType.tag) {
      await (db.update(db.tags)..where((t) => t.id.equals(localId))).write(
        TagsCompanion(syncId: Value(syncId)),
      );
    } else if (type == RecordType.attachment) {
      await (db.update(db.attachments)..where((t) => t.id.equals(localId)))
          .write(AttachmentsCompanion(syncId: Value(syncId)));
    } else if (type == RecordType.calendar) {
      await (db.update(db.calendars)..where((t) => t.id.equals(localId))).write(
        CalendarsCompanion(syncId: Value(syncId)),
      );
    } else {
      await (db.update(db.taskInstanceStates)
            ..where((t) => t.id.equals(localId)))
          .write(TaskInstanceStatesCompanion(syncId: Value(syncId)));
    }
    return syncId;
  }

  static Future<DateTime?> _existingCreatedAt(
    AppDatabase db,
    String recordId,
  ) async {
    final rows = await (db.select(
      db.syncOutbox,
    )..where((t) => t.recordId.equals(recordId))).get();
    if (rows.isEmpty) return null;
    return rows.map((r) => r.createdAt).reduce((a, b) => a.isBefore(b) ? a : b);
  }

  static Future<void> _collapse(AppDatabase db, String recordId) async {
    await (db.delete(
      db.syncOutbox,
    )..where((t) => t.recordId.equals(recordId))).go();
  }

  /// Queues every local live row as an upsert for the newly selected source.
  ///
  /// A source switch keeps the rows but drops the diff base (cursor and
  /// snapshots), so "only what changed" would send nothing. This is the full
  /// re-registration the switch promises.
  ///
  /// `serverRev` is reset first: it is a fact about the *previous* server's
  /// record version. A cloud transport does not assign one, and the server
  /// rejects an upsert for an unknown record when `baseRev > 0` — a row that
  /// came back from a drive must look unbased to the next destination.
  /// A stale zero is still safe for a record the server already has, because
  /// field-level LWW merges on stale `baseRev` instead of rejecting.
  static Future<void> enqueueFullSnapshot(AppDatabase db) =>
      RecordScope.run(db, (_) async {
        await (db.update(db.calendars)).write(
          const CalendarsCompanion(serverRev: Value(0)),
        );
        await (db.update(db.events)).write(
          const EventsCompanion(serverRev: Value(0)),
        );
        await (db.update(db.todos)).write(
          const TodosCompanion(serverRev: Value(0)),
        );
        await (db.update(db.taskAllocations)).write(
          const TaskAllocationsCompanion(serverRev: Value(0)),
        );
        await (db.update(db.taskInstanceStates)).write(
          const TaskInstanceStatesCompanion(serverRev: Value(0)),
        );
        await (db.update(db.reminders)).write(
          const RemindersCompanion(serverRev: Value(0)),
        );
        await (db.update(db.tags)).write(
          const TagsCompanion(serverRev: Value(0)),
        );
        await (db.update(db.attachments)).write(
          const AttachmentsCompanion(serverRev: Value(0)),
        );
        await (db.update(db.eventTags)).write(
          const EventTagsCompanion(serverRev: Value(0)),
        );
        await (db.update(db.todoTags)).write(
          const TodoTagsCompanion(serverRev: Value(0)),
        );

        final calendars = await db.select(db.calendars).get();
        for (final row in calendars) {
          await enqueueUpsert(db, RecordType.calendar, row.id);
        }
        final events = await (db.select(
          db.events,
        )..where((t) => t.deletedAt.isNull())).get();
        for (final row in events) {
          await enqueueUpsert(db, RecordType.event, row.id);
        }
        final todos = await (db.select(
          db.todos,
        )..where((t) => t.deletedAt.isNull())).get();
        for (final row in todos) {
          await enqueueUpsert(db, RecordType.todo, row.id);
        }
        final allocations = await db.select(db.taskAllocations).get();
        for (final row in allocations) {
          await enqueueUpsert(db, RecordType.taskAllocation, row.id);
        }
        final instances = await db.select(db.taskInstanceStates).get();
        for (final row in instances) {
          await enqueueUpsert(db, RecordType.taskInstanceState, row.id);
        }
        final reminders = await db.select(db.reminders).get();
        for (final row in reminders) {
          await enqueueUpsert(db, RecordType.reminder, row.id);
        }
        final tags = await db.select(db.tags).get();
        for (final row in tags) {
          await enqueueUpsert(db, RecordType.tag, row.id);
        }
        final attachments = await db.select(db.attachments).get();
        for (final row in attachments) {
          await enqueueUpsert(db, RecordType.attachment, row.id);
        }
        final eventTags = await db.select(db.eventTags).get();
        for (final row in eventTags) {
          await enqueueTagAssociationUpsert(
            db,
            parentType: 'event',
            parentId: row.eventId,
            tagId: row.tagId,
          );
        }
        final todoTags = await db.select(db.todoTags).get();
        for (final row in todoTags) {
          await enqueueTagAssociationUpsert(
            db,
            parentType: 'todo',
            parentId: row.todoId,
            tagId: row.tagId,
          );
        }
      });

  /// Clears all pending sync outbox operations (e.g. during account/server switch
  /// to isolate data domains and avoid uploading stale pending ops to a new account).
  static Future<void> clearAll(AppDatabase db) async {
    await db.delete(db.syncOutbox).go();
  }
}
