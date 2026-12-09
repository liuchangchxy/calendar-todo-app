import 'package:dayspark/l10n/r9_editor_strings.dart';
import 'package:dayspark/l10n/r9_locale.dart';
import 'package:dayspark/l10n/r9_strings.dart';
import 'package:dayspark/ui/r9/format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => R9Locale.code = 'zh');

  test('shared copy switches between Chinese and English', () {
    R9Locale.code = 'zh';
    expect(r9s.today, '今天');
    expect(r9s.openItems(3), '3 项未完成');
    expect(r9s.overdueDays(2), '逾期 2 天');

    R9Locale.code = 'en';
    expect(r9s.today, 'Today');
    expect(r9s.openItems(3), '3 open');
    expect(r9s.overdueDays(2), 'Overdue 2 d');
  });

  test('date vocabulary follows the resolved language', () {
    R9Locale.code = 'zh';
    final day = DateTime(2026, 12, 6);
    expect(r9Md(day), '12 月 6 日');
    expect(r9Ymd(day), '2026 年 12 月 6 日');
    expect(r9WeekdayShort(day), '周日');
    expect(r9MonthLabel(day), '2026 年 12 月');
    expect(r9RelativeDay(DateTime(2026, 12, 7), day), '明天');
    expect(r9RepeatLabel('FREQ=WEEKLY'), '每周');
    expect(r9RepeatLabel('FREQ=WEEKLY;BYDAY=MO'), '每周 · 周一');
    expect(r9RepeatLabel('FREQ=DAILY;INTERVAL=2'), '每 2 天');
    expect(
      r9RepeatLabel('FREQ=WEEKLY;BYDAY=MO,WE;COUNT=8'),
      '每周 · 周一、周三 · 共 8 次',
    );
    expect(r9PriorityLabel(3), '高');

    R9Locale.code = 'en';
    expect(r9Md(day), 'Dec 6');
    expect(r9Ymd(day), 'Dec 6, 2026');
    expect(r9WeekdayShort(day), 'Sun');
    expect(r9MonthLabel(day), 'December 2026');
    expect(r9RelativeDay(DateTime(2026, 12, 7), day), 'Tomorrow');
    expect(r9RepeatLabel('FREQ=WEEKLY'), 'Weekly');
    expect(r9RepeatLabel('FREQ=WEEKLY;BYDAY=MO'), 'Weekly · Mon');
    expect(
      r9RepeatLabel('FREQ=WEEKLY;BYDAY=MO,WE;COUNT=8'),
      'Weekly · Mon, Wed · 8 times',
    );
    expect(r9PriorityLabel(3), 'High');
  });

  test('event footer scope names the span and never prints a bool', () {
    final strings = R9EditorStrings.language('zh');
    expect(
      strings.eventFootScope(
        DateTime(2026, 12, 4),
        DateTime(2026, 12, 7),
        true,
      ),
      '12 月 4 日 – 12 月 7 日 · 全天',
    );
    expect(
      strings.eventFootScope(
        DateTime(2026, 12, 7, 10),
        DateTime(2026, 12, 7, 11),
        false,
      ),
      '12 月 7 日 10:00–11:00',
    );
    expect(
      R9EditorStrings.language('en').eventFootScope(
        DateTime(2026, 12, 4),
        DateTime(2026, 12, 7),
        true,
      ),
      'Dec 4 – Dec 7 · All day',
    );
  });

  test('duration and deadline text localize as a unit', () {
    final start = DateTime(2026, 12, 6, 9);
    R9Locale.code = 'zh';
    expect(
      r9DurationText(start, start.add(const Duration(minutes: 90))),
      '1 小时 30 分钟',
    );
    expect(r9DeadlineText(DateTime(2026, 12, 6, 18), true, start), '今天 18:00');

    R9Locale.code = 'en';
    expect(
      r9DurationText(start, start.add(const Duration(minutes: 90))),
      '1h 30m',
    );
    expect(
      r9DeadlineText(DateTime(2026, 12, 6, 18), true, start),
      'Today 18:00',
    );
  });
}
