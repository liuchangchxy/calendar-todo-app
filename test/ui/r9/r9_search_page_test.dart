import 'package:dayspark/data/local/database/app_database.dart';
import 'package:dayspark/ui/r9/pages/detail_page.dart';
import 'package:dayspark/ui/r9/pages/search_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/r9_harness.dart';

/// Search is one of the prototype's load-bearing surfaces: a debounced query,
/// relevance-ordered results, keyboard navigation over exactly the painted
/// rows, a no-results path that creates a same-named object, and a return
/// contract that puts the user back in the same query after a detail.
void main() {
  Future<void> openSearch(WidgetTester tester) async {
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();
  }

  Future<void> type(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField).first, text);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
  }

  r9TestWidgets('typing filters to matching to-dos and events', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final db = await pumpR9App(
      tester,
      locale: const Locale('en'),
      desktop: true,
    );
    final calendar = (await db.select(db.calendars).get()).first;
    await seedTodo(db, summary: 'Buy milk');
    await seedTodo(db, summary: 'Write report');
    await db.into(db.events).insert(
      EventsCompanion.insert(
        calendarId: calendar.id,
        summary: 'Milk delivery',
        startDt: DateTime(2026, 1, 5, 9),
        endDt: DateTime(2026, 1, 5, 10),
      ),
    );
    await tester.pumpAndSettle();

    await openSearch(tester);
    expect(find.byType(R9SearchPage), findsOneWidget);
    // The empty query owns an empty result set and offers both create paths.
    expect(find.text('New to-do'), findsWidgets);

    await type(tester, 'milk');
    expect(find.textContaining('Buy milk'), findsWidgets);
    expect(find.textContaining('Milk delivery'), findsWidgets);
    expect(find.text('To-dos · 1'.toUpperCase()), findsOneWidget);
    expect(find.text('Events · 1'.toUpperCase()), findsOneWidget);
    expect(find.textContaining('Write report'), findsNothing);
  });

  r9TestWidgets('arrow keys and Enter open the selected result', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final db = await pumpR9App(
      tester,
      locale: const Locale('en'),
      desktop: true,
    );
    await seedTodo(db, summary: 'Alpha task');
    await seedTodo(db, summary: 'Alpha second');
    await tester.pumpAndSettle();

    await openSearch(tester);
    await type(tester, 'alpha');
    expect(find.textContaining('Alpha task'), findsWidgets);

    // First ArrowDown selects the first painted row; Enter opens it.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    expect(find.byType(R9DetailPane), findsOneWidget);
    expect(find.text('Alpha task'), findsWidgets);
  });

  r9TestWidgets('closing the detail returns to the same query', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final db = await pumpR9App(
      tester,
      locale: const Locale('en'),
      desktop: true,
    );
    await seedTodo(db, summary: 'Return here');
    await tester.pumpAndSettle();

    await openSearch(tester);
    await type(tester, 'return');
    await tester.tap(find.textContaining('Return here'));
    await tester.pumpAndSettle();

    expect(find.byType(R9DetailPane), findsOneWidget);

    // Esc closes the detail; the query and its rows come back (H01).
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    expect(find.byType(R9SearchPage), findsOneWidget);
    final field = tester.widget<TextField>(find.byType(TextField).first);
    expect(field.controller?.text, 'return');
    expect(find.textContaining('Return here'), findsWidgets);
  });

  r9TestWidgets('no results offers creating a same-named object', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await pumpR9App(tester, locale: const Locale('en'), desktop: true);
    await openSearch(tester);
    await type(tester, 'nothing like this');

    expect(find.text('Nothing found for “nothing like this”'), findsOneWidget);
    await tester.tap(find.text('New to-do').last);
    await tester.pumpAndSettle();

    // The composer opens prefilled with the query and marked as search-created.
    final title = tester.widget<TextField>(find.byType(TextField).first);
    expect(title.controller?.text, 'nothing like this');
    expect(find.text('From search'), findsOneWidget);
  });
}
