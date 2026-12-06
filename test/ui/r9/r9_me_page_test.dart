import 'package:dayspark/data/local/database/app_database.dart';
import 'package:dayspark/ui/r9/pages/settings_page.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/r9_harness.dart';

/// The 我的 hub is a directory, not a settings list: four captioned groups,
/// each entry carrying one live value, and every entry opening its own
/// sub-page that returns here (me.js `meView` / `ME_GROUPS`).
void main() {
  Future<void> openMe(WidgetTester tester) async {
    await tester.tap(find.text('Me'));
    await tester.pumpAndSettle();
  }

  Future<void> scrollTo(WidgetTester tester, String label) async {
    await tester.scrollUntilVisible(
      find.text(label),
      120,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
  }

  r9TestWidgets('the hub groups entries and shows live values', (tester) async {
    final db = await pumpR9App(tester, locale: const Locale('en'));
    await seedTodo(db, summary: 'A live to-do');
    await db.into(db.tags).insert(
      TagsCompanion.insert(name: 'Thesis', color: const Value('#5F7183')),
    );
    await tester.pumpAndSettle();

    await openMe(tester);

    expect(find.text('Me'), findsWidgets);
    expect(find.text('ACCOUNT & SERVICES'), findsOneWidget);
    expect(find.text('MANAGE'), findsOneWidget);
    expect(find.text('Not signed in'), findsWidgets);
    // One calendar and one tag, shown as live counts on their entries.
    expect(find.text('Calendars'), findsWidgets);
    expect(find.text('1'), findsWidgets);
    expect(find.text('Trash'), findsWidgets);
    expect(find.text('0'), findsWidgets);

    await scrollTo(tester, 'PREFERENCES');
    expect(find.text('PREFERENCES'), findsOneWidget);
    await scrollTo(tester, 'DATA & APP');
    expect(find.text('DATA & APP'), findsOneWidget);
    expect(find.text('About'), findsOneWidget);
  });

  r9TestWidgets('an entry opens its settings section and returns', (
    tester,
  ) async {
    await pumpR9App(tester, locale: const Locale('en'));
    await openMe(tester);

    await tester.tap(find.text('Calendars').first);
    await tester.pumpAndSettle();

    expect(find.byType(R9SettingsPage), findsOneWidget);
    expect(find.text('MY CALENDARS'), findsOneWidget);

    // Back to the settings list, then back to the hub.
    await tester.tap(find.byIcon(Icons.arrow_back).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.arrow_back).first);
    await tester.pumpAndSettle();
    expect(find.text('ACCOUNT & SERVICES'), findsOneWidget);
  });

  r9TestWidgets('account and AI entries open their auxiliary pages', (
    tester,
  ) async {
    await pumpR9App(
      tester,
      locale: const Locale('en'),
      preferences: const {'feature_aiAssistant': true},
    );
    await openMe(tester);

    await tester.tap(find.text('AI assistant').last);
    await tester.pumpAndSettle();
    expect(find.text('One sentence'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back).first);
    await tester.pumpAndSettle();
    expect(find.text('ACCOUNT & SERVICES'), findsOneWidget);

    await tester.tap(find.text('Account & sync').first);
    await tester.pumpAndSettle();
    expect(find.text('Account & sync'), findsWidgets);
    expect(find.text('Server'), findsOneWidget);
  });
}
