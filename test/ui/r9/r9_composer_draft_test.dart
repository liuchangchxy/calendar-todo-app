import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dayspark/ui/r9/composer_draft.dart';

void main() {
  late ProviderContainer container;

  setUp(() {
    container = ProviderContainer();
  });

  tearDown(() => container.dispose());

  R9ComposerDraft? draft() => container.read(r9ComposerProvider);

  void open(R9ComposerSeed seed, {DateTime? now}) {
    container.read(r9ComposerProvider.notifier).open(seed, now: now);
  }

  test('default start rounds up to the next half hour, including midnight', () {
    open(
      const R9ComposerSeed(kind: R9ComposerKind.event),
      now: DateTime(2026, 12, 8, 10, 7),
    );
    expect(draft()!.eventStart, DateTime(2026, 12, 8, 10, 30));

    // 23:45 is the case where modular arithmetic used to wrap back to 00:00
    // of the same day, i.e. a start in the past.
    open(
      const R9ComposerSeed(kind: R9ComposerKind.event, replace: true),
      now: DateTime(2026, 12, 8, 23, 45),
    );
    expect(draft()!.eventStart, DateTime(2026, 12, 9));
  });

  test('a deep link all-day end names the last visible day', () {
    open(
      R9ComposerSeed(
        kind: R9ComposerKind.event,
        allDay: true,
        date: DateTime(2026, 12, 8),
        start: DateTime(2026, 12, 8),
        end: DateTime(2026, 12, 10),
      ),
      now: DateTime(2026, 12, 1, 9),
    );
    final seeded = draft()!;
    expect(seeded.eventStart, DateTime(2026, 12, 8));
    // Storage and the picker use the exclusive midnight after the last day.
    expect(seeded.eventEnd, DateTime(2026, 12, 11));
  });

  test('a new entry keeps a live draft until the user confirms replacing it', () {
    open(
      R9ComposerSeed(
        kind: R9ComposerKind.todo,
        title: '买牛奶',
        date: DateTime(2026, 12, 8),
      ),
      now: DateTime(2026, 12, 8, 9),
    );

    final next = R9ComposerSeed(
      kind: R9ComposerKind.todo,
      title: '写周报',
      date: DateTime(2026, 12, 9),
      fresh: true,
    );
    open(next, now: DateTime(2026, 12, 8, 9, 5));
    expect(draft()!.title, '买牛奶');

    open(next.confirmReplace(), now: DateTime(2026, 12, 8, 9, 6));
    expect(draft()!.title, '写周报');
  });
}
