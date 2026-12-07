import 'package:dayspark/data/local/database/app_database.dart';
import 'package:drift/drift.dart' show Value;
import 'package:dayspark/ui/r9/primitives.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/r9_harness.dart';

/// Subtasks are real to-dos with a parent. The prototype does not draw them,
/// but the product's hierarchy has to keep working in the rebuilt detail pane.
void main() {
  Future<int> openParent(WidgetTester tester, AppDatabase db) async {
    final id = await seedTodo(db, summary: '写论文', dueDate: DateTime.now());
    await tester.pumpAndSettle();
    await tester.tap(find.text('写论文').first);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    return id;
  }

  /// 内容 precedes 子任务 in detail.js, so the subtask rows can sit below the
  /// fold of the detail ListView and stay unbuilt until it is scrolled.
  Future<void> scrollDetailTo(WidgetTester tester, Finder target) async {
    for (var i = 0; i < 8 && target.evaluate().isEmpty; i++) {
      await tester.drag(find.text('内容').first, const Offset(0, -220));
      await tester.pumpAndSettle();
    }
    // The detail keeps a fixed footer; a row that exists but sits beneath it
    // cannot receive the tap. Scroll it fully into view.
    if (target.evaluate().isNotEmpty) {
      await tester.ensureVisible(target.first);
      await tester.pumpAndSettle();
    }
  }

  r9TestWidgets('a subtask can be added and lands under its parent', (
    tester,
  ) async {
    final db = await pumpR9App(tester, desktop: true);
    final parentId = await openParent(tester, db);
    expect(find.text('子任务'), findsWidgets);

    await tester.tap(find.text('添加子任务').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '查资料');
    // The dialog enables its confirm button on the next frame, after the
    // controller listener has run.
    await tester.pump();
    await tester.tap(
      find.descendant(of: find.byType(AlertDialog), matching: find.text('添加')),
    );
    await tester.pumpAndSettle();

    final subtasks = await (db.select(
      db.todos,
    )..where((t) => t.parentId.equals(parentId))).get();
    expect(subtasks.single.summary, '查资料');
    await scrollDetailTo(tester, find.text('查资料'));
    expect(find.text('查资料'), findsOneWidget);
    // detail.js `.section-h .ct`: the head carries the bare `done/total`.
    expect(find.text('0/1'), findsOneWidget);
  });

  r9TestWidgets('a subtask completes and deletes with undo', (tester) async {
    final db = await pumpR9App(tester, desktop: true);
    final parentId = await openParent(tester, db);
    final subtaskId = await db
        .into(db.todos)
        .insert(
          TodosCompanion.insert(
            calendarId: (await db.select(db.calendars).get()).first.id,
            summary: '查资料',
            parentId: Value(parentId),
          ),
        );
    await tester.pumpAndSettle();

    final check = find.byWidgetPredicate(
      (widget) => widget is R9Check && widget.semanticLabel == '完成子任务 查资料',
    );
    await scrollDetailTo(tester, check);
    await tester.tap(check);
    await tester.pumpAndSettle();
    final done = await (db.select(
      db.todos,
    )..where((t) => t.id.equals(subtaskId))).getSingle();
    expect(done.status, 'COMPLETED');

    await tester.tap(find.byTooltip('删除子任务'));
    await tester.pumpAndSettle();
    final deleted = await (db.select(
      db.todos,
    )..where((t) => t.id.equals(subtaskId))).getSingle();
    expect(deleted.deletedAt, isNotNull);

    await tester.tap(find.text('撤销'));
    await tester.pumpAndSettle();
    final restored = await (db.select(
      db.todos,
    )..where((t) => t.id.equals(subtaskId))).getSingle();
    expect(restored.deletedAt, isNull);
  });
}
