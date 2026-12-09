import 'package:dayspark/data/local/database/app_database.dart';
import 'package:dayspark/ui/r9/pages/ai_page.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/r9_harness.dart';

/// The AI surface is not a chat box: one sentence becomes reviewable items,
/// nothing is written until Apply, the history records what really landed, and
/// Undo removes exactly that batch (me.js propose/review/applyProposal/U46).
void main() {
  Future<void> openAi(WidgetTester tester) async {
    await tester.tap(find.text('AI'));
    await tester.pumpAndSettle();
  }

  Future<void> generate(WidgetTester tester, String sentence) async {
    await tester.enterText(find.byType(TextField).first, sentence);
    await tester.pump();
    await tester.tap(find.text('Generate proposal'));
    await tester.pumpAndSettle();
  }

  r9TestWidgets('a sentence becomes an editable review before any write', (
    tester,
  ) async {
    final db = await pumpR9App(
      tester,
      locale: const Locale('en'),
      desktop: true,
      preferences: const {'feature_aiAssistant': true},
    );

    await openAi(tester);
    expect(find.byType(R9AiPage), findsOneWidget);
    expect(find.text('No proposals yet'), findsOneWidget);

    await generate(tester, 'Write the paper tomorrow at 3pm');

    // Nothing is written by generating; the Review card owns the decision.
    expect(find.text('Review proposal'), findsOneWidget);
    expect(await db.select(db.todos).get(), isEmpty);
    expect(find.text('Write the paper'), findsWidgets);

    // The title field is editable before Apply (U163).
    final title = tester.widget<TextField>(
      find.widgetWithText(TextField, 'Write the paper'),
    );
    expect(title.controller?.text, 'Write the paper');

    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();

    final todos = await db.select(db.todos).get();
    expect(todos, hasLength(1));
    expect(todos.single.summary, 'Write the paper');
    expect(find.text('Review proposal'), findsNothing);
    // `section-h b` is uppercased in the prototype's CSS.
    expect(find.text('PROPOSAL HISTORY'), findsOneWidget);
  });

  r9TestWidgets('undo removes exactly the batch the proposal created', (
    tester,
  ) async {
    final db = await pumpR9App(
      tester,
      locale: const Locale('en'),
      desktop: true,
      preferences: const {'feature_aiAssistant': true},
    );

    await openAi(tester);
    await generate(tester, 'Write the paper tomorrow at 3pm');
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();
    expect(await db.select(db.todos).get(), hasLength(1));

    // The history card's Undo proves the row is untouched, then removes it.
    await tester.tap(find.text('Undo').last);
    await tester.pumpAndSettle();

    // Undo is a soft delete: the row leaves every live query.
    final live = await (db.select(
      db.todos,
    )..where((t) => t.deletedAt.isNull())).get();
    expect(live, isEmpty);
    expect(find.text('Proposal undone'), findsOneWidget);
    expect(find.text('Undo'), findsNothing);
  });

  r9TestWidgets('undo refuses once the proposal’s output was edited', (
    tester,
  ) async {
    final db = await pumpR9App(
      tester,
      locale: const Locale('en'),
      desktop: true,
      preferences: const {'feature_aiAssistant': true},
    );

    await openAi(tester);
    await generate(tester, 'Write the paper tomorrow at 3pm');
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();

    final todo = (await db.select(db.todos).get()).single;
    // A later edit that leaves status, description and children untouched —
    // the exact case the old guard missed.
    await (db.update(db.todos)..where((t) => t.id.equals(todo.id))).write(
      TodosCompanion(
        summary: const Value('Write the paper — final draft'),
        updatedAt: Value(DateTime.now().add(const Duration(minutes: 1))),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Undo').last);
    await tester.pumpAndSettle();

    final live = await (db.select(
      db.todos,
    )..where((t) => t.deletedAt.isNull())).get();
    expect(live.single.summary, 'Write the paper — final draft');
    expect(find.textContaining('has been edited since'), findsOneWidget);
  });

  r9TestWidgets('an empty title blocks Apply and explains why', (tester) async {
    final db = await pumpR9App(
      tester,
      locale: const Locale('en'),
      desktop: true,
      preferences: const {'feature_aiAssistant': true},
    );

    await openAi(tester);
    await generate(tester, 'Write the paper tomorrow at 3pm');

    final title = find.widgetWithText(TextField, 'Write the paper');
    await tester.enterText(title, '');
    await tester.pump();
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();

    expect(find.text('Review proposal'), findsOneWidget);
    expect(find.textContaining('A title is required'), findsOneWidget);
    expect(await db.select(db.todos).get(), isEmpty);
  });
}
