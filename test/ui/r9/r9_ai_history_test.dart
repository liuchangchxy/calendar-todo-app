import 'package:dayspark/ui/r9/pages/ai_proposal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Proposal history is part of the product, not a session decoration: it keeps
/// the newest eight entries (not the oldest eight) and survives a restart.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  R9ProposalRecord record(int index) => R9ProposalRecord(
    id: 'p$index',
    query: 'sentence $index',
    items: [
      R9ProposalItem(
        kind: R9ProposalKind.todo,
        kindLabel: 'To-do',
        calendarId: 1,
        title: 'task $index',
        text: 'task $index',
        status: R9ProposalStatus.applied,
      ),
    ],
    at: DateTime(2026, 1, 1, 0, index),
    applied: true,
    undoSnapshot: const [R9UndoEntry(kind: R9ProposalKind.todo, recordId: 7)],
  );

  Future<void> flushPersistence() async {
    // The notifier writes through SharedPreferences' future; give it a turn.
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
  }

  test('keeps the newest eight proposals, not the first eight', () async {
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(r9AiProposalsProvider.notifier);

    for (var i = 0; i < 10; i++) {
      notifier.add(record(i));
    }

    final ids = container.read(r9AiProposalsProvider).map((r) => r.id).toList();
    expect(ids, ['p2', 'p3', 'p4', 'p5', 'p6', 'p7', 'p8', 'p9']);
  });

  test('restores the history (with undo entries) after a restart', () async {
    SharedPreferences.setMockInitialValues({});
    final first = ProviderContainer();
    final notifier = first.read(r9AiProposalsProvider.notifier);
    notifier.add(record(0));
    notifier.add(record(1));
    await flushPersistence();
    first.dispose();

    final second = ProviderContainer();
    addTearDown(second.dispose);
    final restored = second.read(r9AiProposalsProvider.notifier);
    // Reading builds the notifier; loading is asynchronous.
    await flushPersistence();

    final state = second.read(r9AiProposalsProvider);
    expect(state.map((r) => r.id), ['p0', 'p1']);
    expect(state.first.items.single.title, 'task 0');
    expect(state.first.undoSnapshot.single.recordId, 7);
    expect(state.first.at, DateTime(2026, 1, 1));
    expect(restored.byId('p1')?.query, 'sentence 1');
  });
}
