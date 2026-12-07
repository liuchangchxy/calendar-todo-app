import 'package:dayspark/ui/r9/feedback.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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
