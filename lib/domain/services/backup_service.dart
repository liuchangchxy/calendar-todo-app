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

  BackupService(
    this._db, {
    AttachmentFileStore? files,
    bool? localFiles,
  }) : _files = files ?? AttachmentFileStore(),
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
          .map((c) => {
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
              })
          .toList(),
      'events': events
          .map((e) => {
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
              })
          .toList(),
      'todos': todos
          .map((t) => {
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
                'completionReversibleUntil':
                    t.completionReversibleUntil?.toUtc().toIso8601String(),
                'sortOrder': t.sortOrder,
                'deletedAt': t.deletedAt?.toUtc().toIso8601String(),
                'syncId': t.syncId,
                'icsUid': t.icsUid,
              })
          .toList(),
      'reminders': reminders
          .map((r) => {
                'id': r.id,
                'parentType': r.parentType,
                'parentId': r.parentId,
                'triggerTime': r.triggerTime.toUtc().toIso8601String(),
                'isTriggered': r.isTriggered,
                'syncId': r.syncId,
                'parentSyncId': r.parentSyncId,
              })
          .toList(),
      'tags': tags
          .map((tg) => {
                'id': tg.id,
                'name': tg.name,
                'color': tg.color,
                'syncId': tg.syncId,
              })
          .toList(),
      'eventTags': eventTags
          .map((et) => {
                'eventId': et.eventId,
                'tagId': et.tagId,
                'syncId': et.syncId,
              })
          .toList(),
      'todoTags': todoTags
          .map((tt) => {
                'todoId': tt.todoId,
                'tagId': tt.tagId,
                'syncId': tt.syncId,
              })
          .toList(),
      'attachments': attachments
          .map((a) => {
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
              })
          .toList(),
      // §19.3: planning is user data, not a projection. A backup without the
      // allocations and per-occurrence completions restores a calendar whose
      // time blocks have vanished and a series whose instances read as open.
      'taskAllocations': allocations
          .map((a) => {
                'id': a.id,
                'todoId': a.todoId,
                'todoSyncId': a.todoSyncId,
                'occurrenceId': a.occurrenceId,
                'startAt': a.startAt.toUtc().toIso8601String(),
                'endAt': a.endAt.toUtc().toIso8601String(),
                'state': a.state,
                'syncId': a.syncId,
              })
          .toList(),
      'taskInstanceStates': instances
          .map((i) => {
                'id': i.id,
                'syncId': i.syncId,
                'todoSyncId': i.todoSyncId,
                'todoId': i.todoId,
                'occurrenceId': i.occurrenceId,
                'status': i.status,
                'completedAt': i.completedAt?.toUtc().toIso8601String(),
                'updatedAt': i.updatedAt.toUtc().toIso8601String(),
              })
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
            (t) =>
                t['status'] != 'COMPLETED' && t['status'] != 'CANCELLED',
          )
          .length,
      trashItems: (data['todos'] as List<dynamic>? ?? [])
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
          attachmentEntryName(
            id: a.id,
            syncId: a.syncId,
            fileName: a.fileName,
          ),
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
  Future<void> restoreData(
    Map<String, dynamic> data, {
    Archive? archive,
  }) async {
    await _db.transaction(() async {
      final calendars = (data['calendars'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
      for (final c in calendars) {
        await _db.into(_db.calendars).insertOnConflictUpdate(
          CalendarsCompanion(
            id: Value(c['id'] as int),
            name: Value(c['name'] as String),
            color: Value(c['color'] as String),
            timezone: Value(c['timezone'] as String? ?? 'UTC'),
            isActive: Value(c['isActive'] as bool? ?? true),
            sortOrder: Value(c['sortOrder'] as int? ?? 0),
            isDefault: Value(c['isDefault'] as bool? ?? false),
            syncId: Value(c['syncId'] as String?),
          ),
        );
      }

      final tags = (data['tags'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
      for (final tg in tags) {
        await _db.into(_db.tags).insertOnConflictUpdate(
          TagsCompanion(
            id: Value(tg['id'] as int),
            name: Value(tg['name'] as String),
            color: Value(tg['color'] as String),
            syncId: Value(tg['syncId'] as String?),
          ),
        );
      }

      final events = (data['events'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
      for (final e in events) {
        await _db.into(_db.events).insertOnConflictUpdate(
          EventsCompanion(
            id: Value(e['id'] as int),
            calendarId: Value(e['calendarId'] as int),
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
            deletedAt: Value(e['deletedAt'] == null ? null : DateTime.parse(e['deletedAt'] as String).toUtc()),
            syncId: Value(e['syncId'] as String?),
            icsUid: Value(e['icsUid'] as String?),
          ),
        );
      }

      final todos = (data['todos'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
      for (final t in todos) {
        await _db.into(_db.todos).insertOnConflictUpdate(
          TodosCompanion(
            id: Value(t['id'] as int),
            calendarId: Value(t['calendarId'] as int),
            summary: Value(t['summary'] as String),
            description: Value(t['description'] as String?),
            dueDate: Value(t['dueDate'] == null ? null : DateTime.parse(t['dueDate'] as String).toUtc()),
            startDate: Value(t['startDate'] == null ? null : DateTime.parse(t['startDate'] as String).toUtc()),
            status: Value(t['status'] as String? ?? 'NEEDS-ACTION'),
            completedAt: Value(t['completedAt'] == null ? null : DateTime.parse(t['completedAt'] as String).toUtc()),
            priority: Value(t['priority'] as int? ?? 0),
            parentId: Value(t['parentId'] as int?),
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
            deletedAt: Value(t['deletedAt'] == null ? null : DateTime.parse(t['deletedAt'] as String).toUtc()),
            syncId: Value(t['syncId'] as String?),
            icsUid: Value(t['icsUid'] as String?),
          ),
        );
      }

      final reminders = (data['reminders'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
      for (final r in reminders) {
        await _db.into(_db.reminders).insertOnConflictUpdate(
          RemindersCompanion(
            id: Value(r['id'] as int),
            parentType: Value(r['parentType'] as String),
            parentId: Value(r['parentId'] as int),
            triggerTime: Value(DateTime.parse(r['triggerTime'] as String).toUtc()),
            isTriggered: Value(r['isTriggered'] as bool? ?? false),
            syncId: Value(r['syncId'] as String?),
            parentSyncId: Value(r['parentSyncId'] as String?),
          ),
        );
      }

      final eventTags = (data['eventTags'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
      for (final et in eventTags) {
        await _db.into(_db.eventTags).insertOnConflictUpdate(
          EventTagsCompanion(
            eventId: Value(et['eventId'] as int),
            tagId: Value(et['tagId'] as int),
            syncId: Value(et['syncId'] as String?),
          ),
        );
      }

      final todoTags = (data['todoTags'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
      for (final tt in todoTags) {
        await _db.into(_db.todoTags).insertOnConflictUpdate(
          TodoTagsCompanion(
            todoId: Value(tt['todoId'] as int),
            tagId: Value(tt['tagId'] as int),
            syncId: Value(tt['syncId'] as String?),
          ),
        );
      }

      final allocations = (data['taskAllocations'] as List<dynamic>? ?? [])
          .cast<Map<String, dynamic>>();
      for (final a in allocations) {
        await _db.into(_db.taskAllocations).insertOnConflictUpdate(
          TaskAllocationsCompanion(
            id: Value(a['id'] as int),
            todoId: Value(a['todoId'] as int?),
            todoSyncId: Value(a['todoSyncId'] as String?),
            occurrenceId: Value(a['occurrenceId'] as String?),
            startAt: Value(DateTime.parse(a['startAt'] as String).toUtc()),
            endAt: Value(DateTime.parse(a['endAt'] as String).toUtc()),
            state: Value(a['state'] as String? ?? 'active'),
            syncId: Value(a['syncId'] as String?),
          ),
        );
      }

      final instances = (data['taskInstanceStates'] as List<dynamic>? ?? [])
          .cast<Map<String, dynamic>>();
      for (final i in instances) {
        await _db.into(_db.taskInstanceStates).insertOnConflictUpdate(
          TaskInstanceStatesCompanion(
            id: Value(i['id'] as int),
            syncId: Value(i['syncId'] as String),
            todoSyncId: Value(i['todoSyncId'] as String),
            todoId: Value(i['todoId'] as int?),
            occurrenceId: Value(i['occurrenceId'] as String),
            status: Value(i['status'] as String? ?? 'completed'),
            completedAt: Value(
              i['completedAt'] == null
                  ? null
                  : DateTime.parse(i['completedAt'] as String).toUtc(),
            ),
            updatedAt: Value(
              DateTime.parse(i['updatedAt'] as String).toUtc(),
            ),
          ),
        );
      }

      final attachments = (data['attachments'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
      for (final a in attachments) {
        final id = a['id'] as int;
        final fileName = a['fileName'] as String;
        final restored = await _restoreAttachmentFile(
          archive: archive,
          id: id,
          syncId: a['syncId'] as String?,
          fileName: fileName,
          recordedPath: a['filePath'] as String? ?? '',
        );
        await _db.into(_db.attachments).insertOnConflictUpdate(
          AttachmentsCompanion(
            id: Value(id),
            parentType: Value(a['parentType'] as String),
            parentId: Value(a['parentId'] as int),
            filePath: Value(restored?.path ?? ''),
            fileName: Value(fileName),
            fileSize: Value(
              restored?.size ?? (a['fileSize'] as int? ?? 0),
            ),
            mimeType: Value(a['mimeType'] as String?),
            syncId: Value(a['syncId'] as String?),
            parentSyncId: Value(a['parentSyncId'] as String?),
            serverFileRef: Value(a['serverFileRef'] as String?),
          ),
        );
      }
    });
  }

  Future<({String path, int size})?> _restoreAttachmentFile({
    required Archive? archive,
    required int id,
    required String? syncId,
    required String fileName,
    required String recordedPath,
  }) async {
    final entry = archive?.findFile(
      attachmentEntryName(id: id, syncId: syncId, fileName: fileName),
    );
    final bytes = entry?.readBytes();
    if (bytes != null) {
      if (!localFiles) return null;
      final path = await _files.write(
        key: attachmentFileKey(id),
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
