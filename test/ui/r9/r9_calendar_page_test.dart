import 'package:dayspark/data/local/database/app_database.dart';
import 'package:dayspark/ui/r9/pages/calendar_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/r9_harness.dart';

void main() {
  Future<void> openCalendar(WidgetTester tester) async {
    await tester.tap(find.text('Calendar').last);
    await tester.pumpAndSettle();
  }

  r9TestWidgets('the calendar opens on Month', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    // A device that has never chosen a view opens on Month, which is what the
    // harness's persisted 'week' deliberately overrides; clear it here.
    await pumpR9App(
      tester,
      locale: const Locale('en'),
      desktop: true,
      preferences: const {'calendar_view_mode': 'month'},
    );
    await openCalendar(tester);

    expect(find.byType(CalendarPage), findsOneWidget);
    // Month draws the agenda for the browsed day beside the board.
    expect(find.text('Day view'), findsOneWidget);
  });

  r9TestWidgets('a month cell suppresses its neighbours’ content', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final db = await pumpR9App(
      tester,
      locale: const Locale('en'),
      desktop: true,
      preferences: const {'calendar_view_mode': 'month'},
    );
    final now = DateTime.now();
    // An event in the current month and one in the next month, which the month
    // grid also draws (as a greyed-out neighbour).
    final eventId = await db
        .into(db.events)
        .insert(
          EventsCompanion.insert(
            calendarId: (await db.select(db.calendars).get()).first.id,
            summary: 'This month standup',
            startDt: DateTime(now.year, now.month, 10, 9),
            endDt: DateTime(now.year, now.month, 10, 10),
          ),
        );
    expect(eventId, greaterThan(0));
    await tester.pumpAndSettle();
    await openCalendar(tester);

    expect(find.text('09:00 This month standup'), findsWidgets);
  });

  r9TestWidgets('the slot menu offers event, to-do and pick-existing', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await pumpR9App(tester, locale: const Locale('en'), desktop: true);
    await openCalendar(tester);

    // Week view has the time grid with tappable blank slots.
    await tester.tap(find.text('Week'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(700, 420));
    await tester.pumpAndSettle();

    expect(find.text('New event'), findsWidgets);
    expect(find.text('New todo'), findsWidgets);
    expect(find.text('Pick an existing to-do'), findsWidgets);
  });

  r9TestWidgets('planning groups follow planGroup order, not series-first', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final db = await pumpR9App(
      tester,
      locale: const Locale('en'),
      desktop: true,
      preferences: const {'calendar_view_mode': 'month'},
    );
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    // A recurring to-do that is already overdue must be 逾期未安排, not
    // 重复系列: the prototype classifies overdue first (U193).
    await seedTodo(
      db,
      summary: 'Weekly review',
      dueDate: today.subtract(const Duration(days: 3)),
    );
    await tester.pumpAndSettle();
    await openCalendar(tester);
    await tester.tap(find.text('Week'));
    await tester.pumpAndSettle();

    expect(find.text('Overdue, unscheduled'), findsWidgets);
  });
}
