import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'package:dayspark/data/local/database/app_database.dart';
import 'package:dayspark/domain/providers/locale_provider.dart';
import 'package:dayspark/domain/records/record_bus.dart';
import 'package:dayspark/domain/records/record_change.dart';
import 'package:dayspark/domain/records/record_scope.dart';
import 'package:dayspark/domain/records/reminder_reconciler.dart';
import 'package:dayspark/domain/records/writers/event_writer.dart';
import 'package:dayspark/domain/records/writers/reminder_writer.dart';
import 'package:dayspark/domain/records/writers/task_instance_writer.dart';
import 'package:dayspark/domain/records/writers/todo_writer.dart';
import 'package:dayspark/infrastructure/platform/notification_gateway.dart';
import 'package:dayspark_recurrence/dayspark_recurrence.dart';

import '../../support/fake_notification_os.dart';

/// Captures the batches real writers publish through [RecordScope].
final class _BusCollector {
  _BusCollector(AppDatabase db) {
    _subscription = RecordBus.of(db).changes.listen(_batches.add);
  }

  late final StreamSubscription<List<RecordChange>> _subscription;
  final List<List<RecordChange>> _batches = <List<RecordChange>>[];

  int get length => _batches.length;

  List<RecordChange> takeFrom(int index) => <RecordChange>[
    for (var i = index; i < _batches.length; i++) ..._batches[i],
  ];

  Future<void> dispose() => _subscription.cancel();
}

bool _excludedAt(String? raw, DateTime instant) {
  if (raw == null || raw.trim().isEmpty) return false;
  for (final line in raw.split('\n')) {
    final value = DateTime.tryParse(line.trim());
    if (value == null) continue;
    if (value.year == instant.year &&
        value.month == instant.month &&
        value.day == instant.day &&
        value.hour == instant.hour &&
        value.minute == instant.minute) {
      return true;
    }
  }
  return false;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(tzdata.initializeTimeZones);

  late AppDatabase db;
  late FakeNotificationOs os;
  late int calendarId;
  late DateTime currentNow;
  late _BusCollector bus;

  ReminderReconciler makeReconciler({int? budget}) => ReminderReconciler(
    db: db,
    notifications: os,
    clock: () => currentNow,
    budget: budget,
  );

  /// Runs a real-writer operation and returns the record batch it published.
  Future<List<RecordChange>> perform(Future<void> Function() operation) async {
    final before = bus.length;
    await operation();
    for (var i = 0; i < 400 && bus.length == before; i++) {
      await pumpEventQueue(times: 3);
    }
    // Let a sibling batch from the same commit land too.
    await pumpEventQueue(times: 3);
    return bus.takeFrom(before);
  }

  Future<int> createSeriesTodo({
    required LocalDate anchor,
    required DateTime due,
    required String rrule,
  }) {
    final spec = RecurrenceSpec.parse(
      anchor: RecurrenceAnchor(
        source: RecurrenceAnchorSource.due,
        value: anchor,
      ),
      timeZone: 'UTC',
      rrule: rrule,
    );
    return RecordScope.run(
      db,
      (tx) => TodoWriter.create(
        db,
        tx,
        TodosCompanion.insert(
          calendarId: calendarId,
          summary: 'Series',
          dueDate: Value(due),
          rrule: Value(spec.rule.canonical),
        ),
        recurrenceSpec: spec,
      ),
    );
  }

  Future<int> createDateTimeSeries({
    required LocalDateTime anchor,
    required DateTime due,
    required String timeZone,
    required String rrule,
  }) {
    final spec = RecurrenceSpec.parse(
      anchor: RecurrenceAnchor(
        source: RecurrenceAnchorSource.due,
        value: anchor,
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
          calendarId: calendarId,
          summary: 'Series',
          dueDate: Value(due),
          rrule: Value(spec.rule.canonical),
        ),
        recurrenceSpec: spec,
      ),
    );
  }

  Future<int> createPlainTodo({required DateTime due}) => RecordScope.run(
    db,
    (tx) => TodoWriter.create(
      db,
      tx,
      TodosCompanion.insert(
        calendarId: calendarId,
        summary: 'Todo',
        dueDate: Value(due),
      ),
    ),
  );

  Future<int> createSeriesEvent({
    required DateTime start,
    required DateTime end,
    required String rrule,
  }) => RecordScope.run(
    db,
    (tx) => EventWriter.create(
      db,
      tx,
      EventsCompanion.insert(
        calendarId: calendarId,
        summary: 'Event',
        startDt: start,
        endDt: end,
        rrule: Value(rrule),
      ),
    ),
  );

  Future<int> addReminder({
    required String parentType,
    required int parentId,
    required DateTime triggerTime,
  }) => RecordScope.run(
    db,
    (tx) => ReminderWriter.add(
      db,
      tx,
      parentType: parentType,
      parentId: parentId,
      triggerTime: triggerTime,
    ),
  );

  Future<void> completeOccurrence({
    required int todoId,
    required String occurrenceId,
    required ReminderReconciler reconciler,
    bool completed = true,
  }) async {
    final batch = await perform(
      () => RecordScope.run(
        db,
        (tx) => TaskInstanceWriter.setCompletion(
          db,
          tx,
          todoId: todoId,
          occurrenceId: occurrenceId,
          completed: completed,
        ),
      ),
    );
    await reconciler.handle(batch);
  }

  Future<void> skipOccurrence({
    required int todoId,
    required String occurrenceId,
    required ReminderReconciler reconciler,
    bool skipped = true,
  }) async {
    final batch = await perform(
      () => RecordScope.run(
        db,
        (tx) => TaskInstanceWriter.setSkipped(
          db,
          tx,
          todoId: todoId,
          occurrenceId: occurrenceId,
          skipped: skipped,
        ),
      ),
    );
    await reconciler.handle(batch);
  }

  /// I1–I3 over the fake OS's current pending set.
  Future<void> expectPendingInvariants() async {
    final series = <FakeOsEntry>[];
    for (final entry in os.pendingEntries) {
      final payload = entry.payload;
      if (payload == null) continue;
      if (payload.kind == NotificationKind.snooze) continue;
      series.add(entry);
    }

    final ids = os.pendingEntries.map((entry) => entry.id).toList();
    expect(
      ids.toSet().length,
      ids.length,
      reason: 'I3: one id per notification',
    );

    final snoozeKeys = <String>{};
    for (final entry in os.pendingEntries) {
      final payload = entry.payload;
      if (payload == null || payload.kind != NotificationKind.snooze) {
        continue;
      }
      expect(
        snoozeKeys.add('${payload.reminderId}|${payload.occurrenceId}'),
        isTrue,
        reason: 'I3: at most one snooze per (rule, occurrence)',
      );
    }

    final occurrenceKeys = <String>{};
    for (final entry in series) {
      expect(
        entry.fireAt.isAfter(currentNow),
        isTrue,
        reason: 'I1: ${entry.fireAt} must be after now $currentNow',
      );
      final payload = entry.payload!;
      final reminderId = payload.reminderId;
      expect(reminderId, isNotNull, reason: 'I2: payload must name its rule');
      final reminder = await (db.select(
        db.reminders,
      )..where((t) => t.id.equals(reminderId!))).getSingleOrNull();
      expect(reminder, isNotNull, reason: 'I2: reminder row must exist');

      if (payload.parentType == 'event') {
        final event = await (db.select(
          db.events,
        )..where((t) => t.id.equals(payload.parentId))).getSingleOrNull();
        expect(event, isNotNull, reason: 'I2: event parent must exist');
        expect(event!.deletedAt, isNull, reason: 'I2: event parent active');
        final occurrenceId = payload.occurrenceId;
        if (occurrenceId != null) {
          final instant = DateTime.tryParse(occurrenceId);
          if (instant != null) {
            expect(
              _excludedAt(event.exdates, instant),
              isFalse,
              reason: 'I2: excluded occurrence must not be pending',
            );
          }
        }
      } else {
        final todo = await (db.select(
          db.todos,
        )..where((t) => t.id.equals(payload.parentId))).getSingleOrNull();
        expect(todo, isNotNull, reason: 'I2: todo parent must exist');
        expect(todo!.deletedAt, isNull, reason: 'I2: todo parent active');
        expect(todo.status, isNot('COMPLETED'), reason: 'I2: parent not done');
        expect(
          todo.status,
          isNot('CANCELLED'),
          reason: 'I2: parent not cancelled',
        );
        final occurrenceId = payload.occurrenceId;
        if (occurrenceId != null && todo.syncId != null) {
          final states = await (db.select(
            db.taskInstanceStates,
          )..where((s) => s.todoSyncId.equals(todo.syncId!))).get();
          TaskInstanceState? state;
          for (final candidate in states) {
            if (candidate.occurrenceId == occurrenceId) {
              state = candidate;
              break;
            }
          }
          if (state != null) {
            expect(
              state.status,
              isNot('completed'),
              reason: 'I2: completed occurrence must not be pending',
            );
            expect(
              state.status,
              isNot('skipped'),
              reason: 'I2: skipped occurrence must not be pending',
            );
          }
        }
      }

      final key = '$reminderId|${payload.occurrenceId}';
      expect(
        occurrenceKeys.add(key),
        isTrue,
        reason: 'I3: no duplicate (reminderId, occurrenceId)',
      );
    }
  }

  /// Series notifications for a reminder rule, independent of the OS id scheme
  /// the implementation happens to use (the contract only fixes the payload
  /// identity, not the numeric slot).
  List<FakeOsEntry> seriesEntriesFor(int reminderId) => os.pendingEntries
      .where(
        (entry) =>
            entry.payload?.kind != NotificationKind.snooze &&
            entry.payload?.reminderId == reminderId,
      )
      .toList();

  FakeOsEntry? earliestSeriesFor(int reminderId) {
    final entries = seriesEntriesFor(reminderId)
      ..sort((a, b) => a.fireAt.compareTo(b.fireAt));
    return entries.isEmpty ? null : entries.first;
  }

  DateTime? earliestSeriesFireAtFor(int reminderId) =>
      earliestSeriesFor(reminderId)?.fireAt;

  String? earliestSeriesOccurrenceIdFor(int reminderId) =>
      earliestSeriesFor(reminderId)?.payload?.occurrenceId;

  setUp(() async {
    SharedPreferences.setMockInitialValues({appLocalePrefKey: 'en'});
    db = AppDatabase.forTesting(NativeDatabase.memory());
    os = FakeNotificationOs();
    currentNow = DateTime(2026, 6, 1, 12);
    calendarId = await db
        .into(db.calendars)
        .insert(CalendarsCompanion.insert(name: 'Test'));
    bus = _BusCollector(db);
  });

  tearDown(() async {
    await bus.dispose();
    await db.close();
  });

  // ---------------------------------------------------------------------
  // F02 — a series must survive its own delivery (rolling window).
  // ---------------------------------------------------------------------

  test(
    'F02: one reconcile pre-schedules more than one future occurrence of a daily series',
    () async {
      final todoId = await createSeriesTodo(
        anchor: LocalDate(2026, 6, 1),
        due: DateTime(2026, 6, 1, 9),
        rrule: 'FREQ=DAILY',
      );
      final reminderId = await addReminder(
        parentType: 'todo',
        parentId: todoId,
        triggerTime: DateTime(2026, 6, 1, 8),
      );
      final reconciler = makeReconciler(budget: 8);

      await reconciler.reconcileAll();
      await expectPendingInvariants();

      final held = os.pendingEntries
          .where((entry) => entry.payload?.reminderId == reminderId)
          .toList();
      expect(
        held.length,
        greaterThan(1),
        reason:
            'one reconcile must pre-schedule the next occurrences, not only one',
      );
      expect(
        held.map((entry) => entry.fireAt),
        containsAll(<DateTime>[
          DateTime(2026, 6, 2, 8),
          DateTime(2026, 6, 3, 8),
        ]),
      );
    },
  );

  test(
    'F02: after the first occurrence fires the next one is still pending without reopening the app',
    () async {
      final todoId = await createSeriesTodo(
        anchor: LocalDate(2026, 6, 1),
        due: DateTime(2026, 6, 1, 9),
        rrule: 'FREQ=DAILY',
      );
      final reminderId = await addReminder(
        parentType: 'todo',
        parentId: todoId,
        triggerTime: DateTime(2026, 6, 1, 8),
      );
      final reconciler = makeReconciler(budget: 8);
      await reconciler.reconcileAll();

      final first = earliestSeriesFor(reminderId);
      expect(first, isNotNull, reason: 'the first occurrence must be pending');
      os.deliver(first!.id);
      await reconciler.reconcileAll();

      expect(
        os.pendingEntries.map((entry) => entry.fireAt),
        contains(DateTime(2026, 6, 3, 8)),
        reason: 'the following occurrence must already be in the OS',
      );
    },
  );

  // ---------------------------------------------------------------------
  // F03 / G09 — rule and EXDATE changes must take effect in the same pass.
  // ---------------------------------------------------------------------

  test(
    'F03: changing the rule from Monday to Friday drops Monday and schedules Friday',
    () async {
      final todoId = await createSeriesTodo(
        anchor: LocalDate(2026, 6, 8),
        due: DateTime(2026, 6, 8, 9),
        rrule: 'FREQ=WEEKLY;BYDAY=MO',
      );
      final reminderId = await addReminder(
        parentType: 'todo',
        parentId: todoId,
        triggerTime: DateTime(2026, 6, 8, 8),
      );
      final reconciler = makeReconciler(budget: 8);
      await reconciler.reconcileAll();
      expect(seriesEntriesFor(reminderId), isNotEmpty);

      final fridaySpec = RecurrenceSpec.parse(
        anchor: RecurrenceAnchor(
          source: RecurrenceAnchorSource.due,
          value: LocalDate(2026, 6, 8),
        ),
        timeZone: 'UTC',
        rrule: 'FREQ=WEEKLY;BYDAY=FR',
      );
      final batch = await perform(
        () => RecordScope.run(
          db,
          (tx) => TodoWriter.updateTodo(
            db,
            tx,
            todoId,
            TodosCompanion(),
            recurrenceSpec: fridaySpec,
            replaceRecurrence: true,
          ),
        ),
      );
      await reconciler.handle(batch);
      await expectPendingInvariants();

      expect(
        os.pendingEntries
            .where(
              (entry) => entry.payload?.occurrenceId == 'v2:DATE:2026-06-08',
            )
            .toList(),
        isEmpty,
        reason: 'Monday no longer exists under the new rule',
      );
      expect(
        os.pendingEntries.map((entry) => entry.payload?.occurrenceId),
        contains('v2:DATE:2026-06-12'),
      );
      expect(
        os.pendingEntries.map((entry) => entry.fireAt),
        contains(DateTime(2026, 6, 12, 8)),
      );
    },
  );

  test(
    'F03: adding an EXDATE to a recurring event cancels that occurrence and keeps the next',
    () async {
      final eventId = await createSeriesEvent(
        start: DateTime(2026, 6, 8, 9),
        end: DateTime(2026, 6, 8, 10),
        rrule: 'FREQ=WEEKLY;BYDAY=MO',
      );
      await addReminder(
        parentType: 'event',
        parentId: eventId,
        triggerTime: DateTime(2026, 6, 8, 8),
      );
      final reconciler = makeReconciler(budget: 8);
      await reconciler.reconcileAll();
      expect(
        os.pendingEntries.map((entry) => entry.fireAt),
        contains(DateTime(2026, 6, 8, 8)),
      );

      final batch = await perform(
        () => RecordScope.run(
          db,
          (tx) => EventWriter.excludeOccurrence(
            db,
            tx,
            eventId,
            DateTime(2026, 6, 8, 9),
          ),
        ),
      );
      await reconciler.handle(batch);
      await expectPendingInvariants();

      expect(
        os.pendingEntries.map((entry) => entry.fireAt),
        isNot(contains(DateTime(2026, 6, 8, 8))),
        reason: 'an excluded occurrence must not ring',
      );
      expect(
        os.pendingEntries.map((entry) => entry.fireAt),
        contains(DateTime(2026, 6, 15, 8)),
      );
    },
  );

  // ---------------------------------------------------------------------
  // F04 — one save that moves both the series and the reminder.
  // ---------------------------------------------------------------------

  test(
    'F04: one save that changes both due and reminder uses the user reminder instant (recurring)',
    () async {
      final todoId = await createSeriesTodo(
        anchor: LocalDate(2026, 6, 8),
        due: DateTime(2026, 6, 8, 9),
        rrule: 'FREQ=WEEKLY;BYDAY=MO',
      );
      final reminderId = await addReminder(
        parentType: 'todo',
        parentId: todoId,
        triggerTime: DateTime(2026, 6, 8, 8),
      );
      final reconciler = makeReconciler(budget: 8);
      await reconciler.reconcileAll();

      final movedSpec = RecurrenceSpec.parse(
        anchor: RecurrenceAnchor(
          source: RecurrenceAnchorSource.due,
          value: LocalDate(2026, 6, 15),
        ),
        timeZone: 'UTC',
        rrule: 'FREQ=WEEKLY;BYDAY=MO',
      );
      final batch = await perform(
        () => RecordScope.run(db, (tx) async {
          await TodoWriter.updateTodo(
            db,
            tx,
            todoId,
            TodosCompanion(dueDate: Value(DateTime(2026, 6, 15, 9))),
            recurrenceSpec: movedSpec,
            replaceRecurrence: true,
          );
          await ReminderWriter.updateTrigger(
            db,
            tx,
            reminderId,
            DateTime(2026, 6, 15, 8, 30),
          );
        }),
      );
      await reconciler.handle(batch);
      await expectPendingInvariants();

      expect(
        earliestSeriesFireAtFor(reminderId),
        DateTime(2026, 6, 15, 8, 30),
        reason: 'the user-written reminder instant is authoritative',
      );
    },
  );

  test(
    'F04: one save that changes both due and reminder uses the user reminder instant (non-recurring)',
    () async {
      final todoId = await createPlainTodo(due: DateTime(2026, 6, 8, 9));
      final reminderId = await addReminder(
        parentType: 'todo',
        parentId: todoId,
        triggerTime: DateTime(2026, 6, 8, 8),
      );
      final reconciler = makeReconciler(budget: 8);
      await reconciler.reconcileAll();

      final batch = await perform(
        () => RecordScope.run(db, (tx) async {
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
        }),
      );
      await reconciler.handle(batch);

      expect(
        earliestSeriesFireAtFor(reminderId),
        DateTime(2026, 6, 15, 8, 30),
        reason: 'the user-written reminder instant is authoritative',
      );
    },
  );

  test(
    'F04: changing only the due moves a recurring reminder by exactly the same delta once',
    () async {
      final todoId = await createSeriesTodo(
        anchor: LocalDate(2026, 6, 8),
        due: DateTime(2026, 6, 8, 9),
        rrule: 'FREQ=WEEKLY;BYDAY=MO',
      );
      final reminderId = await addReminder(
        parentType: 'todo',
        parentId: todoId,
        triggerTime: DateTime(2026, 6, 8, 8),
      );
      final reconciler = makeReconciler(budget: 8);
      await reconciler.reconcileAll();

      final movedSpec = RecurrenceSpec.parse(
        anchor: RecurrenceAnchor(
          source: RecurrenceAnchorSource.due,
          value: LocalDate(2026, 6, 15),
        ),
        timeZone: 'UTC',
        rrule: 'FREQ=WEEKLY;BYDAY=MO',
      );
      final batch = await perform(
        () => RecordScope.run(
          db,
          (tx) => TodoWriter.updateTodo(
            db,
            tx,
            todoId,
            TodosCompanion(dueDate: Value(DateTime(2026, 6, 15, 9))),
            recurrenceSpec: movedSpec,
            replaceRecurrence: true,
          ),
        ),
      );
      await reconciler.handle(batch);
      await expectPendingInvariants();

      expect(
        earliestSeriesFireAtFor(reminderId),
        DateTime(2026, 6, 15, 8),
        reason: 'offset is preserved: the reminder moves once with the due',
      );
      expect(earliestSeriesOccurrenceIdFor(reminderId), 'v2:DATE:2026-06-15');
    },
  );

  test(
    'F04: changing only the reminder keeps the series time (recurring)',
    () async {
      final todoId = await createSeriesTodo(
        anchor: LocalDate(2026, 6, 8),
        due: DateTime(2026, 6, 8, 9),
        rrule: 'FREQ=WEEKLY;BYDAY=MO',
      );
      final reminderId = await addReminder(
        parentType: 'todo',
        parentId: todoId,
        triggerTime: DateTime(2026, 6, 8, 8),
      );
      final reconciler = makeReconciler(budget: 8);
      await reconciler.reconcileAll();

      final batch = await perform(
        () => RecordScope.run(
          db,
          (tx) => ReminderWriter.updateTrigger(
            db,
            tx,
            reminderId,
            DateTime(2026, 6, 8, 8, 30),
          ),
        ),
      );
      await reconciler.handle(batch);
      await expectPendingInvariants();

      expect(earliestSeriesFireAtFor(reminderId), DateTime(2026, 6, 8, 8, 30));
      expect(earliestSeriesOccurrenceIdFor(reminderId), 'v2:DATE:2026-06-08');
    },
  );

  // ---------------------------------------------------------------------
  // F05 / I10 — Snooze and the series occurrence are independent.
  // ---------------------------------------------------------------------

  test(
    'F05/I10: a snooze coexists with the next series occurrence and is cancelled when that occurrence settles',
    () async {
      final todoId = await createSeriesTodo(
        anchor: LocalDate(2026, 6, 1),
        due: DateTime(2026, 6, 1, 9),
        rrule: 'FREQ=DAILY',
      );
      final reminderId = await addReminder(
        parentType: 'todo',
        parentId: todoId,
        triggerTime: DateTime(2026, 6, 1, 8),
      );
      final reconciler = makeReconciler(budget: 8);
      await reconciler.reconcileAll();

      final snoozeId = snoozeSlotId(reminderId);
      final snoozeAt = currentNow.add(const Duration(hours: 1));
      await os.snooze(
        id: snoozeId,
        title: 'Task Reminder',
        body: 'Task due soon',
        scheduledTime: snoozeAt,
        payload: NotificationPayload(
          parentType: 'todo',
          parentId: todoId,
          reminderId: reminderId,
          occurrenceId: 'v2:DATE:2026-06-01',
          kind: NotificationKind.snooze,
          fireAt: snoozeAt,
        ).encode(),
      );

      await reconciler.reconcileAll();
      await expectPendingInvariants();
      expect(
        earliestSeriesFireAtFor(reminderId),
        DateTime(2026, 6, 2, 8),
        reason: 'the next series occurrence is still pending',
      );
      expect(
        os.entryFor(snoozeId)?.fireAt,
        snoozeAt,
        reason: 'the snooze is untouched by reconcile',
      );

      await completeOccurrence(
        todoId: todoId,
        occurrenceId: 'v2:DATE:2026-06-01',
        reconciler: reconciler,
      );
      await expectPendingInvariants();

      expect(
        os.ids,
        isNot(contains(snoozeId)),
        reason: 'settling the snoozed occurrence cancels its snooze',
      );
      expect(
        earliestSeriesFireAtFor(reminderId),
        DateTime(2026, 6, 2, 8),
        reason: 'the series is advanced past the settled occurrence',
      );
    },
  );

  // ---------------------------------------------------------------------
  // F01 — independent series do not cancel each other.
  // ---------------------------------------------------------------------

  test(
    'F01: two independent series keep their own notifications across reconciles',
    () async {
      final dailyId = await createSeriesTodo(
        anchor: LocalDate(2026, 6, 1),
        due: DateTime(2026, 6, 1, 9),
        rrule: 'FREQ=DAILY',
      );
      final dailyReminder = await addReminder(
        parentType: 'todo',
        parentId: dailyId,
        triggerTime: DateTime(2026, 6, 1, 8),
      );
      final monthlyId = await createSeriesTodo(
        anchor: LocalDate(2026, 6, 1),
        due: DateTime(2026, 6, 1, 10),
        rrule: 'FREQ=MONTHLY;BYMONTHDAY=1',
      );
      final monthlyReminder = await addReminder(
        parentType: 'todo',
        parentId: monthlyId,
        triggerTime: DateTime(2026, 6, 1, 9),
      );

      final reconciler = makeReconciler(budget: 8);
      await reconciler.reconcileAll();
      await reconciler.reconcileAll();
      await reconciler.reconcileAll();
      await expectPendingInvariants();

      expect(earliestSeriesFireAtFor(dailyReminder), DateTime(2026, 6, 2, 8));
      expect(earliestSeriesFireAtFor(monthlyReminder), DateTime(2026, 7, 1, 9));

      await completeOccurrence(
        todoId: dailyId,
        occurrenceId: 'v2:DATE:2026-06-02',
        reconciler: reconciler,
      );
      await expectPendingInvariants();

      expect(earliestSeriesFireAtFor(dailyReminder), DateTime(2026, 6, 3, 8));
      expect(
        earliestSeriesFireAtFor(monthlyReminder),
        DateTime(2026, 7, 1, 9),
        reason: 'reconciling the daily series must not cancel the monthly one',
      );
    },
  );

  // ---------------------------------------------------------------------
  // I5 / I6 — idempotence and restart.
  // ---------------------------------------------------------------------

  test(
    'I5/I6: a repeated reconcile is a no-op and a restarted reconciler adopts OS state',
    () async {
      final todoId = await createPlainTodo(due: DateTime(2026, 6, 8, 9));
      final reminderId = await addReminder(
        parentType: 'todo',
        parentId: todoId,
        triggerTime: DateTime(2026, 6, 8, 8),
      );
      final reconciler = makeReconciler(budget: 8);
      await reconciler.reconcileAll();
      expect(earliestSeriesFireAtFor(reminderId), DateTime(2026, 6, 8, 8));

      os.resetCalls();
      await reconciler.reconcileAll();
      expect(os.scheduleCalls, 0, reason: 'I5: second pass schedules nothing');
      expect(os.cancelCalls, 0, reason: 'I5: second pass cancels nothing');

      os.resetCalls();
      final restarted = makeReconciler(budget: 8);
      await restarted.reconcileAll();
      expect(
        os.scheduleCalls,
        0,
        reason: 'I6: a restart must diff against OS pending, not reschedule',
      );
      expect(os.cancelCalls, 0);
      expect(earliestSeriesFireAtFor(reminderId), DateTime(2026, 6, 8, 8));
    },
  );

  test('I6: a snooze pending before restart survives the restart', () async {
    final todoId = await createSeriesTodo(
      anchor: LocalDate(2026, 6, 1),
      due: DateTime(2026, 6, 1, 9),
      rrule: 'FREQ=DAILY',
    );
    final reminderId = await addReminder(
      parentType: 'todo',
      parentId: todoId,
      triggerTime: DateTime(2026, 6, 1, 8),
    );
    final reconciler = makeReconciler(budget: 8);
    await reconciler.reconcileAll();

    final snoozeId = snoozeSlotId(reminderId);
    final snoozeAt = currentNow.add(const Duration(hours: 1));
    await os.snooze(
      id: snoozeId,
      title: 'Task Reminder',
      body: 'Task due soon',
      scheduledTime: snoozeAt,
      payload: NotificationPayload(
        parentType: 'todo',
        parentId: todoId,
        reminderId: reminderId,
        occurrenceId: 'v2:DATE:2026-06-01',
        kind: NotificationKind.snooze,
        fireAt: snoozeAt,
      ).encode(),
    );

    os.restart();
    final restarted = makeReconciler(budget: 8);
    await restarted.reconcileAll();

    expect(os.entryFor(snoozeId)?.fireAt, snoozeAt);
    expect(os.entryFor(snoozeId)?.payload?.kind, NotificationKind.snooze);
  });

  // ---------------------------------------------------------------------
  // Failure injection.
  // ---------------------------------------------------------------------

  test(
    'failure injection: a failed schedule is not treated as scheduled and is retried',
    () async {
      final todoId = await createPlainTodo(due: DateTime(2026, 6, 8, 9));
      final reminderId = await addReminder(
        parentType: 'todo',
        parentId: todoId,
        triggerTime: DateTime(2026, 6, 8, 8),
      );
      final reconciler = makeReconciler(budget: 8);

      os.failNextSchedule = true;
      await reconciler.reconcileAll();
      expect(
        seriesEntriesFor(reminderId),
        isEmpty,
        reason: 'a throw is not a schedule',
      );
      expect(os.scheduleCalls, 1);

      await reconciler.reconcileAll();
      expect(earliestSeriesFireAtFor(reminderId), DateTime(2026, 6, 8, 8));
      expect(os.scheduleCalls, 2);
    },
  );

  test(
    'failure injection: a failed cancel is retried and the notification ends cancelled',
    () async {
      final todoId = await createPlainTodo(due: DateTime(2026, 6, 8, 9));
      final reminderId = await addReminder(
        parentType: 'todo',
        parentId: todoId,
        triggerTime: DateTime(2026, 6, 8, 8),
      );
      final reconciler = makeReconciler(budget: 8);
      await reconciler.reconcileAll();
      expect(seriesEntriesFor(reminderId), isNotEmpty);

      os.resetCalls();
      os.failNextCancel = true;
      final batch = await perform(
        () => RecordScope.run(
          db,
          (tx) => TodoWriter.setCompletion(db, tx, todoId, isCompleted: true),
        ),
      );
      await reconciler.handle(batch);
      expect(
        seriesEntriesFor(reminderId),
        isNotEmpty,
        reason: 'a failed cancel must not be treated as cancelled',
      );
      expect(os.cancelCalls, 1);

      await reconciler.handle(batch);
      expect(seriesEntriesFor(reminderId), isEmpty);
      expect(os.cancelCalls, 2);
    },
  );

  // ---------------------------------------------------------------------
  // Completion / skip / restore.
  // ---------------------------------------------------------------------

  test(
    'completing the next occurrence advances the series and undo restores a still-future occurrence',
    () async {
      final todoId = await createSeriesTodo(
        anchor: LocalDate(2026, 6, 1),
        due: DateTime(2026, 6, 1, 9),
        rrule: 'FREQ=DAILY',
      );
      final reminderId = await addReminder(
        parentType: 'todo',
        parentId: todoId,
        triggerTime: DateTime(2026, 6, 1, 8),
      );
      final reconciler = makeReconciler(budget: 8);
      await reconciler.reconcileAll();
      expect(earliestSeriesFireAtFor(reminderId), DateTime(2026, 6, 2, 8));

      await completeOccurrence(
        todoId: todoId,
        occurrenceId: 'v2:DATE:2026-06-02',
        reconciler: reconciler,
      );
      await expectPendingInvariants();
      expect(
        earliestSeriesFireAtFor(reminderId),
        DateTime(2026, 6, 3, 8),
        reason: 'the completed occurrence must not keep its notification',
      );
      expect(earliestSeriesOccurrenceIdFor(reminderId), 'v2:DATE:2026-06-03');

      await completeOccurrence(
        todoId: todoId,
        occurrenceId: 'v2:DATE:2026-06-02',
        reconciler: reconciler,
        completed: false,
      );
      await expectPendingInvariants();
      expect(
        earliestSeriesFireAtFor(reminderId),
        DateTime(2026, 6, 2, 8),
        reason: 'undo restores a trigger that is still in the future',
      );
    },
  );

  test(
    'undo does not resurrect an occurrence whose trigger is already past',
    () async {
      final todoId = await createSeriesTodo(
        anchor: LocalDate(2026, 6, 1),
        due: DateTime(2026, 6, 1, 9),
        rrule: 'FREQ=DAILY',
      );
      final reminderId = await addReminder(
        parentType: 'todo',
        parentId: todoId,
        triggerTime: DateTime(2026, 6, 1, 8),
      );
      final reconciler = makeReconciler(budget: 8);
      await reconciler.reconcileAll();

      await completeOccurrence(
        todoId: todoId,
        occurrenceId: 'v2:DATE:2026-06-02',
        reconciler: reconciler,
      );
      expect(earliestSeriesFireAtFor(reminderId), DateTime(2026, 6, 3, 8));

      currentNow = DateTime(2026, 6, 2, 12);
      await completeOccurrence(
        todoId: todoId,
        occurrenceId: 'v2:DATE:2026-06-02',
        reconciler: reconciler,
        completed: false,
      );
      await expectPendingInvariants();
      expect(
        earliestSeriesFireAtFor(reminderId),
        DateTime(2026, 6, 3, 8),
        reason: 'the past trigger must not come back',
      );
    },
  );

  test(
    'skipping the next occurrence advances the series and undo restores it',
    () async {
      final todoId = await createSeriesTodo(
        anchor: LocalDate(2026, 6, 1),
        due: DateTime(2026, 6, 1, 9),
        rrule: 'FREQ=DAILY',
      );
      final reminderId = await addReminder(
        parentType: 'todo',
        parentId: todoId,
        triggerTime: DateTime(2026, 6, 1, 8),
      );
      final reconciler = makeReconciler(budget: 8);
      await reconciler.reconcileAll();

      await skipOccurrence(
        todoId: todoId,
        occurrenceId: 'v2:DATE:2026-06-02',
        reconciler: reconciler,
      );
      await expectPendingInvariants();
      expect(earliestSeriesFireAtFor(reminderId), DateTime(2026, 6, 3, 8));

      await skipOccurrence(
        todoId: todoId,
        occurrenceId: 'v2:DATE:2026-06-02',
        reconciler: reconciler,
        skipped: false,
      );
      await expectPendingInvariants();
      expect(earliestSeriesFireAtFor(reminderId), DateTime(2026, 6, 2, 8));
    },
  );

  // ---------------------------------------------------------------------
  // Trash / restore, including Snooze.
  // ---------------------------------------------------------------------

  test(
    'trashing a series cancels its notification and its snooze, restore re-schedules',
    () async {
      final todoId = await createSeriesTodo(
        anchor: LocalDate(2026, 6, 1),
        due: DateTime(2026, 6, 1, 9),
        rrule: 'FREQ=DAILY',
      );
      final reminderId = await addReminder(
        parentType: 'todo',
        parentId: todoId,
        triggerTime: DateTime(2026, 6, 1, 8),
      );
      final reconciler = makeReconciler(budget: 8);
      await reconciler.reconcileAll();

      final snoozeId = snoozeSlotId(reminderId);
      final snoozeAt = currentNow.add(const Duration(hours: 1));
      await os.snooze(
        id: snoozeId,
        title: 'Task Reminder',
        body: 'Task due soon',
        scheduledTime: snoozeAt,
        payload: NotificationPayload(
          parentType: 'todo',
          parentId: todoId,
          reminderId: reminderId,
          occurrenceId: 'v2:DATE:2026-06-01',
          kind: NotificationKind.snooze,
          fireAt: snoozeAt,
        ).encode(),
      );

      final trashBatch = await perform(
        () =>
            RecordScope.run(db, (tx) => TodoWriter.softDelete(db, tx, todoId)),
      );
      await reconciler.handle(trashBatch);
      expect(
        seriesEntriesFor(reminderId),
        isEmpty,
        reason: 'trashing cancels the series notification',
      );
      expect(
        os.entryFor(snoozeId),
        isNull,
        reason: 'trashing cancels the snooze with its occurrence',
      );

      final restoreBatch = await perform(
        () => RecordScope.run(db, (tx) async {
          await TodoWriter.restore(db, tx, todoId);
        }),
      );
      await reconciler.handle(restoreBatch);
      expect(
        earliestSeriesFireAtFor(reminderId),
        DateTime(2026, 6, 2, 8),
        reason: 'restoring re-schedules the series',
      );
    },
  );

  // ---------------------------------------------------------------------
  // I11 — capacity and fairness.
  // ---------------------------------------------------------------------

  test(
    'I11: pending count never exceeds the budget and selection is earliest-first',
    () async {
      for (var i = 0; i < 6; i++) {
        final todoId = await createPlainTodo(due: DateTime(2026, 6, 1, 14 + i));
        await addReminder(
          parentType: 'todo',
          parentId: todoId,
          triggerTime: DateTime(2026, 6, 1, 13 + i),
        );
      }
      final reconciler = makeReconciler(budget: 4);
      await reconciler.reconcileAll();
      await expectPendingInvariants();

      expect(
        os.pendingEntries.length,
        lessThanOrEqualTo(4),
        reason: 'I11: the OS holds at most the budget',
      );
      expect(os.pendingEntries.map((entry) => entry.fireAt).toSet(), <DateTime>{
        DateTime(2026, 6, 1, 13),
        DateTime(2026, 6, 1, 14),
        DateTime(2026, 6, 1, 15),
        DateTime(2026, 6, 1, 16),
      }, reason: 'I11: the earliest triggers win');
    },
  );

  test(
    'I11: every active rule gets a slot when the budget covers them all',
    () async {
      final reminderIds = <int>[];
      for (var i = 0; i < 4; i++) {
        final todoId = await createPlainTodo(due: DateTime(2026, 6, 1, 14 + i));
        reminderIds.add(
          await addReminder(
            parentType: 'todo',
            parentId: todoId,
            triggerTime: DateTime(2026, 6, 1, 13 + i),
          ),
        );
      }
      final reconciler = makeReconciler(budget: 4);
      await reconciler.reconcileAll();

      expect(os.pendingEntries.length, 4);
      for (final reminderId in reminderIds) {
        expect(
          os.pendingEntries
              .where((entry) => entry.payload?.reminderId == reminderId)
              .length,
          1,
          reason: 'every active rule receives one slot',
        );
      }
    },
  );

  // ---------------------------------------------------------------------
  // G04 — sparse rules must not be silently cancelled.
  // ---------------------------------------------------------------------

  test(
    'G04: a sparse yearly series still gets its next notification',
    () async {
      final todoId = await createSeriesTodo(
        anchor: LocalDate(2023, 12, 1),
        due: DateTime(2023, 12, 1, 9),
        rrule: 'FREQ=YEARLY;INTERVAL=2',
      );
      final reminderId = await addReminder(
        parentType: 'todo',
        parentId: todoId,
        triggerTime: DateTime(2023, 12, 1, 8),
      );
      final reconciler = makeReconciler(budget: 8);
      await reconciler.reconcileAll();

      expect(
        earliestSeriesFireAtFor(reminderId),
        DateTime(2027, 12, 1, 8),
        reason:
            'the next occurrence is ~18 months away but must still be pending',
      );
      expect(earliestSeriesOccurrenceIdFor(reminderId), 'v2:DATE:2027-12-01');
    },
  );

  // ---------------------------------------------------------------------
  // G01 — event occurrence identity.
  // ---------------------------------------------------------------------

  test(
    'G01: a recurring event notification carries the occurrence start as its identity',
    () async {
      final eventId = await createSeriesEvent(
        start: DateTime(2026, 6, 8, 9),
        end: DateTime(2026, 6, 8, 10),
        rrule: 'FREQ=WEEKLY;BYDAY=MO',
      );
      final reminderId = await addReminder(
        parentType: 'event',
        parentId: eventId,
        triggerTime: DateTime(2026, 6, 8, 8),
      );
      final reconciler = makeReconciler(budget: 8);
      await reconciler.reconcileAll();

      final entries = seriesEntriesFor(reminderId);
      expect(entries, isNotEmpty);
      expect(
        entries.map((entry) => entry.payload?.occurrenceId),
        // Hand-computed: DTSTART 2026-06-08T09:00, first occurrence start,
        // serialised by the existing event expander.
        contains('2026-06-08T09:00:00.000'),
        reason:
            'the payload must identify the occurrence, not the series start',
      );
    },
  );

  // ---------------------------------------------------------------------
  // Legacy payload migration.
  // ---------------------------------------------------------------------

  test(
    'legacy payloads are cancelled by the first reconcile and never treated as desired',
    () async {
      final todoId = await createPlainTodo(due: DateTime(2026, 6, 8, 9));
      final reminderId = await addReminder(
        parentType: 'todo',
        parentId: todoId,
        triggerTime: DateTime(2026, 6, 8, 8),
      );
      os.seedRaw(
        id: 987654,
        rawPayload: 'todo:1:2',
        fireAt: currentNow.add(const Duration(hours: 2)),
      );

      final reconciler = makeReconciler(budget: 8);
      await reconciler.reconcileAll();

      expect(
        os.entryFor(987654),
        isNull,
        reason: 'an unrecognised version-1 payload must be cancelled',
      );
      expect(
        earliestSeriesFireAtFor(reminderId),
        DateTime(2026, 6, 8, 8),
        reason: 'the real reminder is still scheduled',
      );
    },
  );

  // ---------------------------------------------------------------------
  // I12 — capability honesty.
  // ---------------------------------------------------------------------

  test(
    'I12: an unsupported gateway with zero budget schedules nothing and does not throw',
    () async {
      final todoId = await createPlainTodo(due: DateTime(2026, 6, 8, 9));
      await addReminder(
        parentType: 'todo',
        parentId: todoId,
        triggerTime: DateTime(2026, 6, 8, 8),
      );
      final unsupported = FakeNotificationOs(supportsScheduling: false);
      final reconciler = ReminderReconciler(
        db: db,
        notifications: unsupported,
        clock: () => currentNow,
        budget: 0,
      );

      await reconciler.reconcileAll();
      expect(
        unsupported.scheduleCalls,
        0,
        reason: 'I12: an unsupported platform must not claim to schedule',
      );
      expect(unsupported.pendingEntries, isEmpty);
    },
  );

  test(
    'I12: denied permission leaves zero pending and schedules nothing',
    () async {
      final todoId = await createPlainTodo(due: DateTime(2026, 6, 8, 9));
      final reminderId = await addReminder(
        parentType: 'todo',
        parentId: todoId,
        triggerTime: DateTime(2026, 6, 8, 8),
      );
      final reconciler = makeReconciler(budget: 8);
      await reconciler.reconcileAll();
      expect(seriesEntriesFor(reminderId), isNotEmpty);

      os.permission = R9NotificationPermission.notGranted;
      os.resetCalls();
      await reconciler.reconcileAll();

      expect(os.pendingEntries, isEmpty);
      expect(os.scheduleCalls, 0);
    },
  );

  // ---------------------------------------------------------------------
  // G02 / scenario 17 — authoritative instants from the recurrence engine.
  //
  // These were skipped against the OLD implementation, which rebuilt
  // DATE-TIME nominals with DateTime(...) in the host zone and discarded
  // resolvedStartInstant. The planner now uses the engine's resolved instant,
  // so the expected absolute UTC instants hold on any host.
  // ---------------------------------------------------------------------

  test(
    'G02: a DATE-TIME series in a non-device TZID fires at resolvedStartInstant minus offset',
    () async {
      currentNow = DateTime(2026, 6, 1, 0, 30);
      final todoId = await createDateTimeSeries(
        anchor: LocalDateTime(2026, 6, 2, 9, 30, 0),
        due: DateTime(2026, 6, 2, 9, 30),
        timeZone: 'Asia/Tokyo',
        rrule: 'FREQ=DAILY',
      );
      final reminderId = await addReminder(
        parentType: 'todo',
        parentId: todoId,
        triggerTime: DateTime(2026, 6, 2, 8),
      );
      final reconciler = makeReconciler(budget: 8);
      await reconciler.reconcileAll();
      await expectPendingInvariants();

      final first = earliestSeriesFor(reminderId)!;
      expect(
        first.fireAt.toUtc(),
        DateTime.utc(2026, 6, 1, 23),
        reason:
            '09:30 JST is 00:30Z; an 08:00 JST reminder is 23:00Z the day '
            'before — rebuilding the nominal in the host zone would drift',
      );
      expect(
        first.payload?.occurrenceId,
        'v1:DT:2026-06-02T09:30:00@Asia/Tokyo',
        reason: 'identity is the series nominal in its own zone',
      );
    },
  );

  test(
    'scenario 17: a daily 09:30 reminder stays 09:30 across a DST transition',
    () async {
      currentNow = DateTime(2026, 10, 30, 12);
      final todoId = await createDateTimeSeries(
        anchor: LocalDateTime(2026, 10, 31, 9, 30, 0),
        due: DateTime(2026, 10, 31, 9, 30),
        timeZone: 'America/New_York',
        rrule: 'FREQ=DAILY',
      );
      final reminderId = await addReminder(
        parentType: 'todo',
        parentId: todoId,
        triggerTime: DateTime(2026, 10, 31, 9),
      );
      final reconciler = makeReconciler(budget: 8);
      await reconciler.reconcileAll();
      await expectPendingInvariants();

      final newYork = tz.getLocation('America/New_York');
      final entries = seriesEntriesFor(reminderId);
      expect(entries, isNotEmpty);
      for (final entry in entries) {
        final wall = tz.TZDateTime.from(entry.fireAt, newYork);
        expect(
          wall.hour,
          9,
          reason: 'the reminder keeps its 09:00 wall clock in the series zone',
        );
        expect(wall.minute, 0);
      }

      final byOccurrence = <String?, DateTime>{
        for (final entry in entries)
          entry.payload?.occurrenceId: entry.fireAt.toUtc(),
      };
      // US DST ends 2026-11-01. The reminder is 30 minutes before the 09:30
      // occurrence, so it fires at 09:00 local: 13:00Z (EDT) on 10-31 and
      // 14:00Z (EST) from 11-01. The 25-hour gap proves the transition was
      // exercised while the wall clock stayed at 09:00.
      expect(
        byOccurrence['v1:DT:2026-10-31T09:30:00@America/New_York'],
        DateTime.utc(2026, 10, 31, 13),
      );
      expect(
        byOccurrence['v1:DT:2026-11-01T09:30:00@America/New_York'],
        DateTime.utc(2026, 11, 1, 14),
      );
      expect(
        byOccurrence['v1:DT:2026-11-02T09:30:00@America/New_York'],
        DateTime.utc(2026, 11, 2, 14),
      );
    },
  );
}
