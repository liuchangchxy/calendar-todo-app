import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/drift.dart' show Value;

import 'package:dayspark/data/local/database/app_database.dart';
import 'package:dayspark/domain/services/attachment_files.dart';
import 'package:dayspark/domain/services/backup_service.dart';

void main() {
  late AppDatabase db;
  late BackupService service;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    service = BackupService(db);
  });

  tearDown(() => db.close());

  test('BackupService exports and restores all private DaySpark data roundtrip', () async {
    // 1. Seed full database state across all tables
    final calId = await db.into(db.calendars).insert(
      CalendarsCompanion.insert(
        name: 'Personal',
        syncId: const Value('cal-sync-1'),
      ),
    );

    final eventId = await db.into(db.events).insert(
      EventsCompanion.insert(
        calendarId: calId,
        summary: 'Dentist appointment',
        startDt: DateTime.utc(2026, 11, 10, 9),
        endDt: DateTime.utc(2026, 11, 10, 10),
        location: const Value('Dental Clinic'),
        syncId: const Value('event-sync-1'),
        icsUid: const Value('uid-event-123'),
      ),
    );

    final todoId = await db.into(db.todos).insert(
      TodosCompanion.insert(
        calendarId: calId,
        summary: 'Buy groceries',
        dueDate: Value(DateTime.utc(2026, 11, 10, 18)),
        startDate: Value(DateTime.utc(2026, 11, 10, 12)),
        syncId: const Value('todo-sync-1'),
        icsUid: const Value('uid-todo-456'),
      ),
    );

    final tagId = await db.into(db.tags).insert(
      TagsCompanion.insert(
        name: 'Health',
        color: const Value('#10B981'),
        syncId: const Value('tag-sync-1'),
      ),
    );

    await db.into(db.eventTags).insert(
      EventTagsCompanion.insert(
        eventId: eventId,
        tagId: tagId,
        syncId: const Value('tagassoc-event-1'),
      ),
    );

    await db.into(db.todoTags).insert(
      TodoTagsCompanion.insert(
        todoId: todoId,
        tagId: tagId,
        syncId: const Value('tagassoc-todo-1'),
      ),
    );

    final reminderId = await db.into(db.reminders).insert(
      RemindersCompanion.insert(
        parentType: 'event',
        parentId: eventId,
        triggerTime: DateTime.utc(2026, 11, 10, 8, 30),
        syncId: const Value('rem-sync-1'),
        parentSyncId: const Value('event-sync-1'),
      ),
    );

    final attachmentId = await db.into(db.attachments).insert(
      AttachmentsCompanion.insert(
        parentType: 'event',
        parentId: eventId,
        filePath: '/storage/x-ray.pdf',
        fileName: 'x-ray.pdf',
        fileSize: const Value(1024),
        mimeType: const Value('application/pdf'),
        syncId: const Value('att-sync-1'),
        parentSyncId: const Value('event-sync-1'),
        serverFileRef: const Value('server-ref-789'),
      ),
    );

    // 2. Export full backup JSON
    final jsonString = await service.exportJson();
    expect(jsonString, contains('Dentist appointment'));
    expect(jsonString, contains('Buy groceries'));
    expect(jsonString, contains('Health'));
    expect(jsonString, contains('x-ray.pdf'));
    expect(jsonString, contains('server-ref-789'));

    // 3. Clear database completely
    await db.delete(db.attachments).go();
    await db.delete(db.reminders).go();
    await db.delete(db.eventTags).go();
    await db.delete(db.todoTags).go();
    await db.delete(db.tags).go();
    await db.delete(db.events).go();
    await db.delete(db.todos).go();
    await db.delete(db.calendars).go();

    expect(await db.select(db.events).get(), isEmpty);
    expect(await db.select(db.todos).get(), isEmpty);
    expect(await db.select(db.reminders).get(), isEmpty);
    expect(await db.select(db.tags).get(), isEmpty);
    expect(await db.select(db.attachments).get(), isEmpty);

    // 4. Restore from JSON
    await service.restoreFromJson(jsonString);

    // 5. Verify restored rows and relationships
    final restoredEvents = await db.select(db.events).get();
    expect(restoredEvents, hasLength(1));
    expect(restoredEvents.first.id, eventId);
    expect(restoredEvents.first.summary, 'Dentist appointment');
    expect(restoredEvents.first.location, 'Dental Clinic');
    expect(restoredEvents.first.syncId, 'event-sync-1');
    expect(restoredEvents.first.icsUid, 'uid-event-123');

    final restoredTodos = await db.select(db.todos).get();
    expect(restoredTodos, hasLength(1));
    expect(restoredTodos.first.id, todoId);
    expect(restoredTodos.first.summary, 'Buy groceries');
    expect(restoredTodos.first.syncId, 'todo-sync-1');
    expect(restoredTodos.first.icsUid, 'uid-todo-456');

    final restoredReminders = await db.select(db.reminders).get();
    expect(restoredReminders, hasLength(1));
    expect(restoredReminders.first.id, reminderId);
    expect(restoredReminders.first.triggerTime.toUtc(), DateTime.utc(2026, 11, 10, 8, 30));
    expect(restoredReminders.first.parentSyncId, 'event-sync-1');

    final restoredTags = await db.select(db.tags).get();
    expect(restoredTags, hasLength(1));
    expect(restoredTags.first.id, tagId);
    expect(restoredTags.first.name, 'Health');

    final restoredEventTags = await db.select(db.eventTags).get();
    expect(restoredEventTags, hasLength(1));
    expect(restoredEventTags.first.eventId, eventId);
    expect(restoredEventTags.first.tagId, tagId);

    final restoredAttachments = await db.select(db.attachments).get();
    expect(restoredAttachments, hasLength(1));
    expect(restoredAttachments.first.id, attachmentId);
    expect(restoredAttachments.first.fileName, 'x-ray.pdf');
    expect(restoredAttachments.first.serverFileRef, 'server-ref-789');
    // The recorded path points at a file this device does not have, so it
    // is cleared rather than restored as a dangling path.
    expect(restoredAttachments.first.filePath, isEmpty);
  });

  test('an excluded occurrence survives a backup round trip', () async {
    // "Delete just this one" on a recurring event is stored as an EXDATE on
    // the series row. A backup that drops the column resurrects the
    // occurrence the user deleted, which is silent data loss.
    final calId = await db
        .into(db.calendars)
        .insert(CalendarsCompanion.insert(name: 'Personal'));
    final eventId = await db
        .into(db.events)
        .insert(
          EventsCompanion.insert(
            calendarId: calId,
            summary: 'Daily standup',
            startDt: DateTime.utc(2026, 10, 1, 9),
            endDt: DateTime.utc(2026, 10, 1, 9, 30),
            rrule: const Value('FREQ=DAILY;COUNT=5'),
            exdates: const Value(
              '2026-10-03T09:00:00.000Z\n2026-10-04T09:00:00.000Z',
            ),
          ),
        );

    final json = await service.exportJson();
    expect(
      json,
      contains('exdates'),
      reason: 'the export has to carry the field at all',
    );

    await db.delete(db.events).go();
    await service.restoreFromJson(json);

    final restored = await (db.select(
      db.events,
    )..where((t) => t.id.equals(eventId))).getSingle();
    expect(
      restored.exdates,
      '2026-10-03T09:00:00.000Z\n2026-10-04T09:00:00.000Z',
      reason: 'the excluded dates are part of the series, not decoration',
    );
    expect(restored.rrule, 'FREQ=DAILY;COUNT=5');
  });

  test('a repeating todo survives a backup round trip as itself', () async {
    // The recurrence lives in nine columns, not one: the RRULE, the anchor it
    // counts from, and the state that says whether it has been reconciled.
    // Sync carries the whole set; a backup that carries only `rrule` restores
    // a todo the recurrence engine can no longer expand — it reads as a
    // one-off the user never asked for.
    final calId = await db
        .into(db.calendars)
        .insert(CalendarsCompanion.insert(name: 'Personal'));
    final todoId = await db
        .into(db.todos)
        .insert(
          TodosCompanion.insert(
            calendarId: calId,
            summary: 'Weekly report',
            dueDate: Value(DateTime.utc(2026, 10, 5)),
            rrule: const Value('FREQ=WEEKLY;BYDAY=MO'),
            recurrenceAnchorSource: const Value('due'),
            recurrenceValueType: const Value('date'),
            recurrenceAnchorValue: const Value('2026-10-05'),
            recurrenceTimeZone: const Value('UTC'),
            recurrenceRule: const Value('FREQ=WEEKLY;BYDAY=MO'),
            recurrenceLegacyState: const Value('knownZoned'),
            recurrenceRevision: const Value(3),
            percentComplete: const Value(40),
            sortOrder: const Value(7),
          ),
        );

    final json = await service.exportJson();
    expect(json, contains('recurrenceRule'));

    await db.delete(db.todos).go();
    await service.restoreFromJson(json);

    final restored = await (db.select(
      db.todos,
    )..where((t) => t.id.equals(todoId))).getSingle();
    expect(restored.rrule, 'FREQ=WEEKLY;BYDAY=MO');
    expect(restored.recurrenceAnchorSource, 'due');
    expect(restored.recurrenceValueType, 'date');
    expect(restored.recurrenceAnchorValue, '2026-10-05');
    expect(restored.recurrenceTimeZone, 'UTC');
    expect(restored.recurrenceRule, 'FREQ=WEEKLY;BYDAY=MO');
    expect(restored.recurrenceLegacyState, 'knownZoned');
    expect(restored.recurrenceRevision, 3);
    expect(restored.percentComplete, 40);
    expect(restored.sortOrder, 7);
  });

  test('a todo from before the recurrence columns restores as a one-off', () async {
    // Old packages have no recurrence keys. Restoring one must leave a plain
    // todo rather than throw on a missing field.
    final calId = await db
        .into(db.calendars)
        .insert(CalendarsCompanion.insert(name: 'Personal'));
    final json =
        '{"version":1,"exportedAt":"2026-01-01T00:00:00.000Z",'
        '"calendars":[{"id":$calId,"name":"Personal","color":"#2563EB",'
        '"timezone":"UTC","isActive":true,"sortOrder":0,"syncId":null}],'
        '"todos":[{"id":1,"calendarId":$calId,"summary":"Old task",'
        '"description":null,"dueDate":null,"startDate":null,"status":null,'
        '"completedAt":null,"priority":0,"parentId":null,"deletedAt":null,'
        '"syncId":null,"icsUid":null}]}';

    await service.restoreFromJson(json);

    final restored = await db.select(db.todos).getSingle();
    expect(restored.summary, 'Old task');
    expect(restored.rrule, isNull);
    expect(restored.recurrenceRule, isNull);
    expect(restored.percentComplete, 0);
  });

  test('a backup from before the column restores with it unset', () async {
    // Old packages have no `exdates` key. Restoring one must leave the series
    // with no exclusions rather than throw on a missing field.
    final calId = await db
        .into(db.calendars)
        .insert(CalendarsCompanion.insert(name: 'Personal'));
    final json =
        '{"version":1,"exportedAt":"2026-01-01T00:00:00.000Z",'
        '"calendars":[{"id":$calId,"name":"Personal","color":"#2563EB",'
        '"timezone":"UTC","isActive":true,"sortOrder":0,"syncId":null}],'
        '"events":[{"id":1,"calendarId":$calId,"summary":"Old series",'
        '"description":null,"startDt":"2026-10-01T09:00:00.000Z",'
        '"endDt":"2026-10-01T09:30:00.000Z","isAllDay":false,"location":null,'
        '"rrule":"FREQ=DAILY;COUNT=5","deletedAt":null,"syncId":null,'
        '"icsUid":null}]}';

    await service.restoreFromJson(json);

    final restored = await db.select(db.events).getSingle();
    expect(restored.summary, 'Old series');
    expect(restored.exdates, isNull);
  });

  group('zip package', () {
    late Directory sourceDir;
    late Directory restoreDir;
    late BackupService zipper;
    late BackupService restorer;

    setUp(() {
      sourceDir = Directory.systemTemp.createTempSync('dayspark_backup_src');
      restoreDir = Directory.systemTemp.createTempSync('dayspark_backup_dst');
      zipper = BackupService(
        db,
        files: AttachmentFileStore(root: () async => sourceDir),
      );
      restorer = BackupService(
        db,
        files: AttachmentFileStore(root: () async => restoreDir),
      );
    });

    tearDown(() {
      for (final dir in [sourceDir, restoreDir]) {
        if (dir.existsSync()) dir.deleteSync(recursive: true);
      }
    });

    Future<(int, Uint8List)> seedAttachment() async {
      final calId = await db.into(db.calendars).insert(
        CalendarsCompanion.insert(name: 'Personal'),
      );
      final todoId = await db.into(db.todos).insert(
        TodosCompanion.insert(calendarId: calId, summary: 'Scan receipt'),
      );
      final attId = await db.into(db.attachments).insert(
        AttachmentsCompanion.insert(
          parentType: 'todo',
          parentId: todoId,
          filePath: '',
          fileName: 'receipt.pdf',
          syncId: const Value('att-sync-zip'),
        ),
      );
      // Non-UTF8 bytes on purpose: a text-shaped body would survive an
      // accidental String round trip and hide a broken package.
      final bytes = Uint8List.fromList(
        List<int>.generate(2048, (i) => (i * 7) % 256),
      );
      final path = await AttachmentFileStore(
        root: () async => sourceDir,
      ).write(
        key: attachmentFileKey(attId),
        fileName: 'receipt.pdf',
        bytes: bytes,
      );
      await (db.update(
        db.attachments,
      )..where((t) => t.id.equals(attId))).write(
        AttachmentsCompanion(
          filePath: Value(path),
          fileSize: Value(bytes.length),
        ),
      );
      return (attId, bytes);
    }

    test('carries attachment bodies and restores them to disk', () async {
      final (attId, bytes) = await seedAttachment();

      final zip = await zipper.exportZip();

      // Wipe everything, including the original file.
      await db.delete(db.attachments).go();
      await db.delete(db.todos).go();
      await db.delete(db.calendars).go();
      sourceDir.deleteSync(recursive: true);

      await restorer.restoreZip(zip);

      final restored = await db.select(db.attachments).getSingle();
      expect(restored.id, attId);
      expect(restored.fileName, 'receipt.pdf');
      expect(restored.fileSize, bytes.length);
      expect(restored.filePath, startsWith(restoreDir.path));
      expect(File(restored.filePath).existsSync(), isTrue);
      expect(await File(restored.filePath).readAsBytes(), bytes);
      expect(
        (await db.select(db.todos).getSingle()).summary,
        'Scan receipt',
      );
    });

    test('a row whose file is already gone exports without bytes', () async {
      final (attId, _) = await seedAttachment();
      File(
        (await (db.select(
          db.attachments,
        )..where((t) => t.id.equals(attId))).getSingle()).filePath,
      ).deleteSync();

      final zip = await zipper.exportZip();
      await db.delete(db.attachments).go();
      await restorer.restoreZip(zip);

      final restored = await db.select(db.attachments).getSingle();
      expect(restored.fileName, 'receipt.pdf');
      // Fileless, not dangling: the row reads as "fetch from the server"
      // instead of pointing at a path that does not exist.
      expect(restored.filePath, isEmpty);
    });

    test('a package without db.json is rejected', () async {
      await expectLater(
        restorer.restoreZip(const <int>[0, 1, 2, 3]),
        throwsA(isA<Exception>()),
      );
    });
  });

  test('planning and per-occurrence completion survive a round trip', () async {
    final calId = await db.into(db.calendars).insert(
      CalendarsCompanion.insert(
        name: 'Personal',
        syncId: const Value('cal-planning'),
        isDefault: const Value(true),
      ),
    );
    final todoId = await db.into(db.todos).insert(
      TodosCompanion.insert(
        calendarId: calId,
        summary: 'Weekly review',
        dueDate: Value(DateTime.utc(2026, 12, 12)),
        dueHasTime: const Value(false),
        syncId: const Value('todo-planning'),
      ),
    );
    final allocationId = await db.into(db.taskAllocations).insert(
      TaskAllocationsCompanion.insert(
        todoId: Value(todoId),
        todoSyncId: const Value('todo-planning'),
        startAt: DateTime.utc(2026, 12, 12, 9),
        endAt: DateTime.utc(2026, 12, 12, 10),
        syncId: const Value('allocation-1'),
      ),
    );
    final instanceId = await db.into(db.taskInstanceStates).insert(
      TaskInstanceStatesCompanion.insert(
        syncId: 'inst-1',
        todoSyncId: 'todo-planning',
        todoId: Value(todoId),
        occurrenceId: 'v2:DATE:2026-12-12',
        completedAt: Value(DateTime.utc(2026, 12, 12, 8)),
      ),
    );

    final bytes = await service.exportZip();
    await db.close();
    db = AppDatabase(NativeDatabase.memory());
    service = BackupService(db);
    await service.restoreZip(bytes);

    final restoredTodo = (await db.select(db.todos).get()).single;
    expect(restoredTodo.dueHasTime, isFalse);
    // The Default Calendar is configuration, not decoration: losing it
    // silently re-points every default write after the restore.
    final restoredCalendar = await (db.select(
      db.calendars,
    )..where((c) => c.id.equals(calId))).getSingle();
    expect(restoredCalendar.isDefault, isTrue);

    final allocations = await db.select(db.taskAllocations).get();
    expect(allocations, hasLength(1));
    expect(allocations.single.id, allocationId);
    expect(allocations.single.startAt, DateTime.utc(2026, 12, 12, 9));
    expect(allocations.single.endAt, DateTime.utc(2026, 12, 12, 10));
    expect(allocations.single.syncId, 'allocation-1');

    final instances = await db.select(db.taskInstanceStates).get();
    expect(instances, hasLength(1));
    expect(instances.single.id, instanceId);
    expect(instances.single.occurrenceId, 'v2:DATE:2026-12-12');
    // Instance timestamps are read back as local DateTime; compare instants.
    expect(
      instances.single.completedAt!.toUtc(),
      DateTime.utc(2026, 12, 12, 8),
    );
  });

  test('a summary distinguishes a package that carries planning from one that does not',
      () async {
    final calId = await db.into(db.calendars).insert(
      CalendarsCompanion.insert(name: 'Work'),
    );
    await db.into(db.todos).insert(
      TodosCompanion.insert(calendarId: calId, summary: 'Open item'),
    );
    await db.into(db.todos).insert(
      TodosCompanion.insert(
        calendarId: calId,
        summary: 'Done item',
        status: const Value('COMPLETED'),
      ),
    );
    final bytes = await service.exportZip();
    final inspected = await service.inspectZip(bytes);
    expect(inspected.summary.events, 0);
    expect(inspected.summary.todos, 2);
    expect(inspected.summary.unfinishedTodos, 1);
    expect(inspected.summary.coversPlanning, isTrue);

    // A package from before planning existed must be reported as such, not as
    // a complete backup with zero blocks.
    final legacy = <String, dynamic>{
      'version': 1,
      'exportedAt': DateTime.utc(2026, 1, 1).toIso8601String(),
      'calendars': [],
      'events': [],
      'todos': [],
    };
    final summary = BackupService.inspect(legacy);
    expect(summary.coversPlanning, isFalse);
  });

  test('an unreadable package is refused before anything is written', () async {
    await db.into(db.calendars).insert(
      CalendarsCompanion.insert(name: 'Keep me'),
    );
    final bytes = utf8.encode('not a zip');
    await expectLater(service.restoreZip(bytes), throwsA(anything));
    final calendars = await (db.select(
      db.calendars,
    )..where((c) => c.name.equals('Keep me'))).get();
    expect(calendars, hasLength(1));
  });

  test('restore resolves identity and remaps every relation onto another device',
      () async {
    // Source device: stable sync ids, local ids that will collide on the
    // target. This is the §19.3 failure mode — writing the backup ids verbatim
    // overwrites whatever happened to occupy them.
    final sourceCal = await db.into(db.calendars).insert(
      CalendarsCompanion.insert(
        name: 'Source calendar',
        syncId: const Value('cal-a'),
      ),
    );
    final sourceEvent = await db.into(db.events).insert(
      EventsCompanion.insert(
        calendarId: sourceCal,
        summary: 'Source event',
        startDt: DateTime.utc(2026, 12, 2, 9),
        endDt: DateTime.utc(2026, 12, 2, 10),
        syncId: const Value('event-a'),
      ),
    );
    final parent = await db.into(db.todos).insert(
      TodosCompanion.insert(
        calendarId: sourceCal,
        summary: 'Parent',
        syncId: const Value('todo-parent'),
      ),
    );
    await db.into(db.todos).insert(
      TodosCompanion.insert(
        calendarId: sourceCal,
        summary: 'Child',
        parentId: Value(parent),
        syncId: const Value('todo-child'),
      ),
    );
    final tag = await db.into(db.tags).insert(
      TagsCompanion.insert(name: 'Source tag', syncId: const Value('tag-a')),
    );
    await db.into(db.eventTags).insert(
      EventTagsCompanion.insert(eventId: sourceEvent, tagId: tag),
    );
    await db.into(db.todoTags).insert(
      TodoTagsCompanion.insert(todoId: parent, tagId: tag),
    );
    await db.into(db.reminders).insert(
      RemindersCompanion.insert(
        parentType: 'event',
        parentId: sourceEvent,
        triggerTime: DateTime.utc(2026, 12, 2, 8, 30),
        syncId: const Value('rem-a'),
        parentSyncId: const Value('event-a'),
      ),
    );
    await db.into(db.taskAllocations).insert(
      TaskAllocationsCompanion.insert(
        todoId: Value(parent),
        todoSyncId: const Value('todo-parent'),
        startAt: DateTime.utc(2026, 12, 2, 14),
        endAt: DateTime.utc(2026, 12, 2, 15),
        syncId: const Value('alloc-a'),
      ),
    );
    await db.into(db.taskInstanceStates).insert(
      TaskInstanceStatesCompanion.insert(
        syncId: 'inst-a',
        todoSyncId: 'todo-parent',
        todoId: Value(parent),
        occurrenceId: 'v2:DATE:2026-12-02',
        completedAt: Value(DateTime.utc(2026, 12, 2, 8)),
      ),
    );
    final json = await service.exportJson();

    // Target device has its own unrelated rows occupying the same local ids.
    await db.close();
    db = AppDatabase(NativeDatabase.memory());
    service = BackupService(db);
    final otherCal = await db.into(db.calendars).insert(
      CalendarsCompanion.insert(
        name: 'Unrelated calendar',
        syncId: const Value('cal-other'),
      ),
    );
    final otherEvent = await db.into(db.events).insert(
      EventsCompanion.insert(
        calendarId: otherCal,
        summary: 'Unrelated event',
        startDt: DateTime.utc(2026, 12, 3, 9),
        endDt: DateTime.utc(2026, 12, 3, 10),
        syncId: const Value('event-other'),
      ),
    );
    final otherTodo = await db.into(db.todos).insert(
      TodosCompanion.insert(
        calendarId: otherCal,
        summary: 'Unrelated todo',
        syncId: const Value('todo-other'),
      ),
    );

    await service.restoreFromJson(json);

    // Unrelated rows are untouched.
    expect(
      (await (db.select(
        db.calendars,
      )..where((c) => c.id.equals(otherCal))).getSingle())
          .name,
      'Unrelated calendar',
    );
    expect(
      (await (db.select(
        db.events,
      )..where((e) => e.id.equals(otherEvent))).getSingle())
          .summary,
      'Unrelated event',
    );
    expect(
      (await (db.select(
        db.todos,
      )..where((t) => t.id.equals(otherTodo))).getSingle())
          .summary,
      'Unrelated todo',
    );

    final restoredCal = await (db.select(
      db.calendars,
    )..where((c) => c.syncId.equals('cal-a'))).getSingle();
    expect(restoredCal.id, isNot(otherCal));

    final restoredEvent = await (db.select(
      db.events,
    )..where((e) => e.syncId.equals('event-a'))).getSingle();
    expect(restoredEvent.id, isNot(otherEvent));
    expect(restoredEvent.calendarId, restoredCal.id);

    final restoredParent = await (db.select(
      db.todos,
    )..where((t) => t.syncId.equals('todo-parent'))).getSingle();
    expect(restoredParent.id, isNot(otherTodo));
    expect(restoredParent.calendarId, restoredCal.id);
    final restoredChild = await (db.select(
      db.todos,
    )..where((t) => t.syncId.equals('todo-child'))).getSingle();
    expect(restoredChild.parentId, restoredParent.id);

    final restoredTag = await (db.select(
      db.tags,
    )..where((t) => t.syncId.equals('tag-a'))).getSingle();
    final eventLink = await (db.select(
      db.eventTags,
    )..where((row) => row.eventId.equals(restoredEvent.id))).getSingle();
    expect(eventLink.tagId, restoredTag.id);
    final todoLink = await (db.select(
      db.todoTags,
    )..where((row) => row.todoId.equals(restoredParent.id))).getSingle();
    expect(todoLink.tagId, restoredTag.id);

    final reminder = await (db.select(
      db.reminders,
    )..where((r) => r.syncId.equals('rem-a'))).getSingle();
    expect(reminder.parentId, restoredEvent.id);
    expect(reminder.parentType, 'event');

    final allocation = await (db.select(
      db.taskAllocations,
    )..where((a) => a.syncId.equals('alloc-a'))).getSingle();
    expect(allocation.todoId, restoredParent.id);

    final instance = await (db.select(
      db.taskInstanceStates,
    )..where((i) => i.syncId.equals('inst-a'))).getSingle();
    expect(instance.todoId, restoredParent.id);
    expect(instance.todoSyncId, 'todo-parent');
  });
}
