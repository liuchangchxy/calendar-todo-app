import 'package:dayspark/data/local/database/app_database.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/r9_harness.dart';

/// Settings · 待办 writes to the list itself, and destructive settings actions
/// carry a real Undo (settings.js `DS.toast(msg, '撤销', fn)`).
void main() {
  // On mobile the hub is the way into Settings (no top-bar gear).
  Future<void> openSection(WidgetTester tester, String label) async {
    await tester.tap(find.text('Me'));
    await tester.pumpAndSettle();
    final entry = find.descendant(
      of: find.byType(ListView),
      matching: find.text(label),
    );
    await tester.scrollUntilVisible(
      entry.first,
      140,
      scrollable: find.descendant(
        of: find.byType(ListView),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(entry.first);
    await tester.pumpAndSettle();
  }

  Future<void> backToWorkspace(WidgetTester tester) async {
    // The phone opens one section directly (settings.js `settingsMobile()` has
    // no index page), so the back arrow returns to 我的 in one step.
    await tester.tap(find.byIcon(Icons.arrow_back).first);
    await tester.pumpAndSettle();
  }

  r9TestWidgets('the list-detail switches reach the to-do rows', (tester) async {
    final db = await pumpR9App(tester, locale: const Locale('en'));
    final calendar = (await db.select(db.calendars).get()).first;
    await seedTodo(db, summary: 'Detail row', calendarId: calendar.id);
    await tester.pumpAndSettle();

    await tester.tap(find.text('To-dos').first);
    await tester.pumpAndSettle();
    // Default on: the row prints its calendar name.
    expect(find.text('Detail row'), findsOneWidget);
    expect(find.text('Personal'), findsWidgets);

    await openSection(tester, 'Todos');
    expect(find.text('Show calendar name in lists'), findsOneWidget);
    await tester.tap(find.text('Show calendar name in lists'));
    await tester.pumpAndSettle();
    await backToWorkspace(tester);

    await tester.tap(find.text('To-dos').first);
    await tester.pumpAndSettle();
    expect(find.text('Detail row'), findsOneWidget);
    expect(find.text('Personal'), findsNothing);
  });

  r9TestWidgets('creating a calendar offers an undo that removes it', (
    tester,
  ) async {
    final db = await pumpR9App(tester, locale: const Locale('en'));
    await openSection(tester, 'Calendars');

    await tester.tap(find.text('New calendar'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Project A');
    await tester.pump();
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();

    final created = await (db.select(
      db.calendars,
    )..where((row) => row.name.equals('Project A'))).get();
    expect(created, hasLength(1));

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();

    final after = await (db.select(
      db.calendars,
    )..where((row) => row.name.equals('Project A'))).get();
    expect(after, isEmpty);
  });

  r9TestWidgets('deleting a tag offers an undo that restores it', (
    tester,
  ) async {
    final db = await pumpR9App(tester, locale: const Locale('en'));
    await db.into(db.tags).insert(
      TagsCompanion.insert(name: 'Thesis', color: const Value('#5F7183')),
    );
    await tester.pumpAndSettle();

    await openSection(tester, 'Tags');

    await tester.tap(find.byIcon(Icons.delete_outline).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete').last);
    await tester.pumpAndSettle();

    expect(await db.select(db.tags).get(), isEmpty);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();

    final restored = await db.select(db.tags).get();
    expect(restored, hasLength(1));
    expect(restored.single.name, 'Thesis');
  });

  r9TestWidgets('a restored to-do can be undone back into the trash', (
    tester,
  ) async {
    final db = await pumpR9App(tester, locale: const Locale('en'));
    final id = await seedTodo(db, summary: 'Recovered');
    await (db.update(db.todos)..where((t) => t.id.equals(id))).write(
      TodosCompanion(deletedAt: Value(DateTime.now())),
    );
    await tester.pumpAndSettle();

    await openSection(tester, 'Trash');
    await tester.tap(find.text('Restore').first);
    await tester.pumpAndSettle();

    final live = await (db.select(db.todos)
          ..where((t) => t.deletedAt.isNull()))
        .get();
    expect(live, hasLength(1));

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();

    final after = await (db.select(db.todos)
          ..where((t) => t.deletedAt.isNull()))
        .get();
    expect(after, isEmpty);
  });
}
