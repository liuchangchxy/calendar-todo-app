import 'package:dayspark/data/local/database/app_database.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';

import '../../support/r9_harness.dart';

/// The detail pane lists each planned execution block and lets the user
/// release one. The frozen prototype draws the same rows; a bare count left
/// the plan visible on the calendar but unreachable from the to-do.
void main() {
  r9TestWidgets('a planned block is listed and cancelling it offers undo', (
    tester,
  ) async {
    final db = await pumpR9App(tester, desktop: true);
    final todoId = await seedTodo(
      db,
      summary: '写周报',
      dueDate: DateTime.now(),
    );
    final start = DateTime.now().add(const Duration(hours: 2));
    final allocId = await db
        .into(db.taskAllocations)
        .insert(
          TaskAllocationsCompanion.insert(
            todoId: Value(todoId),
            startAt: start,
            endAt: start.add(const Duration(hours: 1)),
            state: const Value('active'),
          ),
        );
    await tester.pumpAndSettle();

    await tester.tap(find.text('写周报').first);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(find.textContaining('写周报'), findsWidgets);
    expect(find.text('1 段计划'), findsWidgets);
    expect(find.byTooltip('取消这段计划'), findsOneWidget);

    await tester.tap(find.byTooltip('取消这段计划'));
    await tester.pumpAndSettle();

    final cancelled = await (db.select(
      db.taskAllocations,
    )..where((a) => a.id.equals(allocId))).getSingle();
    expect(cancelled.state, 'cancelledByUser');
    expect(find.text('已取消这段计划'), findsOneWidget);

    await tester.tap(find.text('撤销'));
    await tester.pumpAndSettle();

    final active = await (db.select(db.taskAllocations)
          ..where((a) => a.todoId.equals(todoId))
          ..where((a) => a.state.equals('active')))
        .get();
    expect(active, hasLength(1));
    expect(
      active.single.startAt.millisecondsSinceEpoch,
      start.millisecondsSinceEpoch,
    );
  });

  r9TestWidgets('tapping a planned block reschedules it', (tester) async {
    final db = await pumpR9App(tester, desktop: true);
    final today = DateTime.now();
    final start = DateTime(today.year, today.month, today.day, 10);
    final todoId = await seedTodo(
      db,
      summary: '写周报',
      dueDate: today,
    );
    final allocId = await db
        .into(db.taskAllocations)
        .insert(
          TaskAllocationsCompanion.insert(
            todoId: Value(todoId),
            startAt: start,
            endAt: start.add(const Duration(hours: 1)),
            state: const Value('active'),
          ),
        );
    await tester.pumpAndSettle();

    await tester.tap(find.text('写周报').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('10:00–11:00'), findsWidgets);

    // The detail pane's row is last: the Today agenda behind it also names the
    // same interval.
    await tester.tap(find.textContaining('10:00–11:00').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('30 分钟'));
    await tester.pump();
    await tester.tap(find.text('应用'));
    await tester.pumpAndSettle();

    final row = await (db.select(
      db.taskAllocations,
    )..where((a) => a.id.equals(allocId))).getSingle();
    expect(
      row.endAt.difference(row.startAt).inMinutes,
      30,
    );
  });

  r9TestWidgets('suggested slots come from real free time and create a plan', (
    tester,
  ) async {
    final db = await pumpR9App(tester, desktop: true);
    final today = DateTime.now();
    final todoId = await seedTodo(db, summary: '写周报', dueDate: today);
    await tester.pumpAndSettle();

    await tester.tap(find.text('写周报').first);
    await tester.pumpAndSettle();
    expect(find.text('建议时间'), findsOneWidget);

    await tester.tap(find.text('建议时间'));
    await tester.pumpAndSettle();
    expect(find.text('可用时段'), findsOneWidget);

    // Every offered slot is a real free interval; accepting one writes it.
    final slotFinder = find.text('空闲');
    expect(slotFinder, findsWidgets);
    await tester.tap(slotFinder.first);
    await tester.pumpAndSettle();

    final rows = await (db.select(
      db.taskAllocations,
    )..where((a) => a.todoId.equals(todoId))).get();
    expect(rows, hasLength(1));
    expect(rows.single.state, 'active');
  });

  r9TestWidgets('the section-head Schedule action opens the picker', (
    tester,
  ) async {
    final db = await pumpR9App(tester, desktop: true);
    await seedTodo(db, summary: '写周报', dueDate: DateTime.now());
    await tester.pumpAndSettle();

    await tester.tap(find.text('写周报').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('安排时间'));
    await tester.pumpAndSettle();

    expect(find.text('计划执行时间'), findsOneWidget);
  });
}
