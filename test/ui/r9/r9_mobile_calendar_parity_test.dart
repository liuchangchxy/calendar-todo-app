import 'package:dayspark/data/local/database/app_database.dart';
import 'package:dayspark/ui/r9/pages/calendar_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/r9_harness.dart';

/// Phone Calendar surfaces that only exist in the prototype's mobile shell:
/// the compact dot grid, the planning footer, and the single day header in
/// Week. Each one used to fall back to desktop furniture or to nothing at all.
void main() {
  eventDetailParity();

  r9TestWidgets('phone month grid draws compact dot cells', (tester) async {
    tester.view.physicalSize = const Size(420, 860);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final db = await pumpR9App(tester, locale: const Locale('zh'));
    await seedTodo(db, summary: '写季度复盘');
    await tester.pumpAndSettle();

    await tester.tap(find.text('日历').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('月').first);
    await tester.pumpAndSettle();
    expect(find.byType(CalendarPage), findsOneWidget);
    // The phone grid prints the narrow weekday labels (一…日) above its dot
    // cells, while the desktop table prints 周一…周日 as a seven-cell row.
    expect(find.text('一'), findsOneWidget);
    expect(find.text('六'), findsOneWidget);
    // The desktop column header is gone: at most one long weekday survives,
    // the agenda header's label for the browsed day (mobile.js `.m-day-head`).
    // Counting instead of naming a fixed day keeps this independent of what
    // weekday the suite happens to run on.
    const longWeekdays = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
    final headerLabels = longWeekdays.fold<int>(
      0,
      (sum, label) => sum + find.text(label).evaluate().length,
    );
    expect(headerLabels, lessThanOrEqualTo(1));
    expect(tester.takeException(), isNull);
  });

  r9TestWidgets('phone week view shows one day header and a planning bar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 860);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final db = await pumpR9App(tester, locale: const Locale('zh'));
    await seedTodo(db, summary: '写季度复盘');
    await tester.pumpAndSettle();

    await tester.tap(find.text('日历').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('周').first);
    await tester.pumpAndSettle();

    // mobile.js prints one `.m-day-head`, not a strip plus a second grid head.
    // Two 今天 remain: the dock tab and the week strip's selected day.
    expect(find.text('今天'), findsNWidgets(2));
    expect(find.text('打开待安排'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // The footer opens the planning sheet with the unscheduled to-do.
    await tester.tap(find.text('打开待安排'));
    await tester.pumpAndSettle();
    expect(find.text('写季度复盘'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}

void eventDetailParity() {
  r9TestWidgets('event detail prints start and end as separate rows', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final db = await pumpR9App(
      tester,
      locale: const Locale('zh'),
      desktop: true,
      preferences: const {'calendar_view_mode': 'month'},
    );
    final now = DateTime.now();
    final calendar = (await db.select(db.calendars).get()).first.id;
    await db
        .into(db.events)
        .insert(
          EventsCompanion.insert(
            calendarId: calendar,
            summary: '设计评审',
            startDt: DateTime(now.year, now.month, 2, 10),
            endDt: DateTime(now.year, now.month, 2, 11),
          ),
        );
    await tester.pumpAndSettle();

    await tester.tap(find.text('日历'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('月').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('10:00 设计评审').first);
    // The detail panel resolves its event asynchronously; a single settle can
    // return before the future completes and before the panel is mounted.
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    // detail.js splits the range: 开始 / 结束 are separate rows, each with the
    // full date and time, never a truncated “10:00 – 11:0…” range.
    expect(find.text('开始'), findsOneWidget);
    expect(find.text('结束'), findsOneWidget);
    expect(find.textContaining('10:00'), findsWidgets);
    expect(find.textContaining('11:00'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
