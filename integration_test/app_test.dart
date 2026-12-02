import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dayspark/core/router/app_router.dart';
import 'package:dayspark/data/local/database/app_database.dart';
import 'package:dayspark/domain/providers/database_provider.dart';
import 'package:dayspark/domain/providers/home_widget_provider.dart';
import 'package:dayspark/main.dart' show DaySparkApp;
import 'package:dayspark/ui/design/a2.dart';
import 'package:dayspark/ui/pages/event/event_form_page.dart';
import 'package:dayspark/ui/pages/todo/a2_composer.dart';
import 'package:dayspark/ui/widgets/date/a2_near_date_strip.dart';

/// Real-app flows: the shipped [DaySparkApp], router, providers and database
/// run inside the native integration harness. Each test answers one question
/// and asserts the result the user can observe, not just that a widget exists.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;

  setUp(() async {
    SharedPreferences.setMockInitialValues({'app_locale': 'en'});
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  Future<int> seedCalendar() =>
      db.into(db.calendars).insert(CalendarsCompanion.insert(name: 'Personal'));

  Future<int> seedTodo(int calendarId, String summary, {DateTime? dueDate}) =>
      db
          .into(db.todos)
          .insert(
            TodosCompanion.insert(
              calendarId: calendarId,
              summary: summary,
              dueDate: Value(dueDate),
            ),
          );

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> launch(
    WidgetTester tester, {
    Size size = const Size(800, 600),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    AppRouter.router.go('/');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          homeWidgetAutoRefreshProvider.overrideWith((ref) {}),
          updateHomeWidgetProvider.overrideWith((ref) => () async {}),
        ],
        child: const DaySparkApp(),
      ),
    );
    await settle(tester);
  }

  Future<void> openTasks(WidgetTester tester) async {
    if (find.text('DaySpark').evaluate().isNotEmpty) {
      await tester.tap(find.text('Tasks').first);
      await settle(tester);
      return;
    }
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('mobile-tab-bar')),
        matching: find.text('Tasks'),
      ),
    );
    await settle(tester);
  }

  /// The Todo header title is the mode menu; the design draws no switcher.
  Future<void> showView(WidgetTester tester, String label) async {
    await tester.tap(find.byKey(const ValueKey('todos-mode-switch')));
    await settle(tester);
    await tester.tap(find.text(label).last);
    await settle(tester);
  }

  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('flow: capture on Today writes a bare todo', (tester) async {
    await seedCalendar();
    expect(await db.select(db.todos).get(), isEmpty);

    await launch(tester);

    // §6.1: creation on Today is the one bottom composer. The old capture
    // field wrote a bare todo behind the composer's back; the bar only opens
    // the draft, and saving is an explicit action.
    await tester.tap(find.byKey(const ValueKey('today-composer-bar')));
    await settle(tester);

    final field = find.byKey(const ValueKey('a2-composer-title'));
    expect(field, findsOneWidget);
    expect(find.text('Book the flights'), findsNothing);

    await tester.enterText(field, 'Book the flights');
    await tester.pump();
    await tester.tap(find.text('Save to Unplanned'));
    await settle(tester);

    final rows = await db.select(db.todos).get();
    expect(rows, hasLength(1));
    expect(rows.single.summary, 'Book the flights');
    expect(
      rows.single.dueDate,
      isNull,
      reason: 'capture is not a deadline, and Today never invents one',
    );
    expect(await db.select(db.taskAllocations).get(), isEmpty);
    // §7.3: Today does not grow a full Unplanned shelf. A bare capture is
    // reachable through the weak entry, not inserted into the timeline as if
    // it had a time.
    expect(find.text('Book the flights'), findsNothing);
    final unplannedEntry = find.byKey(const ValueKey('today-unplanned-entry'));
    expect(unplannedEntry, findsOneWidget);
    await tester.tap(unplannedEntry);
    await settle(tester);
    expect(find.text('Book the flights'), findsWidgets);

    await unmount(tester);
  });

  testWidgets('flow: browsing a day moves the Todo list with it', (
    tester,
  ) async {
    final calendarId = await seedCalendar();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final otherDay = DateTime(
      now.year,
      now.month,
      now.day + (today.weekday == 7 ? -1 : 1),
    );
    await seedTodo(calendarId, 'Today task', dueDate: today);
    await seedTodo(calendarId, 'Other day task', dueDate: otherDay);

    await launch(tester);
    await openTasks(tester);

    // §8.1: the three modes are Unplanned / All / Due. The old "By date"
    // label is gone from every user-facing surface.
    expect(find.text('Due'), findsOneWidget);
    expect(find.text('Today task'), findsOneWidget);
    expect(find.text('Other day task'), findsNothing);

    await showView(tester, 'All');
    expect(find.text('Today task'), findsOneWidget);
    expect(find.text('Other day task'), findsOneWidget);
    // §6.1: every mode shares the one composer; only Due is attached to a
    // day, which the near-date strip is the visible proof of.
    expect(
      find.byType(A2NearDateStrip),
      findsNothing,
      reason: 'All is not attached to a day',
    );
    expect(find.byKey(const ValueKey('todo-composer-bar')), findsOneWidget);

    await showView(tester, 'Due');
    expect(find.byType(A2NearDateStrip), findsOneWidget);

    // §5.2: the strip's calendar button is the way to any distant date; the
    // pick writes the shared browse date, which is what the list reads.
    await tester.tap(find.byKey(const ValueKey('todos-date-strip-picker')));
    await settle(tester);
    await tester.tap(
      find.byKey(
        ValueKey(
          'month-day-${otherDay.year}-${otherDay.month}-${otherDay.day}',
        ),
      ),
    );
    await settle(tester);

    expect(
      find.text('Other day task'),
      findsOneWidget,
      reason: 'the list follows the picked day',
    );
    expect(find.text('Today task'), findsNothing);

    await unmount(tester);
  });

  testWidgets('flow: closing the composer keeps the draft until discard', (
    tester,
  ) async {
    await seedCalendar();
    await launch(tester);

    Future<void> openComposer() async {
      await tester.tap(find.byKey(const ValueKey('today-composer-bar')));
      await settle(tester);
    }

    await openComposer();
    await tester.enterText(
      find.byKey(const ValueKey('a2-composer-title')),
      'Draft a launch note',
    );
    await tester.pump();

    // §6.7: the barrier only hides the sheet. It does not throw the work away.
    await tester.tapAt(const Offset(8, 8));
    await settle(tester);
    expect(find.byType(A2ComposerSheet), findsNothing);

    await openComposer();
    expect(
      find.byKey(const ValueKey('a2-composer-draft-restored')),
      findsOneWidget,
    );
    final title = tester.widget<TextField>(
      find.byKey(const ValueKey('a2-composer-title')),
    );
    expect(title.controller?.text, 'Draft a launch note');

    // The one explicit way out clears it for good.
    await tester.tap(find.byKey(const ValueKey('a2-composer-discard-draft')));
    await settle(tester);
    expect(find.byType(A2ComposerSheet), findsNothing);

    await openComposer();
    expect(
      find.byKey(const ValueKey('a2-composer-draft-restored')),
      findsNothing,
    );
    final emptied = tester.widget<TextField>(
      find.byKey(const ValueKey('a2-composer-title')),
    );
    expect(emptied.controller?.text, isEmpty);

    // Back out without creating anything.
    await tester.tapAt(const Offset(8, 8));
    await settle(tester);
    await unmount(tester);
  });

  testWidgets('flow: the one event time surface writes an all-day event', (
    tester,
  ) async {
    await seedCalendar();
    await launch(tester);

    await tester.tap(find.byKey(const ValueKey('today-composer-bar')));
    await settle(tester);

    // §5.7: the composer offers one Event Time surface, not two pickers.
    await tester.tap(find.text('Events').last);
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('a2-composer-event-time')));
    await settle(tester);
    await tester.tap(find.byType(Switch));
    await settle(tester);
    await tester.tap(find.text('Apply'));
    await settle(tester);

    await tester.enterText(
      find.byKey(const ValueKey('a2-composer-title')),
      'Company offsite',
    );
    await tester.pump();
    await tester.tap(
      find.descendant(
        of: find.byType(A2ComposerSheet),
        matching: find.byType(FilledButton),
      ),
    );
    await settle(tester);

    // Read the row back from the database the shipped app just wrote.
    final event = (await db.select(db.events).get()).single;
    expect(event.summary, 'Company offsite');
    expect(event.isAllDay, isTrue);
    expect(event.startDt.hour, 0);
    expect(event.endDt.hour, 0);
    expect(event.endDt.isAfter(event.startDt), isTrue);
    expect(await db.select(db.todos).get(), isEmpty);

    await unmount(tester);
  });

  testWidgets('flow: an event created from the calendar form reads back its '
      'one time range', (tester) async {
    await seedCalendar();
    await launch(tester, size: const Size(390, 844));

    // Calendar's "+" opens the create form in the browsed day's context.
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('mobile-tab-bar')),
        matching: find.text('Calendar'),
      ),
    );
    await settle(tester);
    // The month grid is the one view with the create FAB; the default view is
    // week, so switch the way a reader does before creating.
    await tester.tap(find.byKey(const ValueKey('calendar-view-menu')));
    await settle(tester);
    await tester.tap(find.text('Month').last);
    await settle(tester);
    await tester.tap(find.byType(A2Fab));
    await settle(tester);
    expect(find.byType(EventFormPage), findsOneWidget);

    // The first field on the form is the title.
    await tester.enterText(find.byType(TextField).first, 'Design review');
    await tester.pump();

    // §5.7: start, end and All-day are edited in the one Event Time surface.
    await tester.tap(find.byKey(const ValueKey('event-form-time')));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('event-time-all-day')));
    await settle(tester);
    await tester.tap(find.text('Apply'));
    await settle(tester);
    expect(find.byKey(const ValueKey('event-form-time')), findsOneWidget);

    await tester.tap(find.text('Save'));
    await settle(tester);

    // Read the row back from the database the shipped app just wrote.
    final event = (await db.select(db.events).get()).single;
    expect(event.summary, 'Design review');
    expect(event.isAllDay, isTrue);
    expect(event.startDt.hour, 0);
    expect(event.startDt.minute, 0);
    expect(event.endDt.hour, 0);
    expect(event.endDt.isAfter(event.startDt), isTrue);
    expect(await db.select(db.todos).get(), isEmpty);

    await unmount(tester);
  });

  testWidgets('flow: wide desktop keeps the list beside the detail', (
    tester,
  ) async {
    final calendarId = await seedCalendar();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final firstId = await seedTodo(calendarId, 'First task', dueDate: today);
    final secondId = await seedTodo(calendarId, 'Second task', dueDate: today);

    await launch(tester, size: const Size(1440, 1000));
    await openTasks(tester);

    expect(
      MediaQuery.sizeOf(tester.element(find.text('DaySpark'))).width,
      1440,
      reason: 'the window really is as wide as the test asked for',
    );
    // The rows have no per-todo key of their own; the title is what the user
    // reads, so it is what the flow follows.
    final firstRow = find.widgetWithText(A2Row, 'First task');
    final secondRow = find.widgetWithText(A2Row, 'Second task');
    expect(firstRow, findsOneWidget);
    expect(secondRow, findsOneWidget);

    await tester.tap(firstRow);
    await settle(tester);

    // The pane key carries the occurrence suffix (empty for a one-off
    // todo), so identity is (todo, occurrence), not just the row id.
    final firstPane = find.byKey(ValueKey('pane-todo-$firstId-'));
    expect(firstPane, findsOneWidget);
    expect(
      tester.getTopLeft(firstPane).dx,
      greaterThan(tester.getTopLeft(firstRow).dx),
    );
    expect(
      find.descendant(of: firstPane, matching: find.text('First task')),
      findsOneWidget,
    );
    expect(firstRow, findsOneWidget, reason: 'the list stays beside detail');
    expect(secondRow, findsOneWidget);

    await tester.tap(secondRow);
    await settle(tester);

    expect(find.byKey(ValueKey('pane-todo-$firstId-')), findsNothing);
    final secondPane = find.byKey(ValueKey('pane-todo-$secondId-'));
    expect(secondPane, findsOneWidget);
    expect(
      find.descendant(of: secondPane, matching: find.text('Second task')),
      findsOneWidget,
    );
    expect(firstRow, findsOneWidget, reason: 'the list is still the same list');
    expect(secondRow, findsOneWidget);

    await unmount(tester);
  });
}
