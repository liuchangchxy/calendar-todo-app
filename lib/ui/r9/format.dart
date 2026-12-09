/// R9.1 date and time helpers, copied from the prototype's `U` helpers.
///
/// Pure arithmetic lives here; the Chinese/English *words* live in
/// `lib/l10n/r9_date_strings.dart` so this file stays free of product copy.
library;

import '../../l10n/r9_date_strings.dart';

DateTime r9Day(DateTime value) => DateTime(value.year, value.month, value.day);

bool r9SameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

DateTime r9AddDays(DateTime day, int days) =>
    DateTime(day.year, day.month, day.day + days);

DateTime r9StartOfMonth(DateTime day) => DateTime(day.year, day.month);

DateTime r9AddMonths(DateTime day, int months) =>
    DateTime(day.year, day.month + months);

String r9Two(int value) => value.toString().padLeft(2, '0');

String r9Md(DateTime day) => r9DateMd(day);

String r9MdShort(DateTime day) => '${day.month}/${day.day}';

String r9Ymd(DateTime day) => r9DateYmd(day);

String r9WeekdayNarrow(DateTime day) => r9DateWeekdayNarrow(day);

String r9WeekdayShort(DateTime day) => r9DateWeekdayShort(day);

String r9MonthLabel(DateTime day) => r9DateMonthLabel(day);

String r9Clock(DateTime value) => '${r9Two(value.hour)}:${r9Two(value.minute)}';

String r9MinClock(int minutes) {
  final clamped = minutes.clamp(0, 1440);
  if (clamped == 1440) return '24:00';
  return '${r9Two(clamped ~/ 60)}:${r9Two(clamped % 60)}';
}

int r9Minutes(DateTime value) => value.hour * 60 + value.minute;

String r9DurationText(DateTime start, DateTime end) =>
    r9DateDurationText(end.difference(start).inMinutes);

String r9RelativeDay(DateTime date, DateTime today) =>
    r9DateRelativeDay(date, today);

/// A deadline label: date plus clock only when the deadline carries a time.
String r9DeadlineText(DateTime due, bool hasTime, DateTime today) {
  final day = r9RelativeDay(due, today);
  return hasTime ? '$day ${r9Clock(due)}' : day;
}

int r9OverdueDays(DateTime due, DateTime today) {
  final diff = r9Day(today).difference(r9Day(due)).inDays;
  return diff > 0 ? diff : 0;
}

/// Monday-first month grid, padded to complete weeks.
List<DateTime> r9MonthGrid(DateTime anchor) {
  final first = r9StartOfMonth(anchor);
  final offset = (first.weekday + 6) % 7;
  final start = r9AddDays(first, -offset);
  return List.generate(42, (index) => r9AddDays(start, index));
}

/// Monday-first seven-day week containing [day].
List<DateTime> r9WeekDays(DateTime day) {
  final offset = (day.weekday + 6) % 7;
  final monday = r9AddDays(day, -offset);
  return List.generate(7, (index) => r9AddDays(monday, index));
}

/// Seven-day window centred on [day] but never starting after it.
List<DateTime> r9RailWindow(DateTime day, {int length = 7}) {
  final start = r9AddDays(day, -1);
  return List.generate(length, (index) => r9AddDays(start, index));
}

String r9RepeatLabel(String? rrule) => r9DateRepeatLabel(rrule);

String r9PriorityLabel(int priority) => r9DatePriorityLabel(priority);
