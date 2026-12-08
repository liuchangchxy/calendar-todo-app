import 'package:dayspark/data/local/database/app_database.dart';
import 'package:dayspark/domain/records/record_scope.dart';
import 'package:dayspark/domain/records/writers/event_writer.dart';
import 'package:dayspark/domain/records/writers/todo_writer.dart';
import 'package:dayspark/domain/records/writers/task_allocation_writer.dart';
import 'package:dayspark/domain/records/todo_recurrence.dart';
import 'package:dayspark_contracts/dayspark_contracts.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import 'sync_payload.dart';

/// Writes server truth onto local rows (P2 scope: event + todo + TaskAllocation).
///
/// Protocol: applies unconditionally — push rounds run before pull, so
/// pending local ops were already resolved against the server; pull never
/// consults the outbox (records whose push result was `conflict` were
/// overwritten here and dropped from the outbox during the push step).
///
/// Every row write goes through `writers/` with the caller's [RecordScope]
/// — the applier materialises remote truth, so it registers the derived
/// state change but never enqueues an outbox op (that would echo the
/// server's own value back as a local push).
class SyncApplier {
  SyncApplier(this.db);

  final AppDatabase db;

  /// Returns false when the record is malformed or is a tombstone with no
  /// local row (nothing to soft-delete); such records are skipped instead
  /// of failing the whole round.
  Future<bool> apply(SyncRecord record, RecordScope tx) async {
    try {
      return switch (record.type) {
        RecordType.event => await _applyEvent(record, tx),
        RecordType.todo => await _applyTodo(record, tx),
        RecordType.taskAllocation => await _applyTaskAllocation(record, tx),
        RecordType.taskInstanceState => await _applyTaskInstanceState(
          record,
          tx,
        ),
        RecordType.reminder => await _applyReminder(record, tx),
        RecordType.tag => await _applyTag(record, tx),
        RecordType.tagAssociation => await _applyTagAssociation(record, tx),
        RecordType.attachment => await _applyAttachment(record, tx),
        RecordType.calendar => await _applyCalendar(record, tx),
      };
    } on FormatException catch (e) {
      debugPrint('sync applier: skip ${record.id}: $e');
      return false;
    }
  }

  /// §23: calendars are an entity. Applying one creates the same calendar on
  /// this device — name, colour, time zone and the Default flag — instead of
  /// leaving a placeholder row that the first arriving event silently adopts.
  Future<bool> _applyCalendar(SyncRecord record, RecordScope tx) async {
    final existing = await (db.select(
      db.calendars,
    )..where((t) => t.syncId.equals(record.id))).getSingleOrNull();

    if (record.deleted) {
      if (existing == null) return false;
      await _dropCalendar(existing.id);
      return true;
    }

    final payload = record.payload;
    final name = requireString(payload, 'name');
    final isDefault = optionalBool(payload['isDefault']) ?? false;

    // A device that created this calendar before calendars synced has a row
    // with no identity. Adopting it (same name, still unlinked) keeps its
    // events instead of forking a second calendar with the same name.
    final target =
        existing ??
        await (db.select(db.calendars)
              ..where((t) => t.name.equals(name) & t.syncId.isNull()))
            .getSingleOrNull();

    if (isDefault && (target == null || !target.isDefault)) {
      // Exactly one Default Calendar: moving the flag is one decision, so it
      // cannot leave two defaults behind on a device that already had one.
      await (db.update(db.calendars)..where((t) => t.isDefault.equals(true)))
          .write(const CalendarsCompanion(isDefault: Value(false)));
    }

    final companion = CalendarsCompanion(
      name: Value(name),
      color: Value(optionalString(payload['color']) ?? '#2563EB'),
      timezone: Value(optionalString(payload['timezone']) ?? 'UTC'),
      isDefault: Value(isDefault),
      isActive: Value(optionalBool(payload['isActive']) ?? true),
      sortOrder: Value(optionalInt(payload['sortOrder']) ?? 0),
      syncId: Value(record.id),
      serverRev: Value(record.rev),
    );

    if (target == null) {
      await db.into(db.calendars).insert(companion);
    } else {
      await (db.update(
        db.calendars,
      )..where((t) => t.id.equals(target.id))).write(companion);
    }
    await _repairDefaultCalendar();
    return true;
  }

  /// Removes a calendar that another device deleted. Any row still pointing at
  /// it moves to the Default Calendar first: the origin re-homed its own
  /// contents, and a straggler here must not be deleted by a foreign-key
  /// cascade just because its move has not arrived yet.
  Future<void> _dropCalendar(int id) async {
    final fallback =
        await (db.select(db.calendars)
              ..where((t) => t.id.equals(id).not() & t.isDefault.equals(true))
              ..limit(1))
            .getSingleOrNull();
    final target =
        fallback ??
        await (db.select(db.calendars)
              ..where((t) => t.id.equals(id).not())
              ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)])
              ..limit(1))
            .getSingleOrNull();
    if (target != null) {
      await (db.update(db.events)..where((t) => t.calendarId.equals(id))).write(
        EventsCompanion(calendarId: Value(target.id)),
      );
      await (db.update(db.todos)..where((t) => t.calendarId.equals(id))).write(
        TodosCompanion(calendarId: Value(target.id)),
      );
    } else {
      // Last calendar on the device: nothing to re-home onto. Keep the row
      // rather than cascade its contents away; the next pull will bring the
      // replacement calendar.
      return;
    }
    await (db.delete(db.calendars)..where((t) => t.id.equals(id))).go();
    await _repairDefaultCalendar();
  }

  /// The product assumes one Default Calendar exists at all times. A remote
  /// delete or a remote promotion can leave zero; pick the lowest sort order
  /// so "where does a new object go?" always has an answer.
  Future<void> _repairDefaultCalendar() async {
    final rows = await (db.select(db.calendars)).get();
    if (rows.isEmpty || rows.any((row) => row.isDefault)) return;
    rows.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    await (db.update(db.calendars)..where((t) => t.id.equals(rows.first.id)))
        .write(const CalendarsCompanion(isDefault: Value(true)));
  }

  Future<bool> _applyEvent(SyncRecord record, RecordScope tx) async {
    final payload = record.payload;
    final existing = await (db.select(
      db.events,
    )..where((t) => t.syncId.equals(record.id))).getSingleOrNull();

    if (record.deleted) {
      if (existing == null) return false;
      if (existing.deletedAt != null) {
        await EventWriter.applyRemoteRev(db, tx, existing.id, record.rev);
      } else {
        // Local trash mirrors the server tombstone; the row itself stays
        // so the recycle-bin restore path keeps working.
        await EventWriter.applyRemoteTombstone(
          db,
          tx,
          existing.id,
          serverTs: record.serverTs,
          rev: record.rev,
        );
      }
      return true;
    }

    final companion = EventsCompanion(
      calendarId: Value(
        await resolveCalendarId(
          db,
          payload['calendarId'],
          calendarSyncId: optionalString(payload['calendarSyncId']),
        ),
      ),
      summary: Value(requireString(payload, 'summary')),
      startDt: Value(requireDateTime(payload, 'startDt')),
      endDt: Value(requireDateTime(payload, 'endDt')),
      isAllDay: Value(optionalBool(payload['isAllDay']) ?? false),
      description: Value(optionalString(payload['description'])),
      location: Value(optionalString(payload['location'])),
      rrule: Value(optionalString(payload['rrule'])),
      exdates: Value(optionalString(payload['exdates'])),
      deletedAt: Value(parseIso(payload['deletedAt'])),
      createdAt: Value(parseIso(payload['createdAt']) ?? DateTime.now()),
      updatedAt: Value(parseIso(payload['updatedAt']) ?? record.serverTs),
      syncId: Value(record.id),
      serverRev: Value(record.rev),
    );
    await EventWriter.applyRemote(
      db,
      tx,
      existingId: existing?.id,
      data: companion,
      previousReference: existing?.startDt,
    );
    await _relinkReminders('event', record.id);
    return true;
  }

  Future<bool> _applyTodo(SyncRecord record, RecordScope tx) async {
    final payload = record.payload;
    final existing = await (db.select(
      db.todos,
    )..where((t) => t.syncId.equals(record.id))).getSingleOrNull();

    if (record.deleted) {
      if (payload['hardDelete'] == true) {
        return TodoWriter.applyRemoteHardDelete(
          db,
          tx,
          syncId: record.id,
          localId: existing?.id,
        );
      }
      if (existing == null) return false;
      if (existing.deletedAt != null) {
        await TodoWriter.applyRemoteRev(db, tx, existing.id, record.rev);
      } else {
        await TodoWriter.applyRemoteTombstone(
          db,
          tx,
          existing.id,
          serverTs: record.serverTs,
          rev: record.rev,
        );
      }
      return true;
    }

    int? parentId;
    if (payload.containsKey('parentSyncId')) {
      final raw = payload['parentSyncId'];
      if (raw is String) {
        final parent = await (db.select(
          db.todos,
        )..where((t) => t.syncId.equals(raw))).getSingleOrNull();
        // Parent not on this device yet → keep the child top-level rather
        // than dangling a local integer id that means nothing here.
        parentId = parent?.id;
      }
    }

    // A payload carrying only the rrule projection (no recurrence group) is
    // classified unknownLegacy — the same rule ICS import uses: recurrence
    // that cannot be resolved is flagged for confirmation, never guessed.
    final recurrence =
        payload.containsKey('recurrenceSpec') ||
            payload.containsKey('recurrenceRevision') ||
            payload.containsKey('recurrenceLegacyState')
        ? TodoRecurrence.fromWire(payload)
        : (optionalString(payload['rrule']) == null
              ? TodoRecurrence.none()
              : TodoRecurrence.unknownLegacy());
    final companion = TodosCompanion(
      calendarId: Value(
        await resolveCalendarId(
          db,
          payload['calendarId'],
          calendarSyncId: optionalString(payload['calendarSyncId']),
        ),
      ),
      summary: Value(requireString(payload, 'summary')),
      dueDate: Value(parseIso(payload['dueDate'])),
      // Absent on payloads written before this column existed: null means
      // unknown, and the readers fall back to the legacy midnight rule.
      dueHasTime: Value(payload['dueHasTime'] as bool?),
      startDate: Value(parseIso(payload['startDate'])),
      priority: Value(optionalInt(payload['priority']) ?? 0),
      status: Value(optionalString(payload['status']) ?? 'NEEDS-ACTION'),
      description: Value(optionalString(payload['description'])),
      rrule: Value(optionalString(payload['rrule'])),
      completedAt: Value(parseIso(payload['completedAt'])),
      completionReversibleUntil: Value(
        parseIso(payload['completionReversibleUntil']),
      ),
      percentComplete: Value(optionalInt(payload['percentComplete']) ?? 0),
      deletedAt: Value(parseIso(payload['deletedAt'])),
      createdAt: Value(parseIso(payload['createdAt']) ?? DateTime.now()),
      updatedAt: Value(parseIso(payload['updatedAt']) ?? record.serverTs),
      sortOrder: Value(optionalInt(payload['sortOrder']) ?? 0),
      parentId: Value(parentId),
      syncId: Value(record.id),
      serverRev: Value(record.rev),
    );
    if (recurrence.spec != null &&
        optionalString(payload['rrule']) != recurrence.spec!.rule.canonical) {
      throw const FormatException('legacy recurrence projection mismatch');
    }
    await TodoWriter.applyRemote(
      db,
      tx,
      existingId: existing?.id,
      data: companion,
      recurrence: recurrence,
      previousReference: existing?.dueDate,
    );
    final appliedTodo = await (db.select(
      db.todos,
    )..where((row) => row.syncId.equals(record.id))).getSingleOrNull();
    await (db.update(db.taskInstanceStates)
          ..where((row) => row.todoSyncId.equals(record.id)))
        .write(TaskInstanceStatesCompanion(todoId: Value(appliedTodo?.id)));
    await _relinkReminders('todo', record.id);
    return true;
  }

  Future<bool> _applyTaskInstanceState(
    SyncRecord record,
    RecordScope tx,
  ) async {
    final existing = await (db.select(
      db.taskInstanceStates,
    )..where((row) => row.syncId.equals(record.id))).getSingleOrNull();
    if (record.deleted) {
      if (existing == null) return false;
      await (db.delete(
        db.taskInstanceStates,
      )..where((row) => row.id.equals(existing.id))).go();
      tx.taskInstanceStateChanged(existing.id);
      return true;
    }
    final payload = TaskInstanceStatePayload.fromJson(record.payload);
    if (record.id !=
        taskInstanceStateRecordId(payload.todoSyncId, payload.occurrenceId)) {
      throw const FormatException('TaskInstanceState identity mismatch');
    }
    final todo = await (db.select(
      db.todos,
    )..where((row) => row.syncId.equals(payload.todoSyncId))).getSingleOrNull();
    final companion = TaskInstanceStatesCompanion(
      syncId: Value(record.id),
      todoSyncId: Value(payload.todoSyncId),
      todoId: Value(todo?.id),
      occurrenceId: Value(payload.occurrenceId),
      status: Value(payload.status),
      completedAt: Value(payload.completedAt),
      updatedAt: Value(payload.updatedAt),
      serverRev: Value(record.rev),
    );
    final int localId;
    if (existing == null) {
      localId = await db.into(db.taskInstanceStates).insert(companion);
    } else {
      await (db.update(
        db.taskInstanceStates,
      )..where((row) => row.id.equals(existing.id))).write(companion);
      localId = existing.id;
    }
    tx.taskInstanceStateChanged(localId);
    return true;
  }

  Future<bool> _applyTaskAllocation(SyncRecord record, RecordScope tx) async {
    final existing = await (db.select(
      db.taskAllocations,
    )..where((row) => row.syncId.equals(record.id))).getSingleOrNull();
    if (record.deleted) {
      if (existing == null) return false;
      await TaskAllocationWriter.applyRemoteDelete(db, tx, existing.id);
      return true;
    }

    final payload = TaskAllocationPayload.fromJson(record.payload);
    final todo = await (db.select(
      db.todos,
    )..where((row) => row.syncId.equals(payload.todoSyncId))).getSingleOrNull();
    var state = payload.state.wireName;
    final completedAt = todo?.completedAt;
    var instanceCompletedAt = completedAt;
    if (todo?.rrule != null && payload.occurrenceId != null) {
      final instance =
          await (db.select(db.taskInstanceStates)..where(
                (row) =>
                    row.todoSyncId.equals(payload.todoSyncId) &
                    row.occurrenceId.equals(payload.occurrenceId!),
              ))
              .getSingleOrNull();
      instanceCompletedAt = instance?.status == 'completed'
          ? instance?.completedAt
          : null;
    }
    if (state == 'active' &&
            todo?.status == 'COMPLETED' &&
            todo?.rrule == null &&
            completedAt != null &&
            payload.startAt.toUtc().millisecondsSinceEpoch >=
                completedAt.toUtc().millisecondsSinceEpoch ||
        state == 'active' &&
            todo?.rrule != null &&
            todo?.status != 'COMPLETED' &&
            instanceCompletedAt != null &&
            payload.startAt.toUtc().millisecondsSinceEpoch >=
                instanceCompletedAt.toUtc().millisecondsSinceEpoch) {
      state = 'invalidatedByCompletion';
    }
    await TaskAllocationWriter.applyRemote(
      db,
      tx,
      existingId: existing?.id,
      data: TaskAllocationsCompanion(
        todoId: Value(todo?.id),
        todoSyncId: Value(payload.todoSyncId),
        occurrenceId: Value(payload.occurrenceId),
        startAt: Value(payload.startAt),
        endAt: Value(payload.endAt),
        state: Value(state),
        createdAt: Value(payload.createdAt),
        updatedAt: Value(payload.updatedAt),
        syncId: Value(record.id),
        serverRev: Value(record.rev),
      ),
    );
    return true;
  }

  /// A reminder can be pulled before the todo/event it belongs to. It is
  /// stored with `parentId = 0` and its sync identity; when the parent finally
  /// lands, bind it and reproject from the rule so the reminder is not silently
  /// dropped by the planner (which looks parents up by local id).
  Future<void> _relinkReminders(String parentType, String parentSyncId) async {
    if (parentSyncId.isEmpty) return;
    final int parentId;
    final DateTime? reference;
    if (parentType == 'event') {
      final event = await (db.select(
        db.events,
      )..where((row) => row.syncId.equals(parentSyncId))).getSingleOrNull();
      if (event == null) return;
      parentId = event.id;
      reference = event.startDt;
    } else {
      final todo = await (db.select(
        db.todos,
      )..where((row) => row.syncId.equals(parentSyncId))).getSingleOrNull();
      if (todo == null) return;
      parentId = todo.id;
      reference = todo.dueDate;
    }

    final rows =
        await (db.select(db.reminders)..where(
              (row) =>
                  row.parentSyncId.equals(parentSyncId) &
                  row.parentId.equals(parentId).not(),
            ))
            .get();
    for (final row in rows) {
      final offset =
          row.offsetSeconds ?? reference?.difference(row.triggerTime).inSeconds;
      final projected = offset != null && reference != null
          ? reference.subtract(Duration(seconds: offset))
          : row.triggerTime;
      await (db.update(db.reminders)..where((r) => r.id.equals(row.id))).write(
        RemindersCompanion(
          parentId: Value(parentId),
          offsetSeconds: Value(offset),
          triggerTime: Value(projected),
        ),
      );
    }
  }

  Future<bool> _applyReminder(SyncRecord record, RecordScope tx) async {
    final existing = await (db.select(
      db.reminders,
    )..where((t) => t.syncId.equals(record.id))).getSingleOrNull();

    if (record.deleted) {
      if (existing == null) return false;
      await (db.delete(
        db.reminders,
      )..where((t) => t.id.equals(existing.id))).go();
      tx.removed(
        existing.parentType == 'event' ? RecordType.event : RecordType.todo,
        existing.parentId,
        reminderIds: [existing.id],
      );
      return true;
    }

    final payload = record.payload;
    final parentType = requireString(payload, 'parentType');
    final parentSyncId = optionalString(payload['parentSyncId']);
    final triggerTime = requireDateTime(payload, 'triggerTime');
    final isTriggered = optionalBool(payload['isTriggered']) ?? false;
    final rawOffset = payload['offsetSeconds'];
    var offsetSeconds = rawOffset is int ? rawOffset : null;

    var parentId = 0;
    DateTime? parentReference;
    if (parentSyncId != null && parentSyncId.isNotEmpty) {
      if (parentType == 'event') {
        final ev = await (db.select(
          db.events,
        )..where((e) => e.syncId.equals(parentSyncId))).getSingleOrNull();
        if (ev != null) {
          parentId = ev.id;
          parentReference = ev.startDt;
        }
      } else {
        final td = await (db.select(
          db.todos,
        )..where((t) => t.syncId.equals(parentSyncId))).getSingleOrNull();
        if (td != null) {
          parentId = td.id;
          parentReference = td.dueDate;
        }
      }
    }
    // A peer running the new model sends the rule. Older payloads fall back to
    // the row's existing rule when the instant did not change, otherwise to
    // the current parent pair.
    if (offsetSeconds == null) {
      final unchangedInstant =
          existing != null &&
          existing.triggerTime.isAtSameMomentAs(triggerTime);
      offsetSeconds = unchangedInstant
          ? existing.offsetSeconds
          : parentReference?.difference(triggerTime).inSeconds;
    }

    // The row stores the projection of the rule onto the parent's current
    // reference, not the sender's instant. Using the sender's instant made the
    // result depend on whether this device had already applied the parent's
    // new reference (reminder-before-parent and parent-before-reminder
    // diverged, and a later pull re-created an already-moved time).
    final projectedTrigger = offsetSeconds != null && parentReference != null
        ? parentReference.subtract(Duration(seconds: offsetSeconds))
        : triggerTime;

    final companion = RemindersCompanion(
      parentType: Value(parentType),
      parentId: Value(parentId),
      triggerTime: Value(projectedTrigger),
      offsetSeconds: Value(offsetSeconds),
      isTriggered: Value(isTriggered),
      syncId: Value(record.id),
      parentSyncId: Value(parentSyncId),
      serverRev: Value(record.rev),
    );

    final changed =
        existing == null ||
        existing.parentType != parentType ||
        existing.parentId != parentId ||
        !existing.triggerTime.isAtSameMomentAs(projectedTrigger) ||
        existing.offsetSeconds != offsetSeconds ||
        existing.isTriggered != isTriggered;
    final int reminderId;
    if (existing == null) {
      reminderId = await db.into(db.reminders).insert(companion);
    } else {
      reminderId = existing.id;
      await (db.update(
        db.reminders,
      )..where((t) => t.id.equals(existing.id))).write(companion);
      if (changed) {
        tx.removed(
          existing.parentType == 'event' ? RecordType.event : RecordType.todo,
          existing.parentId,
          reminderIds: [existing.id],
        );
      }
    }
    tx.remoteReminderApplied(
      parentType == 'event' ? RecordType.event : RecordType.todo,
      parentId,
      reminderId,
      changed: changed,
    );
    return true;
  }

  Future<bool> _applyTag(SyncRecord record, RecordScope tx) async {
    final existing = await (db.select(
      db.tags,
    )..where((t) => t.syncId.equals(record.id))).getSingleOrNull();

    if (record.deleted) {
      if (existing == null) return false;
      await (db.delete(
        db.eventTags,
      )..where((t) => t.tagId.equals(existing.id))).go();
      await (db.delete(
        db.todoTags,
      )..where((t) => t.tagId.equals(existing.id))).go();
      await (db.delete(db.tags)..where((t) => t.id.equals(existing.id))).go();
      return true;
    }

    final payload = record.payload;
    final name = requireString(payload, 'name');
    final color = optionalString(payload['color']) ?? '#6B7280';

    final companion = TagsCompanion(
      name: Value(name),
      color: Value(color),
      syncId: Value(record.id),
      serverRev: Value(record.rev),
    );

    if (existing == null) {
      // Check if a tag with this name already exists without a syncId
      final byName = await (db.select(
        db.tags,
      )..where((t) => t.name.equals(name))).getSingleOrNull();
      if (byName != null) {
        await (db.update(
          db.tags,
        )..where((t) => t.id.equals(byName.id))).write(companion);
      } else {
        await db.into(db.tags).insert(companion);
      }
    } else {
      await (db.update(
        db.tags,
      )..where((t) => t.id.equals(existing.id))).write(companion);
    }
    return true;
  }

  Future<bool> _applyTagAssociation(SyncRecord record, RecordScope tx) async {
    final payload = record.payload;
    final parentType = requireString(payload, 'parentType');
    final parentSyncId = requireString(payload, 'parentSyncId');
    final tagSyncId = requireString(payload, 'tagSyncId');

    final tag = await (db.select(
      db.tags,
    )..where((t) => t.syncId.equals(tagSyncId))).getSingleOrNull();
    if (tag == null) return false;

    if (parentType == 'event') {
      final ev = await (db.select(
        db.events,
      )..where((e) => e.syncId.equals(parentSyncId))).getSingleOrNull();
      if (ev == null) return false;
      if (record.deleted) {
        await (db.delete(
          db.eventTags,
        )..where((t) => t.eventId.equals(ev.id) & t.tagId.equals(tag.id))).go();
      } else {
        await db
            .into(db.eventTags)
            .insertOnConflictUpdate(
              EventTagsCompanion(
                eventId: Value(ev.id),
                tagId: Value(tag.id),
                syncId: Value(record.id),
                serverRev: Value(record.rev),
              ),
            );
      }
    } else {
      final td = await (db.select(
        db.todos,
      )..where((t) => t.syncId.equals(parentSyncId))).getSingleOrNull();
      if (td == null) return false;
      if (record.deleted) {
        await (db.delete(
          db.todoTags,
        )..where((t) => t.todoId.equals(td.id) & t.tagId.equals(tag.id))).go();
      } else {
        await db
            .into(db.todoTags)
            .insertOnConflictUpdate(
              TodoTagsCompanion(
                todoId: Value(td.id),
                tagId: Value(tag.id),
                syncId: Value(record.id),
                serverRev: Value(record.rev),
              ),
            );
      }
    }
    return true;
  }

  Future<bool> _applyAttachment(SyncRecord record, RecordScope tx) async {
    final existing = await (db.select(
      db.attachments,
    )..where((t) => t.syncId.equals(record.id))).getSingleOrNull();

    if (record.deleted) {
      if (existing == null) return false;
      await (db.delete(
        db.attachments,
      )..where((t) => t.id.equals(existing.id))).go();
      return true;
    }

    final payload = record.payload;
    final parentType = requireString(payload, 'parentType');
    final parentSyncId = optionalString(payload['parentSyncId']);
    final fileName = requireString(payload, 'fileName');
    final fileSize = optionalInt(payload['fileSize']) ?? 0;
    final mimeType = optionalString(payload['mimeType']);
    final serverFileRef = optionalString(payload['serverFileRef']);

    var parentId = 0;
    if (parentSyncId != null && parentSyncId.isNotEmpty) {
      if (parentType == 'event') {
        final ev = await (db.select(
          db.events,
        )..where((e) => e.syncId.equals(parentSyncId))).getSingleOrNull();
        if (ev != null) parentId = ev.id;
      } else {
        final td = await (db.select(
          db.todos,
        )..where((t) => t.syncId.equals(parentSyncId))).getSingleOrNull();
        if (td != null) parentId = td.id;
      }
    }

    final companion = AttachmentsCompanion(
      parentType: Value(parentType),
      parentId: Value(parentId),
      filePath: Value(existing?.filePath ?? ''),
      fileName: Value(fileName),
      fileSize: Value(fileSize),
      mimeType: Value(mimeType),
      syncId: Value(record.id),
      parentSyncId: Value(parentSyncId),
      serverFileRef: Value(serverFileRef),
      serverRev: Value(record.rev),
    );

    if (existing == null) {
      await db.into(db.attachments).insert(companion);
    } else {
      await (db.update(
        db.attachments,
      )..where((t) => t.id.equals(existing.id))).write(companion);
    }
    return true;
  }
}
