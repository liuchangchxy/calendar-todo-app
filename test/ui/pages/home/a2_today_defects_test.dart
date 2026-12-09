import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dayspark/data/local/database/app_database.dart';
import 'package:dayspark/domain/providers/action_projection_provider.dart';
import 'package:dayspark/domain/providers/database_provider.dart';
import 'package:dayspark/domain/providers/todos_provider.dart';
import 'package:dayspark/domain/records/record_scope.dart';
import 'package:dayspark/domain/records/writers/todo_writer.dart';
import 'package:dayspark/l10n/app_localizations.dart';
import 'package:dayspark/ui/design/ds.dart';
import 'package:dayspark/ui/pages/home/today_page.dart';

Widget _app({
  required List<Override> overrides,
  required void Function(Todo, String?) onOpenTodo,
  required ValueChanged<Todo> onScheduleTodo,
  required Future<bool> Function(Todo todo, String? occurrenceId, bool completed)
  onToggleTodo,
  VoidCallback? onOpenUnplanned,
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
          now: DateTime(2026, 10, 6, 15),
          onOpenTodo: onOpenTodo,
          onOpenEvent: (_) {},
          onToggleTodo: onToggleTodo,
          onOpenUnplanned: onOpenUnplanned ?? () {},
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

  testWidgets('deadline-only unplanned work keeps the Unplanned entry', (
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
            summary: 'File taxes',
            dueDate: Value(DateTime(2026, 10, 20)),
          ),
        );

    await tester.pumpWidget(
      _app(
        overrides: [
          databaseProvider.overrideWithValue(db),
          actionDateProvider.overrideWith((ref) => day),
        ],
        onOpenTodo: (_, __) {},
        onScheduleTodo: (_) {},
        onToggleTodo: (_, __, ___) async => true,
      ),
    );
    await _settle(tester);

    // §7.3: even a deadline-bearing unplanned item keeps the weak entry and
    // its count; it never grows a shelf row on Today.
    expect(find.text('Nothing running right now'), findsOneWidget);
    expect(find.textContaining('1 unplanned'), findsOneWidget);
    expect(find.text('File taxes'), findsNothing);

    await _unmount(tester);
  });

  testWidgets('the weak unplanned entry opens the bucket', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await db
        .into(db.todos)
        .insert(
          TodosCompanion.insert(calendarId: calendarId, summary: 'Buy milk'),
        );
    var openedUnplanned = 0;

    await tester.pumpWidget(
      _app(
        overrides: [
          databaseProvider.overrideWithValue(db),
          actionDateProvider.overrideWith((ref) => day),
        ],
        onOpenTodo: (_, __) {},
        onScheduleTodo: (_) {},
        onOpenUnplanned: () => openedUnplanned++,
        onToggleTodo: (_, __, ___) async => true,
      ),
    );
    await _settle(tester);

    // The row belongs to the Unplanned view, not to Today (§7.3); the weak
    // entry is the one doorway.
    expect(find.text('Buy milk'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('today-unplanned-entry')));
    await _settle(tester);
    expect(openedUnplanned, 1);

    await _unmount(tester);
  });

  testWidgets('completing a row reports it and Undo reopens it', (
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
            summary: 'Buy milk',
            // Date-only: this test is about the completion/undo contract, not
            // about a timed deadline appearing in both columns.
            dueDate: Value(DateTime(2026, 10, 6)),
          ),
        );
    final calls = <bool>[];

    await tester.pumpWidget(
      _app(
        overrides: [
          databaseProvider.overrideWithValue(db),
          actionDateProvider.overrideWith((ref) => day),
        ],
        onOpenTodo: (_, __) {},
        onScheduleTodo: (_) {},
        onToggleTodo: (todo, occurrenceId, completed) async {
          calls.add(completed);
          // Use the real write path: a stub that reports success without
          // writing leaves the row half-completed and is not a product state.
          return _completeInDb(db, todo, occurrenceId, completed);
        },
      ),
    );
    await _settle(tester);

    await tester.tap(find.byType(DsCheck).first);
    await _settle(tester);
    expect(calls, [true]);
    // The snack bar reports the write; the row's own meta also says
    // "Completed" while the undo window is open, so target the report.
    expect(find.widgetWithText(SnackBar, 'Completed'), findsOneWidget);
    expect(find.text('Undo'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await _settle(tester);
    expect(calls, [true, false]);

    await _unmount(tester);
  });

  testWidgets('projection failure offers retry and recovers', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    var attempts = 0;
    await tester.pumpWidget(
      _app(
        overrides: [
          databaseProvider.overrideWithValue(db),
          actionDateProvider.overrideWith((ref) => day),
          unplannedTodosProvider.overrideWith((ref) {
            attempts++;
            return attempts == 1
                ? AsyncValue.error(StateError('offline'), StackTrace.current)
                : const AsyncValue.data(<Todo>[]);
          }),
        ],
        onOpenTodo: (_, __) {},
        onScheduleTodo: (_) {},
        onToggleTodo: (_, __, ___) async => true,
      ),
    );
    await _settle(tester);

    expect(find.text('Retry'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await _settle(tester);

    expect(attempts, 2);
    expect(find.text('Retry'), findsNothing);
    expect(find.text('Nothing running right now'), findsOneWidget);

    await _unmount(tester);
  });

  testWidgets('a refresh failure keeps the stale list instead of wiping it', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final shouldFail = StateProvider<bool>((ref) => false);
    await db
        .into(db.todos)
        .insert(
          TodosCompanion.insert(
            calendarId: calendarId,
            summary: 'Keep me',
            dueDate: Value(DateTime(2026, 10, 6, 18)),
          ),
        );

    await tester.pumpWidget(
      _app(
        overrides: [
          databaseProvider.overrideWithValue(db),
          actionDateProvider.overrideWith((ref) => day),
          shouldFail,
          unplannedTodosProvider.overrideWith((ref) {
            return ref.watch(shouldFail)
                ? AsyncValue<List<Todo>>.error(
                    StateError('offline'),
                    StackTrace.current,
                  )
                : const AsyncValue<List<Todo>>.data(<Todo>[]);
          }),
        ],
        onOpenTodo: (_, __) {},
        onScheduleTodo: (_) {},
        onToggleTodo: (_, __, ___) async => true,
      ),
    );
    await _settle(tester);
    // Due today (actionable) and the schedule both name the timed deadline.
    expect(find.text('Keep me'), findsNWidgets(2));
    expect(find.text('Retry'), findsNothing);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(A2TodayPage)),
    );
    container.read(shouldFail.notifier).state = true;
    await _settle(tester);

    // T5: the last good projection is still on screen, with a retry strip on
    // top of it, rather than the day being replaced by an error box.
    // A timed deadline is both an attention row and a moment on the
    // schedule; the stale projection survives the failed refresh.
    expect(find.text('Keep me'), findsWidgets);
    expect(find.text('Retry'), findsOneWidget);

    await _unmount(tester);
  });
}
