import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dayspark/ui/r9/recent_done.dart';

void main() {
  testWidgets('each completed row keeps its own five-second window', (
    tester,
  ) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(r9RecentDoneProvider.notifier);

    notifier.mark(todoId: 1, group: 'today');
    await tester.pump(const Duration(seconds: 3));
    notifier.mark(todoId: 2, group: 'today');

    // The second completion must not restart the first row's timer.
    await tester.pump(const Duration(seconds: 3));
    expect(
      container.read(r9RecentDoneProvider).map((record) => record.todoId),
      [2],
    );

    await tester.pump(const Duration(seconds: 3));
    expect(container.read(r9RecentDoneProvider), isEmpty);
  });
}
