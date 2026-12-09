import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/r9_harness.dart';

void main() {
  r9TestWidgets('opening a to-do detail and editing its title writes the record', (
    tester,
  ) async {
    final db = await pumpR9App(tester, locale: const Locale('en'));
    final id = await seedTodo(
      db,
      summary: 'Water the plants',
      dueDate: DateTime.now(),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Water the plants'));
    await tester.pumpAndSettle();

    // R9.1: the detail title itself is the edit affordance; the header no
    // longer carries a pencil.
    await tester.tap(find.text('Water the plants').last);
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'Water the ferns');
    await tester.tap(find.text('Save').last);
    await tester.pumpAndSettle();

    final row = await (db.select(
      db.todos,
    )..where((t) => t.id.equals(id))).getSingle();
    expect(row.summary, 'Water the ferns');
  });
}
