/// Chinese/English date vocabulary for the R9 presentation layer.
///
/// Kept under `l10n/` on purpose: this is the dictionary side of the date
/// helpers, so `lib/ui/r9/format.dart` contains no product words of its own.
library;

import 'r9_locale.dart';

const List<String> _weekdaysNarrowZh = ['日', '一', '二', '三', '四', '五', '六'];
const List<String> _weekdaysShortZh = [
  '周日',
  '周一',
  '周二',
  '周三',
  '周四',
  '周五',
  '周六',
];
const List<String> _weekdaysNarrowEn = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];
const List<String> _weekdaysShortEn = [
  'Sun',
  'Mon',
  'Tue',
  'Wed',
  'Thu',
  'Fri',
  'Sat',
];
const List<String> _monthsShortEn = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];
const List<String> _monthsLongEn = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

String r9DateMd(DateTime day) => R9Locale.isZh
    ? '${day.month} 月 ${day.day} 日'
    : '${_monthsShortEn[day.month - 1]} ${day.day}';

String r9DateYmd(DateTime day) => R9Locale.isZh
    ? '${day.year} 年 ${day.month} 月 ${day.day} 日'
    : '${_monthsShortEn[day.month - 1]} ${day.day}, ${day.year}';

String r9DateWeekdayNarrow(DateTime day) {
  final index = day.weekday % 7;
  return R9Locale.isZh
      ? _weekdaysNarrowZh[index]
      : _weekdaysNarrowEn[index];
}

String r9DateWeekdayShort(DateTime day) {
  final index = day.weekday % 7;
  return R9Locale.isZh ? _weekdaysShortZh[index] : _weekdaysShortEn[index];
}

String r9DateMonthLabel(DateTime day) => R9Locale.isZh
    ? '${day.year} 年 ${day.month} 月'
    : '${_monthsLongEn[day.month - 1]} ${day.year}';

String r9DateDurationText(int minutes) {
  if (minutes <= 0) return R9Locale.isZh ? '0 分钟' : '0 min';
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  if (R9Locale.isZh) {
    if (hours == 0) return '$rest 分钟';
    if (rest == 0) return '$hours 小时';
    return '$hours 小时 $rest 分钟';
  }
  if (hours == 0) return '$rest min';
  if (rest == 0) return '${hours}h';
  return '${hours}h ${rest}m';
}

String r9DateRelativeDay(DateTime date, DateTime today) {
  final diff = DateTime(date.year, date.month, date.day)
      .difference(DateTime(today.year, today.month, today.day))
      .inDays;
  if (diff == 0) return R9Locale.isZh ? '今天' : 'Today';
  if (diff == 1) return R9Locale.isZh ? '明天' : 'Tomorrow';
  if (diff == 2) return R9Locale.isZh ? '后天' : 'In 2 days';
  if (diff == -1) return R9Locale.isZh ? '昨天' : 'Yesterday';
  if (diff > 2 && diff < 7) return r9DateWeekdayShort(date);
  if (diff < -1 && diff > -8) return r9DateWeekdayShort(date);
  if (diff >= 7 && diff < 14) {
    return R9Locale.isZh
        ? '下${r9DateWeekdayShort(date)}'
        : 'Next ${r9DateWeekdayShort(date)}';
  }
  return r9DateMd(date);
}

String r9DateRepeatLabel(String? rrule) {
  if (rrule == null || rrule.isEmpty) return '';
  final rule = rrule.toUpperCase();
  final zh = R9Locale.isZh;
  if (rule.contains('FREQ=DAILY')) return zh ? '每天' : 'Daily';
  if (rule.contains('FREQ=WEEKLY')) return zh ? '每周' : 'Weekly';
  if (rule.contains('FREQ=MONTHLY')) return zh ? '每月' : 'Monthly';
  if (rule.contains('FREQ=YEARLY')) return zh ? '每年' : 'Yearly';
  return zh ? '重复' : 'Repeats';
}

String r9DatePriorityLabel(int priority) => switch (priority) {
  3 => R9Locale.isZh ? '高' : 'High',
  2 => R9Locale.isZh ? '中' : 'Medium',
  1 => R9Locale.isZh ? '低' : 'Low',
  _ => R9Locale.isZh ? '无' : 'None',
};
