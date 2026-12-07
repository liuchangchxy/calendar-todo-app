import 'package:dayspark/ui/r9/composer_draft.dart';
import 'package:dayspark/ui/r9/state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('opening settings preserves the selected detail', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final workspace = container.read(r9WorkspaceProvider.notifier);
    workspace.openTodo(42);
    workspace.openOverlay(R9Overlay.settings);
    workspace.closeOverlay();
    expect(container.read(r9WorkspaceProvider).todoDetailId, 42);
  });

  test('a fresh entry does not discard a populated draft', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final composer = container.read(r9ComposerProvider.notifier);
    composer.open(const R9ComposerSeed());
    composer.setTitle('Important draft');
    composer.open(
      const R9ComposerSeed(kind: R9ComposerKind.event, fresh: true),
    );
    expect(container.read(r9ComposerProvider)?.title, 'Important draft');
  });

  test('a confirmed replacement does discard the populated draft', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final composer = container.read(r9ComposerProvider.notifier);
    composer.open(const R9ComposerSeed());
    composer.setTitle('Important draft');
    composer.open(
      const R9ComposerSeed(
        kind: R9ComposerKind.event,
        fresh: true,
      ).confirmReplace(),
    );
    final draft = container.read(r9ComposerProvider);
    expect(draft?.title, isEmpty);
    expect(draft?.kind, R9ComposerKind.event);
  });
}
