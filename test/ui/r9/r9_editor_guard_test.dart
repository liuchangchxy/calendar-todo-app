import 'package:dayspark/domain/providers/ai_provider.dart';
import 'package:dayspark/domain/providers/ai_scheduler_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/r9_harness.dart';

/// Editing an existing object is the one place a stray tap can destroy work.
/// The editor must ask before throwing edits away, and the remote parse action
/// the old product offered must still fill fields from the title.
void main() {
  Future<void> openEditor(WidgetTester tester) async {
    // The fixed footer keeps low-frequency actions under ⋯ (SPEC §11.4).
    await tester.tap(find.byTooltip('更多动作'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('编辑').last);
    await tester.pumpAndSettle();
  }

  r9TestWidgets('closing an edited to-do asks before discarding', (
    tester,
  ) async {
    final db = await pumpR9App(tester, desktop: true);
    final id = await seedTodo(db, summary: '原标题', dueDate: DateTime.now());
    await tester.pumpAndSettle();

    await tester.tap(find.text('原标题').first);
    await tester.pumpAndSettle();
    await openEditor(tester);

    await tester.enterText(find.byType(TextField).first, '新标题');
    await tester.pump();
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();

    expect(find.text('放弃未保存的修改？'), findsOneWidget);
    await tester.tap(find.text('继续编辑'));
    await tester.pumpAndSettle();
    expect(find.text('放弃未保存的修改？'), findsNothing);

    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('放弃修改'));
    await tester.pumpAndSettle();

    final row = await (db.select(
      db.todos,
    )..where((t) => t.id.equals(id))).getSingle();
    expect(row.summary, '原标题');
  });

  r9TestWidgets('AI parse fills only the fields the user left empty', (
    tester,
  ) async {
    final db = await pumpR9App(
      tester,
      desktop: true,
      overrides: [
        aiConfigProvider.overrideWith(
          (ref) async => AiConfig(
            apiKey: 'test-key',
            baseUrl: 'https://example.test/v1',
            model: 'test-model',
          ),
        ),
        parseNaturalLanguageProvider.overrideWithValue(({
          required AiConfig config,
          required String input,
          required String type,
        }) async {
          return {
            'due_date': '2026-12-20',
            'priority': 3,
            'description': '来自模型',
          };
        }),
      ],
    );
    final id = await seedTodo(db, summary: '写周报');
    await tester.pumpAndSettle();

    await tester.tap(find.text('待办').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('写周报').first);
    await tester.pumpAndSettle();
    await openEditor(tester);

    await tester.tap(find.byTooltip('AI 解析'));
    await tester.pumpAndSettle();

    expect(find.textContaining('已填入'), findsOneWidget);
    final row = await (db.select(
      db.todos,
    )..where((t) => t.id.equals(id))).getSingle();
    // Nothing is written until Save: the parse only fills the draft.
    expect(row.summary, '写周报');

    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    final saved = await (db.select(
      db.todos,
    )..where((t) => t.id.equals(id))).getSingle();
    expect(saved.description, '来自模型');
    expect(saved.priority, 3);
    expect(saved.dueDate?.day, 20);
  });

  r9TestWidgets('the composer names the default calendar before a pick', (
    tester,
  ) async {
    await pumpR9App(tester, desktop: true);
    await tester.tap(find.text('记一件事……'));
    await tester.pumpAndSettle();

    // composer.js `draftChips` never draws a calendar chip; the calendar lives
    // in the more panel (`moreRows`: swatch · name · 默认 · chevron). Opening
    // it before a pick must name the same default calendar the write will use.
    await tester.tap(find.byTooltip('展开更多字段'));
    await tester.pumpAndSettle();

    expect(find.text('Personal'), findsWidgets);
    expect(find.text('默认'), findsOneWidget);
  });
  r9TestWidgets('a multi-day all-day event keeps its end day', (tester) async {
    final day1 = DateTime(2026, 12, 10);
    final day3 = DateTime(2026, 12, 12);
    final db = await pumpR9App(
      tester,
      desktop: true,
      initialQuery: {
        'composer': 'event',
        'allDay': 'true',
        'summary': '团建',
        'start': '${day1.millisecondsSinceEpoch}',
        'end': '${day3.millisecondsSinceEpoch}',
      },
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('创建日程').last);
    await tester.pumpAndSettle();

    final row = (await db.select(db.events).get()).single;
    expect(row.isAllDay, isTrue);
    expect(row.startDt, DateTime(2026, 12, 10));
    // Exclusive midnight after the last day — the shape the editor and
    // iCalendar import/export read back.
    expect(row.endDt, DateTime(2026, 12, 13));
  });

  r9TestWidgets('AI breakdown creates real child to-dos after confirmation', (
    tester,
  ) async {
    final db = await pumpR9App(
      tester,
      desktop: true,
      overrides: [
        aiConfigProvider.overrideWith(
          (ref) async => AiConfig(
            apiKey: 'test-key',
            baseUrl: 'https://example.test/v1',
            model: 'test-model',
          ),
        ),
        suggestTaskBreakdownProvider.overrideWithValue(
          (String description) async => ['查资料', '写提纲'],
        ),
      ],
    );
    final parentId = await seedTodo(db, summary: '写论文', dueDate: DateTime.now());
    await tester.pumpAndSettle();

    await tester.tap(find.text('写论文').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('AI 拆解'));
    await tester.pumpAndSettle();

    expect(find.text('查资料'), findsOneWidget);
    await tester.tap(find.text('创建子任务'));
    await tester.pumpAndSettle();

    final children = await (db.select(
      db.todos,
    )..where((t) => t.parentId.equals(parentId))).get();
    expect(children.map((row) => row.summary).toSet(), {'查资料', '写提纲'});
  });
}
