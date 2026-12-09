import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dayspark/l10n/app_localizations.dart';
import 'package:dayspark/ui/pages/settings/settings_page.dart';
import 'package:dayspark/ui/pages/settings/settings_sections/about_section.dart';
import 'package:dayspark/ui/pages/settings/settings_sections/appearance_section.dart';
import 'package:dayspark/ui/pages/settings/settings_sections/calendar_settings_section.dart';
import 'package:dayspark/ui/pages/settings/settings_sections/data_section.dart';
import 'package:dayspark/ui/pages/settings/settings_sections/general_section.dart';
import 'package:dayspark/ui/pages/settings/settings_sections/notifications_section.dart';
import 'package:dayspark/ui/pages/settings/settings_sections/tag_settings_section.dart';
import 'package:dayspark/ui/pages/settings/settings_sections/todo_settings_section.dart';
import 'package:dayspark/ui/pages/settings/settings_sections/trash_settings_section.dart';

Future<void> _pumpSettings(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 6000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const SettingsPage(),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 350));
  await tester.pump(const Duration(milliseconds: 350));
}

double _y(WidgetTester tester, Finder finder) => tester.getTopLeft(finder).dy;

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    PackageInfo.setMockInitialValues(
      appName: 'DaySpark',
      packageName: 'com.dayspark.app',
      version: '0.24.0',
      buildNumber: '24',
      buildSignature: '',
    );
  });

  testWidgets(
    'orders the nine sections general → appearance → todo → calendar → tags '
    '→ data → notifications → trash → about',
    (tester) async {
      await _pumpSettings(tester);

      final order = [
        find.byType(GeneralSection),
        find.byType(AppearanceSection),
        find.byType(TodoSettingsSection),
        find.byType(CalendarSettingsSection),
        find.byType(TagSettingsSection),
        find.byType(DataSection),
        find.byType(TrashSettingsSection),
        find.byType(AboutSection),
      ];
      for (var i = 1; i < order.length; i++) {
        expect(
          _y(tester, order[i - 1]),
          lessThan(_y(tester, order[i])),
          reason: 'section $i is out of order',
        );
      }
    },
  );

  testWidgets('account and AI are not settings sections', (tester) async {
    await _pumpSettings(tester);

    // R9.1 §15.1 / §18: both are their own pages. Their old section titles
    // must not reappear in this column.
    expect(find.text('Account'), findsNothing);
    expect(find.text('Authentication'), findsNothing);
    expect(find.text('Open assistant'), findsNothing);
  });

  testWidgets('todo preferences live in the todo section', (tester) async {
    await _pumpSettings(tester);

    expect(
      find.descendant(
        of: find.byType(TodoSettingsSection),
        matching: find.text('Hide completed'),
      ),
      findsOneWidget,
    );
    expect(find.text('Six Things'), findsNothing);
  });

  testWidgets('tags and trash are their own sections', (tester) async {
    await _pumpSettings(tester);

    expect(find.byType(TagSettingsSection), findsOneWidget);
    expect(find.byType(TrashSettingsSection), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(DataSection),
        matching: find.text('Tags'),
      ),
      findsNothing,
    );
  });

  testWidgets('desktop shows one section at a time with all nine in the nav', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const SettingsPage(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(const Duration(milliseconds: 350));

    // §15.1: the left column is the index; the content area is one section.
    expect(find.byType(GeneralSection), findsOneWidget);
    expect(find.byType(AppearanceSection), findsNothing);
    expect(find.byType(AboutSection), findsNothing);
    for (final label in [
      'General',
      'Appearance',
      'Tasks',
      'Calendar',
      'Tags',
      'Data',
      'Notifications',
      'Trash',
      'About',
    ]) {
      expect(find.text(label), findsWidgets, reason: '$label missing from nav');
    }

    await tester.tap(find.text('Appearance').last);
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byType(GeneralSection), findsNothing);
    expect(find.byType(AppearanceSection), findsOneWidget);
  });

  testWidgets('a named section opens as its own mobile subpage', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const SettingsPage(
            initialSection: SettingsSectionId.notifications,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(const Duration(milliseconds: 350));

    // §16: 我的 → 通知 lands on Notifications, not on a long page with the
    // notification block somewhere below General and Appearance.
    expect(find.byType(GeneralSection), findsNothing);
    expect(find.byType(AppearanceSection), findsNothing);
    expect(find.byType(NotificationsSection), findsOneWidget);
    // The back affordance is the way out of this subpage.
    expect(find.text('Settings'), findsNothing);
    expect(find.byTooltip('Back'), findsOneWidget);
  });
}
