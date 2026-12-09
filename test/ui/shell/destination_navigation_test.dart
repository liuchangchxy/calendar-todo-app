import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dayspark/core/router/app_router.dart';
import 'package:dayspark/data/local/database/app_database.dart';
import 'package:dayspark/domain/providers/database_provider.dart';
import 'package:dayspark/domain/records/record_scope.dart';
import 'package:dayspark/domain/records/writers/todo_writer.dart';
import 'package:dayspark/domain/providers/search_provider.dart';
import 'package:dayspark/l10n/app_localizations.dart';
import 'package:dayspark/ui/widgets/todo/todo_list_tile.dart';
import 'package:dayspark/ui/pages/search/search_page.dart';
import 'package:dayspark/ui/pages/trash/trash_page.dart';

/// The bar is a destination switcher, not a history. Clicking the segment you
/// are already on, or bouncing between pages, must leave exactly one page
/// under the bar — otherwise Back grows a stack of duplicates.
Widget _app(AppDatabase db) => ProviderScope(
  overrides: [databaseProvider.overrideWithValue(db)],
  child: MaterialApp.router(
    routerConfig: AppRouter.router,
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

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 30; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// Pumps until [done] holds (bounded). The shared suite runs many tests in
/// parallel, so a fixed pump budget can expire before a real database future
/// lands; waiting on the condition is about the state, not the clock.
Future<void> _pumpUntil(
  WidgetTester tester,
  bool Function() done, {
  int maxPumps = 120,
}) async {
  for (var i = 0; i < maxPumps && !done(); i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(milliseconds: 1));
}

String _currentUri() =>
    AppRouter.router.routeInformationProvider.value.uri.toString();

int _matchCount() =>
    AppRouter.router.routerDelegate.currentConfiguration.matches.length;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;

  setUp(() {
    SharedPreferences.setMockInitialValues({'app_locale': 'en'});
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  testWidgets('re-selecting a destination does not stack a page', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    AppRouter.router.go('/');
    await tester.pumpWidget(_app(db));
    await _settle(tester);

    // The bar is the first thing drawn, so `.first` is its label rather than
    // the page title below it.
    Finder bar(String label) => find.text(label).first;

    Finder calendarTab() => find.byKey(const ValueKey('workspace-content-1'));
    Finder tasksTab() => find.byKey(const ValueKey('workspace-content-2'));
    final baseMatches = _matchCount();

    await tester.tap(bar('Calendar'));
    await _settle(tester);
    expect(calendarTab(), findsOneWidget);

    await tester.tap(bar('Calendar'));
    await _settle(tester);
    expect(calendarTab(), findsOneWidget);

    await tester.tap(bar('Tasks'));
    await _settle(tester);
    expect(tasksTab(), findsOneWidget);

    await tester.tap(bar('Tasks'));
    await _settle(tester);
    expect(tasksTab(), findsOneWidget);

    expect(
      _matchCount(),
      baseMatches,
      reason: 'four clicks, still one page under the bar',
    );
    expect(AppRouter.router.canPop(), isFalse);
    await _unmount(tester);
  });

  testWidgets('Ctrl K opens Search from anywhere in the workspace', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    AppRouter.router.go('/');
    await tester.pumpWidget(_app(db));
    await _settle(tester);

    // The rail prints "Ctrl K" next to its search row; if nothing is bound the
    // hint is a lie the user discovers by pressing it.
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await _settle(tester);

    expect(find.byType(SearchPage), findsOneWidget);
    expect(
      AppRouter
          .router
          .routerDelegate
          .currentConfiguration
          .matches
          .last
          .matchedLocation,
      '/search',
    );
    await _unmount(tester);
  });

  testWidgets('Back to Tasks from an empty trash really lands on Tasks', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    AppRouter.router.go('/');
    await tester.pumpWidget(_app(db));
    await _settle(tester);

    AppRouter.router.go('/trash');
    await _settle(tester);
    expect(find.byType(TrashPage), findsOneWidget);
    expect(find.text('Back to Tasks'), findsOneWidget);

    await tester.tap(find.text('Back to Tasks'));
    await _settle(tester);

    expect(_currentUri(), '/?tab=2');
    expect(_matchCount(), 1);
    await _unmount(tester);
  });

  testWidgets('Load more keeps the query and the rows already shown', (
    tester,
  ) async {
    // Tall enough that the whole result list builds: a ListView only keeps the
    // rows it can show, and this test is about how many rows there are.
    tester.view.physicalSize = const Size(1440, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final calendarId = await db
        .into(db.calendars)
        .insert(CalendarsCompanion.insert(name: 'Test'));
    // One row past the page size: the second page has to exist for the
    // "load more" gesture to be about anything.
    final total = kSearchPageSize + 3;
    for (var i = 0; i < total; i++) {
      await RecordScope.run(
        db,
        (tx) => TodoWriter.create(
          db,
          tx,
          TodosCompanion.insert(
            calendarId: calendarId,
            summary: 'milk run $i',
            dueDate: Value(DateTime(2027, 1, 15)),
          ),
        ),
      );
    }

    AppRouter.router.go('/search');
    await tester.pumpWidget(_app(db));
    await _settle(tester);

    await tester.enterText(find.byType(TextField).first, 'milk run');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await _settle(tester);

    expect(find.byType(TextField).first, isNotNull);
    expect(
      tester.widget<TextField>(find.byType(TextField).first).controller?.text,
      'milk run',
      reason: 'loading the next page must not reset the query',
    );

    // Either the first page is on screen or the tall viewport already
    // auto-loaded the rest — both are legitimate §14.4 states, and pinning
    // the test to one of them made it race the auto-load under load.
    await _pumpUntil(tester, () {
      final shown = find.byType(TodoListTile).evaluate().length;
      return shown == kSearchPageSize || shown == total;
    });
    expect(find.text('milk run 0'), findsOneWidget);
    final loadMore = find.text('Load More');

    // §14.4: the next page starts either from the button or automatically
    // when the list is already near its end (a tall viewport shows the whole
    // page at once). Both are the same load; the test accepts whichever the
    // layout produced instead of pinning the surface to one of them.
    if (loadMore.evaluate().isNotEmpty) {
      await tester.tap(loadMore);
      await _pumpUntil(
        tester,
        () => find.byType(TodoListTile).evaluate().length == total,
      );
    }

    expect(
      tester.widget<TextField>(find.byType(TextField).first).controller?.text,
      'milk run',
    );
    // The first page is still there: loading the next one appends, it does not
    // replace the answer and scroll the user back to the top.
    expect(find.byType(TodoListTile), findsNWidgets(total));
    expect(find.text('milk run 0'), findsOneWidget);
    expect(find.text('milk run ${total - 1}'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Load More'), findsNothing);
    await _unmount(tester);
  });

  testWidgets('an auxiliary page keeps the one desktop bar and returns to a '
      'workspace', (tester) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    AppRouter.router.go('/settings');
    await tester.pumpWidget(_app(db));
    await _settle(tester);

    // §4.1: Settings is an auxiliary surface, not a second product. The bar
    // still carries DaySpark, Today, Todo, Calendar, Search, AI and Account;
    // it just does not highlight a workspace the user is not in.
    for (final key in [
      'nav-today-desktop',
      'nav-todos-desktop',
      'nav-calendar-desktop',
      'nav-search-desktop',
      'nav-ai-desktop',
      'nav-account-desktop',
    ]) {
      expect(find.byKey(ValueKey(key)), findsOneWidget, reason: key);
    }
    expect(find.byKey(const ValueKey('workspace-content-2')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('nav-todos-desktop')));
    await _settle(tester);

    // Choosing a destination leaves Settings and lands on the workspace the
    // bar named — the tab travels in the URL, so Back does not reopen it.
    expect(find.byKey(const ValueKey('workspace-content-2')), findsOneWidget);
    expect(_currentUri(), '/?tab=2');
    await _unmount(tester);
  });
}
