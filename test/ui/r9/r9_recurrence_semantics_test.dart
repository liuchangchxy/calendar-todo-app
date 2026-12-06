import 'package:flutter_test/flutter_test.dart';
import 'package:dayspark_recurrence/dayspark_recurrence.dart';

import 'package:dayspark/ui/r9/pages/editors.dart';

void main() {
  group('R9RepeatDraft keeps rules the editor cannot express', () {
    test('DAILY with BYDAY is unsupported instead of dropped on save', () {
      const raw = 'FREQ=DAILY;BYDAY=MO,WE';
      final draft = R9RepeatDraft.fromRule(raw);
      expect(draft.isUnsupported, isTrue);
      expect(draft.unsupportedRule, raw);
    });

    test('MONTHLY with BYDAY is unsupported instead of a silent rewrite', () {
      const raw = 'FREQ=MONTHLY;BYDAY=1MO';
      final draft = R9RepeatDraft.fromRule(raw);
      expect(draft.isUnsupported, isTrue);
      expect(draft.unsupportedRule, raw);
    });

    test('WEEKLY BYDAY remains editable and round-trips', () {
      const raw = 'FREQ=WEEKLY;BYDAY=MO,WE';
      final draft = R9RepeatDraft.fromRule(raw);
      expect(draft.isUnsupported, isFalse);
      expect(
        draft.toRrule(
          valueType: RecurrenceValueType.date,
          anchor: DateTime(2026, 12, 7),
        ),
        raw,
      );
    });
  });
}
