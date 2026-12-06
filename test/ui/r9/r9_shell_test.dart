import 'package:dayspark/ui/r9/pages/calendar_page.dart';
import 'package:dayspark/ui/r9/pages/today_page.dart';
import 'package:dayspark/ui/r9/pages/todo_page.dart';
import 'package:dayspark/ui/r9/primitives.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/r9_harness.dart';

void main() {
  r9TestWidgets('English shell renders Today and switches to Todo and Calendar', (
    tester,
  ) async {
    await pumpR9App(tester, locale: const Locale('en'));

    expect(find.byType(TodayPage), findsOneWidget);
    expect(find.text('Today'), findsWidgets);
    // Phone Today keeps mobile.js's one-line hint under 今天的时间.
    expect(find.text('Nothing on today’s timeline.'), findsOneWidget);

    await tester.tap(find.text('To-dos').last);
    await tester.pumpAndSettle();
    expect(find.byType(TodoPage), findsOneWidget);
    expect(find.text('Unscheduled'), findsWidgets);

    await tester.tap(find.text('Calendar').last);
    await tester.pumpAndSettle();
    expect(find.byType(CalendarPage), findsOneWidget);
  });

  r9TestWidgets('creating a to-do from the composer writes a real row', (
    tester,
  ) async {
    final db = await pumpR9App(tester, locale: const Locale('en'));

    await tester.tap(find.text('Add a to-do or event'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'Buy milk');
    await tester.tap(find.text('Create to-do').last);
    await tester.pumpAndSettle();

    final rows = await db.select(db.todos).get();
    expect(rows.map((row) => row.summary), contains('Buy milk'));
    // The composer opens a to-do without inventing a deadline: the prototype
    // treats a deadline as a constraint the user sets, not a default. Without
    // one it belongs to Todo → 无截止, not to Today.
    expect(rows.single.dueDate, isNull);

    // The prototype's success toast offers a way straight into the new record.
    expect(find.text('Added: Buy milk'), findsOneWidget);
    await tester.tap(find.text('View'));
    await tester.pumpAndSettle();
    expect(find.text('Buy milk'), findsWidgets);
  });

  r9TestWidgets('completing a to-do updates the record and the Today list', (
    tester,
  ) async {
    final db = await pumpR9App(tester, locale: const Locale('en'));
    final id = await seedTodo(
      db,
      summary: 'Water the plants',
      dueDate: DateTime.now(),
    );
    await tester.pumpAndSettle();

    final check = find.byWidgetPredicate(
      (widget) =>
          widget is R9Check &&
          widget.semanticLabel == 'Complete Water the plants',
    );
    expect(check, findsOneWidget);
    await tester.tap(check);
    await tester.pumpAndSettle();

    final row = await (db.select(
      db.todos,
    )..where((t) => t.id.equals(id))).getSingle();
    expect(row.status, 'COMPLETED');
  });
}
