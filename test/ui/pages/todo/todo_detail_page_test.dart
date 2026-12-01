import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:dayspark/data/local/database/app_database.dart';
import 'package:dayspark/domain/providers/database_provider.dart';
import 'package:dayspark/domain/records/record_scope.dart';
import 'package:dayspark/domain/records/writers/todo_writer.dart';
import 'package:dayspark/l10n/app_localizations.dart';
import 'package:dayspark/ui/design/ds.dart';
import 'package:dayspark/ui/pages/todo/todo_detail_page.dart';
import 'package:dayspark/ui/pages/todo/todo_form_page.dart';
import 'package:dayspark_recurrence/dayspark_recurrence.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

/// "Look at this" and "change this" are the same gesture: the detail surface
/// is editable in place, and no second page is needed to save a change.
Widget _app(AppDatabase db, Todo todo, {String? occurrenceId}) {
  final router = GoRouter(
    initialLocation: '/todo/detail',
    routes: [
      GoRoute(path: '/', builder: (_, __) => const Scaffold()),
      GoRoute(
        path: '/todo/detail',
        builder: (_, __) =>
            TodoDetailPage(todo: todo, occurrenceId: occurrenceId),
      ),
    ],
  );
  return ProviderScope(
    overrides: [databaseProvider.overrideWithValue(db)],
    child: MaterialApp.router(
      routerConfig: router,
      localizationsDelegates: const [
        ...AppLocalizations.localizationsDelegates,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('en'),
    ),
  );
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(milliseconds: 20));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(tzdata.initializeTimeZones);

  late AppDatabase db;
  late Todo todo;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    final calendarId = await db
        .into(db.calendars)
        .insert(CalendarsCompanion.insert(name: 'Test'));
    final due = DateTime(2026, 10, 24, 18);
    final id = await db
        .into(db.todos)
        .insert(
          TodosCompanion.insert(
            calendarId: calendarId,
            summary: 'Write the report',
            dueDate: Value(due),
          ),
        );
    todo = await (db.select(
      db.todos,
    )..where((row) => row.id.equals(id))).getSingle();
  });

  tearDown(() async {
    await db.close();
  });

  testWidgets('reminders can be added, edited and removed in detail', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(db, todo));
    await _settle(tester);

    await tester.ensureVisible(find.text('Add Reminder'));
    await tester.tap(find.text('Add Reminder'));
    await _settle(tester);
    await tester.tap(find.text('15 min before'));
    await _settle(tester);
    var reminders = await db.select(db.reminders).get();
    expect(reminders.single.triggerTime, DateTime(2026, 10, 24, 17, 45));

    await tester.tap(find.text('15 min before'));
    await _settle(tester);
    await tester.tap(find.text('1 h before'));
    await _settle(tester);
    reminders = await db.select(db.reminders).get();
    expect(reminders.single.triggerTime, DateTime(2026, 10, 24, 17));
    expect(find.text('1 h before'), findsOneWidget);

    await tester.tap(find.byTooltip('Remove reminder'));
    await _settle(tester);
    expect(await db.select(db.reminders).get(), isEmpty);
    // §21.2: the removal is reversible; Undo puts the same trigger back.
    expect(find.text('Undo'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await _settle(tester);
    final restored = await db.select(db.reminders).get();
    expect(restored, hasLength(1));
    expect(restored.single.triggerTime, DateTime(2026, 10, 24, 17));
    await _unmount(tester);
  });

  testWidgets('detail follows time → reminder → organize → content order', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 2200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(db, todo));
    await _settle(tester);

    double y(String label) => tester.getTopLeft(find.text(label).first).dy;
    expect(y('Time'), lessThan(y('Reminders')));
    expect(y('Reminders'), lessThan(y('Organize')));
    expect(y('Organize'), lessThan(y('Content')));

    await tester.ensureVisible(find.text('Add subtask'));
    await tester.tap(find.text('Add subtask'));
    await _settle(tester);
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      'First step',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Add'));
    await _settle(tester);

    expect(find.text('First step'), findsOneWidget);
    final subtasks = await (db.select(
      db.todos,
    )..where((row) => row.parentId.equals(todo.id))).get();
    expect(subtasks.single.summary, 'First step');
    await _unmount(tester);
  });

  testWidgets('detail is editable where it is read', (tester) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(db, todo));
    await _settle(tester);

    expect(find.text('Write the report'), findsWidgets);
    expect(
      find.byKey(const ValueKey('todo-detail-title')),
      findsOneWidget,
      reason: 'the title is a field, not a label',
    );
    expect(find.widgetWithText(TextButton, 'Edit'), findsNothing);
    // R9.1 §11.4: the footer is 完成 + 安排, with the rare destructive verb
    // tucked behind ⋯ — no second form route, and no confirm sheet.
    expect(find.text('Schedule'), findsOneWidget);
    expect(find.byKey(const ValueKey('todo-detail-more')), findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('editing the title writes through without a second page', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(db, todo));
    await _settle(tester);
    expect(find.byType(TodoFormPage), findsNothing);

    await tester.enterText(
      find.byKey(const ValueKey('todo-detail-title')),
      'Write the final report',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await _settle(tester);

    final rows = await db.select(db.todos).get();
    expect(rows.single.summary, 'Write the final report');
    expect(find.byType(TodoFormPage), findsNothing);
    await _unmount(tester);
  });

  testWidgets('an occurrence opens scoped to this one and completes it', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    // A recurring series needs its full recurrence projection, not a bare
    // RRULE string: anchor source/value, time zone and rule are written as
    // one RecurrenceSpec (the writer is the only supported entry point).
    final spec = RecurrenceSpec.parse(
      anchor: RecurrenceAnchor(
        source: RecurrenceAnchorSource.due,
        value: LocalDate(2026, 10, 24),
      ),
      timeZone: 'UTC',
      rrule: 'FREQ=WEEKLY;BYDAY=SA',
    );
    final recurringId = await RecordScope.run(
      db,
      (tx) => TodoWriter.create(
        db,
        tx,
        TodosCompanion.insert(
          calendarId: todo.calendarId,
          summary: 'Write the report',
          dueDate: Value(DateTime(2026, 10, 24, 18)),
          rrule: Value(spec.rule.canonical),
        ),
        recurrenceSpec: spec,
      ),
    );
    final recurring = await (db.select(
      db.todos,
    )..where((row) => row.id.equals(recurringId))).getSingle();
    const occurrenceId = 'v2:DATE:2026-10-24';

    await tester.pumpWidget(
      _app(db, recurring, occurrenceId: occurrenceId),
    );
    await _settle(tester);

    // §13.1: the occurrence names its scope in natural language, and the
    // series-owned title is locked until the user switches.
    expect(find.text('View series'), findsOneWidget);
    final title = tester.widget<TextField>(
      find.byKey(const ValueKey('todo-detail-title')),
    );
    expect(title.readOnly, isTrue);

    await tester.tap(find.byType(DsCheck).first);
    await _settle(tester);

    // Only this occurrence is completed; the series row stays open.
    final instance = await (db.select(db.taskInstanceStates)).getSingle();
    expect(instance.occurrenceId, occurrenceId);
    expect(instance.status, 'completed');
    expect(instance.completedAt, isNotNull);
    final parent = await (db.select(db.todos)
          ..where((row) => row.id.equals(recurringId)))
        .getSingle();
    expect(parent.status, 'NEEDS-ACTION');
    await _unmount(tester);
  });
}
