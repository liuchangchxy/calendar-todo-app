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
  return R9Locale.isZh ? _weekdaysNarrowZh[index] : _weekdaysNarrowEn[index];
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
  final diff = DateTime(
    date.year,
    date.month,
    date.day,
  ).difference(DateTime(today.year, today.month, today.day)).inDays;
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

/// The prototype's `DS.repLabel`: cadence, interval, weekly weekdays and a
/// finite count. A weekly rule that names its days prints them (`每周 · 周一`),
/// which is what the Today / Todo row meta relies on to explain a series.
String r9DateRepeatLabel(String? rrule) {
  if (rrule == null || rrule.isEmpty) return '';
  final rule = rrule.toUpperCase();
  final zh = R9Locale.isZh;
  final parts = <String, String>{};
  for (final chunk in rule.split(';')) {
    final eq = chunk.indexOf('=');
    if (eq > 0) parts[chunk.substring(0, eq)] = chunk.substring(eq + 1);
  }
  final interval = int.tryParse(parts['INTERVAL'] ?? '') ?? 1;
  final freq = parts['FREQ'] ?? '';
  String? base;
  if (freq == 'DAILY') {
    base = interval <= 1
        ? (zh ? '每天' : 'Daily')
        : (zh ? '每 $interval 天' : 'Every $interval days');
  } else if (freq == 'WEEKLY') {
    base = interval <= 1
        ? (zh ? '每周' : 'Weekly')
        : (zh ? '每 $interval 周' : 'Every $interval weeks');
    final byDay = (parts['BYDAY'] ?? '')
        .split(',')
        .map((token) => _repeatWeekday(token.trim()))
        .whereType<String>()
        .toList();
    if (byDay.isNotEmpty) {
      base = '$base · ${byDay.join(zh ? '、' : ', ')}';
    }
  } else if (freq == 'MONTHLY') {
    base = interval <= 1
        ? (zh ? '每月' : 'Monthly')
        : (zh ? '每 $interval 个月' : 'Every $interval months');
  } else if (freq == 'YEARLY') {
    base = interval <= 1
        ? (zh ? '每年' : 'Yearly')
        : (zh ? '每 $interval 年' : 'Every $interval years');
  }
  base ??= zh ? '重复' : 'Repeats';
  final count = int.tryParse(parts['COUNT'] ?? '');
  if (count != null && count > 0) {
    base = zh ? '$base · 共 $count 次' : '$base · $count times';
  }
  return base;
}

const List<String> _repeatWeekdayCodes = [
  'MO',
  'TU',
  'WE',
  'TH',
  'FR',
  'SA',
  'SU',
];

/// `MO` → 周一 / Mon. A leading `+1MO` (nth weekday) keeps its weekday word.
String? _repeatWeekday(String token) {
  if (token.isEmpty) return null;
  final code = token.length > 2 ? token.substring(token.length - 2) : token;
  final index = _repeatWeekdayCodes.indexOf(code);
  if (index < 0) return null;
  return R9Locale.isZh
      ? '周${const ['一', '二', '三', '四', '五', '六', '日'][index]}'
      : const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][index];
}

String r9DatePriorityLabel(int priority) => switch (priority) {
  3 => R9Locale.isZh ? '高' : 'High',
  2 => R9Locale.isZh ? '中' : 'Medium',
  1 => R9Locale.isZh ? '低' : 'Low',
  _ => R9Locale.isZh ? '无' : 'None',
};
