import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dayspark/data/local/database/app_database.dart';
import 'package:dayspark/domain/providers/calendar_view_provider.dart';
import 'package:dayspark/ui/widgets/calendar/view_switcher.dart';
import 'package:dayspark/domain/providers/database_provider.dart';
import 'package:dayspark/l10n/app_localizations.dart';
import 'package:dayspark/ui/pages/calendar/a2_calendar_page.dart';
import 'package:dayspark/ui/pages/calendar/planning_panel.dart';
import 'package:dayspark/ui/pages/todo/a2_composer.dart';

Widget _app(AppDatabase db) => ProviderScope(
  overrides: [databaseProvider.overrideWithValue(db)],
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
      body: A2CalendarPage(
        events: const [],
        allocations: const [],
        deadlines: const [],
      ),
    ),
  ),
);

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 25; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(milliseconds: 20));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late int calendarId;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase.forTesting(NativeDatabase.memory());
    calendarId = (await db.select(db.calendars).get()).single.id;
  });

  tearDown(() async {
    await db.close();
  });

  testWidgets('at 1440 the right rail is shared by Planning and Inspector', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    Widget page({Widget? detail}) => ProviderScope(
      overrides: [databaseProvider.overrideWithValue(db)],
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
          body: A2CalendarPage(
            events: const [],
            allocations: const [],
            deadlines: const [],
            detail: detail,
          ),
        ),
      ),
    );

    await tester.pumpWidget(page(detail: const Text('INSPECTOR')));
    await _settle(tester);
    // The selected object wins the rail; Planning is not squeezed beside it.
    expect(find.text('INSPECTOR'), findsOneWidget);
    expect(find.byType(CalendarPlanningPanel), findsNothing);

    await tester.pumpWidget(page());
    await _settle(tester);
    expect(find.text('INSPECTOR'), findsNothing);
    expect(find.byType(CalendarPlanningPanel), findsOneWidget);

    await _unmount(tester);
  });

  test('planning sorts by the four buckets, then priority', () {
    final now = DateTime(2026, 11, 15, 10);
    Todo todo(int id, String title, {DateTime? due, int priority = 0}) => Todo(
      id: id,
      calendarId: 1,
      summary: title,
      priority: priority,
      status: 'NEEDS-ACTION',
      dueDate: due,
      sortOrder: 0,
      recurrenceRevision: 0,
      percentComplete: 0,
      createdAt: now,
      updatedAt: now,
      serverRev: 0,
    );
    final sorted = CalendarPlanningPanel.sortForDisplay([
      todo(1, 'no due', priority: 0),
      todo(2, 'later', due: DateTime(2026, 11, 20), priority: 0),
      todo(3, 'overdue low', due: DateTime(2026, 11, 10), priority: 9),
      todo(4, 'overdue high', due: DateTime(2026, 11, 9), priority: 1),
      todo(5, 'due today', due: DateTime(2026, 11, 15), priority: 5),
    ], now);
    expect(
      [for (final row in sorted) row.summary],
      ['overdue high', 'overdue low', 'due today', 'later', 'no due'],
    );
  });

  testWidgets('the planning rail is resident from 1180 and absent below', (
    tester,
  ) async {
    await db
        .into(db.todos)
        .insert(
          TodosCompanion.insert(calendarId: calendarId, summary: 'Plan me'),
        );

    tester.view.physicalSize = const Size(1300, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(db));
    await _settle(tester);

    expect(
      find.byKey(const ValueKey('calendar-planning-list')),
      findsOneWidget,
    );
    expect(find.text('Plan me'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('calendar-planning-open')),
      findsNothing,
      reason: 'a resident rail needs no drawer button',
    );
    await _unmount(tester);

    // 1000–1179: no rail, but the head offers the same panel as an overlay.
    tester.view.physicalSize = const Size(1080, 800);
    await tester.pumpWidget(_app(db));
    await _settle(tester);
    expect(find.byKey(const ValueKey('calendar-planning-list')), findsNothing);
    final open = find.byKey(const ValueKey('calendar-planning-open'));
    expect(open, findsOneWidget);

    await tester.tap(open);
    await _settle(tester);
    expect(
      find.byKey(const ValueKey('calendar-planning-list')),
      findsOneWidget,
    );
    await _unmount(tester);
  });

  testWidgets('the planning row schedules through the composer', (
    tester,
  ) async {
    final id = await db
        .into(db.todos)
        .insert(
          TodosCompanion.insert(calendarId: calendarId, summary: 'Plan me'),
        );
    tester.view.physicalSize = const Size(1300, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(db));
    await _settle(tester);

    await tester.tap(find.byKey(ValueKey('planning-schedule-$id')));
    await _settle(tester);

    // Existing-todo mode: the title is locked and create-only rows are gone.
    expect(find.byType(A2ComposerSheet), findsOneWidget);
    expect(find.byKey(const ValueKey('a2-composer-title')), findsNothing);
    await _unmount(tester);
  });

  testWidgets('a completed todo never enters planning', (tester) async {
    await db
        .into(db.todos)
        .insert(
          TodosCompanion.insert(
            calendarId: calendarId,
            summary: 'Done already',
            status: const Value('COMPLETED'),
          ),
        );
    tester.view.physicalSize = const Size(1300, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(db));
    await _settle(tester);
    expect(find.text('Done already'), findsNothing);
    await _unmount(tester);
  });

  testWidgets('an allocated todo leaves planning', (tester) async {
    final id = await db
        .into(db.todos)
        .insert(
          TodosCompanion.insert(
            calendarId: calendarId,
            summary: 'Already planned',
          ),
        );
    await db
        .into(db.taskAllocations)
        .insert(
          TaskAllocationsCompanion.insert(
            todoId: Value(id),
            startAt: DateTime(2026, 11, 15, 9),
            endAt: DateTime(2026, 11, 15, 10),
          ),
        );
    tester.view.physicalSize = const Size(1300, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(db));
    await _settle(tester);
    expect(find.text('Already planned'), findsNothing);
    await _unmount(tester);
  });

  testWidgets('the month grid keeps browse-date and day-view apart', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1300, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(db));
    await _settle(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(A2CalendarPage)),
    );
    // Month is the view that owns the Agenda; the default view is restored
    // from preferences and may be Week.
    await tester.tap(find.text('Month'));
    await _settle(tester);
    expect(container.read(calendarViewModeProvider), CalendarViewMode.month);
    expect(find.byKey(const ValueKey('calendar-agenda-list')), findsNothing);
    expect(
      find.text(
        'Nothing planned for this day. Clicking a date only '
        'updates this summary; open Day view or double-click a cell for the '
        'time grid.',
      ),
      findsOneWidget,
    );
    await _unmount(tester);
  });
}
