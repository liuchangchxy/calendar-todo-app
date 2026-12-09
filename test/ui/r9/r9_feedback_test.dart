import 'package:dayspark/ui/r9/feedback.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a plain success message is bounded and never persists', () {
    final bounded = r9BoundedSnackBar(const SnackBar(content: Text('saved')));
    expect(bounded.persist, isFalse);
    expect(bounded.duration, r9SuccessSnackDuration);
    expect(bounded.showCloseIcon ?? false, isFalse);
  });

  test('an actionable message gets the undo window and a close affordance', () {
    final bounded = r9BoundedSnackBar(
      SnackBar(
        content: const Text('completed'),
        action: SnackBarAction(label: 'Undo', onPressed: () {}),
      ),
    );
    expect(bounded.persist, isFalse);
    expect(bounded.duration, r9ActionSnackDuration);
    expect(bounded.showCloseIcon, isTrue);
  });

  test('an explicit longer duration is kept but still does not persist', () {
    final bounded = r9BoundedSnackBar(
      SnackBar(
        content: const Text('partial'),
        duration: const Duration(seconds: 7),
        action: SnackBarAction(label: 'Undo', onPressed: () {}),
      ),
    );
    expect(bounded.persist, isFalse);
    expect(bounded.duration, const Duration(seconds: 7));
  });

  testWidgets('new feedback replaces current and queued messages', (
    tester,
  ) async {
    final key = GlobalKey<ScaffoldMessengerState>();
    await tester.pumpWidget(
      MaterialApp(
        scaffoldMessengerKey: key,
        home: const Scaffold(body: Text('Body')),
      ),
    );
    key.currentState!.showSnackBar(const SnackBar(content: Text('old')));
    key.currentState!.showSnackBar(const SnackBar(content: Text('queued')));
    await tester.pumpAndSettle();
    key.currentState!.showR9SnackBar(const SnackBar(content: Text('new')));
    await tester.pumpAndSettle();
    expect(find.text('old'), findsNothing);
    expect(find.text('queued'), findsNothing);
    expect(find.text('new'), findsOneWidget);
  });
}
