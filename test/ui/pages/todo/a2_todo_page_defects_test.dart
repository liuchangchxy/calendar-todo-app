import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dayspark/data/local/database/app_database.dart';
import 'package:dayspark/domain/providers/calendar_view_provider.dart';
import 'package:dayspark/domain/providers/database_provider.dart';
import 'package:dayspark/domain/providers/task_allocations_provider.dart';
import 'package:dayspark/l10n/app_localizations.dart';
import 'package:dayspark/ui/design/ds.dart';
import 'package:dayspark/ui/pages/home/day_agenda.dart';
import 'package:dayspark/ui/pages/todo/a2_composer.dart';
import 'package:dayspark/ui/pages/todo/a2_todo_page.dart';
import 'package:dayspark/ui/widgets/date/a2_near_date_strip.dart';
import 'package:dayspark/ui/shell/workspace_navigation.dart';

Widget _app({
  required List<Override> overrides,
  required DateTime now,
  void Function(Todo, String?)? onOpenTodo,
  Future<bool> Function(Todo todo, String? occurrenceId, bool completed)?
  onToggleTodo,
  ValueChanged<Todo>? onScheduleTodo,
  DayAgenda? dayAgenda,
}) {
  return ProviderScope(
    overrides: overrides,
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('en'),
      home: Scaffold(
        body: A2TodoPage(
          now: now,
          dayAgenda:
              dayAgenda ??
              DayAgenda(
                day: DateTime(now.year, now.month, now.day),
                events: const [],
                allocations: const [],
                dueTodos: const [],
                overdueTodos: const [],
                instances: const [],
              ),
          onOpenTodo: onOpenTodo,
          onToggleTodo: onToggleTodo,
          onScheduleTodo: onScheduleTodo,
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late int calendarId;
  final now = DateTime(2026, 11, 15, 10);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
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

  testWidgets('the date window keeps its days when a tap moves the selection', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _app(
        overrides: [
          databaseProvider.overrideWithValue(db),
          todosViewProvider.overrideWith((ref) => const TodosDayView()),
          viewedDateProvider.overrideWith((ref) => DateTime(2026, 11, 12)),
        ],
        now: now,
      ),
    );
    await _settle(tester);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(A2TodoPage)),
      listen: false,
    );
    // The five-day window around the selection. Flutter's English date format
    // pads single digits, so the cell text is compared by the month date
    // rather than by an unpadded number.
    final days = A2NearDateStrip.windowFor(DateTime(2026, 11, 12), 5);
    expect(find.byKey(const ValueKey('todos-date-strip')), findsOneWidget);
    final locale = Localizations.localeOf(
      tester.element(find.byType(A2TodoPage)),
    ).toString();
    String label(DateTime day) => DateFormat.d(locale).format(day);
    for (final day in days) {
      expect(find.text(label(day)), findsWidgets);
    }

    // Tapping 11/13 moves the selection and nothing else — the window must
    // not re-centre on the day that was just tapped (§5.2).
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('todos-date-strip')),
        matching: find.text(label(days[3])),
      ),
    );
    await _settle(tester);
    expect(container.read(viewedDateProvider), DateTime(2026, 11, 13));
    expect(find.text(label(days.first)), findsWidgets,
        reason: 'the window stayed put; only the selection moved');

    // Moving past the edge slides it: the new day must be visible.
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('todos-date-strip')),
        matching: find.text(label(days[4])),
      ),
    );
    await _settle(tester);
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('todos-date-strip')),
        matching: find.text(label(DateTime(2026, 11, 15))),
      ),
    );
    await _settle(tester);
    expect(container.read(viewedDateProvider), DateTime(2026, 11, 15));

    await _unmount(tester);
  });

  testWidgets('inbox row opens details and schedules from its own action', (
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
            summary: 'Buy milk',
          ),
        );
    final opened = <int>[];

    await tester.pumpWidget(
      _app(
        overrides: [
          databaseProvider.overrideWithValue(db),
          todosViewProvider.overrideWith((ref) => const TodosInboxView()),
        ],
        now: now,
        onOpenTodo: (todo, _) => opened.add(todo.id),
      ),
    );
    await _settle(tester);

    await tester.tap(find.text('Buy milk'));
    await _settle(tester);
    expect(opened, [id]);

    // The right edge owns its own verb, sized as a touch target rather than a
    // word inside the row body.
    final schedule = find.byKey(ValueKey('todo-schedule-$id-series'));
    expect(schedule, findsOneWidget);
    final size = tester.getSize(schedule);
    expect(size.height, greaterThanOrEqualTo(44));
    expect(size.width, greaterThanOrEqualTo(44));

    await tester.tap(schedule);
    await _settle(tester);

    // The Schedule key opens the composer's existing-todo mode: title locked,
    // and the create-only rows are gone.
    expect(find.byType(A2ComposerSheet), findsOneWidget);
    expect(find.byKey(const ValueKey('a2-composer-title')), findsNothing);
    expect(find.byKey(const ValueKey('a2-composer-reminder')), findsNothing);
    expect(find.byKey(const ValueKey('a2-composer-calendar')), findsNothing);
    expect(find.byKey(const ValueKey('a2-composer-priority')), findsNothing);
    expect(opened, [id]);

    await _unmount(tester);
  });

  testWidgets('completing a row reports it and Undo reopens it', (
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
            summary: 'Buy milk',
          ),
        );
    final calls = <(String?, bool)>[];

    await tester.pumpWidget(
      _app(
        overrides: [
          databaseProvider.overrideWithValue(db),
          todosViewProvider.overrideWith((ref) => const TodosInboxView()),
        ],
        now: now,
        onToggleTodo: (todo, occurrenceId, completed) async {
          calls.add((occurrenceId, completed));
          return true;
        },
      ),
    );
    await _settle(tester);

    await tester.tap(find.byType(DsCheck).first);
    await _settle(tester);
    expect(calls, [(null, true)]);

    // D3: the row does not move or disappear during the undo window; the
    // right edge turns into the undo key. (The stub toggle leaves the row
    // unchanged, so it is pinned where it was, not moved to Completed.)
    expect(find.text('Buy milk'), findsOneWidget);
    final undo = find.byKey(ValueKey('todo-undo-$id-series'));
    expect(undo, findsOneWidget);

    await tester.tap(undo);
    await _settle(tester);
    expect(calls, [(null, true), (null, false)]);
    expect(find.byKey(ValueKey('todo-undo-$id-series')), findsNothing);
    expect(find.text('Buy milk'), findsOneWidget);

    await _unmount(tester);
  });

  testWidgets('the row undo key disappears after five seconds', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final id = await db
        .into(db.todos)
        .insert(
          TodosCompanion.insert(
            calendarId: calendarId,
            summary: 'Buy milk',
          ),
        );

    await tester.pumpWidget(
      _app(
        overrides: [
          databaseProvider.overrideWithValue(db),
          todosViewProvider.overrideWith((ref) => const TodosInboxView()),
        ],
        now: now,
        onToggleTodo: (todo, occurrenceId, completed) async {
          await (db.update(
            db.todos,
          )..where((row) => row.id.equals(todo.id))).write(
            TodosCompanion(
              status: Value(completed ? 'COMPLETED' : 'NEEDS-ACTION'),
            ),
          );
          return true;
        },
      ),
    );
    await _settle(tester);

    await tester.tap(find.byType(DsCheck).first);
    await _settle(tester);
    expect(find.byKey(ValueKey('todo-undo-$id-series')), findsOneWidget);
    expect(find.text('Buy milk'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await tester.pump();

    expect(find.byKey(ValueKey('todo-undo-$id-series')), findsNothing);
    expect(find.text('Buy milk'), findsNothing);

    await _unmount(tester);
  });

  testWidgets('All keeps a completed row in place, then folds it away', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final first = await db
        .into(db.todos)
        .insert(
          TodosCompanion.insert(
            calendarId: calendarId,
            summary: 'Alpha',
            dueDate: Value(DateTime(2026, 11, 15, 9)),
          ),
        );
    await db
        .into(db.todos)
        .insert(
          TodosCompanion.insert(
            calendarId: calendarId,
            summary: 'Beta',
            dueDate: Value(DateTime(2026, 11, 15, 10)),
          ),
        );

    await tester.pumpWidget(
      _app(
        overrides: [
          databaseProvider.overrideWithValue(db),
          todosViewProvider.overrideWith((ref) => const TodosAllView()),
        ],
        now: now,
        onToggleTodo: (todo, occurrenceId, completed) async {
          await (db.update(
            db.todos,
          )..where((row) => row.id.equals(todo.id))).write(
            TodosCompanion(
              status: Value(completed ? 'COMPLETED' : 'NEEDS-ACTION'),
            ),
          );
          return true;
        },
      ),
    );
    await _settle(tester);

    expect(
      tester.getTopLeft(find.text('Alpha')).dy,
      lessThan(tester.getTopLeft(find.text('Beta')).dy),
    );

    await tester.tap(find.byType(DsCheck).first);
    await _settle(tester);
    expect(find.byKey(ValueKey('todo-undo-$first-series')), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Alpha')).dy,
      lessThan(tester.getTopLeft(find.text('Beta')).dy),
    );

    // During the undo window the row stays exactly where it was, which is
    // the whole point of the window (§8.4).
    await tester.pump(const Duration(seconds: 5));
    await tester.pump();

    expect(find.byKey(ValueKey('todo-undo-$first-series')), findsNothing);

    // §8.3: once the window closes, finished work is its own folded group —
    // not a row sunk under the live ones. The head counts it, the body stays
    // closed until the user asks.
    final completedHead = find.byKey(
      const ValueKey('todos-all-completed-head'),
    );
    expect(completedHead, findsOneWidget);
    expect(
      find.descendant(of: completedHead, matching: find.text('Completed')),
      findsOneWidget,
    );
    expect(
      find.text('Alpha'),
      findsNothing,
      reason: 'the fold is closed by default',
    );
    expect(find.text('Beta'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('todos-all-completed-head')));
    await _settle(tester);
    expect(find.text('Alpha'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Alpha')).dy,
      greaterThan(tester.getTopLeft(find.text('Beta')).dy),
      reason: 'Completed comes after every live group',
    );

    await _unmount(tester);
  });

  testWidgets('a recurring row undo names its occurrence', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final id = await db
        .into(db.todos)
        .insert(
          TodosCompanion.insert(
            calendarId: calendarId,
            summary: 'Water plants',
            rrule: const Value('FREQ=WEEKLY;BYDAY=SU'),
          ),
        );
    final todo = await (db.select(
      db.todos,
    )..where((row) => row.id.equals(id))).getSingle();
    const occurrenceId = 'v2:DATE:2026-11-15';
    final allocation = TaskAllocation(
      id: 1,
      todoId: id,
      occurrenceId: occurrenceId,
      startAt: DateTime(2026, 11, 15, 9),
      endAt: DateTime(2026, 11, 15, 10),
      state: 'active',
      createdAt: now,
      updatedAt: now,
      serverRev: 0,
    );
    final calls = <(String?, bool)>[];

    await tester.pumpWidget(
      _app(
        overrides: [
          databaseProvider.overrideWithValue(db),
          todosViewProvider.overrideWith((ref) => const TodosDayView()),
          viewedDateProvider.overrideWith((ref) => DateTime(2026, 11, 15)),
        ],
        now: now,
        dayAgenda: DayAgenda(
          day: DateTime(2026, 11, 15),
          events: const [],
          allocations: [
            DayItem(
              kind: DayItemKind.allocation,
              title: todo.summary,
              start: DateTime(2026, 11, 15, 9),
              end: DateTime(2026, 11, 15, 10),
              todo: todo,
              allocation: TaskAllocationCalendarItem(
                allocation: allocation,
                todo: todo,
              ),
              occurrenceId: occurrenceId,
            ),
          ],
          dueTodos: const [],
          overdueTodos: const [],
          instances: const [],
        ),
        onToggleTodo: (todo, occurrenceId, completed) async {
          calls.add((occurrenceId, completed));
          return true;
        },
      ),
    );
    await _settle(tester);

    await tester.tap(find.byType(DsCheck).first);
    await _settle(tester);

    expect(calls, [(occurrenceId, true)]);
    expect(find.text('Undo · 2026-11-15'), findsOneWidget);
    final undo = find.byKey(ValueKey('todo-undo-$id-$occurrenceId'));
    expect(undo, findsOneWidget);

    await tester.tap(undo);
    await _settle(tester);
    expect(calls, [(occurrenceId, true), (occurrenceId, false)]);

    await _unmount(tester);
  });

  testWidgets('the view switch shows a visible chevron that opens the sheet', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _app(
        overrides: [
          databaseProvider.overrideWithValue(db),
          todosViewProvider.overrideWith((ref) => const TodosAllView()),
        ],
        now: now,
      ),
    );
    await _settle(tester);

    expect(find.byIcon(CupertinoIcons.chevron_down), findsOneWidget);
    await tester.tap(find.byIcon(CupertinoIcons.chevron_down));
    await _settle(tester);
    expect(find.text('Due'), findsOneWidget);

    await _unmount(tester);
  });

  testWidgets('All empty uses its own copy, not the unplanned one', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _app(
        overrides: [
          databaseProvider.overrideWithValue(db),
          todosViewProvider.overrideWith((ref) => const TodosAllView()),
        ],
        now: now,
      ),
    );
    await _settle(tester);

    expect(find.text('All'), findsWidgets);
    expect(find.text('No pending tasks'), findsOneWidget);
    expect(find.text('Capture one — Enter puts it here'), findsNothing);

    await _unmount(tester);
  });

  testWidgets('a dismissed occurrence picker does not report a completion', (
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
            summary: 'Skipped tick',
            rrule: Value('FREQ=DAILY;COUNT=5'),
          ),
        );

    await tester.pumpWidget(
      _app(
        overrides: [
          databaseProvider.overrideWithValue(db),
          todosViewProvider.overrideWith((ref) => const TodosInboxView()),
        ],
        now: now,
        // The production callback returns false when the occurrence picker is
        // dismissed, so no write happened and nothing may claim one.
        onToggleTodo: (todo, occurrenceId, completed) async => false,
      ),
    );
    await _settle(tester);

    await tester.tap(find.byType(DsCheck).first);
    await _settle(tester);

    expect(find.text('Completed'), findsNothing);
    expect(find.byKey(ValueKey('todo-undo-$id-series')), findsNothing);
    expect(find.text('Skipped tick'), findsOneWidget);

    await _unmount(tester);
  });
}
