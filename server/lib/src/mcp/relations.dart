import 'dart:convert';

import 'package:dayspark_contracts/dayspark_contracts.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;

import '../data/record_writer.dart';
import '../db.dart';
import 'schemas.dart';

/// §23: tags, reminders and calendars are entities in the formal Domain, not
/// scalar fields on a todo payload.
///
/// The MCP surface used to write `tags: [...]` and `reminder: <iso>` straight
/// into the todo JSON. Nothing in the product read those keys, so an
/// AI-created task showed no tags and never rang a reminder. These helpers
/// read and write the same records the app's own writers produce, so a task
/// created by an assistant is indistinguishable from one created by hand.

/// Tag names, tag ids and reminder times for a page of parents, keyed by the
/// parent record id (the id the payload's `parentSyncId` carries).
class RelationIndex {
  const RelationIndex({
    required this.tagNames,
    required this.tagIds,
    required this.reminderTimes,
  });

  final Map<String, List<String>> tagNames;
  final Map<String, List<String>> tagIds;
  final Map<String, List<String>> reminderTimes;

  static const empty = RelationIndex(
    tagNames: {},
    tagIds: {},
    reminderTimes: {},
  );

  List<String> tagsOf(String parentId) => tagNames[parentId] ?? const [];
  List<String> remindersOf(String parentId) =>
      reminderTimes[parentId] ?? const [];
}

Future<RelationIndex> loadRelations(
  AppDatabase db,
  String userId, {
  required String parentType,
  required Iterable<String> parentIds,
}) async {
  final ids = parentIds.toSet();
  if (ids.isEmpty) return RelationIndex.empty;

  final associations =
      await (db.select(db.records)..where(
            (r) =>
                r.userId.equals(userId) &
                r.type.equals(RecordType.tagAssociation.wireName) &
                r.deleted.equals(false),
          ))
          .get();

  final tagIdsByParent = <String, List<String>>{};
  final wantedTagIds = <String>{};
  for (final row in associations) {
    final payload = jsonDecode(row.payloadJson) as Map<String, dynamic>;
    if (payload['parentType'] != parentType) continue;
    final parentSyncId = payload['parentSyncId'];
    final tagSyncId = payload['tagSyncId'];
    if (parentSyncId is! String || tagSyncId is! String) continue;
    if (!ids.contains(parentSyncId)) continue;
    tagIdsByParent.putIfAbsent(parentSyncId, () => <String>[]).add(tagSyncId);
    wantedTagIds.add(tagSyncId);
  }

  final tagNamesById = <String, String>{};
  if (wantedTagIds.isNotEmpty) {
    final tagRows =
        await (db.select(db.records)..where(
              (r) =>
                  r.userId.equals(userId) &
                  r.type.equals(RecordType.tag.wireName) &
                  r.deleted.equals(false) &
                  r.id.isIn(wantedTagIds.toList()),
            ))
            .get();
    for (final row in tagRows) {
      final payload = jsonDecode(row.payloadJson) as Map<String, dynamic>;
      final name = payload['name'];
      if (name is String) tagNamesById[row.id] = name;
    }
  }

  // Keep ids and names aligned: a link whose tag record has not arrived yet
  // is dropped from both lists rather than shifting the name beside the
  // wrong id.
  final tagNamesByParent = <String, List<String>>{};
  for (final parentId in tagIdsByParent.keys.toList()) {
    final keptIds = <String>[];
    final names = <String>[];
    for (final id in tagIdsByParent[parentId]!) {
      final name = tagNamesById[id];
      if (name == null) continue;
      keptIds.add(id);
      names.add(name);
    }
    tagIdsByParent[parentId] = keptIds;
    tagNamesByParent[parentId] = names;
  }

  final reminderRows =
      await (db.select(db.records)..where(
            (r) =>
                r.userId.equals(userId) &
                r.type.equals(RecordType.reminder.wireName) &
                r.deleted.equals(false),
          ))
          .get();
  final remindersByParent = <String, List<String>>{};
  for (final row in reminderRows) {
    final payload = jsonDecode(row.payloadJson) as Map<String, dynamic>;
    if (payload['parentType'] != parentType) continue;
    final parentSyncId = payload['parentSyncId'];
    final trigger = payload['triggerTime'];
    if (parentSyncId is! String || trigger is! String) continue;
    if (!ids.contains(parentSyncId)) continue;
    remindersByParent.putIfAbsent(parentSyncId, () => <String>[]).add(trigger);
  }
  for (final times in remindersByParent.values) {
    times.sort();
  }

  return RelationIndex(
    tagNames: tagNamesByParent,
    tagIds: tagIdsByParent,
    reminderTimes: remindersByParent,
  );
}

Future<void> _write(
  AppDatabase db,
  String userId,
  void Function(String userId, int seq) notify, {
  required String recordId,
  required RecordType type,
  required Map<String, Object?> fields,
}) async {
  final result = await applyInternalOp(
    db: db,
    userId: userId,
    op: PushOp(
      opId: newOpId(),
      op: OpType.upsert,
      recordId: recordId,
      type: type,
      fields: fields,
    ),
    notify: notify,
  );
  if (result.status == OpStatus.rejected) {
    throw McpToolException(
      mcpCodeWriteRejected,
      'tag/reminder write was rejected by the sync layer',
      'Retry; if it persists, check the tags of the task with get_task.',
    );
  }
}

Future<void> _tombstone(
  AppDatabase db,
  String userId,
  void Function(String userId, int seq) notify, {
  required String recordId,
  required RecordType type,
}) async {
  await applyInternalOp(
    db: db,
    userId: userId,
    op: PushOp(
      opId: newOpId(),
      op: OpType.delete,
      recordId: recordId,
      type: type,
    ),
    notify: notify,
  );
}

String _tagAssociationId({
  required String parentType,
  required String parentSyncId,
  required String tagSyncId,
}) => 'tagassoc_${parentType}_${parentSyncId}_$tagSyncId';

Future<String> _ensureTag(
  AppDatabase db,
  String userId,
  void Function(String userId, int seq) notify,
  String name,
) async {
  final rows =
      await (db.select(db.records)..where(
            (r) =>
                r.userId.equals(userId) &
                r.type.equals(RecordType.tag.wireName) &
                r.deleted.equals(false),
          ))
          .get();
  for (final row in rows) {
    final payload = jsonDecode(row.payloadJson) as Map<String, dynamic>;
    if (payload['name'] == name) return row.id;
  }
  final id = newOpId();
  final now = DateTime.now().toUtc();
  await _write(
    db,
    userId,
    notify,
    recordId: id,
    type: RecordType.tag,
    fields: {
      'name': name,
      'color': '#6B7280',
      'createdAt': isoZ(now),
      'updatedAt': isoZ(now),
    },
  );
  return id;
}

/// Makes [names] the exact tag set of one record: missing ones are created and
/// linked, extra links are tombstoned. Passing an empty list clears them.
Future<void> replaceTags(
  AppDatabase db,
  String userId,
  void Function(String userId, int seq) notify, {
  required String parentType,
  required String parentSyncId,
  required Iterable<String> names,
}) async {
  final desired = <String>[];
  for (final raw in names) {
    final name = raw.trim();
    if (name.isEmpty || desired.contains(name)) continue;
    desired.add(name);
  }

  final current = await loadRelations(
    db,
    userId,
    parentType: parentType,
    parentIds: [parentSyncId],
  );
  final currentTagIds = current.tagIds[parentSyncId] ?? const <String>[];
  final currentNames = current.tagNames[parentSyncId] ?? const <String>[];
  final currentByName = <String, String>{
    for (var i = 0; i < currentTagIds.length && i < currentNames.length; i++)
      currentNames[i]: currentTagIds[i],
  };

  final keep = <String>{};
  for (final name in desired) {
    final tagSyncId =
        currentByName[name] ?? await _ensureTag(db, userId, notify, name);
    keep.add(tagSyncId);
    await _write(
      db,
      userId,
      notify,
      recordId: _tagAssociationId(
        parentType: parentType,
        parentSyncId: parentSyncId,
        tagSyncId: tagSyncId,
      ),
      type: RecordType.tagAssociation,
      fields: {
        'parentType': parentType,
        'parentSyncId': parentSyncId,
        'tagSyncId': tagSyncId,
      },
    );
  }

  for (final tagSyncId in current.tagIds[parentSyncId] ?? const <String>[]) {
    if (keep.contains(tagSyncId)) continue;
    await _tombstone(
      db,
      userId,
      notify,
      recordId: _tagAssociationId(
        parentType: parentType,
        parentSyncId: parentSyncId,
        tagSyncId: tagSyncId,
      ),
      type: RecordType.tagAssociation,
    );
  }
}

/// Replaces the record's reminders with at most one at [triggerTime]. Passing
/// null clears them. The formal Domain allows several; the MCP surface speaks
/// in one, so a partial update must not leave an older alarm armed.
Future<void> replaceReminder(
  AppDatabase db,
  String userId,
  void Function(String userId, int seq) notify, {
  required String parentType,
  required String parentSyncId,
  required DateTime? triggerTime,
}) async {
  final rows =
      await (db.select(db.records)..where(
            (r) =>
                r.userId.equals(userId) &
                r.type.equals(RecordType.reminder.wireName) &
                r.deleted.equals(false),
          ))
          .get();
  for (final row in rows) {
    final payload = jsonDecode(row.payloadJson) as Map<String, dynamic>;
    if (payload['parentType'] != parentType) continue;
    if (payload['parentSyncId'] != parentSyncId) continue;
    await _tombstone(
      db,
      userId,
      notify,
      recordId: row.id,
      type: RecordType.reminder,
    );
  }
  if (triggerTime == null) return;
  await _write(
    db,
    userId,
    notify,
    recordId: newOpId(),
    type: RecordType.reminder,
    fields: {
      'parentType': parentType,
      'parentSyncId': parentSyncId,
      'triggerTime': isoZ(triggerTime),
      'isTriggered': false,
    },
  );
}

/// Live calendars, newest mapping of the formal entity.
Future<List<Map<String, Object?>>> listCalendars(
  AppDatabase db,
  String userId,
) async {
  final rows =
      await (db.select(db.records)..where(
            (r) =>
                r.userId.equals(userId) &
                r.type.equals(RecordType.calendar.wireName),
          ))
          .get();
  final calendars = <Map<String, Object?>>[];
  for (final row in rows) {
    final payload = jsonDecode(row.payloadJson) as Map<String, dynamic>;
    if (row.deleted || payload['deletedAt'] != null) continue;
    calendars.add(<String, Object?>{
      'calendar_id': row.id,
      'name': payload['name'],
      'color': payload['color'],
      'is_default': payload['isDefault'] == true,
      'rev': row.rev,
    });
  }
  calendars.sort((a, b) {
    final byDefault =
        (b['is_default'] == true ? 1 : 0) - (a['is_default'] == true ? 1 : 0);
    if (byDefault != 0) return byDefault;
    return (a['name'] as String? ?? '').compareTo(b['name'] as String? ?? '');
  });
  return calendars;
}

/// Resolves a tool's `calendar` argument to the calendar record id.
///
/// A name (or record id) resolves against the synced calendar entities. An
/// integer is a device-local row id and cannot cross devices, so it is only
/// accepted as a fallback when no entities exist at all (an account that has
/// never synced calendars).
Future<String?> resolveCalendarSyncId(
  AppDatabase db,
  String userId,
  Object? ref,
) async {
  if (ref == null) return null;
  final calendars = await listCalendars(db, userId);
  // A name with no calendars at all is still an unknown name: silently
  // dropping it would put the record somewhere the caller did not choose.
  if (calendars.isEmpty && ref is! String) return null;

  if (ref is String && ref.trim().isNotEmpty) {
    final needle = ref.trim();
    for (final calendar in calendars) {
      if (calendar['calendar_id'] == needle) return needle;
    }
    final matches = calendars
        .where(
          (calendar) =>
              (calendar['name'] as String? ?? '').toLowerCase() ==
              needle.toLowerCase(),
        )
        .toList();
    if (matches.isEmpty) {
      throw McpToolException(
        mcpCodeValidation,
        'unknown calendar: $needle',
        'Use one of the names returned by list_calendars.',
      );
    }
    return matches.first['calendar_id'] as String;
  }
  return null;
}

/// Live tags with how many records currently carry each one.
Future<List<Map<String, Object?>>> listTags(
  AppDatabase db,
  String userId,
) async {
  final tagRows =
      await (db.select(db.records)..where(
            (r) =>
                r.userId.equals(userId) &
                r.type.equals(RecordType.tag.wireName),
          ))
          .get();
  final associationRows =
      await (db.select(db.records)..where(
            (r) =>
                r.userId.equals(userId) &
                r.type.equals(RecordType.tagAssociation.wireName) &
                r.deleted.equals(false),
          ))
          .get();
  final usage = <String, int>{};
  for (final row in associationRows) {
    final payload = jsonDecode(row.payloadJson) as Map<String, dynamic>;
    final tagSyncId = payload['tagSyncId'];
    if (tagSyncId is String) usage[tagSyncId] = (usage[tagSyncId] ?? 0) + 1;
  }

  final tags = <Map<String, Object?>>[];
  for (final row in tagRows) {
    final payload = jsonDecode(row.payloadJson) as Map<String, dynamic>;
    if (row.deleted) continue;
    tags.add(<String, Object?>{
      'tag_id': row.id,
      'name': payload['name'],
      'color': payload['color'],
      'usage': usage[row.id] ?? 0,
      'rev': row.rev,
    });
  }
  tags.sort(
    (a, b) =>
        (a['name'] as String? ?? '').compareTo(b['name'] as String? ?? ''),
  );
  return tags;
}
