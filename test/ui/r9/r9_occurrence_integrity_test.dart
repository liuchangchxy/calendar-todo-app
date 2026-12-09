import 'package:dayspark/data/local/database/app_database.dart';
import 'package:dayspark/domain/records/todo_occurrence.dart';
import 'package:dayspark/infrastructure/platform/home_widget_interactivity.dart';
import 'package:dayspark/ui/r9/pages/todo_page.dart';
import 'package:dayspark/ui/r9/widgets.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/r9_harness.dart';

/// The product defects this round closed share one root cause: each surface
/// rebuilt "what is this instance, and what does deleting it mean" locally.
/// These tests pin the shared rule at the surface that showed the defect.
void main() {
  DateTime today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  Finder rowMenuFor(String summary) => find.descendant(
    of: find.ancestor(
      of: find.text(summary),
      matching: find.byType(R9TodoRow),
    ),
    matching: find.byIcon(Icons.more_horiz),
  );

  r9TestWidgets('a skipped instance leaves the Todo due list', (tester) async {
    final db = await pumpR9App(
      tester,
      locale: const Locale('en'),
      desktop: true,
    );
    final id = await seedRecurringTodo(
      db,
      summary: 'Morning pills',
      start: today().add(const Duration(hours: 9)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('To-dos').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Due').last);
    await tester.pumpAndSettle();
    expect(find.text('Morning pills'), findsOneWidget);

    // Skip through the row's own menu — the action the user actually takes.
    await tester.tap(rowMenuFor('Morning pills'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Skip this occurrence').last);
    await tester.pumpAndSettle();

    final states = await db.select(db.taskInstanceStates).get();
    expect(states.single.status, 'skipped');
    // The series row itself is untouched.
    final series = await (db.select(
      db.todos,
    )..where((t) => t.id.equals(id))).getSingle();
    expect(series.deletedAt, isNull);
    expect(series.rrule, isNotEmpty);

    expect(find.text('Morning pills'), findsNothing);
    expect(find.textContaining('Nothing due on'), findsOneWidget);

    // Undo restores the instance rather than minting a new series.
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    final restored = await db.select(db.taskInstanceStates).get();
    expect(restored.single.status, 'pending');
    expect(find.text('Morning pills'), findsOneWidget);
  });

  r9TestWidgets('deleting a series row still trashes the whole series', (
    tester,
  ) async {
    final db = await pumpR9App(
      tester,
      locale: const Locale('en'),
      desktop: true,
    );
    // Anchor the series tomorrow: no occurrence is bound to today, so this
    // row genuinely represents the series and must offer series-level delete.
    final id = await seedRecurringTodo(
      db,
      summary: 'Weekly review',
      start: today().add(const Duration(days: 1, hours: 9)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('To-dos').last);
    await tester.pumpAndSettle();

    await tester.tap(rowMenuFor('Weekly review'));
    await tester.pumpAndSettle();
    // The menu names the destructive action truthfully: this row is the
    // series, not one instance.
    expect(find.text('Delete whole series'), findsOneWidget);
    await tester.tap(find.text('Delete whole series').last);
    await tester.pumpAndSettle();

    final row = await (db.select(
      db.todos,
    )..where((t) => t.id.equals(id))).getSingle();
    expect(row.deletedAt, isNotNull);
    expect(await db.select(db.taskInstanceStates).get(), isEmpty);
  });

  r9TestWidgets('Today honours an instance skipped on another surface', (
    tester,
  ) async {
    final db = await pumpR9App(tester, locale: const Locale('en'));
    final start = today().add(const Duration(hours: 20));
    final id = await seedRecurringTodo(
      db,
      summary: 'Evening stretch',
      start: start,
    );
    final todo = await (db.select(
      db.todos,
    )..where((t) => t.id.equals(id))).getSingle();
    final occurrence = expandTodoOccurrences(
      todo,
      startInclusive: today(),
      endExclusive: today().add(const Duration(days: 1)),
    ).occurrences.single;
    await tester.pumpAndSettle();
    expect(find.text('Evening stretch'), findsWidgets);

    // Skip is a sparse instance state; every surface must read it. Today
    // previously ignored it and kept drawing the occurrence as pending.
    await db
        .into(db.taskInstanceStates)
        .insert(
          TaskInstanceStatesCompanion.insert(
            syncId: 'skip-${occurrence.occurrenceId}',
            todoSyncId: todo.syncId!,
            todoId: Value(id),
            occurrenceId: occurrence.occurrenceId,
            status: const Value('skipped'),
          ),
        );
    // Rebuild the same shell over the same database so the new state flows
    // through the real provider graph.
    await updateR9Query(tester, db, const {}, locale: const Locale('en'));
    expect(find.text('Evening stretch'), findsNothing);
  });

  r9TestWidgets('a timed deadline that already passed today is overdue', (
    tester,
  ) async {
    final db = await pumpR9App(
      tester,
      locale: const Locale('en'),
      desktop: true,
    );
    final now = DateTime.now();
    // One minute ago, but never before midnight (a test that runs just after
    // midnight still gets a time that is already past).
    var due = now.subtract(const Duration(minutes: 1));
    if (due.day != now.day) {
      due = DateTime(now.year, now.month, now.day);
    }
    await seedTodo(
      db,
      summary: 'Early timed',
      dueDate: due,
      dueHasTime: true,
    );
    await tester.pumpAndSettle();

    // The projection only knows the civil date. Today must apply the same
    // clock rule as Todo, so this row is overdue and 今天截止 is empty.
    expect(find.text('Early timed'), findsOneWidget);
    expect(
      find.text('Nothing is due today. Blank space is part of today.'),
      findsOneWidget,
    );
  });

  test('a quick-add link keeps every composer field it carries', () {
    final location = widgetDeepLinkLocation(
      Uri.parse(
        'dayspark://quick-add?type=todo&date=2026-12-08'
        '&summary=Buy+milk&due=2026-12-08&calendarId=3',
      ),
    );
    expect(location, isNotNull);
    final query = Uri.parse(location!).queryParameters;
    expect(query['type'], 'todo');
    expect(query['date'], '2026-12-08');
    expect(query['summary'], 'Buy milk');
    expect(query['due'], '2026-12-08');
    expect(query['calendarId'], '3');
  });

  test('a todo widget link keeps its occurrence identity', () {
    final location = widgetDeepLinkLocation(
      Uri.parse(
        'dayspark://open/todo?id=42&occurrence=2026-12-06T21%3A00%3A00.000',
      ),
    );
    expect(location, isNotNull);
    final uri = Uri.parse(location!);
    expect(uri.path, '/todo/detail');
    expect(uri.queryParameters['id'], '42');
    expect(uri.queryParameters['occurrence'], '2026-12-06T21:00:00.000');
  });

  test('a new-todo widget path keeps its fields and rejects a bad date', () {
    final location = widgetDeepLinkLocation(
      Uri.parse(
        'dayspark://open/new-todo?date=2026-12-08&summary=Call&calendarId=2',
      ),
    );
    final query = Uri.parse(location!).queryParameters;
    expect(query['type'], 'todo');
    expect(query['summary'], 'Call');
    expect(query['calendarId'], '2');
    expect(query['date'], '2026-12-08');

    final bad = widgetDeepLinkLocation(
      Uri.parse('dayspark://open/new-todo?date=12/08/2026'),
    );
    expect(Uri.parse(bad!).queryParameters.containsKey('date'), isFalse);
  });

  r9TestWidgets('a second deep link lands while the app is running', (
    tester,
  ) async {
    final db = await pumpR9App(
      tester,
      desktop: true,
      initialQuery: const {'tab': '0'},
    );

    await updateR9Query(
      tester,
      db,
      const {'open': 'settings', 'section': 'tags'},
    );
    expect(find.text('全部标签'), findsOneWidget);

    // A third link replaces the second instead of stacking another shell.
    await updateR9Query(tester, db, const {'tab': '2', 'view': 'all'});
    expect(find.text('全部标签'), findsNothing);
    expect(find.byType(TodoPage), findsOneWidget);
  });

  r9TestWidgets('an occurrence detail names skip and series delete truthfully', (
    tester,
  ) async {
    final db = await pumpR9App(
      tester,
      locale: const Locale('en'),
      desktop: true,
      initialQuery: const {'tab': '2'},
    );
    final start = today().add(const Duration(hours: 9));
    final id = await seedRecurringTodo(db, summary: 'Stand-up', start: start);
    final todo = await (db.select(
      db.todos,
    )..where((t) => t.id.equals(id))).getSingle();
    final occurrence = expandTodoOccurrences(
      todo,
      startInclusive: today(),
      endExclusive: today().add(const Duration(days: 1)),
    ).occurrences.single;

    await updateR9Query(tester, db, {
      'tab': '2',
      'open': 'todo',
      'id': '$id',
      'occurrence': occurrence.occurrenceId,
    }, locale: const Locale('en'));
    await tester.pumpAndSettle();

    // The 400px English pane must not overflow: the scope pill moves to its
    // own line below 420px so the footer actions keep their row.
    expect(tester.takeException(), isNull);
    expect(find.textContaining('Completion only affects'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.more_horiz).last);
    await tester.pumpAndSettle();
    expect(find.text('Skip this occurrence'), findsOneWidget);
    expect(find.text('Delete whole series'), findsOneWidget);

    await tester.tap(find.text('Skip this occurrence').last);
    await tester.pumpAndSettle();
    final states = await db.select(db.taskInstanceStates).get();
    expect(states.single.status, 'skipped');
    // Skipping the instance leaves the series intact.
    final series = await (db.select(
      db.todos,
    )..where((t) => t.id.equals(id))).getSingle();
    expect(series.deletedAt, isNull);
  });

  r9TestWidgets('a series detail offers no skip action', (tester) async {
    final db = await pumpR9App(
      tester,
      locale: const Locale('en'),
      desktop: true,
      initialQuery: const {'tab': '2'},
    );
    final id = await seedRecurringTodo(
      db,
      summary: 'Monthly report',
      start: today().add(const Duration(days: 1, hours: 9)),
    );

    await updateR9Query(tester, db, {
      'tab': '2',
      'open': 'todo',
      'id': '$id',
    }, locale: const Locale('en'));
    await tester.pumpAndSettle();

    // A series entry has no single instance to skip and no single completion
    // state; its primary asks which instance instead.
    expect(find.text('Choose occurrence'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.more_horiz).last);
    await tester.pumpAndSettle();
    expect(find.text('Skip this occurrence'), findsNothing);
    expect(find.text('Delete whole series'), findsOneWidget);
  });
}
