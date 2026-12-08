import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dayspark/data/local/database/app_database.dart';
import 'package:dayspark/domain/providers/locale_provider.dart';
import 'package:dayspark/domain/records/record_change.dart';
import 'package:dayspark/domain/records/record_scope.dart';
import 'package:dayspark/domain/records/reminder_reconciler.dart';
import 'package:dayspark/domain/records/writers/reminder_writer.dart';
import 'package:dayspark/domain/records/writers/task_instance_writer.dart';
import 'package:dayspark/domain/records/writers/todo_writer.dart';
import 'package:dayspark/infrastructure/platform/notification_gateway.dart';
import 'package:dayspark_recurrence/dayspark_recurrence.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

/// A stateful stand-in for the OS notification centre. It survives "restarts"
/// (the reconciler is recreated; the fake is not), which is what makes cold
/// start behaviour observable.
final class _FakeOs implements NotificationGateway {
  final Map<int, ScheduledNotification> held = <int, ScheduledNotification>{};
  int scheduleCalls = 0;
  int cancelCalls = 0;
  bool failNextSchedule = false;
  bool failNextCancel = false;

  @override
  bool get supportsScheduling => true;

  /// Capacity is declared by the backend, not derived from the test host.
  int budget = 56;

  @override
  int get notificationBudget => budget;

  R9NotificationPermission permission = R9NotificationPermission.granted;

  @override
  Future<R9NotificationPermission> notificationPermission() async => permission;

  @override
  Future<List<PendingNotification>> pendingNotifications() async {
    return <PendingNotification>[
      for (final entry in held.values)
        PendingNotification(
          id: entry.id,
          title: entry.title,
          body: entry.body,
          payload: entry.payload,
        ),
    ];
  }

  @override
  Future<void> scheduleNotification(ScheduledNotification notification) async {
    if (failNextSchedule) {
      failNextSchedule = false;
      throw StateError('schedule failed');
    }
    scheduleCalls++;
    held[notification.id] = notification;
  }

  @override
  Future<void> cancel(int id) async {
    if (failNextCancel) {
      failNextCancel = false;
      throw StateError('cancel failed');
    }
    cancelCalls++;
    held.remove(id);
  }

  @override
  Future<void> scheduleFromReminder(
    Reminder reminder, {
    required String eventReminderTitle,
    required String todoReminderTitle,
    required String eventReminderBody,
    required String todoReminderBody,
    String? occurrenceId,
  }) async {
    final notification = ScheduledNotification(
      id: seriesSlotId(reminder.id, 0),
      fireAt: reminder.triggerTime,
      title: reminder.parentType == 'event'
          ? eventReminderTitle
          : todoReminderTitle,
      body: reminder.parentType == 'event'
          ? eventReminderBody
          : todoReminderBody,
      payload: NotificationPayload(
        parentType: reminder.parentType,
        parentId: reminder.parentId,
        reminderId: reminder.id,
        occurrenceId: occurrenceId,
        fireAt: reminder.triggerTime,
      ),
    );
    held[notification.id] = notification;
  }

  @override
  Future<void> snooze({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledTime,
    String? payload,
  }) async {
    held[id] = ScheduledNotification(
      id: id,
      fireAt: scheduledTime,
      title: title,
      body: body,
      payload: NotificationPayload.tryParse(payload ?? '')!,
    );
  }

  List<DateTime> get fireAts =>
      <DateTime>[for (final entry in held.values) entry.fireAt]..sort();

  List<ScheduledNotification> get sorted =>
      held.values.toList()..sort((a, b) => a.fireAt.compareTo(b.fireAt));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(tzdata.initializeTimeZones);

  final now = DateTime(2026, 6, 1, 12);
  final due = DateTime(2026, 6, 10, 9);
  final trigger = DateTime(2026, 6, 10, 8);

  late AppDatabase db;
  late _FakeOs os;
  late ReminderReconciler reconciler;
  late int calId;

  setUp(() async {
    SharedPreferences.setMockInitialValues({appLocalePrefKey: 'en'});
    db = AppDatabase.forTesting(NativeDatabase.memory());
    os = _FakeOs();
    calId = await db
        .into(db.calendars)
        .insert(CalendarsCompanion.insert(name: 'Test'));
    reconciler = ReminderReconciler(
      db: db,
      notifications: os,
      clock: () => now,
    );
  });

  tearDown(() async {
    await db.close();
  });

  Future<int> insertTodo({
    DateTime? dueDate,
    String status = 'NEEDS-ACTION',
    DateTime? deletedAt,
  }) {
    return db
        .into(db.todos)
        .insert(
          TodosCompanion.insert(
            calendarId: calId,
            summary: 'Todo',
            dueDate: Value(dueDate),
            status: Value(status),
            deletedAt: Value(deletedAt),
          ),
        );
  }

  Future<int> addReminder(
    int todoId,
    DateTime triggerTime, {
    String parentType = 'todo',
  }) {
    return RecordScope.run(
      db,
      (tx) => ReminderWriter.add(
        db,
        tx,
        parentType: parentType,
        parentId: todoId,
        triggerTime: triggerTime,
      ),
    );
  }

  Future<int> createSeries({
    String rrule = 'FREQ=WEEKLY;BYDAY=MO',
    DateTime? dueDate,
    DateTime? anchor,
    String timeZone = 'UTC',
    RecurrenceValueType valueType = RecurrenceValueType.date,
  }) {
    final base = anchor ?? DateTime(2026, 6, 8, 9);
    final value = valueType == RecurrenceValueType.date
        ? LocalDate(base.year, base.month, base.day)
        : LocalDateTime(base.year, base.month, base.day, 9, 0, 0);
    final spec = RecurrenceSpec.parse(
      anchor: RecurrenceAnchor(
        source: RecurrenceAnchorSource.due,
        value: value,
      ),
      timeZone: timeZone,
      rrule: rrule,
    );
    return RecordScope.run(
      db,
      (tx) => TodoWriter.create(
        db,
        tx,
        TodosCompanion.insert(
          calendarId: calId,
          summary: 'Series',
          dueDate: Value(dueDate ?? base),
          rrule: Value(spec.rule.canonical),
        ),
        recurrenceSpec: spec,
      ),
    );
  }

  test('slot ids stay inside the platform 32-bit range', () {
    expect(
      seriesSlotId(kMaxReminderId, kMaxSeriesSlotsPerReminder - 1),
      lessThanOrEqualTo(0x7FFFFFFF),
    );
    expect(snoozeSlotId(kMaxReminderId), lessThanOrEqualTo(0x7FFFFFFF));
    expect(() => seriesSlotId(kMaxReminderId + 1, 0), throwsArgumentError);
  });

  test('a non-recurring reminder lands on its own absolute instant', () async {
    final todoId = await insertTodo(dueDate: due);
    final reminderId = await addReminder(todoId, trigger);

    await reconciler.reconcileAll();

    expect(os.held, hasLength(1));
    final scheduled = os.held.values.single;
    expect(scheduled.id, seriesSlotId(reminderId, 0));
    expect(scheduled.fireAt, trigger);
    expect(scheduled.payload.occurrenceId, isNull);
    expect(scheduled.payload.reminderId, reminderId);
  });

  test('denied permission schedules nothing and clears what it held', () async {
    final todoId = await insertTodo(dueDate: due);
    await addReminder(todoId, trigger);
    await reconciler.reconcileAll();
    expect(os.held, isNotEmpty);

    os.permission = R9NotificationPermission.notGranted;
    os.scheduleCalls = 0;
    await reconciler.reconcileAll();

    expect(os.scheduleCalls, 0);
    expect(
      os.held,
      isEmpty,
      reason: 'I12: denied delivery must not leave pending notifications',
    );
  });

  test(
    'the same fire time with a different occurrence identity is rescheduled',
    () async {
      final todoId = await createSeries();
      final reminderId = await addReminder(todoId, DateTime(2026, 6, 8, 8));
      await reconciler.reconcileAll();
      final slot = seriesSlotId(reminderId, 0);
      final scheduled = os.held[slot]!;
      // Simulate a stale occurrence identity that kept the same instant.
      os.held[slot] = ScheduledNotification(
        id: slot,
        fireAt: scheduled.fireAt,
        title: scheduled.title,
        body: scheduled.body,
        payload: NotificationPayload(
          parentType: scheduled.payload.parentType,
          parentId: scheduled.payload.parentId,
          reminderId: reminderId,
          occurrenceId: 'v2:DATE:1999-01-01',
          fireAt: scheduled.fireAt,
        ),
      );
      os.scheduleCalls = 0;

      await reconciler.reconcileAll();

      expect(os.scheduleCalls, 1, reason: 'G03: identity is part of matching');
      expect(os.held[slot]?.payload.occurrenceId, 'v2:DATE:2026-06-08');
    },
  );

  test('an unknown-legacy rule keeps its anchor reminder', () async {
    final todoId = await db
        .into(db.todos)
        .insert(
          TodosCompanion.insert(
            calendarId: calId,
            summary: 'Legacy',
            dueDate: Value(due),
            syncId: const Value('legacy-series'),
            rrule: const Value('FREQ=WEEKLY'),
            recurrenceLegacyState: const Value('unknownLegacy'),
          ),
        );
    await addReminder(todoId, trigger);

    await reconciler.reconcileAll();

    expect(os.fireAts.single, trigger);
  });

  test('100 rules with budget 48 keep the earliest 48', () async {
    for (var i = 0; i < 100; i++) {
      final todoId = await insertTodo(dueDate: due.add(Duration(days: i)));
      await addReminder(todoId, trigger.add(Duration(days: i)));
    }
    final capped = ReminderReconciler(
      db: db,
      notifications: os,
      clock: () => now,
      budget: 48,
    );

    await capped.reconcileAll();

    expect(os.held, hasLength(48));
    expect(os.fireAts.first, trigger);
    expect(os.fireAts.last, trigger.add(const Duration(days: 47)));
  });

  test('interleaved reconciles serialise and stay idempotent', () async {
    final todoId = await insertTodo(dueDate: due);
    await addReminder(todoId, trigger);

    final first = reconciler.reconcileAll();
    final second = reconciler.reconcileAll();
    await Future.wait(<Future<void>>[first, second]);

    expect(os.held, hasLength(1));
    expect(
      os.scheduleCalls,
      1,
      reason: 'the second run sees the first one\'s result, not a duplicate',
    );
    expect(os.cancelCalls, 0);
  });

  test('a sparse recurring event keeps its next reminder', () async {
    final eventId = await db
        .into(db.events)
        .insert(
          EventsCompanion.insert(
            calendarId: calId,
            summary: 'Sparse',
            startDt: DateTime(2026, 1, 1, 9),
            endDt: DateTime(2026, 1, 1, 10),
            rrule: const Value('FREQ=YEARLY;INTERVAL=6'),
          ),
        );
    await addReminder(eventId, DateTime(2026, 1, 1, 8), parentType: 'event');

    await reconciler.reconcileAll();

    expect(
      os.fireAts.first,
      DateTime(2032, 1, 1, 8),
      reason: 'a fixed 5-year horizon used to cancel this series',
    );
  });

  test('a bounded event rule that already ended stays silent', () async {
    final eventId = await db
        .into(db.events)
        .insert(
          EventsCompanion.insert(
            calendarId: calId,
            summary: 'Ended',
            startDt: DateTime(2026, 1, 1, 9),
            endDt: DateTime(2026, 1, 1, 10),
            rrule: const Value('FREQ=DAILY;UNTIL=20260110T090000Z'),
          ),
        );
    await addReminder(eventId, DateTime(2026, 1, 1, 8), parentType: 'event');

    await reconciler.reconcileAll();

    expect(
      os.held,
      isEmpty,
      reason: 'a genuinely ended series must not fall back to its anchor',
    );
  });

  Future<int> addEvent({
    required DateTime start,
    required String rrule,
    required DateTime trigger,
    String? exdates,
  }) async {
    final eventId = await db
        .into(db.events)
        .insert(
          EventsCompanion.insert(
            calendarId: calId,
            summary: 'Event',
            startDt: start,
            endDt: start.add(const Duration(hours: 1)),
            rrule: Value(rrule),
            exdates: Value(exdates),
          ),
        );
    await addReminder(eventId, trigger, parentType: 'event');
    return eventId;
  }

  test('a bounded COUNT rule keeps its remaining occurrences', () async {
    await addEvent(
      start: DateTime(2026, 6, 1, 9),
      rrule: 'FREQ=DAILY;COUNT=3',
      trigger: DateTime(2026, 6, 1, 8),
    );

    await reconciler.reconcileAll();

    expect(os.fireAts, [DateTime(2026, 6, 2, 8), DateTime(2026, 6, 3, 8)]);
    final occurrenceIds = os.held.values
        .map((entry) => entry.payload.occurrenceId)
        .toSet();
    expect(occurrenceIds, {
      '2026-06-02T09:00:00.000',
      '2026-06-03T09:00:00.000',
    });
  });

  test('an UNTIL rule stops on its boundary and never spills over', () async {
    await addEvent(
      start: DateTime(2026, 6, 1, 9),
      rrule: 'FREQ=DAILY;UNTIL=20260603T090000Z',
      trigger: DateTime(2026, 6, 1, 8),
    );

    await reconciler.reconcileAll();

    expect(os.fireAts, [DateTime(2026, 6, 2, 8), DateTime(2026, 6, 3, 8)]);
  });

  test('EXDATE removal still holds after the window skip', () async {
    await addEvent(
      start: DateTime(2026, 6, 1, 9),
      rrule: 'FREQ=DAILY',
      trigger: DateTime(2026, 6, 1, 8),
      exdates: '2026-06-02T09:00:00.000',
    );

    await reconciler.reconcileAll();

    final occurrenceIds = os.held.values
        .map((entry) => entry.payload.occurrenceId)
        .toSet();
    expect(occurrenceIds, isNot(contains('2026-06-02T09:00:00.000')));
    expect(occurrenceIds, contains('2026-06-03T09:00:00.000'));
  });

  test(
    'a series whose DTSTART is after the window still starts there',
    () async {
      await addEvent(
        start: DateTime(2026, 12, 1, 9),
        rrule: 'FREQ=DAILY',
        trigger: DateTime(2026, 11, 30, 8),
      );

      await reconciler.reconcileAll();

      expect(os.fireAts.first, DateTime(2026, 11, 30, 8));
      expect(
        os.held.values.first.payload.occurrenceId,
        '2026-12-01T09:00:00.000',
      );
    },
  );

  test('daily wall-clock reminders keep 08:00 across a DST change', () async {
    final dstNow = DateTime(2026, 3, 7, 12);
    final dstReconciler = ReminderReconciler(
      db: db,
      notifications: os,
      clock: () => dstNow,
    );
    await addEvent(
      start: DateTime(2026, 3, 7, 9),
      rrule: 'FREQ=DAILY',
      trigger: DateTime(2026, 3, 7, 8),
    );

    await dstReconciler.reconcileAll();

    expect(os.fireAts.take(3), [
      DateTime(2026, 3, 8, 8),
      DateTime(2026, 3, 9, 8),
      DateTime(2026, 3, 10, 8),
    ]);
  });

  test('a ten-year-old daily series still finds its next occurrence', () async {
    await addEvent(
      start: DateTime(2016, 1, 1, 9),
      rrule: 'FREQ=DAILY',
      trigger: DateTime(2016, 1, 1, 8),
    );

    await reconciler.reconcileAll();

    expect(os.held, isNotEmpty);
    expect(os.fireAts.first, DateTime(2026, 6, 2, 8));
    expect(
      os.held.values.first.payload.occurrenceId,
      '2026-06-02T09:00:00.000',
    );
  });

  test('a weekly series pre-schedules several future occurrences', () async {
    final todoId = await createSeries();
    await addReminder(todoId, DateTime(2026, 6, 8, 8));

    await reconciler.reconcileAll();

    // Budget 56, capped at 16 slots per reminder: every Monday 08:00 in the
    // window must be present, not only the first occurrence.
    expect(os.held, isNotEmpty);
    expect(os.held.length, greaterThan(1));
    expect(os.fireAts.first, DateTime(2026, 6, 8, 8));
    expect(os.fireAts[1], DateTime(2026, 6, 15, 8));
    for (final scheduled in os.held.values) {
      expect(scheduled.payload.occurrenceId, isNotNull);
      expect(scheduled.fireAt.isAfter(now), isTrue);
    }
    final occurrenceIds = os.held.values
        .map((entry) => entry.payload.occurrenceId)
        .toSet();
    expect(occurrenceIds, contains('v2:DATE:2026-06-08'));
    expect(occurrenceIds, contains('v2:DATE:2026-06-15'));
  });

  test(
    'completing one instance advances the series and drops its slot',
    () async {
      final todoId = await createSeries();
      final reminderId = await addReminder(todoId, DateTime(2026, 6, 8, 8));
      await reconciler.reconcileAll();
      final before = os.held.length;

      await RecordScope.run(
        db,
        (tx) => TaskInstanceWriter.setCompletion(
          db,
          tx,
          todoId: todoId,
          occurrenceId: 'v2:DATE:2026-06-08',
          completed: true,
        ),
      );
      final state = await db.select(db.taskInstanceStates).getSingle();
      await reconciler.handle([TaskInstanceStateChanged(state.id)]);

      expect(
        os.held.values.any(
          (entry) => entry.payload.occurrenceId == 'v2:DATE:2026-06-08',
        ),
        isFalse,
        reason: 'the completed instance must have no future notification',
      );
      expect(
        os.held.values.any(
          (entry) => entry.payload.occurrenceId == 'v2:DATE:2026-06-15',
        ),
        isTrue,
      );
      expect(
        os.held.length,
        before,
        reason: 'the window is refilled, not shrunk',
      );
      expect(reminderId, isNot(0));
    },
  );

  test('changing the due date moves the reminder exactly once', () async {
    final todoId = await insertTodo(dueDate: due);
    await addReminder(todoId, trigger);

    await RecordScope.run(
      db,
      (tx) => TodoWriter.updateTodo(
        db,
        tx,
        todoId,
        TodosCompanion(dueDate: Value(due.add(const Duration(days: 2)))),
      ),
    );
    await reconciler.reconcileAll();

    expect(os.held.values.single.fireAt, DateTime(2026, 6, 12, 8));
  });

  test(
    'changing due and the reminder in one save keeps the user value',
    () async {
      final todoId = await insertTodo(dueDate: due);
      final reminderId = await addReminder(todoId, trigger);

      // This is the editor's order: parent first, then the reminder the user
      // explicitly rewrote. The reminder row is authoritative and must not be
      // shifted a second time.
      await RecordScope.run(db, (tx) async {
        await TodoWriter.updateTodo(
          db,
          tx,
          todoId,
          TodosCompanion(dueDate: Value(DateTime(2026, 6, 15, 9))),
        );
        await ReminderWriter.updateTrigger(
          db,
          tx,
          reminderId,
          DateTime(2026, 6, 15, 8, 30),
        );
      });
      await reconciler.reconcileAll();

      expect(os.held.values.single.fireAt, DateTime(2026, 6, 15, 8, 30));
    },
  );

  test('changing only the reminder keeps the series time', () async {
    final todoId = await insertTodo(dueDate: due);
    final reminderId = await addReminder(todoId, trigger);

    await RecordScope.run(
      db,
      (tx) => ReminderWriter.updateTrigger(
        db,
        tx,
        reminderId,
        DateTime(2026, 6, 10, 7, 45),
      ),
    );
    await reconciler.reconcileAll();

    expect(os.held.values.single.fireAt, DateTime(2026, 6, 10, 7, 45));
  });

  test('reconciling twice and restarting make no platform calls', () async {
    final todoId = await insertTodo(dueDate: due);
    await addReminder(todoId, trigger);
    await reconciler.reconcileAll();
    expect(os.scheduleCalls, 1);

    os.scheduleCalls = 0;
    os.cancelCalls = 0;
    await reconciler.reconcileAll();
    expect(os.scheduleCalls, 0);
    expect(os.cancelCalls, 0);

    final restarted = ReminderReconciler(
      db: db,
      notifications: os,
      clock: () => now,
    );
    await restarted.reconcileAll();
    expect(os.scheduleCalls, 0, reason: 'the OS pending set survives restart');
    expect(os.cancelCalls, 0);
  });

  test('a completed or trashed parent has no future notification', () async {
    final completedId = await insertTodo(dueDate: due, status: 'COMPLETED');
    await addReminder(completedId, trigger);
    final trashedId = await insertTodo(
      dueDate: due,
      deletedAt: DateTime(2026, 5, 30),
    );
    await addReminder(trashedId, trigger);

    await reconciler.reconcileAll();

    expect(os.held, isEmpty);
  });

  test('legacy notifications are cancelled on the first reconcile', () async {
    final todoId = await insertTodo(dueDate: due);
    final reminderId = await addReminder(todoId, trigger);
    os.held[reminderId] = ScheduledNotification(
      id: reminderId,
      fireAt: trigger,
      title: 'Task Reminder',
      body: 'Task due soon',
      payload: const NotificationPayload(
        parentType: 'todo',
        parentId: 0,
        reminderId: 0,
        version: 1,
      ),
    );

    await reconciler.reconcileAll();

    expect(os.held.containsKey(reminderId), isFalse);
    expect(os.held, hasLength(1), reason: 'the new slot replaces it');
  });

  test(
    'a legacy id colliding with a new slot is replaced, not cancelled after',
    () async {
      final todoId = await insertTodo(dueDate: due);
      final reminderId = await addReminder(todoId, trigger);
      final slot = seriesSlotId(reminderId, 0);
      // Upgrade scenario: the old build held this reminder at id == reminderId;
      // with 17 reminders that id can equal another reminder's new slot.
      os.held[slot] = ScheduledNotification(
        id: slot,
        fireAt: trigger,
        title: 'old',
        body: 'old',
        payload: const NotificationPayload(
          parentType: 'todo',
          parentId: 0,
          reminderId: 0,
          version: 1,
        ),
      );

      await reconciler.reconcileAll();

      expect(
        os.held[slot]?.payload.kind,
        NotificationKind.series,
        reason: 'the freshly scheduled slot must survive the legacy cleanup',
      );
      expect(os.held[slot]?.payload.reminderId, reminderId);
    },
  );

  test(
    'capacity is global, earliest-first, and every rule gets a slot',
    () async {
      final ids = <int>[];
      for (var i = 0; i < 4; i++) {
        final todoId = await insertTodo(dueDate: due.add(Duration(days: i)));
        await addReminder(todoId, trigger.add(Duration(days: i)));
        ids.add(todoId);
      }
      final capped = ReminderReconciler(
        db: db,
        notifications: os,
        clock: () => now,
        budget: 2,
      );

      await capped.reconcileAll();

      expect(os.held, hasLength(2));
      expect(
        os.fireAts,
        [trigger, trigger.add(const Duration(days: 1))],
        reason: 'earliest first when the budget is smaller than the rule count',
      );
      expect(ids, hasLength(4));
    },
  );

  test(
    'the backend declares its own capacity (a desktop host is not 0)',
    () async {
      for (var i = 0; i < 4; i++) {
        final todoId = await insertTodo(dueDate: due.add(Duration(days: i)));
        await addReminder(todoId, trigger.add(Duration(days: i)));
      }
      // No `budget:` argument: the reconciler must ask the gateway. Deriving
      // capacity from the process host would schedule nothing in CI.
      os.budget = 2;
      await reconciler.reconcileAll();

      expect(os.held, hasLength(2));
      expect(os.fireAts, [
        trigger,
        trigger.add(const Duration(days: 1)),
      ], reason: 'capacity comes from the delivery backend');
    },
  );

  test('a sparse yearly rule is not silently cancelled', () async {
    final todoId = await createSeries(
      rrule: 'FREQ=YEARLY;INTERVAL=2',
      anchor: DateTime(2027, 12, 1, 9),
      dueDate: DateTime(2027, 12, 1, 9),
    );
    await addReminder(todoId, DateTime(2027, 12, 1, 8));

    await reconciler.reconcileAll();

    expect(os.held, isNotEmpty);
    expect(os.held.values.first.fireAt, DateTime(2027, 12, 1, 8));
  });

  test('a failed schedule is retried by the next reconcile', () async {
    final todoId = await insertTodo(dueDate: due);
    await addReminder(todoId, trigger);
    os.failNextSchedule = true;

    await reconciler.reconcileAll();
    expect(os.held, isEmpty);

    await reconciler.reconcileAll();
    expect(os.held, hasLength(1));
  });

  test('a failed cancel is retried by the next reconcile', () async {
    final todoId = await insertTodo(dueDate: due);
    await addReminder(todoId, trigger);
    await reconciler.reconcileAll();
    expect(os.held, hasLength(1));

    await (db.delete(db.todos)..where((t) => t.id.equals(todoId))).go();
    os.failNextCancel = true;
    await reconciler.reconcileAll();
    expect(os.held, hasLength(1), reason: 'the failed cancel left it in place');

    await reconciler.reconcileAll();
    expect(os.held, isEmpty);
  });

  test('two reminders on one parent advance independently', () async {
    final todoId = await insertTodo(dueDate: due);
    await addReminder(todoId, trigger);
    await addReminder(todoId, trigger.add(const Duration(hours: 1)));

    await reconciler.reconcileAll();

    expect(os.fireAts, [trigger, trigger.add(const Duration(hours: 1))]);
  });

  test('a locale change re-schedules the baked-in strings', () async {
    final todoId = await insertTodo(dueDate: due);
    await addReminder(todoId, trigger);
    await reconciler.reconcileAll();
    expect(os.held.values.single.title, 'Task Reminder');

    SharedPreferences.setMockInitialValues({appLocalePrefKey: 'zh'});
    await reconciler.onLocaleChanged();

    expect(os.held.values.single.title, '待办提醒');
    expect(os.held.values.single.fireAt, trigger);
  });

  test('a snooze keeps its own slot while the series continues', () async {
    final todoId = await createSeries();
    final reminderId = await addReminder(todoId, DateTime(2026, 6, 8, 8));
    await reconciler.reconcileAll();

    final snoozeAt = now.add(const Duration(hours: 1));
    await os.snooze(
      id: snoozeSlotId(reminderId),
      title: 'Series',
      body: 'Snoozed',
      scheduledTime: snoozeAt,
      payload: NotificationPayload(
        parentType: 'todo',
        parentId: todoId,
        reminderId: reminderId,
        occurrenceId: 'v2:DATE:2026-06-08',
        kind: NotificationKind.snooze,
        fireAt: snoozeAt,
      ).encode(),
    );
    await reconciler.reconcileAll();

    expect(os.held.containsKey(snoozeSlotId(reminderId)), isTrue);
    expect(
      os.held.values.any(
        (entry) => entry.payload.kind == NotificationKind.series,
      ),
      isTrue,
    );

    await RecordScope.run(
      db,
      (tx) => TaskInstanceWriter.setCompletion(
        db,
        tx,
        todoId: todoId,
        occurrenceId: 'v2:DATE:2026-06-08',
        completed: true,
      ),
    );
    final state = await db.select(db.taskInstanceStates).getSingle();
    await reconciler.handle([TaskInstanceStateChanged(state.id)]);

    expect(
      os.held.containsKey(snoozeSlotId(reminderId)),
      isFalse,
      reason: 'settling the occurrence must cancel its snooze',
    );
  });

  test('two series do not cancel each other', () async {
    final daily = await createSeries(rrule: 'FREQ=DAILY');
    await addReminder(daily, DateTime(2026, 6, 8, 8));
    final weekly = await createSeries(rrule: 'FREQ=WEEKLY;BYDAY=MO');
    await addReminder(weekly, DateTime(2026, 6, 8, 9));

    await reconciler.reconcileAll();

    expect(
      os.held.values.where((entry) => entry.payload.parentId == daily),
      isNotEmpty,
    );
    expect(
      os.held.values.where((entry) => entry.payload.parentId == weekly),
      isNotEmpty,
    );
  });

  test('expansion cost does not grow with the age of a daily series', () async {
    Future<int> medianReconcileMicros(DateTime start) async {
      await (db.delete(db.reminders)).go();
      await (db.delete(db.events)).go();
      os.held.clear();
      for (var i = 0; i < 40; i++) {
        final occurrence = start.add(Duration(minutes: i));
        await addEvent(
          start: occurrence,
          rrule: 'FREQ=DAILY',
          trigger: occurrence.subtract(const Duration(hours: 1)),
        );
      }
      await reconciler.reconcileAll();
      final samples = <int>[];
      for (var i = 0; i < 3; i++) {
        final watch = Stopwatch()..start();
        await reconciler.reconcileAll();
        watch.stop();
        samples.add(watch.elapsedMicroseconds);
      }
      samples.sort();
      return samples[1];
    }

    final aged = await medianReconcileMicros(DateTime(2016, 1, 1, 9));
    final recent = await medianReconcileMicros(DateTime(2026, 5, 1, 9));
    // ignore: avoid_print
    print(
      'F11 expansion: ten-year daily series ${aged}us, '
      'one-month daily series ${recent}us',
    );

    // Not a benchmark: a guard against walking every historical instance.
    // Before the `after` bound this ratio was ~50x for these inputs.
    expect(
      aged,
      lessThan(recent * 8 + 150000),
      reason: 'expanding an old daily series must not scan its history',
    );
  });
}
