import 'dart:convert';
import 'package:archive/archive.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../../data/local/database/app_database.dart';
import 'attachment_files.dart';

/// Full DaySpark native backup & restore service.
///
/// The package is a zip: `db.json` (every table) plus `attachments/<key>`
/// entries holding the attachment bodies. Metadata-only backups look
/// complete but restore into rows whose files nobody has — the blobs are
/// the part that cannot be reconstructed from anywhere else.
class BackupService {
  static const dbEntryName = 'db.json';
  static const attachmentDir = 'attachments';

  final AppDatabase _db;
  final AttachmentFileStore _files;

  /// Web has no durable local store: bodies cannot be written back, so the
  /// restored rows stay fileless and fetch on first open.
  final bool localFiles;

  BackupService(this._db, {AttachmentFileStore? files, bool? localFiles})
    : _files = files ?? AttachmentFileStore(),
      localFiles = localFiles ?? !kIsWeb;

  /// Zip entry holding [fileName]'s bytes. Derived from the row rather than
  /// stored in `db.json` so restore recomputes it instead of trusting a
  /// path (absolute paths from another device mean nothing here).
  static String attachmentEntryName({
    required int id,
    String? syncId,
    required String fileName,
  }) => '$attachmentDir/${syncId ?? 'local$id'}_${sanitizeFileName(fileName)}';

  /// Exports all tables to a structured map.
  Future<Map<String, dynamic>> exportData() async {
    final calendars = await _db.select(_db.calendars).get();
    final events = await _db.select(_db.events).get();
    final todos = await _db.select(_db.todos).get();
    final reminders = await _db.select(_db.reminders).get();
    final tags = await _db.select(_db.tags).get();
    final eventTags = await _db.select(_db.eventTags).get();
    final todoTags = await _db.select(_db.todoTags).get();
    final attachments = await _db.select(_db.attachments).get();
    final allocations = await _db.select(_db.taskAllocations).get();
    final instances = await _db.select(_db.taskInstanceStates).get();

    return {
      'version': 2,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'calendars': calendars
          .map(
            (c) => {
              'id': c.id,
              'name': c.name,
              'color': c.color,
              'timezone': c.timezone,
              'isActive': c.isActive,
              'sortOrder': c.sortOrder,
              // The Default Calendar is user configuration; losing it on
              // restore silently re-points every default write.
              'isDefault': c.isDefault,
              'syncId': c.syncId,
            },
          )
          .toList(),
      'events': events
          .map(
            (e) => {
              'id': e.id,
              'calendarId': e.calendarId,
              'summary': e.summary,
              'description': e.description,
              'startDt': e.startDt.toUtc().toIso8601String(),
              'endDt': e.endDt.toUtc().toIso8601String(),
              'isAllDay': e.isAllDay,
              'location': e.location,
              'rrule': e.rrule,
              'exdates': e.exdates,
              'deletedAt': e.deletedAt?.toUtc().toIso8601String(),
              'syncId': e.syncId,
              'icsUid': e.icsUid,
            },
          )
          .toList(),
      'todos': todos
          .map(
            (t) => {
              'id': t.id,
              'calendarId': t.calendarId,
              'summary': t.summary,
              'description': t.description,
              'dueDate': t.dueDate?.toUtc().toIso8601String(),
              'startDate': t.startDate?.toUtc().toIso8601String(),
              'status': t.status,
              'completedAt': t.completedAt?.toUtc().toIso8601String(),
              'priority': t.priority,
              'parentId': t.parentId,
              // A todo's recurrence is one unit: the RRULE, the anchor it
              // counts from, and the legacy state that says whether it has
              // been reconciled yet. Dropping any of them turns a weekly
              // todo into a one-off on restore.
              'rrule': t.rrule,
              'recurrenceAnchorSource': t.recurrenceAnchorSource,
              'recurrenceValueType': t.recurrenceValueType,
              'recurrenceAnchorValue': t.recurrenceAnchorValue,
              'recurrenceTimeZone': t.recurrenceTimeZone,
              'recurrenceRule': t.recurrenceRule,
              'recurrenceLegacyState': t.recurrenceLegacyState,
              'recurrenceEvidence': t.recurrenceEvidence,
              'recurrenceRevision': t.recurrenceRevision,
              'percentComplete': t.percentComplete,
              'dueHasTime': t.dueHasTime,
              'completionReversibleUntil': t.completionReversibleUntil
                  ?.toUtc()
                  .toIso8601String(),
              'sortOrder': t.sortOrder,
              'deletedAt': t.deletedAt?.toUtc().toIso8601String(),
              'syncId': t.syncId,
              'icsUid': t.icsUid,
            },
          )
          .toList(),
      'reminders': reminders
          .map(
            (r) => {
              'id': r.id,
              'parentType': r.parentType,
              'parentId': r.parentId,
              'triggerTime': r.triggerTime.toUtc().toIso8601String(),
              'offsetSeconds': r.offsetSeconds,
              'isTriggered': r.isTriggered,
              'syncId': r.syncId,
              'parentSyncId': r.parentSyncId,
            },
          )
          .toList(),
      'tags': tags
          .map(
            (tg) => {
              'id': tg.id,
              'name': tg.name,
              'color': tg.color,
              'syncId': tg.syncId,
            },
          )
          .toList(),
      'eventTags': eventTags
          .map(
            (et) => {
              'eventId': et.eventId,
              'tagId': et.tagId,
              'syncId': et.syncId,
            },
          )
          .toList(),
      'todoTags': todoTags
          .map(
            (tt) => {
              'todoId': tt.todoId,
              'tagId': tt.tagId,
              'syncId': tt.syncId,
            },
          )
          .toList(),
      'attachments': attachments
          .map(
            (a) => {
              'id': a.id,
              'parentType': a.parentType,
              'parentId': a.parentId,
              'filePath': a.filePath,
              'fileName': a.fileName,
              'fileSize': a.fileSize,
              'mimeType': a.mimeType,
              'syncId': a.syncId,
              'parentSyncId': a.parentSyncId,
              'serverFileRef': a.serverFileRef,
            },
          )
          .toList(),
      // §19.3: planning is user data, not a projection. A backup without the
      // allocations and per-occurrence completions restores a calendar whose
      // time blocks have vanished and a series whose instances read as open.
      'taskAllocations': allocations
          .map(
            (a) => {
              'id': a.id,
              'todoId': a.todoId,
              'todoSyncId': a.todoSyncId,
              'occurrenceId': a.occurrenceId,
              'startAt': a.startAt.toUtc().toIso8601String(),
              'endAt': a.endAt.toUtc().toIso8601String(),
              'state': a.state,
              'syncId': a.syncId,
            },
          )
          .toList(),
      'taskInstanceStates': instances
          .map(
            (i) => {
              'id': i.id,
              'syncId': i.syncId,
              'todoSyncId': i.todoSyncId,
              'todoId': i.todoId,
              'occurrenceId': i.occurrenceId,
              'status': i.status,
              'completedAt': i.completedAt?.toUtc().toIso8601String(),
              'updatedAt': i.updatedAt.toUtc().toIso8601String(),
            },
          )
          .toList(),
    };
  }

  /// A human summary of what a package holds, read without writing anything.
  ///
  /// §19.3: restoring is validate → summary → confirm → restore → result. The
  /// summary is why the confirm can be an informed question, and why the UI
  /// cannot call a package "complete" when it was written before planning and
  /// instance state existed.
  static BackupSummary inspect(Map<String, dynamic> data) {
    int count(String key) => (data[key] as List<dynamic>? ?? []).length;
    final version = data['version'] as int? ?? 1;
    return BackupSummary(
      version: version,
      exportedAt: DateTime.tryParse(
        data['exportedAt'] as String? ?? '',
      )?.toLocal(),
      calendars: count('calendars'),
      events: count('events'),
      todos: count('todos'),
      tags: count('tags'),
      reminders: count('reminders'),
      attachments: count('attachments'),
      allocations: count('taskAllocations'),
      instanceStates: count('taskInstanceStates'),
      unfinishedTodos: (data['todos'] as List<dynamic>? ?? [])
          .cast<Map<String, dynamic>>()
          .where(
            (t) => t['status'] != 'COMPLETED' && t['status'] != 'CANCELLED',
          )
          .length,
      trashItems:
          (data['todos'] as List<dynamic>? ?? [])
              .cast<Map<String, dynamic>>()
              .where((t) => t['deletedAt'] != null)
              .length +
          (data['events'] as List<dynamic>? ?? [])
              .cast<Map<String, dynamic>>()
              .where((e) => e['deletedAt'] != null)
              .length,
    );
  }

  /// Reads and validates a package: the zip and its JSON must be readable,
  /// and the payload must be a backup object.
  Future<({BackupSummary summary, List<int> bytes})> inspectZip(
    List<int> bytes,
  ) async {
    final archive = ZipDecoder().decodeBytes(bytes);
    final entry = archive.findFile(dbEntryName);
    final raw = entry?.readBytes();
    if (raw == null) {
      throw const FormatException('backup is missing $dbEntryName');
    }
    final dynamic decoded = jsonDecode(utf8.decode(raw));
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid backup JSON payload');
    }
    return (summary: inspect(decoded), bytes: bytes);
  }

  /// Exports all data directly to a formatted JSON string.
  Future<String> exportJson() async {
    final map = await exportData();
    return const JsonEncoder.withIndent('  ').convert(map);
  }

  /// The full package: database plus every attachment body this device
  /// still holds. A row whose file is already gone is exported without
  /// bytes — restore leaves it fileless and the first open re-fetches it
  /// from the server, which is strictly better than failing the export.
  Future<Uint8List> exportZip() async {
    final archive = Archive();
    final json = utf8.encode(await exportJson());
    archive.addFile(ArchiveFile(dbEntryName, json.length, json));
    final attachments = await _db.select(_db.attachments).get();
    for (final a in attachments) {
      final bytes = await _files.read(a.filePath);
      if (bytes == null) continue;
      archive.addFile(
        ArchiveFile(
          attachmentEntryName(id: a.id, syncId: a.syncId, fileName: a.fileName),
          bytes.length,
          bytes,
        ),
      );
    }
    return ZipEncoder().encodeBytes(archive);
  }

  /// Restores a package produced by [exportZip], writing the attachment
  /// bodies back to local storage and repointing their rows at the files.
  Future<void> restoreZip(List<int> bytes) async {
    final archive = ZipDecoder().decodeBytes(bytes);
    final entry = archive.findFile(dbEntryName);
    final raw = entry?.readBytes();
    if (raw == null) {
      throw const FormatException('backup is missing $dbEntryName');
    }
    final dynamic decoded = jsonDecode(utf8.decode(raw));
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid backup JSON payload');
    }
    await restoreData(decoded, archive: archive);
  }

  /// Restores database state from a backup JSON string or decoded map.
  Future<void> restoreFromJson(String jsonString) async {
    final dynamic decoded = jsonDecode(jsonString);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid backup JSON payload');
    }
    await restoreData(decoded);
  }

  /// Restores data from a parsed backup map inside a single transaction.
  ///
  /// With [archive] the attachment bodies in it are written back and each
  /// row is repointed at the restored file; without it (JSON-only backup)
  /// rows keep a path only when that file still exists on this device.
  /// Restores data from a parsed backup map inside a single transaction.
  ///
  /// §19.3: a backup ID is a local row id from *another* database. Writing it
  /// verbatim (`insertOnConflictUpdate`) could overwrite an unrelated local
  /// row on another device and leave every relation pointing at the wrong
  /// object. Restore therefore resolves each row by its stable `syncId`
  /// first, keeps the backup id only when it is free here, and otherwise lets
  /// the database assign a new one. References travel through explicit id maps
  /// so Calendar, Todo/Event, parent-child, Tag, Reminder, Attachment,
  /// TaskAllocation and TaskInstanceState all land on the rows that were
  /// actually written.
  ///
  /// Rows without a `syncId` have no cross-device identity. They are inserted
  /// as new rows when their old id is occupied rather than guessed to be the
  /// same record — safety over a silent overwrite, even at the cost of a
  /// duplicate if the same local-only database restores onto itself.
  ///
  /// With [archive] the attachment bodies in it are written back and each
  /// row is repointed at the restored file; without it (JSON-only backup)
  /// rows keep a path only when that file still exists on this device.
  Future<void> restoreData(
    Map<String, dynamic> data, {
    Archive? archive,
  }) async {
    await _db.transaction(() async {
      List<Map<String, dynamic>> rows(String key) =>
          (data[key] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();

      // ---------------------------------------------------------------- ids
      final localCalendars = await _db.select(_db.calendars).get();
      final localTags = await _db.select(_db.tags).get();
      final localEvents = await _db.select(_db.events).get();
      final localTodos = await _db.select(_db.todos).get();
      final localReminders = await _db.select(_db.reminders).get();
      final localAttachments = await _db.select(_db.attachments).get();
      final localAllocations = await _db.select(_db.taskAllocations).get();
      final localInstances = await _db.select(_db.taskInstanceStates).get();

      Map<String, int> bySync<T>(
        List<T> items,
        int Function(T) idOf,
        String? Function(T) syncOf,
      ) {
        final map = <String, int>{};
        for (final item in items) {
          final sync = syncOf(item);
          if (sync != null && sync.isNotEmpty) map[sync] = idOf(item);
        }
        return map;
      }

      final calendarBySync = bySync(
        localCalendars,
        (row) => row.id,
        (row) => row.syncId,
      );
      final tagBySync = bySync(localTags, (row) => row.id, (row) => row.syncId);
      final eventBySync = bySync(
        localEvents,
        (row) => row.id,
        (row) => row.syncId,
      );
      final todoBySync = bySync(
        localTodos,
        (row) => row.id,
        (row) => row.syncId,
      );
      final reminderBySync = bySync(
        localReminders,
        (row) => row.id,
        (row) => row.syncId,
      );
      final attachmentBySync = bySync(
        localAttachments,
        (row) => row.id,
        (row) => row.syncId,
      );
      final allocationBySync = bySync(
        localAllocations,
        (row) => row.id,
        (row) => row.syncId,
      );
      final instanceBySync = bySync(
        localInstances,
        (row) => row.id,
        (row) => row.syncId,
      );
      final instanceByKey = <String, int>{
        for (final row in localInstances)
          '${row.todoSyncId}\u0000${row.occurrenceId}': row.id,
      };

      final calendarById = {for (final row in localCalendars) row.id: row};
      final calendarIds = {for (final row in localCalendars) row.id};
      final tagIds = {for (final row in localTags) row.id};
      final eventIds = {for (final row in localEvents) row.id};
      final todoIds = {for (final row in localTodos) row.id};
      final reminderIds = {for (final row in localReminders) row.id};
      final attachmentIds = {for (final row in localAttachments) row.id};
      final allocationIds = {for (final row in localAllocations) row.id};
      final instanceIds = {for (final row in localInstances) row.id};

      final calendarMap = <int, int>{};
      final tagMap = <int, int>{};
      final eventMap = <int, int>{};
      final todoMap = <int, int>{};

      // ----------------------------------------------------------- calendars
      final backupCalendars = rows('calendars');
      // A backup's Default Calendar is user configuration. If it carries one,
      // exactly one local row should be default afterwards.
      if (backupCalendars.any((c) => c['isDefault'] == true)) {
        await (_db.update(_db.calendars)
              ..where((c) => c.isDefault.equals(true)))
            .write(const CalendarsCompanion(isDefault: Value(false)));
      }
      for (final c in backupCalendars) {
        final backupId = c['id'] as int;
        final syncId = c['syncId'] as String?;
        final companion = CalendarsCompanion(
          name: Value(c['name'] as String),
          color: Value(c['color'] as String? ?? '#2563EB'),
          timezone: Value(c['timezone'] as String? ?? 'UTC'),
          isActive: Value(c['isActive'] as bool? ?? true),
          sortOrder: Value(c['sortOrder'] as int? ?? 0),
          isDefault: Value(c['isDefault'] as bool? ?? false),
          syncId: Value(syncId),
        );
        // Legacy local-only calendars have no syncId. The same device's
        // seeded "Personal" keeps its id across a restore into a fresh
        // database; recognising it by identity fields avoids a duplicate
        // without treating two unrelated same-id calendars as one.
        final local = syncId == null ? calendarById[backupId] : null;
        final legacyMatch =
            local != null &&
                local.syncId == null &&
                local.name == c['name'] &&
                local.color == (c['color'] as String? ?? '#2563EB') &&
                local.timezone == (c['timezone'] as String? ?? 'UTC')
            ? local.id
            : null;
        final match = syncId == null ? legacyMatch : calendarBySync[syncId];
        final int targetId;
        if (match != null) {
          targetId = match;
          await (_db.update(
            _db.calendars,
          )..where((row) => row.id.equals(match))).write(companion);
        } else if (calendarIds.add(backupId)) {
          targetId = backupId;
          await _db
              .into(_db.calendars)
              .insert(companion.copyWith(id: Value(backupId)));
        } else {
          targetId = await _db.into(_db.calendars).insert(companion);
          calendarIds.add(targetId);
        }
        calendarMap[backupId] = targetId;
      }

      // ---------------------------------------------------------------- tags
      for (final tg in rows('tags')) {
        final backupId = tg['id'] as int;
        final syncId = tg['syncId'] as String?;
        final companion = TagsCompanion(
          name: Value(tg['name'] as String),
          color: Value(tg['color'] as String? ?? '#6B7280'),
          syncId: Value(syncId),
        );
        final match = syncId == null ? null : tagBySync[syncId];
        final int targetId;
        if (match != null) {
          targetId = match;
          await (_db.update(
            _db.tags,
          )..where((row) => row.id.equals(match))).write(companion);
        } else if (tagIds.add(backupId)) {
          targetId = backupId;
          await _db
              .into(_db.tags)
              .insert(companion.copyWith(id: Value(backupId)));
        } else {
          targetId = await _db.into(_db.tags).insert(companion);
          tagIds.add(targetId);
        }
        tagMap[backupId] = targetId;
      }

      // -------------------------------------------------------------- events
      for (final e in rows('events')) {
        final backupId = e['id'] as int;
        final mappedCalendar = calendarMap[e['calendarId'] as int];
        if (mappedCalendar == null) continue;
        final syncId = e['syncId'] as String?;
        final companion = EventsCompanion(
          calendarId: Value(mappedCalendar),
          summary: Value(e['summary'] as String),
          description: Value(e['description'] as String?),
          startDt: Value(DateTime.parse(e['startDt'] as String).toUtc()),
          endDt: Value(DateTime.parse(e['endDt'] as String).toUtc()),
          isAllDay: Value(e['isAllDay'] as bool? ?? false),
          location: Value(e['location'] as String?),
          rrule: Value(e['rrule'] as String?),
          // Excluding one occurrence is a user decision about the series;
          // a backup that drops it resurrects the occurrence on restore.
          exdates: Value(e['exdates'] as String?),
          deletedAt: Value(
            e['deletedAt'] == null
                ? null
                : DateTime.parse(e['deletedAt'] as String).toUtc(),
          ),
          syncId: Value(syncId),
          icsUid: Value(e['icsUid'] as String?),
        );
        final match = syncId == null ? null : eventBySync[syncId];
        final int targetId;
        if (match != null) {
          targetId = match;
          await (_db.update(
            _db.events,
          )..where((row) => row.id.equals(match))).write(companion);
        } else if (eventIds.add(backupId)) {
          targetId = backupId;
          await _db
              .into(_db.events)
              .insert(companion.copyWith(id: Value(backupId)));
        } else {
          targetId = await _db.into(_db.events).insert(companion);
          eventIds.add(targetId);
        }
        eventMap[backupId] = targetId;
      }

      // --------------------------------------------------------------- todos
      final pendingParents = <(int, int)>[];
      for (final t in rows('todos')) {
        final backupId = t['id'] as int;
        final mappedCalendar = calendarMap[t['calendarId'] as int];
        if (mappedCalendar == null) continue;
        final syncId = t['syncId'] as String?;
        final companion = TodosCompanion(
          calendarId: Value(mappedCalendar),
          summary: Value(t['summary'] as String),
          description: Value(t['description'] as String?),
          dueDate: Value(
            t['dueDate'] == null
                ? null
                : DateTime.parse(t['dueDate'] as String).toUtc(),
          ),
          startDate: Value(
            t['startDate'] == null
                ? null
                : DateTime.parse(t['startDate'] as String).toUtc(),
          ),
          status: Value(t['status'] as String? ?? 'NEEDS-ACTION'),
          completedAt: Value(
            t['completedAt'] == null
                ? null
                : DateTime.parse(t['completedAt'] as String).toUtc(),
          ),
          priority: Value(t['priority'] as int? ?? 0),
          rrule: Value(t['rrule'] as String?),
          recurrenceAnchorSource: Value(t['recurrenceAnchorSource'] as String?),
          recurrenceValueType: Value(t['recurrenceValueType'] as String?),
          recurrenceAnchorValue: Value(t['recurrenceAnchorValue'] as String?),
          recurrenceTimeZone: Value(t['recurrenceTimeZone'] as String?),
          recurrenceRule: Value(t['recurrenceRule'] as String?),
          recurrenceLegacyState: Value(t['recurrenceLegacyState'] as String?),
          recurrenceEvidence: Value(t['recurrenceEvidence'] as String?),
          recurrenceRevision: Value(t['recurrenceRevision'] as int? ?? 0),
          percentComplete: Value(t['percentComplete'] as int? ?? 0),
          dueHasTime: Value(t['dueHasTime'] as bool?),
          completionReversibleUntil: Value(
            t['completionReversibleUntil'] == null
                ? null
                : DateTime.parse(
                    t['completionReversibleUntil'] as String,
                  ).toUtc(),
          ),
          sortOrder: Value(t['sortOrder'] as int? ?? 0),
          deletedAt: Value(
            t['deletedAt'] == null
                ? null
                : DateTime.parse(t['deletedAt'] as String).toUtc(),
          ),
          syncId: Value(syncId),
          icsUid: Value(t['icsUid'] as String?),
          // Parent links are remapped after every todo exists.
          parentId: const Value(null),
        );
        final match = syncId == null ? null : todoBySync[syncId];
        final int targetId;
        if (match != null) {
          targetId = match;
          await (_db.update(
            _db.todos,
          )..where((row) => row.id.equals(match))).write(companion);
        } else if (todoIds.add(backupId)) {
          targetId = backupId;
          await _db
              .into(_db.todos)
              .insert(companion.copyWith(id: Value(backupId)));
        } else {
          targetId = await _db.into(_db.todos).insert(companion);
          todoIds.add(targetId);
        }
        todoMap[backupId] = targetId;
        final parentId = t['parentId'] as int?;
        if (parentId != null) pendingParents.add((targetId, parentId));
      }
      for (final (childId, oldParentId) in pendingParents) {
        final mappedParent = todoMap[oldParentId];
        if (mappedParent == null) continue;
        await (_db.update(_db.todos)..where((row) => row.id.equals(childId)))
            .write(TodosCompanion(parentId: Value(mappedParent)));
      }

      // ----------------------------------------------------------- reminders
      for (final r in rows('reminders')) {
        final backupId = r['id'] as int;
        final parentType = r['parentType'] as String;
        final parentSyncId = r['parentSyncId'] as String?;
        int? mappedParent;
        if (parentSyncId != null && parentSyncId.isNotEmpty) {
          mappedParent = parentType == 'event'
              ? eventBySync[parentSyncId]
              : todoBySync[parentSyncId];
        }
        mappedParent ??= parentType == 'event'
            ? eventMap[r['parentId'] as int]
            : todoMap[r['parentId'] as int];
        if (mappedParent == null) continue;
        final syncId = r['syncId'] as String?;
        final companion = RemindersCompanion(
          parentType: Value(parentType),
          parentId: Value(mappedParent),
          triggerTime: Value(
            DateTime.parse(r['triggerTime'] as String).toUtc(),
          ),
          offsetSeconds: Value(r['offsetSeconds'] as int?),
          isTriggered: Value(r['isTriggered'] as bool? ?? false),
          syncId: Value(syncId),
          parentSyncId: Value(parentSyncId),
        );
        final match = syncId == null ? null : reminderBySync[syncId];
        if (match != null) {
          await (_db.update(
            _db.reminders,
          )..where((row) => row.id.equals(match))).write(companion);
        } else if (reminderIds.add(backupId)) {
          await _db
              .into(_db.reminders)
              .insert(companion.copyWith(id: Value(backupId)));
        } else {
          final inserted = await _db.into(_db.reminders).insert(companion);
          reminderIds.add(inserted);
        }
      }

      // ---------------------------------------------------------- tag links
      for (final et in rows('eventTags')) {
        final eventId = eventMap[et['eventId'] as int];
        final tagId = tagMap[et['tagId'] as int];
        if (eventId == null || tagId == null) continue;
        await _db
            .into(_db.eventTags)
            .insertOnConflictUpdate(
              EventTagsCompanion(
                eventId: Value(eventId),
                tagId: Value(tagId),
                syncId: Value(et['syncId'] as String?),
              ),
            );
      }
      for (final tt in rows('todoTags')) {
        final todoId = todoMap[tt['todoId'] as int];
        final tagId = tagMap[tt['tagId'] as int];
        if (todoId == null || tagId == null) continue;
        await _db
            .into(_db.todoTags)
            .insertOnConflictUpdate(
              TodoTagsCompanion(
                todoId: Value(todoId),
                tagId: Value(tagId),
                syncId: Value(tt['syncId'] as String?),
              ),
            );
      }

      // ---------------------------------------------------- task allocations
      for (final a in rows('taskAllocations')) {
        final backupId = a['id'] as int;
        final oldTodoId = a['todoId'] as int?;
        final todoSyncId = a['todoSyncId'] as String?;
        final mappedTodo =
            (oldTodoId == null ? null : todoMap[oldTodoId]) ??
            ((todoSyncId != null && todoSyncId.isNotEmpty)
                ? todoBySync[todoSyncId]
                : null);
        final syncId = a['syncId'] as String?;
        final companion = TaskAllocationsCompanion(
          todoId: Value(mappedTodo),
          todoSyncId: Value(todoSyncId),
          occurrenceId: Value(a['occurrenceId'] as String?),
          startAt: Value(DateTime.parse(a['startAt'] as String).toUtc()),
          endAt: Value(DateTime.parse(a['endAt'] as String).toUtc()),
          state: Value(a['state'] as String? ?? 'active'),
          syncId: Value(syncId),
        );
        final match = syncId == null ? null : allocationBySync[syncId];
        if (match != null) {
          await (_db.update(
            _db.taskAllocations,
          )..where((row) => row.id.equals(match))).write(companion);
        } else if (allocationIds.add(backupId)) {
          await _db
              .into(_db.taskAllocations)
              .insert(companion.copyWith(id: Value(backupId)));
        } else {
          final inserted = await _db
              .into(_db.taskAllocations)
              .insert(companion);
          allocationIds.add(inserted);
        }
      }

      // ------------------------------------------------ task instance states
      for (final i in rows('taskInstanceStates')) {
        final backupId = i['id'] as int;
        final syncId = i['syncId'] as String;
        final todoSyncId = i['todoSyncId'] as String;
        final occurrenceId = i['occurrenceId'] as String;
        final oldTodoId = i['todoId'] as int?;
        final mappedTodo =
            (oldTodoId == null ? null : todoMap[oldTodoId]) ??
            todoBySync[todoSyncId];
        final companion = TaskInstanceStatesCompanion(
          syncId: Value(syncId),
          todoSyncId: Value(todoSyncId),
          todoId: Value(mappedTodo),
          occurrenceId: Value(occurrenceId),
          status: Value(i['status'] as String? ?? 'completed'),
          completedAt: Value(
            i['completedAt'] == null
                ? null
                : DateTime.parse(i['completedAt'] as String).toUtc(),
          ),
          updatedAt: Value(DateTime.parse(i['updatedAt'] as String).toUtc()),
        );
        final match =
            instanceBySync[syncId] ??
            instanceByKey['$todoSyncId\u0000$occurrenceId'];
        if (match != null) {
          await (_db.update(
            _db.taskInstanceStates,
          )..where((row) => row.id.equals(match))).write(companion);
        } else if (instanceIds.add(backupId)) {
          await _db
              .into(_db.taskInstanceStates)
              .insert(companion.copyWith(id: Value(backupId)));
        } else {
          final inserted = await _db
              .into(_db.taskInstanceStates)
              .insert(companion);
          instanceIds.add(inserted);
        }
      }

      // ---------------------------------------------------------- attachments
      for (final a in rows('attachments')) {
        final backupId = a['id'] as int;
        final parentType = a['parentType'] as String;
        final parentSyncId = a['parentSyncId'] as String?;
        int? mappedParent;
        if (parentSyncId != null && parentSyncId.isNotEmpty) {
          mappedParent = parentType == 'event'
              ? eventBySync[parentSyncId]
              : todoBySync[parentSyncId];
        }
        mappedParent ??= parentType == 'event'
            ? eventMap[a['parentId'] as int]
            : todoMap[a['parentId'] as int];
        if (mappedParent == null) continue;
        final fileName = a['fileName'] as String;
        final syncId = a['syncId'] as String?;
        final companion = AttachmentsCompanion(
          parentType: Value(parentType),
          parentId: Value(mappedParent),
          filePath: const Value(''),
          fileName: Value(fileName),
          fileSize: Value(a['fileSize'] as int? ?? 0),
          mimeType: Value(a['mimeType'] as String?),
          syncId: Value(syncId),
          parentSyncId: Value(parentSyncId),
          serverFileRef: Value(a['serverFileRef'] as String?),
        );
        final match = syncId == null ? null : attachmentBySync[syncId];
        final int targetId;
        if (match != null) {
          targetId = match;
          await (_db.update(
            _db.attachments,
          )..where((row) => row.id.equals(match))).write(companion);
        } else if (attachmentIds.add(backupId)) {
          targetId = backupId;
          await _db
              .into(_db.attachments)
              .insert(companion.copyWith(id: Value(backupId)));
        } else {
          targetId = await _db.into(_db.attachments).insert(companion);
          attachmentIds.add(targetId);
        }
        // The body is keyed by the backup's identity, then written under this
        // device's row id so a remapped attachment still finds its bytes.
        final restored = await _restoreAttachmentFile(
          archive: archive,
          archiveId: backupId,
          storageId: targetId,
          syncId: syncId,
          fileName: fileName,
          recordedPath: a['filePath'] as String? ?? '',
        );
        await (_db.update(
          _db.attachments,
        )..where((row) => row.id.equals(targetId))).write(
          AttachmentsCompanion(
            filePath: Value(restored?.path ?? ''),
            fileSize: Value(restored?.size ?? (a['fileSize'] as int? ?? 0)),
          ),
        );
      }
    });
  }

  Future<({String path, int size})?> _restoreAttachmentFile({
    required Archive? archive,
    required int archiveId,
    required int storageId,
    required String? syncId,
    required String fileName,
    required String recordedPath,
  }) async {
    final entry = archive?.findFile(
      attachmentEntryName(id: archiveId, syncId: syncId, fileName: fileName),
    );
    final bytes = entry?.readBytes();
    if (bytes != null) {
      if (!localFiles) return null;
      final path = await _files.write(
        key: attachmentFileKey(storageId),
        fileName: fileName,
        bytes: bytes,
      );
      return (path: path, size: bytes.length);
    }
    // No body in the package: keep the recorded path only when this device
    // really has that file (same-device restore). Otherwise leave the row
    // fileless — a dangling path looks like a working attachment until the
    // user opens it, while an empty one reads as "fetch it from the server".
    final local = await _files.read(recordedPath);
    if (local == null) return null;
    return (path: recordedPath, size: local.length);
  }
}

/// §19.3: what a package contains, as shown before a restore is confirmed.
///
/// [allocations] and [instanceStates] are listed explicitly rather than folded
/// into a single total: a package from before §23 reports zero of them, and
/// that is exactly the fact the confirm needs to surface.
class BackupSummary {
  const BackupSummary({
    required this.version,
    required this.exportedAt,
    required this.calendars,
    required this.events,
    required this.todos,
    required this.tags,
    required this.reminders,
    required this.attachments,
    required this.allocations,
    required this.instanceStates,
    required this.unfinishedTodos,
    required this.trashItems,
  });

  final int version;
  final DateTime? exportedAt;
  final int calendars;
  final int events;
  final int todos;
  final int tags;
  final int reminders;
  final int attachments;
  final int allocations;
  final int instanceStates;
  final int unfinishedTodos;
  final int trashItems;

  /// True when the package carries the planning/instance tables at all.
  bool get coversPlanning => version >= 2;

  bool get isEmpty =>
      calendars == 0 &&
      events == 0 &&
      todos == 0 &&
      tags == 0 &&
      attachments == 0 &&
      allocations == 0;
}
