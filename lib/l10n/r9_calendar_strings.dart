import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// R9.1 calendar copy in Chinese and English.
///
/// The new calendar page must never carry user-visible bare copy. Keeping the
/// table next to the other l10n files also makes the two languages reviewable
/// side by side.
class R9CalendarStrings {
  const R9CalendarStrings._(this.locale, this.zh);

  factory R9CalendarStrings.of(BuildContext context) {
    final locale = Localizations.localeOf(context);
    return R9CalendarStrings._(locale, locale.languageCode == 'zh');
  }

  final Locale locale;
  final bool zh;

  String _t(String zhText, String enText) => zh ? zhText : enText;

  String get calendar => _t('日历', 'Calendar');
  String get month => _t('月', 'Month');
  String get week => _t('周', 'Week');
  String get day => _t('日', 'Day');
  String get today => _t('今天', 'Today');
  String get previous => _t('上一页', 'Previous');
  String get next => _t('下一页', 'Next');
  String get pickDate => _t('选择日期', 'Select date');
  String get retry => _t('重试', 'Retry');
  String get loadFailed =>
      _t('日历数据加载失败，请重试', 'Calendar data could not be loaded. Please retry.');

  String get showCalendars => _t('显示日历', 'Show calendars');
  String get calendarsShown => _t('显示日历', 'Calendars shown');
  String get defaultCalendar => _t('默认', 'Default');
  String get shown => _t('显示', 'Shown');
  String get hidden => _t('隐藏', 'Hidden');
  String get done => _t('完成', 'Done');
  String get showAll => _t('全部显示', 'Show all');
  String get filterNote => _t(
    '只控制浏览可见性；不改对象归属，也不影响新建对象的默认日历。',
    'Controls browsing visibility only. Ownership and the default calendar for new items are unchanged.',
  );

  String calendarCount(int visible, int total) =>
      _t('日历 $visible/$total', 'Calendars $visible/$total');

  String get dayView => _t('日视图', 'Day view');
  String get allDay => _t('全天', 'All day');
  String get plan => _t('计划', 'Plan');
  String get plannedExecution => _t('计划执行', 'Planned work');
  String get deadline => _t('截止', 'Due');
  String get dueOffTimeline => _t('截止 · 不占时间轴', 'Due · not on the timeline');
  String get overdueOffTimeline =>
      _t('逾期 · 不占时间轴', 'Overdue · not on the timeline');
  String get overdue => _t('逾期', 'Overdue');

  String get agendaEmptyTitle => _t('这天没有安排', 'Nothing scheduled');
  String get agendaEmptyBody => _t(
    '日程、计划执行和截止会按时间出现在这里。',
    'Events, planned work, and deadlines appear here in time order.',
  );

  String itemCount(int count) =>
      _t('$count 项', count == 1 ? '1 item' : '$count items');
  String moreCount(int count) => '+$count';

  String get newEvent => _t('新建日程', 'New event');
  String get newTodo => _t('新建待办', 'New todo');
  String get newEventHint =>
      _t('在选中的时段创建日程', 'Create an event in this time slot');
  String get newTodoHint =>
      _t('创建待办并占用这段计划执行', 'Create a todo and plan this time slot');
  String get slotNote =>
      _t('这段时间会预填；不会自动创建截止。', 'The time is prefilled. No deadline is created.');
  String get pickExistingTodo => _t('挑选已有待办', 'Pick an existing to-do');
  String get pickExistingTodoHint =>
      _t('从待安排里选一件', 'Choose one from the unscheduled list');
  String get pickExistingTitle => _t('挑选已有待办', 'Pick an existing to-do');
  String get pickExistingEmpty => _t('没有可安排的待办。', 'Nothing to schedule.');
  String get pickExistingSearchHint => _t('搜索', 'Search');
  String get movedUndo => _t('计划已移动', 'Plan moved');
  String get eventMovedUndo => _t('日程已移动', 'Event moved');
  String get undo => _t('撤销', 'Undo');
  String get undoBlocked => _t(
    '撤销没有执行：之后又被修改，当前状态保持不变。',
    'Undo skipped: it was changed again since. Nothing changed.',
  );
  String movedEventTo(String date, String clock) =>
      _t('已移动「日程」到 $date $clock', 'Moved the event to $date $clock');
  String arranged(String date, String start, String end) =>
      _t('已安排 $date $start–$end', 'Scheduled $date $start–$end');
  String get addEventOrTodo => _t('添加日程或待办', 'Add an event or todo');
  String get add => _t('新建', 'Add');
  String get shortcutN => 'N';

  String get dragTailBlocked => _t(
    '跨日计划的后半段不能单独拖动。',
    'A later segment of a cross-day plan cannot be dragged on its own.',
  );
  String get dragEventTailBlocked => _t(
    '跨日日程的后半段不能单独拖动。',
    'A later segment of a cross-day event cannot be dragged on its own.',
  );
  String get dragRecurringBlocked => _t(
    '重复日程不能直接拖动；请编辑系列时间。',
    'A repeating event cannot be dragged; edit the series time instead.',
  );
  String get moveFailed => _t('移动失败，请重试。', 'Could not move it. Try again.');
  String get resizedUndo => _t('已调整结束时间', 'End time adjusted');
  String get resizeTooShort => _t(
    '结束时间至少要比开始晚 15 分钟。',
    'The end must be at least 15 minutes after the start.',
  );
  String get moved => _t('已移动', 'Moved');
  String get backToNow => _t('回到现在', 'Back to now');

  // ── 待安排 planning rail ──────────────────────────────────────────────────
  String get planning => _t('待安排', 'To schedule');
  String get planningSearch => _t('搜索待安排', 'Search to schedule');
  String get planningSearchHint => _t('标题', 'Title');
  String get planningClose => _t('收起待安排', 'Hide to schedule');
  String get planningGroupOverdue => _t('逾期未安排', 'Overdue, unscheduled');
  String get planningGroupToday => _t('今天截止未安排', 'Due today, unscheduled');
  String get planningGroupSeries => _t('重复系列', 'Recurring series');
  String get planningGroupLater => _t('之后有截止', 'Due later');
  String get planningGroupNone => _t('无截止', 'No deadline');
  String get planningEmptyAll => _t(
    '所有待办都已有计划执行时间。空白的一天也是安排的一部分。',
    'Every to-do already has planned time. An empty day is part of the plan too.',
  );
  String planningEmptyQuery(String query) =>
      _t('没有匹配「$query」的待安排项。', 'Nothing to schedule matches “$query”.');
  String planningArrange(String title) => _t('安排 $title', 'Schedule $title');
  String get planningNote => _t(
    '点 ＋ 打开带 Apply 的时段编辑器，为待办创建计划执行。',
    'Tap ＋ to open the slot editor and plan time for the to-do.',
  );

  /// Phone month/week footer: `mobile.js` `.m-weak` — “打开待安排 · N 项”.
  String get planningOpenBar => _t('打开待安排', 'Open to schedule');
  String get planningPickOne =>
      _t('从待安排里挑一件', 'Pick one from the unscheduled list');
  String get planningOpenLink => _t('打开 Planning', 'Open Planning');
  String planningOpenCount(int count) =>
      _t('$count 项', count == 1 ? '1 item' : '$count items');

  // mobile.js `mobileDay`: blank hours are real actions on the phone too.
  String get blankSlots => _t('空白时段', 'Blank hours');
  String get blankSlotsHint => _t('点一小时新建', 'Tap an hour to create');

  // core.js `U.md` / `DS.monthLabel`: Chinese dates keep the spaces around the
  // units ("12 月 7 日", "2026 年 12 月"), exactly like the rest of R9.1.
  String monthYear(DateTime date) => zh
      ? '${date.year} 年 ${date.month} 月'
      : DateFormat.yMMMM(locale.toString()).format(date);

  String monthDay(DateTime date) => zh
      ? '${date.month} 月 ${date.day} 日'
      : DateFormat.MMMd(locale.toString()).format(date);

  String weekdayShort(DateTime date) =>
      DateFormat.E(locale.toString()).format(date);

  String dayTitle(DateTime date) => '${monthDay(date)} ${weekdayShort(date)}';

  /// Desktop Week header: calendar.js prints `U.mdShort(ws) + ' – ' + U.mdShort(end)`
  /// ("12/7 – 12/13"), not two long dates.
  String weekRange(DateTime start, DateTime end) => zh
      ? '${start.month}/${start.day} – ${end.month}/${end.day}'
      : '${DateFormat.MMMd(locale.toString()).format(start)} – '
            '${DateFormat.MMMd(locale.toString()).format(end)}';

  /// Monday-first narrow weekday label for the month header.
  String weekdayNarrow(int weekday) {
    const zhLabels = ['一', '二', '三', '四', '五', '六', '日'];
    const enLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final index = (weekday - 1).clamp(0, 6);
    return (zh ? zhLabels : enLabels)[index];
  }

  /// The desktop month header spells the weekday out (calendar.js `.mh` uses
  /// 周一…周日); the phone grid keeps the single character.
  String weekdayColumn(int weekday) {
    final index = (weekday - 1).clamp(0, 6);
    return zh
        ? '周${const ['一', '二', '三', '四', '五', '六', '日'][index]}'
        : const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][index];
  }

  String clock(DateTime value) => '${_two(value.hour)}:${_two(value.minute)}';

  String clockMinutes(int minutes) {
    final clamped = minutes.clamp(0, 1440);
    if (clamped == 1440) return '24:00';
    return '${_two(clamped ~/ 60)}:${_two(clamped % 60)}';
  }

  String timeRangeMinutes(int start, int end) =>
      '${clockMinutes(start)}–${clockMinutes(end)}';

  String relativeDay(DateTime date, DateTime today) {
    final diff = _day(date).difference(_day(today)).inDays;
    if (diff == 0) return _t('今天', 'Today');
    if (diff == 1) return _t('明天', 'Tomorrow');
    if (diff == 2) return _t('后天', 'In 2 days');
    if (diff == -1) return _t('昨天', 'Yesterday');
    if (diff == -2) return _t('前天', '2 days ago');
    if (diff > 2 && diff < 7) return weekdayShort(date);
    if (diff < -2 && diff > -7) return weekdayShort(date);
    if (diff >= 7 && diff < 14) {
      return _t('下${weekdayShort(date)}', 'Next ${weekdayShort(date)}');
    }
    if (diff <= -7 && diff > -14) {
      return _t('上${weekdayShort(date)}', 'Last ${weekdayShort(date)}');
    }
    return monthDay(date);
  }

  String deadlineText(DateTime due, bool hasTime, DateTime today) {
    final day = relativeDay(due, today);
    return hasTime ? '$day ${clock(due)}' : day;
  }

  String overdueDays(int days) => _t('逾期 $days 天', '$days days overdue');

  /// calendar.js `planSide`: an unscheduled row's meta reads
  /// `工作 · 逾期 12/4` for a past deadline and `工作 · 12/7 截止` otherwise.
  String planningOverdue(String date) => _t('逾期 $date', 'Overdue $date');
  String planningDue(String date) => _t('$date 截止', 'Due $date');

  static String _two(int value) => value.toString().padLeft(2, '0');

  static DateTime _day(DateTime value) =>
      DateTime(value.year, value.month, value.day);
}
