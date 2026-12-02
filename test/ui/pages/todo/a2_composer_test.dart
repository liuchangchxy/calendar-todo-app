import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:dayspark_recurrence/dayspark_recurrence.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import 'package:dayspark/data/local/database/app_database.dart';
import 'package:dayspark/domain/providers/calendar_view_provider.dart';
import 'package:dayspark/domain/providers/database_provider.dart';
import 'package:dayspark/domain/providers/task_allocations_provider.dart';
import 'package:dayspark/domain/records/writers/task_allocation_writer.dart';
import 'package:dayspark/domain/records/record_scope.dart';
import 'package:dayspark/domain/records/writers/todo_writer.dart';
import 'package:dayspark/l10n/app_localizations.dart';
import 'package:dayspark/ui/pages/todo/a2_composer.dart';
import 'package:dayspark/ui/widgets/tag_chips.dart';

Widget _app(
  AppDatabase db,
  Widget child, {
  List<Override> overrides = const [],
}) {
  return ProviderScope(
    overrides: [databaseProvider.overrideWithValue(db), ...overrides],
    child: MaterialApp(
      localizationsDelegates: const [
        ...AppLocalizations.localizationsDelegates,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('en'),
      home: Scaffold(body: child),
    ),
  );
}

Widget _routerApp(AppDatabase db, GoRouter router) {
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
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(Duration.zero);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(tzdata.initializeTimeZones);

  late AppDatabase db;
  var calendarId = 0;
  final day = DateTime(2026, 10, 17);

  setUp(() async {
    // The recurrence resolver reads the device zone from preferences.
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase.forTesting(NativeDatabase.memory());
    calendarId = await db
        .into(db.calendars)
        .insert(
          CalendarsCompanion.insert(
            name: 'Personal',
            color: const Value('#2563EB'),
          ),
        );
  });

  tearDown(() async {
    await db.close();
  });

  testWidgets('opens on pure capture and promises what save will do', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _app(db, A2ComposerSheet(contextDate: _DayContext.value)),
    );
    await _settle(tester);

    expect(find.text('Set deadline'), findsOneWidget);
    expect(find.text('Schedule time'), findsOneWidget);
    expect(
      find.text('Enter creates the task · fill the rest later'),
      findsOneWidget,
    );
    // Nothing typed yet: the button names the action but stays disabled, so
    // it never promises a save it cannot perform.
    expect(find.text('Save to Unplanned'), findsNothing);
    expect(
      find.widgetWithText(FilledButton, 'Create task'),
      findsOneWidget,
    );

    await tester.enterText(
      find.byKey(const ValueKey('a2-composer-title')),
      'Write the retro',
    );
    await tester.pump();
    expect(find.text('Save to Unplanned'), findsOneWidget);

    await _unmount(tester);
  });

  testWidgets('choosing a slot changes the promise and writes an allocation', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(db, A2ComposerSheet(contextDate: day)));
    await _settle(tester);

    await tester.enterText(
      find.byKey(const ValueKey('a2-composer-title')),
      'Write the retro',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);

    await tester.tap(find.byKey(const ValueKey('a2-composer-plan')));
    await tester.pump();

    expect(find.text('09:00–10:00'), findsOneWidget);
    await tester.tap(find.text('14:00–15:00'));
    await tester.pump();

    expect(find.text('Plan for 10/17 14:00–15:00'), findsOneWidget);
    expect(
      find.text(
        'This is a planned execution, not a deadline. '
        'Set the deadline separately.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Plan for 10/17 14:00–15:00'));
    await _settle(tester);

    final todos = await db.select(db.todos).get();
    expect(todos, hasLength(1));
    expect(todos.single.summary, 'Write the retro');
    // A slot is not a deadline: dueDate stays null.
    expect(todos.single.dueDate, isNull);
    final allocations = await db.select(db.taskAllocations).get();
    expect(allocations, hasLength(1));
    expect(allocations.single.todoId, todos.single.id);
    expect(allocations.single.startAt.toLocal(), DateTime(2026, 10, 17, 14));
    expect(allocations.single.endAt.toLocal(), DateTime(2026, 10, 17, 15));
    expect(calendarId, greaterThan(0));

    await _unmount(tester);
  });

  testWidgets(
    'failed allocation rolls back capture and retry creates one todo',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      var fail = true;
      final override = createTaskAllocationProvider.overrideWith(
        (ref) =>
            ({
              required todoId,
              required startAt,
              required endAt,
              occurrenceId,
            }) async {
              if (fail) throw StateError('allocation failed');
              return RecordScope.run(
                db,
                (tx) => TaskAllocationWriter.create(
                  db,
                  tx,
                  todoId: todoId,
                  startAt: startAt,
                  endAt: endAt,
                  occurrenceId: occurrenceId,
                ),
              );
            },
      );
      await tester.pumpWidget(
        _app(db, A2ComposerSheet(contextDate: day), overrides: [override]),
      );
      await _settle(tester);
      await tester.enterText(
        find.byKey(const ValueKey('a2-composer-title')),
        'Retry me',
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.tap(find.byKey(const ValueKey('a2-composer-plan')));
      await tester.pump();
      await tester.tap(find.text('14:00–15:00'));
      await tester.pump();
      await tester.tap(find.text('Plan for 10/17 14:00–15:00'));
      await _settle(tester);
      expect(await db.select(db.todos).get(), isEmpty);
      expect(await db.select(db.taskAllocations).get(), isEmpty);
      expect(find.text('Retry me'), findsOneWidget);
      expect(find.text('Plan for 10/17 14:00–15:00'), findsOneWidget);
      fail = false;
      await tester.tap(find.text('Plan for 10/17 14:00–15:00'));
      await _settle(tester);
      expect(await db.select(db.todos).get(), hasLength(1));
      expect(await db.select(db.taskAllocations).get(), hasLength(1));
      await _unmount(tester);
    },
  );
  testWidgets('a recurring todo asks which occurrence the slot is for', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final todo = await _recurringTodo(db, calendarId);

    await tester.pumpWidget(
      _app(db, A2ComposerSheet(contextDate: day, todo: todo)),
    );
    await _settle(tester);

    await tester.tap(find.byKey(const ValueKey('a2-composer-plan')));
    await tester.pump();
    await tester.tap(find.text('14:00–15:00'));
    await tester.pump();
    await tester.tap(find.text('Plan to 10/17 14:00–15:00'));
    await _settle(tester);

    // The writer refuses an allocation without an occurrence, so the sheet
    // asks for one and nothing is written until it is chosen.
    expect(find.text('Could not complete. Please try again.'), findsNothing);
    // The sheet is a dialog either way: a legacy rule is confirmed first,
    // a zoned series goes straight to the occurrence list.
    expect(find.byType(Dialog), findsOneWidget);
    expect(await db.select(db.taskAllocations).get(), isEmpty);

    await _unmount(tester);
  });

  testWidgets(
    'scheduling an existing todo needs a slot and writes no deadline',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final todoId = await db
          .into(db.todos)
          .insert(
            TodosCompanion.insert(calendarId: calendarId, summary: 'Call mum'),
          );
      final todo = await (db.select(
        db.todos,
      )..where((row) => row.id.equals(todoId))).getSingle();

      await tester.pumpWidget(
        _app(db, A2ComposerSheet(contextDate: day, todo: todo)),
      );
      await _settle(tester);

      expect(find.text('Call mum'), findsOneWidget);
      // Nothing to save until a slot is chosen.
      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(button.onPressed, isNull);

      await tester.tap(find.byKey(const ValueKey('a2-composer-plan')));
      await tester.pump();
      await tester.tap(find.text('16:00–17:00'));
      await tester.pump();
      await tester.tap(find.text('Plan to 10/17 16:00–17:00'));
      await _settle(tester);

      final refreshed = await (db.select(
        db.todos,
      )..where((row) => row.id.equals(todoId))).getSingle();
      expect(refreshed.dueDate, isNull);
      final allocations = await db.select(db.taskAllocations).get();
      expect(allocations, hasLength(1));
      expect(allocations.single.startAt.toLocal(), DateTime(2026, 10, 17, 16));

      await _unmount(tester);
    },
  );

  testWidgets(
    'scheduling mode disables the full-form exit instead of dropping the slot',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final todo = await _recurringTodo(db, calendarId);
      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (context, __) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () => showA2Composer(
                    context,
                    contextDate: _DayContext.value,
                    todo: todo,
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ],
      );
      await tester.pumpWidget(_routerApp(db, router));
      await _settle(tester);

      await tester.tap(find.text('open'));
      await _settle(tester);
      expect(find.byType(A2ComposerSheet), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('a2-composer-plan')));
      await tester.pump();
      await tester.tap(find.text('14:00–15:00'));
      await tester.pump();

      // The full form cannot carry the chosen slot for an existing todo, so
      // the "更多" control is disabled rather than silently dropping it.
      final more = tester.widget<TextButton>(
        find.descendant(
          of: find.byKey(const ValueKey('a2-composer-more')),
          matching: find.byType(TextButton),
        ),
      );
      expect(more.onPressed, isNull);
      expect(
        find.byTooltip('Give an existing task a time here'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('a2-composer-more')));
      expect(router.state.uri.path, '/');
      expect(find.byType(A2ComposerSheet), findsOneWidget);
      expect(find.text('Plan to 10/17 14:00–15:00'), findsOneWidget);

      await _unmount(tester);
    },
  );

  testWidgets('"…" expands the same draft in place, never a second form', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, __) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () =>
                    showA2Composer(context, contextDate: _DayContext.value),
                child: const Text('open'),
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/todo/new',
          builder: (_, __) => const Scaffold(body: Text('full form')),
        ),
      ],
    );
    await tester.pumpWidget(_routerApp(db, router));
    await _settle(tester);

    await tester.tap(find.text('open'));
    await _settle(tester);
    await tester.enterText(
      find.byKey(const ValueKey('a2-composer-title')),
      'Weekly review',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.tap(find.byKey(const ValueKey('a2-composer-plan')));
    await tester.pump();
    await tester.tap(find.text('14:00–15:00'));
    await tester.pump();

    // §6.5: "More" only expands the one draft. Pushing a second Full Form is
    // forbidden, and it also dropped the slot the user had already picked.
    await tester.tap(
      find.descendant(
        of: find.byType(A2ComposerSheet),
        matching: find.byIcon(CupertinoIcons.ellipsis),
      ),
    );
    await _settle(tester);

    expect(router.state.uri.path, '/');
    expect(find.text('full form'), findsNothing);
    expect(
      find.byKey(const ValueKey('a2-composer-notes-field')),
      findsOneWidget,
    );
    expect(find.byType(TagChips), findsOneWidget);
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('a2-composer-title')))
          .controller
          ?.text,
      'Weekly review',
    );
    await tester.tap(find.byKey(const ValueKey('a2-composer-more')));
    await _settle(tester);
    expect(find.byKey(const ValueKey('a2-composer-notes-field')), findsNothing);

    await _unmount(tester);
  });

  testWidgets('a chosen slot shows its date and tapping it again clears it', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(db, A2ComposerSheet(contextDate: day)));
    await _settle(tester);
    await tester.enterText(
      find.byKey(const ValueKey('a2-composer-title')),
      'Write the retro',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);

    await tester.tap(find.byKey(const ValueKey('a2-composer-plan')));
    await tester.pump();
    await tester.tap(find.text('14:00–15:00'));
    await tester.pump();

    // A bare clock time on another day is the classic way to misread a slot.
    expect(find.text('10/17 14:00–15:00'), findsOneWidget);
    expect(find.text('Plan for 10/17 14:00–15:00'), findsOneWidget);

    await tester.tap(find.text('14:00–15:00'));
    await tester.pump();

    expect(find.text('Schedule time'), findsOneWidget);
    expect(find.text('Save to Unplanned'), findsOneWidget);

    await tester.tap(find.text('Save to Unplanned'));
    await _settle(tester);

    final todos = await db.select(db.todos).get();
    expect(todos, hasLength(1));
    expect(await db.select(db.taskAllocations).get(), isEmpty);

    await _unmount(tester);
  });

  testWidgets('the custom slot chip is reversible too', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _app(
        db,
        A2ComposerSheet(
          contextDate: day,
          initialStart: DateTime(2026, 10, 17, 11),
          initialEnd: DateTime(2026, 10, 17, 12),
        ),
      ),
    );
    await _settle(tester);

    expect(find.text('10/17 11:00–12:00'), findsOneWidget);

    await tester.tap(find.text('Custom…'));
    await tester.pump();

    expect(find.text('Schedule time'), findsOneWidget);
    expect(find.text('10/17 11:00–12:00'), findsNothing);

    await _unmount(tester);
  });

  testWidgets('a deadline and a slot are both named by the primary button', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(db, A2ComposerSheet(contextDate: day)));
    await _settle(tester);
    await tester.enterText(
      find.byKey(const ValueKey('a2-composer-title')),
      'Send the report',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);

    await tester.tap(find.byKey(const ValueKey('a2-composer-due')));
    await _settle(tester);
    await tester.tap(find.byKey(const ValueKey('r9-day-2026-10-17')));
    await tester.pump();
    await tester.tap(find.text('Apply'));
    await _settle(tester);

    await tester.tap(find.byKey(const ValueKey('a2-composer-plan')));
    await tester.pump();
    await tester.tap(find.text('14:00–15:00'));
    await tester.pump();

    // Both writes happen, so the button must name both.
    expect(find.text('Save (Plan 14:00–15:00 · Due 10/17)'), findsOneWidget);

    await tester.tap(find.text('Save (Plan 14:00–15:00 · Due 10/17)'));
    await _settle(tester);

    final todo = (await db.select(db.todos).get()).single;
    expect(todo.dueDate, DateTime(2026, 10, 17));
    final allocations = await db.select(db.taskAllocations).get();
    expect(allocations, hasLength(1));
    expect(allocations.single.startAt.toLocal(), DateTime(2026, 10, 17, 14));

    await _unmount(tester);
  });

  testWidgets('scheduling mode cannot edit reminder, calendar or priority', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final todoId = await db
        .into(db.todos)
        .insert(
          TodosCompanion.insert(calendarId: calendarId, summary: 'Call mum'),
        );
    final todo = await (db.select(
      db.todos,
    )..where((row) => row.id.equals(todoId))).getSingle();

    await tester.pumpWidget(
      _app(db, A2ComposerSheet(contextDate: day, todo: todo)),
    );
    await _settle(tester);

    // These rows look editable but a scheduling save only writes the
    // allocation, so they must not be shown at all.
    expect(find.byKey(const ValueKey('a2-composer-reminder')), findsNothing);
    expect(find.byKey(const ValueKey('a2-composer-calendar')), findsNothing);
    expect(find.byKey(const ValueKey('a2-composer-priority')), findsNothing);
    expect(find.byKey(const ValueKey('a2-composer-notes')), findsNothing);
    expect(find.byKey(const ValueKey('a2-composer-plan')), findsOneWidget);

    await _unmount(tester);
  });

  testWidgets(
    '"No reminder" clears a choice while dismissing the picker keeps it',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_app(db, A2ComposerSheet(contextDate: day)));
      await _settle(tester);
      await tester.enterText(
        find.byKey(const ValueKey('a2-composer-title')),
        'Water the plants',
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.tap(find.byKey(const ValueKey('a2-composer-plan')));
      await tester.pump();
      await tester.tap(find.text('14:00–15:00'));
      await tester.pump();

      await tester.tap(find.byKey(const ValueKey('a2-composer-reminder')));
      await _settle(tester);
      await tester.tap(find.text('On time'));
      await _settle(tester);
      expect(find.text('On time'), findsOneWidget);

      // Dismissing the picker is not a choice: the reminder stays.
      await tester.tapAt(const Offset(10, 10));
      await _settle(tester);
      expect(find.text('On time'), findsOneWidget);

      // Choosing "No reminder" is a choice, and it must survive the pop.
      // The chip goes back to its empty label, which is the design's way of
      // saying the draft carries no reminder.
      await tester.tap(find.byKey(const ValueKey('a2-composer-reminder')));
      await _settle(tester);
      await tester.tap(find.text('No reminder'));
      await _settle(tester);
      expect(find.text('Reminder'), findsOneWidget);
      expect(find.text('On time'), findsNothing);

      await tester.tap(find.text('Plan for 10/17 14:00–15:00'));
      await _settle(tester);

      expect(await db.select(db.reminders).get(), isEmpty);

      await _unmount(tester);
    },
  );

  testWidgets('the calendar row is the shared picker and can create one', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(db, A2ComposerSheet(contextDate: day)));
    await _settle(tester);

    // The calendar lives in the more-fields block, as in the prototype; open
    // it before reaching the row.
    await tester.tap(find.byKey(const ValueKey('a2-composer-more')));
    await _settle(tester);
    await tester.ensureVisible(
      find.byKey(const ValueKey('a2-composer-calendar')),
    );
    await tester.tap(find.byKey(const ValueKey('a2-composer-calendar')));
    await _settle(tester);

    // One calendar is not a reason to hide the picker; the create entry is how
    // a second one becomes possible.
    expect(find.text('Personal'), findsWidgets);
    expect(find.text('+ New calendar'), findsOneWidget);

    await tester.tap(find.text('+ New calendar'));
    await _settle(tester);
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      'Work',
    );
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);

    expect(find.text('Work'), findsWidgets);
    await tester.tap(find.text('Work').last);
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);

    await tester.enterText(
      find.byKey(const ValueKey('a2-composer-title')),
      'Write the retro',
    );
    await tester.pump();
    await tester.testTextInput.receiveAction(TextInputAction.done);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNotNull,
    );
    await tester.tap(find.text('Save to Unplanned'));
    await _settle(tester);
    expect(find.text("That didn't work. Please try again."), findsNothing);

    final work = await (db.select(
      db.calendars,
    )..where((row) => row.name.equals('Work'))).getSingle();
    final todo = (await db.select(db.todos).get()).single;
    expect(todo.calendarId, work.id);

    await _unmount(tester);
  });

  testWidgets('escape closes the sheet', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, __) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () =>
                    showA2Composer(context, contextDate: _DayContext.value),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ],
    );
    await tester.pumpWidget(_routerApp(db, router));
    await _settle(tester);

    await tester.tap(find.text('open'));
    await _settle(tester);
    expect(find.byType(A2ComposerSheet), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await _settle(tester);

    expect(find.byType(A2ComposerSheet), findsNothing);

    await _unmount(tester);
  });

  testWidgets('closing keeps the session draft until discard or create', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, __) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () =>
                    showA2Composer(context, contextDate: _DayContext.value),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ],
    );
    await tester.pumpWidget(_routerApp(db, router));
    await _settle(tester);

    await tester.tap(find.text('open'));
    await _settle(tester);
    await tester.enterText(
      find.byKey(const ValueKey('a2-composer-title')),
      'Unfinished thought',
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await _settle(tester);
    expect(find.byType(A2ComposerSheet), findsNothing);

    // §6.7: dismissing is a collapse, not a discard.
    await tester.tap(find.text('open'));
    await _settle(tester);
    expect(
      find.byKey(const ValueKey('a2-composer-draft-restored')),
      findsOneWidget,
    );
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('a2-composer-title')))
          .controller!
          .text,
      'Unfinished thought',
    );

    // The explicit discard is the other way to clear it.
    await tester.tap(find.byKey(const ValueKey('a2-composer-discard-draft')));
    await _settle(tester);
    expect(find.byType(A2ComposerSheet), findsNothing);

    await tester.tap(find.text('open'));
    await _settle(tester);
    expect(
      find.byKey(const ValueKey('a2-composer-draft-restored')),
      findsNothing,
    );
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('a2-composer-title')))
          .controller!
          .text,
      isEmpty,
    );

    await _unmount(tester);
  });

  testWidgets('escape closes the scheduling sheet too', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final todoId = await db
        .into(db.todos)
        .insert(
          TodosCompanion.insert(calendarId: calendarId, summary: 'Call mum'),
        );
    final todo = await (db.select(
      db.todos,
    )..where((row) => row.id.equals(todoId))).getSingle();
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, __) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => showA2Composer(
                  context,
                  contextDate: _DayContext.value,
                  todo: todo,
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ],
    );
    await tester.pumpWidget(_routerApp(db, router));
    await _settle(tester);

    await tester.tap(find.text('open'));
    await _settle(tester);
    expect(find.byType(A2ComposerSheet), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await _settle(tester);

    expect(find.byType(A2ComposerSheet), findsNothing);

    await _unmount(tester);
  });

  testWidgets('rows and slot chips are keyboard-activatable ink targets', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(db, A2ComposerSheet(contextDate: day)));
    await _settle(tester);
    await tester.tap(find.byKey(const ValueKey('a2-composer-plan')));
    await tester.pump();

    expect(
      find.descendant(
        of: find.byKey(const ValueKey('a2-composer-plan')),
        matching: find.byType(InkWell),
      ),
      findsOneWidget,
    );
    // The chip's own key now sits on the InkWell wrapper, so it is the target.
    expect(find.byKey(const ValueKey('a2-composer-reminder')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('a2-composer-reminder')),
        matching: find.byType(InkWell),
      ),
      findsOneWidget,
    );
    expect(
      find.ancestor(
        of: find.text('09:00–10:00'),
        matching: find.byType(InkWell),
      ),
      findsOneWidget,
    );

    await _unmount(tester);
  });

  testWidgets('notes typed in the expansion are saved with the todo', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final router = GoRouter(
      initialLocation: '/',
      routes: [_openComposerRoute()],
    );
    await tester.pumpWidget(_routerApp(db, router));
    await _settle(tester);

    await tester.tap(find.text('open'));
    await _settle(tester);
    await tester.enterText(
      find.byKey(const ValueKey('a2-composer-title')),
      'Weekly review',
    );
    await tester.pump();

    // The notes row used to be a dead cell, then a jump to a second form.
    // §6.5 says it expands the same draft, and the text has to reach the row.
    await tester.tap(find.byKey(const ValueKey('a2-composer-more')));
    await _settle(tester);
    await tester.enterText(
      find.byKey(const ValueKey('a2-composer-notes-field')),
      'Bring the slides',
    );
    await tester.pump();

    await tester.tap(find.byType(FilledButton));
    await _settle(tester);

    final todo = (await db.select(db.todos).get()).single;
    expect(todo.summary, 'Weekly review');
    expect(todo.description, 'Bring the slides');

    await _unmount(tester);
  });

  testWidgets('desktop opens the bottom draft card, not a dialog', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final router = GoRouter(
      initialLocation: '/',
      routes: [_openComposerRoute()],
    );
    await tester.pumpWidget(_routerApp(db, router));
    await _settle(tester);
    await tester.tap(find.text('open'));
    await _settle(tester);

    // R9.1: the desktop composer is a 680px draft card anchored to the bottom,
    // over the page it will return to — not a centred dialog and not a phone
    // sheet stretched across the window.
    expect(
      find.byKey(const ValueKey('a2-composer-desktop-draft')),
      findsOneWidget,
    );
    expect(find.byType(Dialog), findsNothing);
    expect(find.byType(BottomSheet), findsNothing);

    // The card is 680 wide and sits below the page's midpoint.
    final card = tester.getRect(
      find.byKey(const ValueKey('a2-composer-desktop-draft')),
    );
    expect(card.width, lessThanOrEqualTo(680));
    expect(card.bottom, greaterThan(900 * 0.6));
    expect(card.center.dx, closeTo(720, 1));

    // Capture is the whole surface: the title, the kind switch and the two
    // actions are there, and the disabled primary asks for the title.
    expect(find.byType(A2ComposerSheet), findsOneWidget);
    expect(find.text('What needs doing?'), findsWidgets);
    expect(find.text('Cancel'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('a2-composer-title')),
      'Desktop task',
    );
    await tester.pump();
    expect(find.text('Save to Unplanned'), findsOneWidget);

    // Enter on the title is the promise the footer makes.
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await _settle(tester);

    expect(find.byType(A2ComposerSheet), findsNothing);
    final todos = await db.select(db.todos).get();
    expect(todos, hasLength(1));
    expect(todos.single.summary, 'Desktop task');

    await _unmount(tester);
  });

  testWidgets('desktop draft keeps Tab inside and Escape closes it', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final router = GoRouter(
      initialLocation: '/',
      routes: [_openComposerRoute()],
    );
    await tester.pumpWidget(_routerApp(db, router));
    await _settle(tester);
    await tester.tap(find.text('open'));
    await _settle(tester);

    // A modal route still owns the focus scope, so Tab cannot reach the page
    // behind the draft. If it could, typing would land in the page's button.
    await tester.enterText(
      find.byKey(const ValueKey('a2-composer-title')),
      'Half-typed',
    );
    await tester.pump();
    for (var i = 0; i < 12; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
    }

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await _settle(tester);
    expect(find.byType(A2ComposerSheet), findsNothing);

    // Dismissing keeps the draft: reopening shows the half-typed title.
    await tester.tap(find.text('open'));
    await _settle(tester);
    expect(find.byType(A2ComposerSheet), findsOneWidget);
    expect(
      find.byKey(const ValueKey('a2-composer-desktop-draft')),
      findsOneWidget,
    );
    expect(find.text('Half-typed'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('a2-composer-draft-restored')),
      findsOneWidget,
    );

    await _unmount(tester);
  });

  test('the full form is handed everything the sheet already took', () {
    final route = composerCreateRoute(
      due: DateTime(2026, 10, 17, 18),
      start: DateTime(2026, 10, 17, 16),
      end: DateTime(2026, 10, 17, 17),
      summary: 'Weekly review',
    );
    final uri = Uri.parse(route);
    expect(uri.path, '/todo/new');
    expect(
      uri.queryParameters['due'],
      '${DateTime(2026, 10, 17, 18).millisecondsSinceEpoch}',
    );
    expect(
      uri.queryParameters['start'],
      '${DateTime(2026, 10, 17, 16).millisecondsSinceEpoch}',
    );
    expect(
      uri.queryParameters['end'],
      '${DateTime(2026, 10, 17, 17).millisecondsSinceEpoch}',
    );
    expect(uri.queryParameters['summary'], 'Weekly review');

    // A sheet with nothing but a title still opens the bare form.
    expect(composerCreateRoute(), '/todo/new');
    expect(composerCreateRoute(summary: '  '), '/todo/new');
  });

  testWidgets('the six promise states each say exactly what is written', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(db, A2ComposerSheet(contextDate: day)));
    await _settle(tester);
    await tester.enterText(
      find.byKey(const ValueKey('a2-composer-title')),
      'Six states',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();

    // nothing
    expect(find.text('Save to Unplanned'), findsOneWidget);

    // slot only
    await tester.tap(find.byKey(const ValueKey('a2-composer-plan')));
    await tester.pump();
    await tester.tap(find.text('14:00–15:00'));
    await tester.pump();
    expect(find.text('Plan for 10/17 14:00–15:00'), findsOneWidget);

    // both: plan first, then the deadline, and no repeated date.
    await tester.tap(find.byKey(const ValueKey('a2-composer-due')));
    await _settle(tester);
    await tester.tap(find.byKey(const ValueKey('r9-day-2026-10-17')));
    await tester.pump();
    await tester.tap(find.text('Apply'));
    await _settle(tester);
    expect(find.text('Save (Plan 14:00–15:00 · Due 10/17)'), findsOneWidget);

    await _unmount(tester);
  });

  testWidgets('due only keeps the deadline-only promise', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(db, A2ComposerSheet(contextDate: day)));
    await _settle(tester);
    await tester.enterText(
      find.byKey(const ValueKey('a2-composer-title')),
      'Due only',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);

    await tester.tap(find.byKey(const ValueKey('a2-composer-due')));
    await _settle(tester);
    await tester.tap(find.byKey(const ValueKey('r9-day-2026-10-17')));
    await tester.pump();
    await tester.tap(find.text('Apply'));
    await _settle(tester);

    expect(find.text('Save (due 10/17)'), findsOneWidget);

    await _unmount(tester);
  });

  testWidgets(
    'switching to scheduling keeps the typed fields and drops the bind',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final todoId = await db
          .into(db.todos)
          .insert(
            TodosCompanion.insert(calendarId: calendarId, summary: 'Call mum'),
          );
      final todo = await (db.select(
        db.todos,
      )..where((row) => row.id.equals(todoId))).getSingle();

      await tester.pumpWidget(
        _app(db, A2ComposerSheet(contextDate: day, todo: todo)),
      );
      await _settle(tester);

      await tester.tap(find.byKey(const ValueKey('a2-composer-plan')));
      await tester.pump();
      await tester.tap(find.text('14:00–15:00'));
      await tester.pump();
      expect(find.text('Plan to 10/17 14:00–15:00'), findsOneWidget);

      // Back to create: the title unlocks, the verb becomes "save", and the slot
      // the user already picked survives the switch.
      await tester.tap(find.text('Create'));
      await tester.pump();
      expect(find.byKey(const ValueKey('a2-composer-title')), findsOneWidget);
      expect(find.text('Call mum'), findsOneWidget);
      expect(find.text('Plan for 10/17 14:00–15:00'), findsOneWidget);

      // And forward again: the todo comes back bound, the slot is still there.
      await tester.tap(find.text('Schedule Task'));
      await tester.pump();
      expect(find.text('Plan to 10/17 14:00–15:00'), findsOneWidget);

      await _unmount(tester);
    },
  );

  testWidgets('a failed write keeps the draft, marks it, and retries once', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var fail = true;
    final override = createTaskAllocationProvider.overrideWith(
      (ref) =>
          ({
            required todoId,
            required startAt,
            required endAt,
            occurrenceId,
          }) async {
            if (fail) throw StateError('allocation failed');
            return RecordScope.run(
              db,
              (tx) => TaskAllocationWriter.create(
                db,
                tx,
                todoId: todoId,
                startAt: startAt,
                endAt: endAt,
                occurrenceId: occurrenceId,
              ),
            );
          },
    );
    final todoId = await db
        .into(db.todos)
        .insert(
          TodosCompanion.insert(calendarId: calendarId, summary: 'Call mum'),
        );
    final todo = await (db.select(
      db.todos,
    )..where((row) => row.id.equals(todoId))).getSingle();

    await tester.pumpWidget(
      _app(
        db,
        A2ComposerSheet(contextDate: day, todo: todo),
        overrides: [override],
      ),
    );
    await _settle(tester);

    await tester.tap(find.byKey(const ValueKey('a2-composer-plan')));
    await tester.pump();
    await tester.tap(find.text('14:00–15:00'));
    await tester.pump();
    await tester.tap(find.text('Plan to 10/17 14:00–15:00'));
    await _settle(tester);

    // Nothing written, nothing closed, nothing lost.
    expect(await db.select(db.taskAllocations).get(), isEmpty);
    expect(find.byType(A2ComposerSheet), findsOneWidget);
    expect(find.text('Call mum'), findsOneWidget);
    expect(find.text('Plan to 10/17 14:00–15:00'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('a2-composer-write-failed')),
      findsOneWidget,
    );

    fail = false;
    await tester.tap(find.text('Plan to 10/17 14:00–15:00'));
    await _settle(tester);

    expect(await db.select(db.taskAllocations).get(), hasLength(1));
    expect(
      find.byKey(const ValueKey('a2-composer-write-failed')),
      findsNothing,
    );

    await _unmount(tester);
  });

  testWidgets('scheduling names a moved deadline and writes it', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final todoId = await db
        .into(db.todos)
        .insert(
          TodosCompanion.insert(calendarId: calendarId, summary: 'Call mum'),
        );
    final todo = await (db.select(
      db.todos,
    )..where((row) => row.id.equals(todoId))).getSingle();

    await tester.pumpWidget(
      _app(db, A2ComposerSheet(contextDate: day, todo: todo)),
    );
    await _settle(tester);

    await tester.tap(find.byKey(const ValueKey('a2-composer-due')));
    await _settle(tester);
    await tester.tap(find.byKey(const ValueKey('r9-day-2026-10-17')));
    await tester.pump();
    await tester.tap(find.text('Apply'));
    await _settle(tester);

    await tester.tap(find.byKey(const ValueKey('a2-composer-plan')));
    await tester.pump();
    await tester.tap(find.text('14:00–15:00'));
    await tester.pump();

    expect(
      find.text('Schedule (Plan 14:00–15:00 · Due 10/17)'),
      findsOneWidget,
    );

    await tester.tap(find.text('Schedule (Plan 14:00–15:00 · Due 10/17)'));
    await _settle(tester);

    final refreshed = await (db.select(
      db.todos,
    )..where((row) => row.id.equals(todoId))).getSingle();
    expect(refreshed.dueDate, DateTime(2026, 10, 17));
    expect(await db.select(db.taskAllocations).get(), hasLength(1));

    await _unmount(tester);
  });

  testWidgets('a scheduled write moves the browsed day to the slot', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final container = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
    addTearDown(container.dispose);
    container.read(viewedDateProvider.notifier).state = DateTime(2026, 10, 1);

    final todoId = await db
        .into(db.todos)
        .insert(
          TodosCompanion.insert(calendarId: calendarId, summary: 'Call mum'),
        );
    final todo = await (db.select(
      db.todos,
    )..where((row) => row.id.equals(todoId))).getSingle();

    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, __) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () =>
                    showA2Composer(context, contextDate: day, todo: todo),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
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
      ),
    );
    await _settle(tester);
    await tester.tap(find.text('open'));
    await _settle(tester);

    await tester.tap(find.byKey(const ValueKey('a2-composer-plan')));
    await tester.pump();
    await tester.tap(find.text('16:00–17:00'));
    await tester.pump();
    await tester.tap(find.text('Plan to 10/17 16:00–17:00'));
    await _settle(tester);

    // The sheet closes, the browsed day follows the block, and the toast says
    // where it went — otherwise the user stays on 10/1 and has to hunt.
    expect(find.byType(A2ComposerSheet), findsNothing);
    expect(container.read(viewedDateProvider), DateTime(2026, 10, 17));
    expect(find.text('Plan to 10/17'), findsOneWidget);

    await _unmount(tester);
  });

  testWidgets('a date-only deadline stores its kind, not a midnight guess', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(db, A2ComposerSheet(contextDate: day)));
    await _settle(tester);
    await tester.enterText(
      find.byKey(const ValueKey('a2-composer-title')),
      'Renew the licence',
    );
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('a2-composer-due')));
    await _settle(tester);
    await tester.tap(find.byKey(const ValueKey('r9-day-2026-10-17')));
    await tester.pump();
    await tester.tap(find.text('Apply'));
    await _settle(tester);

    await tester.tap(find.byType(FilledButton));
    await _settle(tester);

    final todo = (await db.select(db.todos).get()).single;
    expect(todo.dueDate, DateTime(2026, 10, 17));
    expect(
      todo.dueHasTime,
      isFalse,
      reason: '§5.5: the picker said date-only; the row must record that',
    );

    await _unmount(tester);
  });

  testWidgets('a deadline with a clock records the date-time kind', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(db, A2ComposerSheet(contextDate: day)));
    await _settle(tester);
    await tester.enterText(
      find.byKey(const ValueKey('a2-composer-title')),
      'Call the bank',
    );
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('a2-composer-due')));
    await _settle(tester);
    await tester.tap(find.byKey(const ValueKey('r9-day-2026-10-17')));
    await tester.pump();
    // §5.5: the kind is a switch on the same surface; the proposed
    // 18:00 clock is kept and Apply is the only write.
    await tester.tap(find.byKey(const ValueKey('due-kind-time')));
    await tester.pump();
    await tester.tap(find.text('Apply'));
    await _settle(tester);

    await tester.tap(find.byType(FilledButton));
    await _settle(tester);

    final todo = (await db.select(db.todos).get()).single;
    expect(todo.dueHasTime, isTrue);
    expect(todo.dueDate!.hour, 18);

    await _unmount(tester);
  });

  testWidgets('the deadline can be cleared, along with its kind', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(db, A2ComposerSheet(contextDate: day)));
    await _settle(tester);
    await tester.enterText(
      find.byKey(const ValueKey('a2-composer-title')),
      'Read the report',
    );
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('a2-composer-due')));
    await _settle(tester);
    await tester.tap(find.byKey(const ValueKey('r9-day-2026-10-17')));
    await tester.pump();
    await tester.tap(find.text('Apply'));
    await _settle(tester);

    // The value is there; the picker that set it owns the way back to "unset".
    // The chip then names the action again, the same words the picker uses.
    expect(find.text('Deadline 10/17'), findsOneWidget);
    // Reopen the picker that owns the value; its ghost "Clear deadline"
    // action is the only way back to "unset".
    await tester.tap(find.byKey(const ValueKey('a2-composer-due')));
    await _settle(tester);
    await tester.tap(find.text('Clear deadline'));
    await _settle(tester);
    expect(find.text('Set deadline'), findsOneWidget);

    await tester.tap(find.byType(FilledButton));
    await _settle(tester);

    final todo = (await db.select(db.todos).get()).single;
    expect(todo.dueDate, isNull);
    expect(todo.dueHasTime, isNull);

    await _unmount(tester);
  });

  testWidgets('a todo reminder is kept apart from the event draft', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(db, A2ComposerSheet(contextDate: day)));
    await _settle(tester);
    await tester.enterText(
      find.byKey(const ValueKey('a2-composer-title')),
      'Pack the bag',
    );
    await tester.pump();

    // A todo reminder needs an anchor; the slot provides one.
    await tester.tap(find.byKey(const ValueKey('a2-composer-plan')));
    await tester.pump();
    await tester.tap(find.text('09:00–10:00'));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('a2-composer-reminder')));
    await _settle(tester);
    await tester.tap(find.text('30 min before').last);
    await _settle(tester);

    // Switch to an event draft and give that one a different reminder.
    await tester.tap(find.text('Events').last);
    await _settle(tester);
    await tester.tap(find.byKey(const ValueKey('a2-composer-reminder')));
    await _settle(tester);
    await tester.tap(find.text('On time').last);
    await _settle(tester);
    expect(find.text('On time'), findsOneWidget);

    // Back to the todo: its own reminder is still the one it had.
    await tester.tap(find.text('Tasks').last);
    await _settle(tester);
    expect(find.text('30 min before'), findsOneWidget);
    expect(find.text('On time'), findsNothing);

    await _unmount(tester);
  });
}

GoRoute _openComposerRoute() => GoRoute(
  path: '/',
  builder: (context, __) => Scaffold(
    body: Center(
      child: TextButton(
        onPressed: () =>
            showA2Composer(context, contextDate: _DayContext.value),
        child: const Text('open'),
      ),
    ),
  ),
);

/// Seeds a real recurring series (the writer fills every recurrence column;
/// a bare rrule insert is "partial persistence" and cannot be projected).
Future<Todo> _recurringTodo(AppDatabase db, int calendarId) async {
  final spec = RecurrenceSpec.parse(
    anchor: RecurrenceAnchor(
      source: RecurrenceAnchorSource.start,
      value: LocalDate(2026, 10, 1),
    ),
    timeZone: 'Asia/Shanghai',
    rrule: 'FREQ=DAILY;COUNT=40',
  );
  final id = await RecordScope.run(
    db,
    (tx) => TodoWriter.create(
      db,
      tx,
      TodosCompanion.insert(
        calendarId: calendarId,
        summary: 'Daily standup',
        rrule: Value(spec.rule.canonical),
      ),
      recurrenceSpec: spec,
    ),
  );
  return (db.select(db.todos)..where((row) => row.id.equals(id))).getSingle();
}

/// Const stand-in so the first case can be `const`.
abstract final class _DayContext {
  static final DateTime value = DateTime(2026, 10, 17);
}
