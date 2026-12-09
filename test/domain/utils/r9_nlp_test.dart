import 'package:dayspark/domain/utils/r9_nlp.dart';
import 'package:flutter_test/flutter_test.dart';

/// One sentence may name several reminder leads (§11.1 / §18.2). The parser
/// keeps them in the order the user wrote them, folds duplicates, leaves
/// unrelated durations in the title, and reports leads it cannot use.
void main() {
  final base = DateTime(2026, 12, 10, 9);

  group('single lead', () {
    test('Chinese 提前 N 分钟', () {
      final r = parseR9Nlp('明天下午三点写论文，提醒我提前 15 分钟', base: base);
      expect(r?.date, DateTime(2026, 12, 11));
      expect(r?.hour, 15);
      expect(r?.remindMinutesList, [15]);
    });

    test('Chinese reminder cue with a bare duration', () {
      final r = parseR9Nlp('提醒我 30 分钟', base: base);
      expect(r?.remindMinutesList, [30]);
    });

    test('Chinese suffix 前', () {
      final r = parseR9Nlp('明天三点交报告 2 小时前提醒我', base: base);
      expect(r?.remindMinutesList, [120]);
    });

    test('English 15 minutes before', () {
      final r = parseR9Nlp(
        'Write the paper tomorrow at 3pm, remind me 15 minutes before',
        base: base,
      );
      expect(r?.date, DateTime(2026, 12, 11));
      expect(r?.hour, 15);
      expect(r?.remindMinutesList, [15]);
    });

    test('English reminder without a duration keeps the 15-minute default', () {
      final r = parseR9Nlp('remind me', base: base);
      expect(r?.remindMinutesList, [15]);
    });
  });

  group('multiple leads', () {
    test('Chinese 提前一天和提前一小时', () {
      final r = parseR9Nlp('明天下午 3 点交报告，提前一天和提前一小时提醒我', base: base);
      expect(r?.date, DateTime(2026, 12, 11));
      expect(r?.hour, 15);
      expect(r?.remindMinutesList, [1440, 60]);
      expect(r?.reminderErrors, isEmpty);
    });

    test('Chinese connector chain keeps the written order', () {
      final r = parseR9Nlp('明天三点交报告，提前 1 天、30 分钟提醒我', base: base);
      expect(r?.remindMinutesList, [1440, 30]);
    });

    test('English 1 day and 1 hour before', () {
      final r = parseR9Nlp(
        'Write the paper tomorrow at 3pm and remind me 1 day and 1 hour before',
        base: base,
      );
      expect(r?.remindMinutesList, [1440, 60]);
    });

    test('duplicates collapse, including equivalent units', () {
      final r = parseR9Nlp('明天三点交报告，提前 1 天，提前 24 小时提醒我', base: base);
      expect(r?.remindMinutesList, [1440]);
    });

    test('unrelated durations in the title are not leads', () {
      final r = parseR9Nlp('写 2 小时论文，提醒我 15 分钟', base: base);
      expect(r?.remindMinutesList, [15]);
    });

    test('a bare past date is not a reminder lead', () {
      final r = parseR9Nlp('整理 3 天前的报告', base: base);
      expect(r, isNull);
    });
  });

  group('invalid leads', () {
    test('zero is reported, not silently dropped', () {
      final r = parseR9Nlp('明天三点交报告，提前 0 分钟提醒我', base: base);
      expect(r?.remindMinutesList, isEmpty);
      expect(r?.reminderErrors, isNotEmpty);
    });

    test('more than a year is reported', () {
      final r = parseR9Nlp('明天三点交报告，提前 400 天提醒我', base: base);
      expect(r?.remindMinutesList, isEmpty);
      expect(r?.reminderErrors, isNotEmpty);
    });

    test('a recognised bad lead suppresses the English default', () {
      final r = parseR9Nlp('remind me 0 minutes before', base: base);
      expect(r?.remindMinutesList, isEmpty);
      expect(r?.reminderErrors, isNotEmpty);
    });
  });

  test('lead phrases are stripped from the title, not unrelated durations', () {
    expect(stripR9ReminderLeads('交报告，提前一天和提前一小时'), isNot(contains('提前')));
    expect(stripR9ReminderLeads('交报告，提前一天和提前一小时'), contains('交报告'));
    expect(stripR9ReminderLeads('写 2 小时论文'), '写 2 小时论文');
  });
}
