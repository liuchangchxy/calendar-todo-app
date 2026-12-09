import 'package:dayspark/data/local/database/app_database.dart';
import 'package:dayspark/ui/r9/pages/composer.dart';
import 'package:dayspark/ui/r9/pages/today_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/r9_harness.dart';

/// Layout regressions the real app surfaced:
///  * the "now" card used a single coloured Border side plus a radius, which
///    Flutter refuses to paint — the card rendered as an empty box;
///  * the page header's trailing meta text refused to shrink and overflowed
///    by ~92px at the narrow-desktop breakpoint.
///
/// Both are invisible to a widget tree assertion, so these tests drive real
/// layout at the offending width and look for the painted strings + any
/// RenderFlex overflow reported by the framework.
void main() {
  Future<int> seedEvent(AppDatabase db) async {
    final cal = (await db.select(db.calendars).get()).first.id;
    final now = DateTime.now();
    await db
        .into(db.events)
        .insert(
          EventsCompanion.insert(
            calendarId: cal,
            summary: '团队同步',
            startDt: now.subtract(const Duration(minutes: 20)),
            endDt: now.add(const Duration(minutes: 40)),
          ),
        );
    return cal;
  }

  r9TestWidgets('now card paints its kicker, title and meta', (tester) async {
    final db = await pumpR9App(
      tester,
      locale: const Locale('zh'),
      desktop: true,
    );
    await seedEvent(db);
    await tester.pumpAndSettle();

    expect(find.byType(TodayPage), findsOneWidget);
    // Kicker + title + meta are three separate Texts inside R9NowCard; all
    // three must reach the tree or the card is the blank box again.
    expect(find.textContaining('正在进行'), findsOneWidget);
    expect(find.text('团队同步'), findsWidgets);
    // The card's meta says “工作 · 现在 05:20” and today.js `.now-row .t`
    // labels the accent rule “现在 05:20” too, so two occurrences are right.
    expect(find.textContaining('现在'), findsNWidgets(2));
  });

  r9TestWidgets('today header fits the narrow-desktop width', (tester) async {
    // 1180 is the narrow-desktop breakpoint where the trailing meta text used
    // to overflow. The harness runs on the default 800x600 surface; widen the
    // window to the offending size and let the real layout run.
    tester.view.physicalSize = const Size(1180, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final db = await pumpR9App(
      tester,
      locale: const Locale('zh'),
      desktop: true,
    );
    await seedEvent(db);
    await tester.pumpAndSettle();

    // A RenderFlex overflow is reported through FlutterError.onError and
    // surfaced as a test failure; if we got here the header laid out cleanly.
    expect(tester.takeException(), isNull);
    expect(find.byType(TodayPage), findsOneWidget);
  });

  r9TestWidgets(
    'the phone opens one composer: the sheet, not a copy behind it',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await pumpR9App(tester, locale: const Locale('zh'));
      await tester.tap(find.text('记一件事……'));
      await tester.pumpAndSettle();

      // The workspace slot keeps the bar; the shell draws the sheet. Rendering
      // the inline card from the slot as well put a second composer behind the
      // sheet.
      expect(find.byType(R9ComposerSurface), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
