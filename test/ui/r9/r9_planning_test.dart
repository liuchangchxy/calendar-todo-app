import 'package:dayspark/ui/r9/pages/calendar_page.dart';
import 'package:dayspark/ui/r9/pages/planning_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/r9_harness.dart';

/// The Calendar's 待安排 rail is a real feature, not decoration: it must list
/// every to-do without planned time and its ＋ button must write a real
/// TaskAllocation through the arrange sheet.
void main() {
  r9TestWidgets('planning rail lists unscheduled to-dos and schedules one', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final db = await pumpR9App(tester, locale: const Locale('zh'), desktop: true);
    await seedTodo(db, summary: '写季度复盘');
    await tester.pumpAndSettle();

    // Navigate to Calendar and switch to Week, where planning is offered.
    await tester.tap(find.text('日历'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('周'));
    await tester.pumpAndSettle();

    expect(find.byType(CalendarPage), findsOneWidget);
    expect(find.byType(R9PlanningPanel), findsOneWidget);
    expect(find.text('待安排'), findsWidgets);
    expect(find.text('写季度复盘'), findsWidgets);

    // Tapping ＋ on the row opens the arrange sheet; confirming writes the row.
    final before = await db.select(db.taskAllocations).get();
    expect(before, isEmpty);

    // The ＋ button carries an accessible label naming the to-do.
    final addButton = find.byTooltip('安排 写季度复盘');
    expect(addButton, findsOneWidget);
    await tester.tap(addButton);
    await tester.pumpAndSettle();

    // The arrange sheet confirms by writing a TaskAllocation.
    await tester.tap(find.text('安排').last);
    await tester.pumpAndSettle();

    final after = await db.select(db.taskAllocations).get();
    expect(after, hasLength(1));
    expect(after.single.todoId, isNotNull);
  });
}
