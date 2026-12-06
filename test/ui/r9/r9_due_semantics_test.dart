import 'package:flutter_test/flutter_test.dart';
import 'package:dayspark_recurrence/dayspark_recurrence.dart';

import 'package:dayspark/domain/records/todo_occurrence.dart';
import 'package:dayspark/ui/r9/data.dart';

void main() {
  group('a deadline is a point', () {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    test(
      'a passed clock is overdue; a date-only deadline is valid all day',
      () {
        expect(
          r9DueOverdue(
            now.subtract(const Duration(minutes: 1)),
            today,
            hasTime: true,
          ),
          isTrue,
        );
        expect(r9DueOverdue(today, today, hasTime: false), isFalse);
        expect(
          r9DueOverdue(now.add(const Duration(days: 1)), today, hasTime: true),
          isFalse,
        );
        expect(
          r9DueOverdue(
            now.subtract(const Duration(days: 2)),
            today,
            hasTime: true,
          ),
          isTrue,
        );
      },
    );
  });

  group('a recurring instance uses its own date and time', () {
    test('DATE occurrence projects the nominal civil day', () {
      final occurrence = TodoOccurrence(
        todoSyncId: 'series',
        occurrenceId: 'series@2026-12-08',
        nominalAnchor: LocalDate(2026, 12, 8),
        resolvedStartInstant: null,
        timeZone: 'Asia/Shanghai',
      );
      expect(r9OccurrenceDue(occurrence), DateTime(2026, 12, 8));
      expect(r9OccurrenceHasTime(occurrence), isFalse);
    });

    test('DATE-TIME occurrence projects its resolved instant', () {
      final instant = DateTime.utc(2026, 12, 8, 1);
      final occurrence = TodoOccurrence(
        todoSyncId: 'series',
        occurrenceId: 'series@2026-12-08T09:00:00',
        nominalAnchor: LocalDateTime(2026, 12, 8, 9, 0, 0),
        resolvedStartInstant: instant,
        timeZone: 'Asia/Shanghai',
      );
      expect(r9OccurrenceDue(occurrence), instant.toLocal());
      expect(r9OccurrenceHasTime(occurrence), isTrue);
    });
  });
}
