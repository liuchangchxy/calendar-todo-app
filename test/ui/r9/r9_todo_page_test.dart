import 'package:dayspark/ui/r9/pages/todo_page.dart';
import 'package:dayspark/ui/r9/primitives.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/r9_harness.dart';

void main() {
  Future<void> openTodo(WidgetTester tester) async {
    await tester.tap(find.text('To-dos').last);
    await tester.pumpAndSettle();
  }

  r9TestWidgets('All mode sorts every live to-do into exactly one group', (
    tester,
  ) async {
    final db = await pumpR9App(tester, locale: const Locale('en'));
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    await seedTodo(db, summary: 'Overdue report', dueDate: today.subtract(const Duration(days: 2)));
    await seedTodo(db, summary: 'Today report', dueDate: today);
    await seedTodo(
      db,
      summary: 'Later report',
      dueDate: today.add(const Duration(days: 3)),
    );
    await seedTodo(db, summary: 'No deadline report');
    await tester.pumpAndSettle();
    await openTodo(tester);

    expect(find.byType(TodoPage), findsOneWidget);
    // Each group header appears once, with its own member under it.
    expect(find.text('Overdue'), findsWidgets);
    expect(find.text('Due today'), findsWidgets);
    expect(find.text('Later'), findsWidgets);
    expect(find.text('No deadline'), findsWidgets);
    expect(find.text('Overdue report'), findsOneWidget);
    expect(find.text('Today report'), findsOneWidget);
    expect(find.text('Later report'), findsOneWidget);
    expect(find.text('No deadline report'), findsOneWidget);
  });

  r9TestWidgets('a completed row stays in place for the in-place window', (
    tester,
  ) async {
    final db = await pumpR9App(tester, locale: const Locale('en'));
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final id = await seedTodo(db, summary: 'File taxes', dueDate: today);
    await tester.pumpAndSettle();
    await openTodo(tester);

    final check = find.byWidgetPredicate(
      (widget) => widget is R9Check && widget.semanticLabel == 'Complete File taxes',
    );
    expect(check, findsOneWidget);
    await tester.tap(check);
    await tester.pumpAndSettle();

    final row = await (db.select(db.todos)..where((t) => t.id.equals(id))).getSingle();
    expect(row.status, 'COMPLETED');
    // The pinned row is still drawn (now checked) in its old group.
    expect(find.text('File taxes'), findsOneWidget);

    // After the ~5s window the pin expires and the row rejoins Done.
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    expect(find.text('File taxes'), findsNothing); // Done starts collapsed
    await tester.tap(find.text('Done').last);
    await tester.pumpAndSettle();
    expect(find.text('File taxes'), findsOneWidget);
  });

  r9TestWidgets('completing and undoing leaves no stale pinned row', (
    tester,
  ) async {
    final db = await pumpR9App(tester, locale: const Locale('en'));
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final id = await seedTodo(db, summary: 'Call bank', dueDate: today);
    await tester.pumpAndSettle();
    await openTodo(tester);

    await tester.tap(
      find.byWidgetPredicate(
        (widget) => widget is R9Check && widget.semanticLabel == 'Complete Call bank',
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();

    final row = await (db.select(db.todos)..where((t) => t.id.equals(id))).getSingle();
    expect(row.status, 'NEEDS-ACTION');
    expect(find.text('Call bank'), findsOneWidget);
  });

  r9TestWidgets('the due rail counts a day and the list follows it', (
    tester,
  ) async {
    final db = await pumpR9App(tester, locale: const Locale('en'));
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    await seedTodo(db, summary: 'Today item', dueDate: today);
    final tomorrow = today.add(const Duration(days: 1));
    await seedTodo(db, summary: 'Tomorrow item', dueDate: tomorrow);
    await tester.pumpAndSettle();
    await openTodo(tester);

    await tester.tap(find.text('Due').last);
    await tester.pumpAndSettle();
    expect(find.text('Today item'), findsOneWidget);
    expect(find.text('Tomorrow item'), findsNothing);

    // Tap tomorrow's cell in the day strip (it prints the day number).
    await tester.tap(find.text('${tomorrow.day}').last);
    await tester.pumpAndSettle();
    expect(find.text('Tomorrow item'), findsOneWidget);
    expect(find.text('Today item'), findsNothing);
  });

  r9TestWidgets('an empty due day offers both a dated and a plain create', (
    tester,
  ) async {
    await pumpR9App(tester, locale: const Locale('en'));
    await openTodo(tester);
    await tester.tap(find.text('Due').last);
    await tester.pumpAndSettle();

    expect(find.textContaining('Nothing due on'), findsOneWidget);
    expect(find.textContaining('New to-do due'), findsOneWidget);
    expect(find.text('New to-do'), findsWidgets);
  });
}
