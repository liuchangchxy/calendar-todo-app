import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dayspark/core/utils/date_formatters.dart';
import 'package:dayspark/data/local/database/app_database.dart';
import 'package:dayspark/domain/providers/action_projection_provider.dart';
import 'package:dayspark/domain/providers/calendar_view_provider.dart';
import 'package:dayspark/domain/providers/database_provider.dart';
import 'package:dayspark/domain/providers/task_allocations_provider.dart';
import 'package:dayspark/domain/records/record_scope.dart';
import 'package:dayspark/domain/records/todo_occurrence.dart';
import 'package:dayspark/domain/records/writers/todo_writer.dart';
import 'package:dayspark/l10n/app_localizations.dart';
import 'package:dayspark/ui/design/a2.dart';
import 'package:dayspark/ui/design/ds.dart';
import 'package:dayspark/ui/pages/home/today_page.dart';
import 'package:dayspark_recurrence/dayspark_recurrence.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

Widget _app({
  required List<Override> overrides,
  DateTime? now,
  void Function(Todo, String?)? onOpenTodo,
  ValueChanged<Todo>? onScheduleTodo,
  VoidCallback? onOpenUnplanned,
  VoidCallback? onCompose,
  Future<bool> Function(Todo todo, String? occurrenceId, bool completed)?
  onToggleTodo,
}) {
  return ProviderScope(
    overrides: overrides,
    child: MaterialApp(
      localizationsDelegates: const [
        ...AppLocalizations.localizationsDelegates,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('en'),
      home: Scaffold(
        body: A2TodayPage(
          now: now ?? DateTime(2026, 10, 6, 15),
          onOpenTodo: onOpenTodo ?? (_, __) {},
          onOpenEvent: (_) {},
          onToggleTodo: onToggleTodo ?? (_, __, ___) async => true,
          onOpenUnplanned: onOpenUnplanned ?? () {},
          onScheduleTodo: onScheduleTodo ?? (_) {},
          onCompose: onCompose,
        ),
      ),
    ),
  );
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 15; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(Duration.zero);
}

Future<int> _createSeries(
  AppDatabase db, {
  required int calendarId,
  required String summary,
  required RecurrenceSpec spec,
}) {
  return RecordScope.run(
    db,
    (tx) => TodoWriter.create(
      db,
      tx,
      TodosCompanion.insert(
        calendarId: calendarId,
        summary: summary,
        rrule: Value(spec.rule.canonical),
      ),
      recurrenceSpec: spec,
    ),
  );
}

Future<bool> _completeInDb(
  AppDatabase db,
  Todo todo,
  String? occurrenceId,
  bool completed,
) async {
  await RecordScope.run(
    db,
    (tx) => TodoWriter.setCompletion(
      db,
      tx,
      todo.id,
      isCompleted: completed,
      occurrenceId: occurrenceId,
    ),
  );
  return true;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(tzdata.initializeTimeZones);

  late AppDatabase db;
  late int calendarId;
  final day = DateTime(2026, 10, 6);

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    calendarId = await db
        .into(db.calendars)
        .insert(
          CalendarsCompanion.insert(
            name: 'Work',
            color: const Value('#2196F3'),
          ),
        );
  });

  tearDown(() async {
    await db.close();
  });

  testWidgets('empty day shows the empty box and keeps the composer entry', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _app(
        overrides: [
          databaseProvider.overrideWithValue(db),
          actionDateProvider.overrideWith((ref) => day),
        ],
      ),
    );
    await _settle(tester);

    // §7.5: an empty day still opens on the Now card; the old standalone
    // empty box and the unplanned shelf are gone.
    expect(find.text('Nothing running right now'), findsOneWidget);
    expect(find.byKey(const ValueKey('today-composer-bar')), findsOneWidget);
    expect(find.textContaining('Now '), findsOneWidget);
    expect(find.text('Overdue'), findsNothing);
    expect(find.byKey(const ValueKey('today-unplanned-entry')), findsNothing);
    await _unmount(tester);
  });

  testWidgets('today is sectioned and a planned todo keeps its deadline', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await db
        .into(db.events)
        .insert(
          EventsCompanion.insert(
            calendarId: calendarId,
            summary: 'Dentist',
            startDt: DateTime(2026, 10, 6, 14, 30),
            endDt: DateTime(2026, 10, 6, 15, 15),
            isAllDay: const Value(false),
          ),
        );
    final plannedId = await db
        .into(db.todos)
        .insert(
          TodosCompanion.insert(
            calendarId: calendarId,
            summary: 'Weekly notes',
            dueDate: Value(DateTime(2026, 10, 6, 18)),
          ),
        );
    final container = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
    await container.read(createTaskAllocationProvider)(
      todoId: plannedId,
      startAt: DateTime(2026, 10, 6, 16),
      endAt: DateTime(2026, 10, 6, 17),
    );
    container.dispose();
    await db
        .into(db.todos)
        .insert(
          TodosCompanion.insert(
            calendarId: calendarId,
            summary: 'Submit report',
            dueDate: Value(DateTime(2026, 10, 6, 18)),
          ),
        );
    await db
        .into(db.todos)
        .insert(
          TodosCompanion.insert(
            calendarId: calendarId,
            summary: 'Pay rent',
            dueDate: Value(DateTime(2026, 10, 2, 10)),
          ),
        );

    await tester.pumpWidget(
      _app(
        overrides: [
          databaseProvider.overrideWithValue(db),
          actionDateProvider.overrideWith((ref) => day),
        ],
      ),
    );
    await _settle(tester);

    expect(find.textContaining('Now '), findsOneWidget);
    expect(find.text("Today's time"), findsOneWidget);
    expect(find.text('Due today'), findsOneWidget);
    expect(find.text('Overdue'), findsOneWidget);

    // 14:30–15:15 is in progress at the page clock: the Now card names it
    // and the schedule keeps the block itself.
    expect(find.text('Dentist'), findsNWidgets(2));
    // The attention list prints the deadline, and the schedule draws both the
    // allocation and R9.1's `.tl-due` marker.
    expect(find.text('Weekly notes'), findsNWidgets(3));
    expect(find.textContaining('Scheduled 10/6 16:00'), findsOneWidget);
    // A timed deadline is both an actionable row in "Due today" and a moment
    // on the schedule, exactly as the design draws it (§7.1/§7.4).
    expect(find.text('Submit report'), findsNWidgets(2));
    expect(find.text('Pay rent'), findsOneWidget);
    expect(find.textContaining('16:00–17:00'), findsOneWidget);
    expect(find.textContaining('Due 10/2 10:00'), findsOneWidget);

    await _unmount(tester);
  });

  testWidgets('a phone puts today\'s due before the schedule and never '
      'prints an all-day clock range', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await db
        .into(db.events)
        .insert(
          EventsCompanion.insert(
            calendarId: calendarId,
            summary: 'Release day',
            startDt: DateTime(2026, 10, 6),
            endDt: DateTime(2026, 10, 7),
            isAllDay: const Value(true),
          ),
        );
    await db
        .into(db.todos)
        .insert(
          TodosCompanion.insert(
            calendarId: calendarId,
            summary: 'Submit report',
            dueDate: Value(DateTime(2026, 10, 6, 18)),
          ),
        );

    await tester.pumpWidget(
      _app(
        overrides: [
          databaseProvider.overrideWithValue(db),
          actionDateProvider.overrideWith((ref) => day),
        ],
      ),
    );
    await _settle(tester);

    // §7.5: a phone answers "what is due" before it draws the whole day, so a
    // long timeline cannot push the deadline below the fold.
    final dueTop = tester.getTopLeft(find.text('Due today')).dy;
    final scheduleTop = tester.getTopLeft(find.text("Today's time")).dy;
    expect(dueTop, lessThan(scheduleTop));

    // §5.7: all-day is a date, not a 00:00–00:00 span.
    expect(find.text('00:00–00:00'), findsNothing);
    expect(find.text('All day'), findsWidgets);

    await _unmount(tester);
  });

  testWidgets('the bottom bar opens the unified composer, writing nothing', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    var opened = 0;
    await tester.pumpWidget(
      _app(
        overrides: [
          databaseProvider.overrideWithValue(db),
          actionDateProvider.overrideWith((ref) => day),
        ],
        onCompose: () => opened++,
      ),
    );
    await _settle(tester);

    await tester.tap(find.byKey(const ValueKey('today-composer-bar')));
    await _settle(tester);

    // R9.1 §6.1: Today's bottom entry opens one draft; it must not write a
    // bare todo behind the composer's back.
    expect(opened, 1);
    expect(await db.select(db.todos).get(), isEmpty);
    expect(await db.select(db.taskAllocations).get(), isEmpty);

    await _unmount(tester);
  });

  testWidgets('browsing another date never moves today', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await db
        .into(db.events)
        .insert(
          EventsCompanion.insert(
            calendarId: calendarId,
            // After the page clock (15:00), so the item is Upcoming rather
            // than Ended; the test is about dates, not about sectioning.
            summary: 'Standup',
            startDt: DateTime(2026, 10, 6, 16),
            endDt: DateTime(2026, 10, 6, 17),
            isAllDay: const Value(false),
          ),
        );

    await db
        .into(db.events)
        .insert(
          EventsCompanion.insert(
            calendarId: calendarId,
            summary: 'Other day',
            startDt: DateTime(2026, 10, 9, 9),
            endDt: DateTime(2026, 10, 9, 10),
            isAllDay: const Value(false),
          ),
        );

    await tester.pumpWidget(
      _app(
        overrides: [
          databaseProvider.overrideWithValue(db),
          actionDateProvider.overrideWith((ref) => day),
          viewedDateProvider.overrideWith((ref) => DateTime(2026, 10, 9)),
        ],
      ),
    );
    await _settle(tester);

    // R9.1: the Now card names what is next, and the schedule keeps the row
    // itself — the same object, said twice on purpose.
    expect(find.text('Standup'), findsNWidgets(2));
    expect(find.text('Other day'), findsNothing);
    expect(find.text("Today's time"), findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('completed today stays folded, then undoes through the writer', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final id = await db
        .into(db.todos)
        .insert(
          TodosCompanion.insert(
            calendarId: calendarId,
            summary: 'Finished report',
            status: const Value('COMPLETED'),
            completedAt: Value(DateTime(2026, 10, 6, 14)),
          ),
        );
    final opened = <int>[];
    final toggles = <(int, String?, bool)>[];

    await tester.pumpWidget(
      _app(
        overrides: [
          databaseProvider.overrideWithValue(db),
          actionDateProvider.overrideWith((ref) => day),
        ],
        onOpenTodo: (todo, _) => opened.add(todo.id),
        onToggleTodo: (todo, occurrenceId, completed) async {
          toggles.add((todo.id, occurrenceId, completed));
          return true;
        },
      ),
    );
    await _settle(tester);

    // Completed work is secondary, not an empty day and not a timeline block.
    expect(find.text('Nothing scheduled today'), findsNothing);
    expect(find.text('Completed Today'), findsOneWidget);
    expect(find.text('Finished report'), findsNothing);

    await tester.tap(find.text('Completed Today'));
    await _settle(tester);
    expect(find.text('Finished report'), findsOneWidget);

    await tester.tap(find.text('Finished report'));
    await _settle(tester);
    expect(opened, [id]);

    // The row is already checked; its check is the undo path.
    final completedCheck = find.byWidgetPredicate(
      (widget) =>
          widget is DsCheck &&
          widget.checked &&
          widget.label == 'Finished report',
    );
    expect(completedCheck, findsOneWidget);
    await tester.tap(completedCheck);
    await _settle(tester);
    expect(toggles, [(id, null, false)]);

    await _unmount(tester);
  });

  testWidgets('completed recurring instance keeps its occurrence id for undo', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final spec = RecurrenceSpec.parse(
      anchor: RecurrenceAnchor(
        source: RecurrenceAnchorSource.start,
        value: LocalDate(2026, 10, 6),
      ),
      timeZone: 'Asia/Shanghai',
      rrule: 'FREQ=DAILY;COUNT=3',
    );
    final seriesId = await _createSeries(
      db,
      calendarId: calendarId,
      summary: 'Daily Review',
      spec: spec,
    );
    final series = await (db.select(
      db.todos,
    )..where((t) => t.id.equals(seriesId))).getSingle();
    const occurrenceId = 'v2:DATE:2026-10-06';
    await db
        .into(db.taskInstanceStates)
        .insert(
          TaskInstanceStatesCompanion.insert(
            syncId: 'state-review',
            todoSyncId: series.syncId!,
            todoId: Value(seriesId),
            occurrenceId: occurrenceId,
            status: const Value('completed'),
            completedAt: Value(DateTime(2026, 10, 6, 12)),
          ),
        );
    final toggles = <(int, String?, bool)>[];

    await tester.pumpWidget(
      _app(
        overrides: [
          databaseProvider.overrideWithValue(db),
          actionDateProvider.overrideWith((ref) => day),
        ],
        onToggleTodo: (todo, occurrence, completed) async {
          toggles.add((todo.id, occurrence, completed));
          return true;
        },
      ),
    );
    await _settle(tester);

    expect(find.text('Completed Today'), findsOneWidget);
    // The only occurrence for today is completed, so nothing is on the
    // schedule and the row is folded away until the group is opened.
    expect(find.text('Daily Review'), findsNothing);
    await tester.tap(find.text('Completed Today'));
    await _settle(tester);
    expect(find.text('Daily Review'), findsOneWidget);

    final completedCheck = find.byWidgetPredicate(
      (widget) =>
          widget is DsCheck && widget.checked && widget.label == 'Daily Review',
    );
    expect(completedCheck, findsOneWidget);
    await tester.tap(completedCheck);
    await _settle(tester);
    expect(toggles, [(seriesId, occurrenceId, false)]);

    await _unmount(tester);
  });

  testWidgets('missed instances are bounded to three with a more entry', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final spec = RecurrenceSpec.parse(
      anchor: RecurrenceAnchor(
        source: RecurrenceAnchorSource.start,
        value: LocalDate(2026, 10, 1),
      ),
      timeZone: 'Asia/Shanghai',
      rrule: 'FREQ=DAILY;COUNT=7',
    );
    await _createSeries(
      db,
      calendarId: calendarId,
      summary: 'Daily Plan',
      spec: spec,
    );

    await tester.pumpWidget(
      _app(
        overrides: [
          databaseProvider.overrideWithValue(db),
          actionDateProvider.overrideWith((ref) => day),
        ],
      ),
    );
    await _settle(tester);

    // Today's occurrence is both a due row and a schedule row (R9.1 prints
    // the deadline even when the series is on today's time), plus three of
    // the five missed occurrences (10/1–10/5). The unplanned shelf adds none.
    expect(find.text('Missed'), findsOneWidget);
    expect(find.text('Daily Plan'), findsNWidgets(5));
    expect(find.text('2 more · Show all'), findsOneWidget);

    await tester.tap(find.text('2 more · Show all'));
    await _settle(tester);
    expect(find.text('Daily Plan'), findsNWidgets(7));

    await _unmount(tester);
  });

  testWidgets('earlier missed series has an entry after the recent window', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final spec = RecurrenceSpec.parse(
      anchor: RecurrenceAnchor(
        source: RecurrenceAnchorSource.start,
        value: LocalDate(2026, 8, 1),
      ),
      timeZone: 'Asia/Shanghai',
      rrule: 'FREQ=DAILY;COUNT=100',
    );
    await _createSeries(
      db,
      calendarId: calendarId,
      summary: 'Long Streak',
      spec: spec,
    );

    await tester.pumpWidget(
      _app(
        overrides: [
          databaseProvider.overrideWithValue(db),
          actionDateProvider.overrideWith((ref) => day),
        ],
      ),
    );
    await _settle(tester);

    // 9/6–10/5 is the recent 30-day window (30 instances); everything before
    // it belongs to the earlier-missed entry, not to the bounded preview.
    expect(find.text('Missed'), findsOneWidget);
    expect(find.text('Long Streak'), findsNWidgets(5));
    expect(find.text('27 more · Show all'), findsOneWidget);
    expect(find.text('Earlier missed…'), findsOneWidget);

    await tester.tap(find.text('Earlier missed…'));
    await _settle(tester);
    expect(find.text('Long Streak'), findsNWidgets(6));

    await _unmount(tester);
  });

  testWidgets('a timed recurring instance shows its clock time, not all day', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final spec = RecurrenceSpec.parse(
      anchor: RecurrenceAnchor(
        source: RecurrenceAnchorSource.start,
        value: LocalDateTime(2026, 10, 6, 12, 0, 0),
      ),
      timeZone: 'UTC',
      rrule: 'FREQ=DAILY;COUNT=3',
    );
    final seriesId = await _createSeries(
      db,
      calendarId: calendarId,
      summary: 'Timeboxed Review',
      spec: spec,
    );
    final series = await (db.select(
      db.todos,
    )..where((t) => t.id.equals(seriesId))).getSingle();
    final occurrence = expandTodoOccurrences(
      series,
      startInclusive: DateTime(2026, 10, 6),
      endExclusive: DateTime(2026, 10, 7),
      maxOccurrences: 10,
    ).occurrences.single;
    final expected = DateFormatters.formatTime(
      occurrence.resolvedStartInstant!.toLocal(),
    );

    await tester.pumpWidget(
      _app(
        overrides: [
          databaseProvider.overrideWithValue(db),
          actionDateProvider.overrideWith((ref) => day),
        ],
      ),
    );
    await _settle(tester);

    // The due row prints the deadline clock and the schedule prints the same
    // clock in its gutter; both are claims about today's occurrence.
    expect(find.text('Timeboxed Review'), findsNWidgets(2));
    expect(find.text(expected), findsOneWidget);
    expect(find.textContaining(expected), findsNWidgets(2));
    expect(find.text('All day'), findsNothing);

    await _unmount(tester);
  });

  testWidgets('desktop unplanned is one weak entry, not a shelf (§7.3)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    for (var i = 1; i <= 5; i++) {
      await db
          .into(db.todos)
          .insert(
            TodosCompanion.insert(calendarId: calendarId, summary: 'Task $i'),
          );
    }
    var openedUnplanned = 0;

    await tester.pumpWidget(
      _app(
        overrides: [
          databaseProvider.overrideWithValue(db),
          actionDateProvider.overrideWith((ref) => day),
        ],
        onOpenUnplanned: () => openedUnplanned++,
      ),
    );
    await _settle(tester);

    // §7.3 forbids a large Unplanned shelf on Today: the count is the only
    // visible fact, and the entry is the way to the Unplanned view.
    expect(find.textContaining('5 unplanned'), findsOneWidget);
    expect(find.text('Task 1'), findsNothing);
    expect(find.text('Task 5'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('today-unplanned-entry')));
    await _settle(tester);
    expect(openedUnplanned, 1);

    await _unmount(tester);
  });

  testWidgets('a lone overdue item keeps its section and no empty box', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await db
        .into(db.todos)
        .insert(
          TodosCompanion.insert(
            calendarId: calendarId,
            summary: 'Old rent',
            dueDate: Value(DateTime(2026, 10, 1, 10)),
          ),
        );

    await tester.pumpWidget(
      _app(
        overrides: [
          databaseProvider.overrideWithValue(db),
          actionDateProvider.overrideWith((ref) => day),
        ],
      ),
    );
    await _settle(tester);

    // T1: the empty box is the whole page only. Overdue stands on its own.
    expect(find.text('Nothing scheduled today'), findsNothing);
    expect(find.text('Overdue'), findsOneWidget);
    expect(find.text('Old rent'), findsOneWidget);
    expect(find.text('Now'), findsNothing);
    expect(find.text('Upcoming'), findsNothing);
    expect(find.text('Due today'), findsNothing);

    await _unmount(tester);
  });

  testWidgets('upcoming collapses past three and expands', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    for (var i = 1; i <= 5; i++) {
      await db
          .into(db.events)
          .insert(
            EventsCompanion.insert(
              calendarId: calendarId,
              summary: 'Meeting $i',
              startDt: DateTime(2026, 10, 6, 15 + i),
              endDt: DateTime(2026, 10, 6, 15 + i, 30),
              isAllDay: const Value(false),
            ),
          );
    }

    await tester.pumpWidget(
      _app(
        overrides: [
          databaseProvider.overrideWithValue(db),
          actionDateProvider.overrideWith((ref) => day),
        ],
      ),
    );
    await _settle(tester);

    // §7.4: the day's timeline is not capped. Upcoming work stays visible
    // in clock order instead of borrowing the shelf's three-row preview.
    expect(find.text("Today's time"), findsOneWidget);
    // The first upcoming item is also the Now card's "接下来"; the rest live
    // only on the schedule.
    for (var i = 1; i <= 5; i++) {
      expect(
        find.text('Meeting $i'),
        i == 1 ? findsNWidgets(2) : findsOneWidget,
      );
    }
    expect(find.textContaining('more · Show all'), findsNothing);
    expect(find.text('Show less'), findsNothing);

    await _unmount(tester);
  });

  testWidgets('now never collapses past three blocks', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    for (var i = 1; i <= 4; i++) {
      await db
          .into(db.events)
          .insert(
            EventsCompanion.insert(
              calendarId: calendarId,
              summary: 'Running $i',
              startDt: DateTime(2026, 10, 6, 14),
              endDt: DateTime(2026, 10, 6, 16),
              isAllDay: const Value(false),
            ),
          );
    }

    await tester.pumpWidget(
      _app(
        overrides: [
          databaseProvider.overrideWithValue(db),
          actionDateProvider.overrideWith((ref) => day),
        ],
      ),
    );
    await _settle(tester);

    expect(find.textContaining('Now '), findsOneWidget);
    // The first running block is also the Now card's subject.
    expect(find.text('Running 1'), findsNWidgets(2));
    for (var i = 2; i <= 4; i++) {
      expect(find.text('Running $i'), findsOneWidget);
    }
    expect(find.textContaining('more · Show all'), findsNothing);
    expect(find.text('Show less'), findsNothing);

    await _unmount(tester);
  });

  testWidgets('overdue collapses past three and expands', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    for (var i = 1; i <= 5; i++) {
      await db
          .into(db.todos)
          .insert(
            TodosCompanion.insert(
              calendarId: calendarId,
              summary: 'Old $i',
              dueDate: Value(DateTime(2026, 10, i, 10)),
            ),
          );
    }

    await tester.pumpWidget(
      _app(
        overrides: [
          databaseProvider.overrideWithValue(db),
          actionDateProvider.overrideWith((ref) => day),
        ],
      ),
    );
    await _settle(tester);

    expect(find.text('Overdue'), findsOneWidget);
    expect(find.text('Old 1'), findsOneWidget);
    expect(find.text('Old 2'), findsOneWidget);
    expect(find.text('Old 3'), findsOneWidget);
    expect(find.text('Old 4'), findsNothing);
    expect(find.text('Old 5'), findsNothing);
    expect(find.text('2 more · Show all'), findsOneWidget);

    await tester.tap(find.text('2 more · Show all'));
    await _settle(tester);
    expect(find.text('Old 4'), findsOneWidget);
    expect(find.text('Old 5'), findsOneWidget);
    expect(find.text('Show less'), findsOneWidget);

    await _unmount(tester);
  });

  testWidgets(
    'a merged allocation tick completes the todo and records the due',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final id = await db
          .into(db.todos)
          .insert(
            TodosCompanion.insert(
              calendarId: calendarId,
              summary: 'Weekly notes',
              dueDate: Value(DateTime(2026, 10, 6, 18)),
            ),
          );
      final container = ProviderContainer(
        overrides: [databaseProvider.overrideWithValue(db)],
      );
      await container.read(createTaskAllocationProvider)(
        todoId: id,
        startAt: DateTime(2026, 10, 6, 16),
        endAt: DateTime(2026, 10, 6, 17),
      );
      container.dispose();

      await tester.pumpWidget(
        _app(
          overrides: [
            databaseProvider.overrideWithValue(db),
            actionDateProvider.overrideWith((ref) => day),
          ],
          onToggleTodo: (todo, occurrenceId, completed) =>
              _completeInDb(db, todo, occurrenceId, completed),
        ),
      );
      await _settle(tester);

      // Due row + Now card + allocation block + timeline deadline marker:
      // the deadline and the plan are separate facts and the schedule prints
      // both, exactly as R9.1's `.tl-due` does.
      expect(find.text('Weekly notes'), findsNWidgets(4));
      final check = find.descendant(
        of: find.byType(A2Block),
        matching: find.byWidgetPredicate(
          (widget) => widget is DsCheck && widget.label == 'Weekly notes',
        ),
      );
      expect(check, findsOneWidget);
      await tester.tap(check);
      await _settle(tester);

      // T3: one tick closes the allocation and the deadline together. The
      // block records the completion; the due fact stays on the `.tl-due`
      // marker, so the block must not repeat it.
      final row = await (db.select(
        db.todos,
      )..where((table) => table.id.equals(id))).getSingle();
      expect(row.status, 'COMPLETED');
      expect(find.text('Weekly notes'), findsWidgets);
      expect(find.text('Undo'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(A2Block),
          matching: find.textContaining('Completed '),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(A2Block),
          matching: find.textContaining('Due 18:00'),
        ),
        findsNothing,
      );

      await _unmount(tester);
    },
  );

  testWidgets(
    'a completed deadline stays in place with undo for five seconds',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      // The completion writer stamps the real clock, so this test runs on the
      // real day for the record to land in Completed Today.
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);

      await db
          .into(db.todos)
          .insert(
            TodosCompanion.insert(
              calendarId: calendarId,
              summary: 'Pay bill',
              dueDate: Value(today),
            ),
          );

      await tester.pumpWidget(
        _app(
          now: now,
          overrides: [
            databaseProvider.overrideWithValue(db),
            actionDateProvider.overrideWith((ref) => today),
          ],
          onToggleTodo: (todo, occurrenceId, completed) =>
              _completeInDb(db, todo, occurrenceId, completed),
        ),
      );
      await _settle(tester);

      final check = find.byWidgetPredicate(
        (widget) => widget is DsCheck && widget.label == 'Pay bill',
      );
      await tester.tap(check);
      await _settle(tester);

      // T4/D3: the projection has dropped the row, but it stays where it stood
      // with an inline undo key; the completed fold does not duplicate it yet.
      expect(find.text('Pay bill'), findsOneWidget);
      expect(find.text('Undo'), findsOneWidget);
      expect(find.text('Completed Today'), findsNothing);

      await tester.pump(const Duration(seconds: 5));
      await _settle(tester);

      // R6: after the window the record moves to the folded completed section.
      expect(find.text('Undo'), findsNothing);
      expect(find.text('Pay bill'), findsNothing);
      expect(find.text('Completed Today'), findsOneWidget);
      expect(find.text('Due today'), findsNothing);

      await _unmount(tester);
    },
  );

  testWidgets(
    'an occurrence completion offers an undo bound to that occurrence',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final spec = RecurrenceSpec.parse(
        anchor: RecurrenceAnchor(
          source: RecurrenceAnchorSource.start,
          value: LocalDate(2026, 10, 6),
        ),
        timeZone: 'Asia/Shanghai',
        rrule: 'FREQ=DAILY;COUNT=3',
      );
      final seriesId = await _createSeries(
        db,
        calendarId: calendarId,
        summary: 'Daily Review',
        spec: spec,
      );
      final calls = <(int, String?, bool)>[];

      await tester.pumpWidget(
        _app(
          overrides: [
            databaseProvider.overrideWithValue(db),
            actionDateProvider.overrideWith((ref) => day),
          ],
          onToggleTodo: (todo, occurrenceId, completed) async {
            calls.add((todo.id, occurrenceId, completed));
            return true;
          },
        ),
      );
      await _settle(tester);

      // The timeline block comes before the unplanned shelf's parent row.
      final checks = find.byWidgetPredicate(
        (widget) => widget is DsCheck && widget.label == 'Daily Review',
      );
      expect(checks, findsWidgets);
      await tester.tap(checks.first);
      await _settle(tester);

      expect(calls, [(seriesId, 'v2:DATE:2026-10-06', true)]);
      expect(find.text('Undo · 2026-10-06'), findsOneWidget);

      await tester.tap(find.text('Undo · 2026-10-06'));
      await _settle(tester);
      expect(calls.last, (seriesId, 'v2:DATE:2026-10-06', false));

      await _unmount(tester);
    },
  );

  testWidgets('the unplanned count is the only unplanned surface on Today', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await db
        .into(db.todos)
        .insert(
          TodosCompanion.insert(calendarId: calendarId, summary: 'Task A'),
        );
    await db
        .into(db.todos)
        .insert(
          TodosCompanion.insert(calendarId: calendarId, summary: 'Task B'),
        );

    await tester.pumpWidget(
      _app(
        overrides: [
          databaseProvider.overrideWithValue(db),
          actionDateProvider.overrideWith((ref) => day),
        ],
      ),
    );
    await _settle(tester);

    expect(find.textContaining('2 unplanned'), findsOneWidget);
    expect(find.text('Task A'), findsNothing);
    expect(find.text('Task B'), findsNothing);

    await _unmount(tester);
  });

  testWidgets('ticking an ended allocation keeps it in Earlier today only', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final id = await db
        .into(db.todos)
        .insert(
          TodosCompanion.insert(
            calendarId: calendarId,
            summary: 'Morning review',
          ),
        );
    final container = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
    await container.read(createTaskAllocationProvider)(
      todoId: id,
      startAt: DateTime(2026, 10, 6, 12),
      endAt: DateTime(2026, 10, 6, 13),
    );
    container.dispose();

    await tester.pumpWidget(
      _app(
        overrides: [
          databaseProvider.overrideWithValue(db),
          actionDateProvider.overrideWith((ref) => day),
        ],
        onToggleTodo: (todo, occurrenceId, completed) =>
            _completeInDb(db, todo, occurrenceId, completed),
      ),
    );
    await _settle(tester);

    // §7.4: an ended allocation stays on the day's timeline; there is no
    // separate "Earlier today" section to move it to.
    expect(find.text("Today's time"), findsOneWidget);
    final check = find.byWidgetPredicate(
      (widget) => widget is DsCheck && widget.label == 'Morning review',
    );
    expect(check, findsOneWidget);

    await tester.tap(check);
    await _settle(tester);

    // The undo window keeps the completed block in place rather than cloning
    // it into another section.
    expect(find.text('Morning review'), findsOneWidget);
    expect(find.text('Undo'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await tester.pump();
    expect(find.text('Undo'), findsNothing);

    await _unmount(tester);
  });
}
