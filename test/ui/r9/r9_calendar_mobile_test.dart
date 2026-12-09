import 'package:dayspark/ui/r9/pages/calendar_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/r9_harness.dart';

/// Phone-width Calendar must lay out all three views without overflow. The
/// month grid is six fixed rows; the agenda and composer follow it.
void main() {
  r9TestWidgets('mobile calendar month/week/day lay out cleanly', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 760);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final db = await pumpR9App(tester, locale: const Locale('zh'));
    await seedTodo(db, summary: '写季度复盘');
    await tester.pumpAndSettle();

    // Mobile dock → Calendar.
    await tester.tap(find.text('日历').last);
    await tester.pumpAndSettle();
    expect(find.byType(CalendarPage), findsOneWidget);
    expect(tester.takeException(), isNull);

    for (final label in ['月', '周', '日']) {
      await tester.tap(find.text(label).first);
      await tester.pumpAndSettle();
      expect(
        tester.takeException(),
        isNull,
        reason: 'Calendar $label view overflowed on a phone-width window',
      );
    }
  });
}
