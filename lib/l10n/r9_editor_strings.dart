import 'package:flutter/widgets.dart';

/// Chinese/English copy for the R9 to-do and event detail/editor surfaces.
///
/// The frozen R9.1 prototype supplies the Chinese wording; the English column
/// is a faithful product translation. Detail pages, the full editor sheets and
/// every inline picker read their user-visible text from here so no raw string
/// drifts into `lib/ui`.
final class R9EditorStrings {
  const R9EditorStrings(this.locale);

  R9EditorStrings.language(String languageCode) : locale = Locale(languageCode);

  final Locale locale;

  static R9EditorStrings of(BuildContext context) =>
      R9EditorStrings(Localizations.localeOf(context));

  bool get zh => locale.languageCode.toLowerCase().startsWith('zh');

  // ── Shared vocabulary ───────────────────────────────────────────────────
  String get todo => zh ? '待办' : 'To-do';
  String get todoPlural => zh ? '待办' : 'To-dos';
  String get event => zh ? '日程' : 'Event';
  String get eventPlural => zh ? '日程' : 'Events';
  String get calendar => zh ? '日历' : 'Calendar';
  String get close => zh ? '关闭' : 'Close';
  String get back => zh ? '返回' : 'Back';
  String get cancel => zh ? '取消' : 'Cancel';
  String get apply => zh ? '应用' : 'Apply';
  String get save => zh ? '保存' : 'Save';
  String get saving => zh ? '保存中…' : 'Saving…';
  String get saved => zh ? '已保存' : 'Saved';
  String get unsavedTitle => zh ? '放弃未保存的修改？' : 'Discard unsaved changes?';
  String get unsavedBody =>
      zh ? '关闭后，这次编辑不会保存。' : 'Closing now will not save this edit.';
  String get keepEditing => zh ? '继续编辑' : 'Keep editing';
  String get discardChanges => zh ? '放弃修改' : 'Discard changes';
  String get aiParse => zh ? 'AI 解析' : 'AI parse';
  String get aiParseNeedsTitle =>
      zh ? '先填写标题，再让 AI 解析' : 'Add a title before asking AI to parse it';
  String get aiParseNeedsConfig => zh
      ? '还没有配置 AI。请在 设置 · AI 中填写服务与密钥。'
      : 'AI is not configured yet. Add a service and key in Settings · AI.';
  String aiFilledFields(String fields) =>
      zh ? '已填入：$fields' : 'Filled: $fields';
  String get aiNothingFilled =>
      zh ? '没有可自动填入的字段' : 'Nothing was left to fill automatically';
  String get aiParseFailed => zh
      ? '解析失败，请检查 AI 设置后重试'
      : 'Could not parse; check the AI settings and try again';
  String get edit => zh ? '编辑' : 'Edit';
  String get add => zh ? '添加' : 'Add';
  String get remove => zh ? '移除' : 'Remove';
  String get delete => zh ? '删除' : 'Delete';
  String get done => zh ? '完成' : 'Done';
  String get undo => zh ? '撤销' : 'Undo';
  String get none => zh ? '无' : 'None';
  String get notSet => zh ? '未设置' : 'Not set';
  String get more => zh ? '更多' : 'More';
  String get moreActions => zh ? '更多动作' : 'More actions';
  String get retry => zh ? '重试' : 'Retry';
  String get clear => zh ? '清除' : 'Clear';
  String get required => zh ? '必填' : 'Required';
  String get choose => zh ? '选择' : 'Choose';

  // ── Date / time vocabulary ──────────────────────────────────────────────
  static const List<String> _monthsEn = [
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
  static const List<String> _monthsLongEn = [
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
  static const List<String> _weekdaysEn = [
    'Sun',
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
  ];
  static const List<String> _weekdaysZh = [
    '周日',
    '周一',
    '周二',
    '周三',
    '周四',
    '周五',
    '周六',
  ];
  static const List<String> _weekdaysNarrowZh = [
    '日',
    '一',
    '二',
    '三',
    '四',
    '五',
    '六',
  ];
  static const List<String> _weekdaysNarrowEn = [
    'S',
    'M',
    'T',
    'W',
    'T',
    'F',
    'S',
  ];

  String get today => zh ? '今天' : 'Today';
  String get tomorrow => zh ? '明天' : 'Tomorrow';
  String get yesterday => zh ? '昨天' : 'Yesterday';
  String get dayAfterTomorrow => zh ? '后天' : 'In 2 days';

  String monthDay(DateTime value) => zh
      ? '${value.month} 月 ${value.day} 日'
      : '${_monthsEn[value.month - 1]} ${value.day}';

  String monthDayShort(DateTime value) => '${value.month}/${value.day}';

  String monthDayYear(DateTime value) => zh
      ? '${value.year} 年 ${value.month} 月 ${value.day} 日'
      : '${_monthsEn[value.month - 1]} ${value.day}, ${value.year}';

  String monthTitle(DateTime value) => zh
      ? '${value.year} 年 ${value.month} 月'
      : '${_monthsLongEn[value.month - 1]} ${value.year}';

  String weekday(DateTime value) {
    final index = value.weekday % 7;
    return zh ? _weekdaysZh[index] : _weekdaysEn[index];
  }

  String weekdayNarrow(DateTime value) {
    final index = value.weekday % 7;
    return zh ? _weekdaysNarrowZh[index] : _weekdaysNarrowEn[index];
  }

  String clock(DateTime value) => '${_two(value.hour)}:${_two(value.minute)}';

  String dateAndClock(DateTime value) =>
      '${monthDay(value)} ${weekday(value)} ${clock(value)}';

  String relative(DateTime value, DateTime today) {
    final day = DateTime(value.year, value.month, value.day);
    final base = DateTime(today.year, today.month, today.day);
    final diff = day.difference(base).inDays;
    if (diff == 0) return this.today;
    if (diff == 1) return tomorrow;
    if (diff == 2) return dayAfterTomorrow;
    if (diff == -1) return yesterday;
    if (diff > 2 && diff < 7) return weekday(value);
    if (diff < -1 && diff > -8) return weekday(value);
    if (diff >= 7 && diff < 14) {
      return zh ? '下${weekday(value)}' : 'Next ${weekday(value)}';
    }
    return monthDay(value);
  }

  String relativeDateTime(DateTime value, DateTime today) =>
      '${relative(value, today)} ${clock(value)}';

  String deadlineLabel(DateTime? due, bool hasTime, DateTime today) {
    if (due == null) return noDue;
    final day = relative(due, today);
    return hasTime ? '$day ${clock(due)}' : day;
  }

  String get dateOnly => zh ? '仅日期' : 'Date only';

  /// detail.js `dueLine`: the detail row prints the absolute date, not a
  /// relative day — `12 月 7 日 17:00` — and a date-only deadline says so.
  String detailDeadline(DateTime due, bool hasTime) {
    final date = monthDay(due);
    return hasTime ? '$date ${clock(due)}' : '$date · $dateOnly';
  }

  /// detail.js `.dp-sub` for a to-do: `12 月 7 日`, or `未排日期` when the
  /// to-do has no deadline at all.
  String detailSubDay(DateTime? due) =>
      due == null ? (zh ? '未排日期' : 'No date') : monthDay(due);

  /// detail.js `.dp-sub` for an event: the relative day plus its duration,
  /// `今天 · 1 小时 30 分钟`.
  String detailSubEvent(DateTime start, DateTime today, String duration) =>
      '${relative(start, today)} · $duration';

  /// `.section-h button` on the 计划执行 head: `新增` once a block exists,
  /// `安排时间` while the list is empty.
  String planHeadAction(bool hasPlans) =>
      hasPlans ? (zh ? '新增' : 'New') : addPlan;

  /// `.section-h button` on the 标签 head: `编辑` when tags exist,
  /// `添加标签` when the list is empty.
  String tagHeadAction(bool hasTags) =>
      hasTags ? edit : (zh ? '添加标签' : 'Add tag');

  /// `.section-h button` on the 附件 head: `添加`.
  String get attachHeadAction => add;

  /// `.section-h .ct` beside 子任务: `0/1`.
  String subtaskHeadCount(int done, int total) => '$done/$total';

  /// detail.js `· 已逾期` suffix beside a passed deadline.
  String get overdueSuffix => zh ? '已逾期' : 'Overdue';

  /// detail.js plan row meta: `1 段` / `2 段`.
  String planSegments(int count) =>
      zh ? '$count 段' : '$count block${count == 1 ? '' : 's'}';

  /// detail.js reminder line: `1 条 · 今天 16:45`.
  String detailReminderCount(int count) => zh ? '$count 条' : '$count';
  String get withTime => zh ? '日期 + 时间' : 'Date + time';
  String get noDue => zh ? '无截止' : 'No deadline';
  String get allDay => zh ? '全天' : 'All day';
  String get date => zh ? '日期' : 'Date';
  String get startDate => zh ? '开始日期' : 'Start date';
  String get endDate => zh ? '结束日期' : 'End date';
  String get startTime => zh ? '开始时间' : 'Start time';
  String get endTime => zh ? '结束时间' : 'End time';
  String get dueDate => zh ? '截止日期' : 'Due date';
  String get dueTime => zh ? '截止时间' : 'Due time';
  String get start => zh ? '开始' : 'Start';
  String get end => zh ? '结束' : 'End';
  String get time => zh ? '时间' : 'Time';
  String get durationLabel => zh ? '时长' : 'Duration';

  String duration(DateTime start, DateTime end) {
    final minutes = end.difference(start).inMinutes;
    if (minutes <= 0) return zh ? '0 分钟' : '0 min';
    final hours = minutes ~/ 60;
    final rest = minutes % 60;
    if (zh) {
      if (hours == 0) return '$rest 分钟';
      if (rest == 0) return '$hours 小时';
      return '$hours 小时 $rest 分钟';
    }
    if (hours == 0) return '$rest min';
    if (rest == 0) return '${hours}h';
    return '${hours}h ${rest}m';
  }

  String overdueDays(int days) => zh ? '逾期 $days 天' : 'Overdue $days d';

  String timeRange(DateTime start, DateTime end, {required bool allDay}) {
    if (allDay) {
      final inclusiveEnd = end.isAfter(start)
          ? _dateOnly(end.subtract(const Duration(minutes: 1)))
          : _dateOnly(start);
      final sameDay =
          inclusiveEnd.year == start.year &&
          inclusiveEnd.month == start.month &&
          inclusiveEnd.day == start.day;
      if (sameDay) return '${monthDay(start)} · ${this.allDay}';
      return '${monthDay(start)} – ${monthDay(inclusiveEnd)} · ${this.allDay}';
    }
    final sameDay =
        start.year == end.year &&
        start.month == end.month &&
        start.day == end.day;
    final head = '${monthDay(start)} ${clock(start)}';
    final tail = sameDay ? clock(end) : '${monthDay(end)} ${clock(end)}';
    return '$head – $tail · ${duration(start, end)}';
  }

  /// The display day of a canonical occurrence id — `v2:DATE:2026-12-06`,
  /// `v1:DT:2026-12-06T21:00:00@Asia/Shanghai` or the legacy
  /// `v1:DATE:2026-12-06@Asia/Shanghai`. An unparseable id falls back to the
  /// raw string rather than silently claiming today.
  String occurrenceDay(String occurrenceId) {
    final match = RegExp(
      r'^v[12]:(?:DATE:|DT:)(\d{4}-\d{2}-\d{2})',
    ).firstMatch(occurrenceId);
    final parsed = match == null ? null : DateTime.tryParse(match.group(1)!);
    if (parsed != null) return monthDay(parsed);
    return occurrenceId;
  }

  // ── Status / priority / repeat ──────────────────────────────────────────
  String get status => zh ? '状态' : 'Status';
  String get statusNeedsAction => zh ? '待处理' : 'Needs action';
  String get statusInProcess => zh ? '进行中' : 'In progress';
  String get statusCompleted => zh ? '已完成' : 'Completed';
  String get statusCancelled => zh ? '已取消' : 'Cancelled';

  String statusLabel(String status) {
    switch (status) {
      case 'COMPLETED':
        return statusCompleted;
      case 'CANCELLED':
        return statusCancelled;
      case 'IN-PROCESS':
        return statusInProcess;
      default:
        return statusNeedsAction;
    }
  }

  String get priority => zh ? '优先级' : 'Priority';
  String get priorityNone => zh ? '无' : 'None';
  String get priorityLow => zh ? '低' : 'Low';
  String get priorityMedium => zh ? '中' : 'Medium';
  String get priorityHigh => zh ? '高' : 'High';

  String priorityLabel(int priority) => switch (priority) {
    3 => priorityHigh,
    2 => priorityMedium,
    1 => priorityLow,
    _ => priorityNone,
  };

  String get repeat => zh ? '重复' : 'Repeat';
  String get repeatNever => zh ? '不重复' : 'Does not repeat';
  String get repeatDaily => zh ? '每天' : 'Every day';
  String get repeatWeekly => zh ? '每周' : 'Every week';
  String get repeatMonthly => zh ? '每月' : 'Every month';
  String get repeatYearly => zh ? '每年' : 'Every year';
  String get repeats => zh ? '重复' : 'Repeats';

  String repeatSummary(String? rrule) {
    final parts = _ruleParts(rrule);
    if (parts == null) return repeatNever;
    final freq = parts['FREQ'];
    if (freq == null) return repeats;
    final interval = int.tryParse(parts['INTERVAL'] ?? '1') ?? 1;
    final days = _ruleWeekdays(parts['BYDAY']);
    final monthDays = (parts['BYMONTHDAY'] ?? '')
        .split(',')
        .where((value) => value.isNotEmpty)
        .toList();

    String base;
    switch (freq) {
      case 'DAILY':
        base = interval <= 1
            ? repeatDaily
            : (zh ? '每 $interval 天' : 'Every $interval days');
        break;
      case 'WEEKLY':
        if (days.isNotEmpty) {
          final list = days.join(zh ? '、' : ', ');
          base = interval <= 1
              ? (zh ? '每周 $list' : 'Weekly on $list')
              : (zh
                    ? '每 $interval 周 · $list'
                    : 'Every $interval weeks on $list');
        } else {
          base = interval <= 1
              ? repeatWeekly
              : (zh ? '每 $interval 周' : 'Every $interval weeks');
        }
        break;
      case 'MONTHLY':
        if (monthDays.isNotEmpty) {
          final list = monthDays.join(zh ? '、' : ', ');
          base = interval <= 1
              ? (zh ? '每月 $list 日' : 'Monthly on day $list')
              : (zh
                    ? '每 $interval 个月 · $list 日'
                    : 'Every $interval months on day $list');
        } else {
          base = interval <= 1
              ? repeatMonthly
              : (zh ? '每 $interval 个月' : 'Every $interval months');
        }
        break;
      case 'YEARLY':
        base = interval <= 1
            ? repeatYearly
            : (zh ? '每 $interval 年' : 'Every $interval years');
        break;
      default:
        return repeats;
    }

    final count = int.tryParse(parts['COUNT'] ?? '');
    if (count != null && count > 0) {
      return zh ? '$base · 共 $count 次' : '$base · $count times';
    }
    final until = repeatUntil(rrule);
    if (until != null) {
      return zh
          ? '$base · 至 ${monthDay(until)}'
          : '$base · until ${monthDay(until)}';
    }
    return base;
  }

  DateTime? repeatUntil(String? rrule) {
    final parts = _ruleParts(rrule);
    final raw = parts?['UNTIL'];
    if (raw == null) return null;
    if (RegExp(r'^\d{8}$').hasMatch(raw)) {
      final year = int.tryParse(raw.substring(0, 4));
      final month = int.tryParse(raw.substring(4, 6));
      final day = int.tryParse(raw.substring(6, 8));
      if (year == null || month == null || day == null) return null;
      return DateTime(year, month, day);
    }
    if (RegExp(r'^\d{8}T\d{6}Z$').hasMatch(raw)) {
      final parsed = DateTime.utc(
        int.parse(raw.substring(0, 4)),
        int.parse(raw.substring(4, 6)),
        int.parse(raw.substring(6, 8)),
        int.parse(raw.substring(9, 11)),
        int.parse(raw.substring(11, 13)),
        int.parse(raw.substring(13, 15)),
      );
      return parsed.toLocal();
    }
    return DateTime.tryParse(raw);
  }

  int? repeatCount(String? rrule) {
    final raw = _ruleParts(rrule)?['COUNT'];
    return raw == null ? null : int.tryParse(raw);
  }

  Map<String, String>? _ruleParts(String? rrule) {
    if (rrule == null || rrule.trim().isEmpty) return null;
    final raw = rrule.trim().startsWith('RRULE:')
        ? rrule.trim().substring(6)
        : rrule.trim();
    final result = <String, String>{};
    for (final component in raw.split(';')) {
      final index = component.indexOf('=');
      if (index <= 0) continue;
      result[component.substring(0, index).toUpperCase()] = component
          .substring(index + 1)
          .toUpperCase();
    }
    return result;
  }

  List<String> _ruleWeekdays(String? byDay) {
    if (byDay == null || byDay.isEmpty) return const [];
    final result = <String>[];
    for (final token in byDay.split(',')) {
      final code = token.trim().replaceAll(RegExp(r'^[-+]?\d+'), '');
      final index = const [
        'SU',
        'MO',
        'TU',
        'WE',
        'TH',
        'FR',
        'SA',
      ].indexOf(code);
      if (index < 0) continue;
      result.add(zh ? _weekdaysZh[index] : _weekdaysEn[index]);
    }
    return result;
  }

  // ── Detail surface ──────────────────────────────────────────────────────
  String get nothingSelected => zh ? '没有选中的对象' : 'Nothing selected';
  String get todoLoadFailed =>
      zh ? '这条待办读不出来' : 'This to-do could not be loaded';
  String get todoGone =>
      zh ? '这条待办已不在库存里' : 'This to-do is no longer available';
  String get eventLoadFailed =>
      zh ? '这个日程读不出来' : 'This event could not be loaded';
  String get eventGone =>
      zh ? '这个日程已不在库存里' : 'This event is no longer available';
  String get thisOccurrence => zh ? '本次' : 'This occurrence';
  String get series => zh ? '系列' : 'Series';
  String get seriesFieldLocked => zh
      ? '这一项属于整个系列；请切到系列修改。'
      : 'This field belongs to the whole series; switch to the series to change it.';

  /// detail.js names the field in every lock toast (`截止属于整个系列；本次只能
  /// 在系列设置里修改`), so the user knows exactly what the series owns.
  String seriesFieldLockedFor(String field) => zh
      ? '$field属于整个系列；请切到系列设置修改'
      : '$field belongs to the whole series; change it in the series settings';
  String get repeatingSeries => zh ? '重复系列' : 'Repeating series';
  String get viewSeries => zh ? '切到系列' : 'View series';
  String occurrenceBadge(String day) =>
      zh ? '本次 · $day' : 'This occurrence · $day';

  /// The compact `.dp-head .badge.series` form: `本次 · 12/6`.
  String occurrenceBadgeShort(String day) => zh ? '本次 · $day' : 'This · $day';
  String get seriesBadge => repeatingSeries;
  String get completedBadge => zh ? '已完成' : 'Done';
  String get skippedBadge => zh ? '已跳过' : 'Skipped';
  String get cancelledBadge => zh ? '已取消' : 'Cancelled';

  // ── Scope line / header badge (detail.js `scopeBadge`, `.dp-sub`) ────────
  /// `.dp-head .badge.series` on a series entry: the bare `系列`.
  String get seriesShort => series;

  /// `.dp-sub` for a repeating to-do's series entry.
  String get detailSubSeries => zh ? '整个系列' : 'Whole series';

  /// `.dp-sub` for one occurrence: `本次 · 12 月 6 日`.
  String detailSubOccurrence(String day) =>
      zh ? '本次 · $day' : 'This occurrence · $day';

  /// `.dp-sub` on a child to-do: `属于「写论文第三章」`.
  String detailSubChild(String parent) =>
      zh ? '属于「$parent」' : 'Part of “$parent”';

  /// `.scopeline .badge` on a repeating to-do: `重复待办`.
  String get repeatTodoBadge => zh ? '重复待办' : 'Repeating to-do';

  /// `.scopeline` on an event occurrence: `本次日期 12 月 6 日`.
  String occurrenceDateLine(String day) => zh ? '本次日期 $day' : 'This date $day';

  /// `dueLine`'s `本次派生` tag: an occurrence's deadline comes from the series.
  String get derivedDueTag => zh ? '本次派生' : 'From series';

  /// detail.js `.lockhint` on an occurrence's title.
  String get seriesTitleLocked => zh ? '标题属于整个系列' : 'Title belongs to series';

  /// detail.js `.lockhint` on an event occurrence's title.
  String get occurrenceReadOnly => zh ? '本次只读' : 'Occurrence is read-only';

  /// `.section-h .ct` over the 内容 head on a to-do occurrence.
  String get seriesContentCount => zh ? '整个系列' : 'Whole series';

  /// `.dp-foot` primary on a repeating to-do's series entry (U122).
  String get chooseOccurrence => zh ? '选择实例' : 'Choose occurrence';

  /// detail.js 计划执行 field on an occurrence: `本次 1 段 · 系列共 3 段`.
  String planOccurrenceField(int count, int seriesCount) => zh
      ? '本次 $count 段 · 系列共 $seriesCount 段'
      : '$count here · $seriesCount in series';

  /// The same field when this occurrence has no block of its own.
  String planOccurrenceEmpty(int seriesCount) =>
      zh ? '本次未安排 · 系列共 $seriesCount 段' : 'None here · $seriesCount in series';

  /// `.section-h .ct` over 计划执行 on an occurrence: `仅 12/6 这一次`.
  String planHeadOccurrence(String day) => zh ? '仅 $day 这一次' : 'Only $day';

  /// `.sub-row .w3`: a subtask's meta — `子待办 · 继承「学习」`.
  String subtaskMeta(String calendar) =>
      zh ? '子待办 · 继承「$calendar」' : 'Subtask · inherits “$calendar”';
  String subtaskMetaRepeating(String rule, String calendar) => zh
      ? '重复子待办 · $rule · 继承「$calendar」'
      : 'Repeating subtask · $rule · inherits “$calendar”';

  /// The `.ok-note` under the subtask list.
  String get subtaskInheritNote => zh
      ? '子任务是独立的待办；继承父待办的日历，不继承截止、安排、优先级、提醒。'
      : 'Subtasks are standalone to-dos: they inherit the parent calendar, not its due date, plans, priority or reminders.';

  /// `.dp-foot .scope` on an event occurrence: `12 月 6 日 – 12 月 9 日 · 全天`.
  String eventFootScope(DateTime start, DateTime end, bool isAllDay) {
    final sameDay =
        start.year == end.year &&
        start.month == end.month &&
        start.day == end.day;
    final range = sameDay
        ? monthDay(start)
        : '${monthDay(start)} – ${monthDay(end)}';
    if (isAllDay) return '$range · $allDay';
    return sameDay ? '${monthDay(start)} ${clock(start)}–${clock(end)}' : range;
  }

  String get due => zh ? '截止' : 'Due';
  String get planExecution => zh ? '计划执行' : 'Planned execution';
  String get plannedSegments => zh ? '段计划' : 'planned blocks';
  String planCount(int count) =>
      zh ? '$count 段计划' : '$count planned block${count == 1 ? '' : 's'}';
  String get unscheduled => zh ? '未安排' : 'Not scheduled';
  String get addPlan => zh ? '安排时间' : 'Schedule time';
  String get cancelPlan => zh ? '取消这段计划' : 'Cancel this block';
  String get planCancelled => zh ? '已取消这段计划' : 'Planned block cancelled';
  String get planCancelledFailed =>
      zh ? '取消计划失败，请重试' : 'Could not cancel the block; try again';
  String get noPlans => zh
      ? '还没有计划执行时间。安排只影响「什么时候做」，不改截止。'
      : 'No planned blocks yet. Scheduling changes when you do it — never the due date.';

  /// detail.js on an occurrence with no block of its own: the same `.ok-note`
  /// shape, scoped to this date.
  String get noPlansThisOccurrence => zh
      ? '这一次还没有计划执行时间。安排只影响「什么时候做」，不改截止。'
      : 'No planned block on this date yet. Scheduling changes when you do it — never the due date.';
  String planRange(DateTime start, DateTime end) =>
      '${monthDay(start)} ${weekday(start)} · ${clock(start)}–${clock(end)}';
  String get suggestTimes => zh ? '建议时间' : 'Suggest times';
  String get suggestedSlots => zh ? '可用时段' : 'Available slots';
  String get noFreeSlots =>
      zh ? '未来 7 天没有空闲时段。' : 'No free slot in the next 7 days.';
  String get slotBusy => zh
      ? '这个时段刚刚被占用了，请另选一个。'
      : 'That slot just became busy; pick another one.';
  String get freeSlot => zh ? '空闲' : 'Free';
  String get aiBreakdown => zh ? 'AI 拆解' : 'AI breakdown';
  String get breakdownIntro =>
      zh ? '将创建以下子任务：' : 'These subtasks will be created:';
  String get breakdownEmpty =>
      zh ? '没有得到可用的子任务。' : 'No usable subtasks came back.';
  String breakdownAdded(int count) =>
      zh ? '已添加 $count 个子任务' : 'Added $count subtask(s)';
  String get aiBreakdownFailed =>
      zh ? '拆解失败，请检查 AI 设置。' : 'Breakdown failed; check the AI settings.';
  String get breakdownConfirm => zh ? '创建子任务' : 'Create subtasks';
  String get reminders => zh ? '提醒' : 'Reminders';
  String reminderCount(int count) => zh ? '$count 条提醒' : '$count reminder(s)';
  String get tags => zh ? '标签' : 'Tags';
  String get notes => zh ? '备注' : 'Notes';
  String get noNotes => zh ? '还没有备注。' : 'No notes yet.';
  String get noTags => zh ? '没有标签。' : 'No tags.';
  String get noReminders => zh ? '还没有提醒。' : 'No reminders yet.';
  String get attachments => zh ? '附件' : 'Attachments';
  String get noAttachments => zh ? '还没有附件。' : 'No attachments yet.';
  String get subtasks => zh ? '子任务' : 'Subtasks';
  String get addSubtask => zh ? '添加子任务' : 'Add subtask';
  String get subtaskHint => zh ? '子任务标题' : 'Subtask title';
  String get noSubtasks => zh ? '还没有子任务。' : 'No subtasks yet.';
  String get removeSubtask => zh ? '删除子任务' : 'Delete subtask';
  String subtaskProgress(int done, int total) =>
      zh ? '$done/$total 已完成' : '$done/$total done';
  String subtaskAdded(String title) =>
      zh ? '已添加子任务「$title」' : 'Added subtask “$title”';
  String subtaskRemoved(String title) =>
      zh ? '已删除子任务「$title」' : 'Deleted subtask “$title”';
  String get subtaskEmptyTitle => zh ? '子任务需要标题' : 'A subtask needs a title';
  String subtaskCheck(String title) =>
      zh ? '完成子任务 $title' : 'Complete subtask $title';
  String get location => zh ? '地点' : 'Location';
  String get noLocation => zh ? '未设置地点' : 'No location';
  String get organizer => zh ? '整理' : 'Organize';
  String get content => zh ? '内容' : 'Content';
  String get timeSection => zh ? '时间' : 'Time';
  String get createdAt => zh ? '创建于' : 'Created';
  String get updatedAt => zh ? '更新于' : 'Updated';
  String get editTodo => zh ? '编辑待办' : 'Edit to-do';
  String get editEvent => zh ? '编辑日程' : 'Edit event';
  String get changeTime => zh ? '改时间' : 'Change time';
  String get editTitle => zh ? '编辑标题' : 'Edit title';
  String get editNotes => zh ? '编辑备注' : 'Edit notes';
  String get editMoreFields => zh ? '更多字段' : 'More fields';
  String get markComplete => zh ? '完成' : 'Complete';
  String get markIncomplete => zh ? '取消完成' : 'Mark incomplete';
  String get arrange => zh ? '安排' : 'Schedule';
  String get moveToTrash => zh ? '移到回收站' : 'Move to trash';
  String get deleteSeries => zh ? '删除整个系列' : 'Delete whole series';
  String get deleteThisOccurrence => zh ? '删除本次' : 'Delete this occurrence';
  String get skipThisOccurrence => zh ? '跳过本次' : 'Skip this occurrence';
  String skippedThisOccurrence(String summary) =>
      zh ? '已跳过本次：$summary' : 'Skipped this instance: $summary';
  String get deleteSeriesBody => zh
      ? '整个重复系列会移到回收站，所有日期都不再显示。'
      : 'The whole repeating series moves to Trash; every occurrence disappears.';
  String deleteOccurrenceBody(String day) => zh
      ? '只删除 $day 这一次，其他日期保留。'
      : 'Only $day is removed; the other dates stay.';
  String get movedToTrash => zh ? '已移到回收站' : 'Moved to trash';
  String movedToTrashNamed(String name) =>
      zh ? '已移到回收站：$name' : 'Moved to trash: $name';
  String get deleted => zh ? '已删除' : 'Deleted';
  String occurrenceDeleted(String day) =>
      zh ? '已删除本次 $day；其他日期保留' : 'Deleted $day; other dates remain';
  String get seriesDeleted => zh ? '已删除整个系列' : 'Deleted the whole series';
  String get deleteFailed =>
      zh ? '删除没有完成，请重试' : 'Delete did not complete. Retry.';
  String get openAttachment => zh ? '打开附件' : 'Open attachment';
  String get removeAttachment => zh ? '移除附件' : 'Remove attachment';
  String get attachmentOpenFailed =>
      zh ? '这个文件暂时无法打开' : 'This file could not be opened';
  String get attachmentUnavailable => zh
      ? '附件内容不可用；可能只存在于另一台设备。'
      : 'The attachment body is unavailable; it may only exist on another device.';
  String get attachmentLocalOnly => zh ? '仅本机' : 'This device only';
  String get attachmentSynced => zh ? '已同步' : 'Synced';
  String fileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  String get thisOccurrenceCompletionNote => zh
      ? '这是重复待办的「本次」：完成与安排只影响这一次；标题、备注、优先级、标签、提醒、附件与重复规则属于整个系列。'
      : 'This is one occurrence: completion and scheduling affect this date only; title, notes, priority, tags, reminders, attachments and the repeat rule belong to the whole series.';
  String completionOnlyThis(String day) =>
      zh ? '完成只作用于 $day' : 'Completion only affects $day';
  String get eventOccurrenceNote => zh
      ? '这是重复日程的「本次」：只能删除本次；标题、时间、地点等修改会影响整个系列。'
      : 'This is one occurrence: only “delete this occurrence” is scoped to it; edits to title, time or location affect the whole series.';
  String get eventSeriesNote => zh
      ? '正在编辑整个系列：时间、地点和重复规则的修改会应用到每一次。'
      : 'Editing the whole series: changes to time, location and the repeat rule apply to every occurrence.';
  String get todoSeriesNote => zh
      ? '正在编辑整个系列：标题、截止和重复规则会应用到每一次。'
      : 'Editing the whole series: title, due date and the repeat rule apply to every occurrence.';
  String get completionFailed =>
      zh ? '完成状态没有写入，请重试' : 'Completion could not be saved. Retry.';
  String get selectOccurrence => zh ? '选择哪一次？' : 'Which occurrence?';
  String get selectOccurrenceBody => zh
      ? '重复待办需要指定完成的是哪一次。'
      : 'A repeating to-do needs to know which occurrence you mean.';
  String get noOccurrences =>
      zh ? '这个窗口内没有可用的实例。' : 'No occurrences in this window.';
  String get loadEarlierOccurrences =>
      zh ? '查看更早的实例' : 'Load earlier occurrences';
  String get noEarlierOccurrences =>
      zh ? '没有更早的实例了。' : 'No earlier occurrences.';
  String get occurrenceLoadFailed =>
      zh ? '实例读取失败' : 'Occurrences could not be loaded';
  String get unsupportedLegacyRecurrence => zh
      ? '这条待办来自旧版重复规则，需要先确认它的时间语义才能编辑。'
      : 'This to-do uses an imported repeat rule. Confirm its time semantics before editing.';
  String get legacyRecurrenceLocked => zh
      ? '旧版重复规则已锁定；日期与重复字段暂不可改。'
      : 'The imported repeat rule is locked; date and repeat fields cannot be changed yet.';
  String get unsupportedRepeatRule => zh
      ? '这条日程的重复规则包含当前编辑器不支持的写法，暂时只能保留原规则。'
      : 'This event uses repeat parts the editor cannot express yet; the original rule is preserved.';
  String get switchToSeries => zh ? '切到系列' : 'Switch to series';

  /// detail.js event note link on an occurrence: `切到系列设置`; the todo
  /// occurrence note and footer menu use the shorter `切到系列`.
  String get switchToSeriesSettings =>
      zh ? '切到系列设置' : 'Switch to series settings';

  /// detail.js event note link on the series entry: `回到本次`.
  String get backToOccurrence => zh ? '回到本次' : 'Back to this date';
  String get tagRemoved => zh ? '已移除标签' : 'Tag removed';
  String get reminderRemoved => zh ? '已移除提醒' : 'Reminder removed';
  String get attachmentRemoved => zh ? '已移除附件' : 'Attachment removed';
  String get actionFailed =>
      zh ? '操作没有完成，请重试' : 'That did not complete. Retry.';

  // ── Full editor ─────────────────────────────────────────────────────────
  String get editorTodoTitle => zh ? '编辑待办' : 'Edit to-do';
  String get editorEventTitle => zh ? '编辑日程' : 'Edit event';
  String get titleLabel => zh ? '标题' : 'Title';
  String get titleHintTodo => zh ? '待办标题' : 'To-do title';
  String get titleHintEvent => zh ? '日程标题' : 'Event title';
  String get notesHint => zh ? '写点什么…' : 'Write something…';
  String get titleRequired => zh ? '标题不能为空' : 'A title is required';
  String get startAfterDue =>
      zh ? '开始日期不能晚于截止' : 'Start cannot be after the due date';
  String get endBeforeStart =>
      zh ? '结束需要晚于开始' : 'The end must be after the start';
  String get recurrenceNeedsDate =>
      zh ? '设置重复前需要先有截止日期' : 'Set a due date before adding a repeat rule';
  String get calendarRequired => zh ? '请选择日历' : 'Choose a calendar';
  String get noCalendar => zh ? '还没有可用的日历' : 'No calendar is available';
  String get saveFailed => zh ? '保存失败，请重试' : 'Save failed. Retry.';
  String get associationsFailed => zh
      ? '已有的标签、提醒或附件读取失败'
      : 'Existing tags, reminders or attachments could not be loaded';
  String get repeatEditorTitle => zh ? '重复' : 'Repeat';
  String get repeatFrequency => zh ? '重复方式' : 'Repeats';
  String get repeatEvery => zh ? '每' : 'Every';
  String get repeatUnitDay => zh ? '天一次' : 'day(s)';
  String get repeatUnitWeek => zh ? '周一次' : 'week(s)';
  String get repeatUnitMonth => zh ? '个月一次' : 'month(s)';
  String get repeatUnitYear => zh ? '年一次' : 'year(s)';
  String get repeatWeekdays => zh ? '在这些天' : 'On these days';
  String get repeatEnd => zh ? '结束' : 'Ends';
  String get repeatEndNever => zh ? '永不结束' : 'Never';
  String get repeatEndOn => zh ? '指定日期' : 'On a date';
  String get repeatEndAfter => zh ? '指定次数' : 'After a number';
  String get repeatEndDate => zh ? '结束日期' : 'End date';
  String get repeatEndCount => zh ? '次数' : 'Times';
  String repeatUntilLabel(DateTime date) =>
      zh ? '至 ${monthDay(date)}' : 'Until ${monthDay(date)}';
  String repeatCountLabel(int count) => zh ? '共 $count 次' : '$count times';
  String get invalidInterval => zh
      ? '重复间隔需要 1–30 的正整数'
      : 'The interval must be a whole number from 1 to 30';
  String get invalidCount => zh
      ? '重复次数需要 1–999 的正整数'
      : 'The count must be a whole number from 1 to 999';
  String untilBeforeStart(String date) => zh
      ? '结束日期不能早于系列开始 $date'
      : 'The end date cannot be before the series starts ($date)';
  String get noOccurrencesForRule => zh
      ? '按当前规则没有实际实例；请调整重复方式或结束日期'
      : 'This rule produces no occurrences; adjust the pattern or end date';
  String get reminderEditorTitle => zh ? '提醒' : 'Reminders';
  String get reminderExisting => zh ? '已有提醒' : 'Current reminders';
  String get reminderAdd => zh ? '添加提醒' : 'Add reminder';
  String get reminderOnTime => zh ? '准时' : 'On time';
  String reminderBeforeMinutes(int value) =>
      zh ? '提前 $value 分钟' : '$value min before';
  String reminderBeforeHours(int value) =>
      zh ? '提前 $value 小时' : '${value}h before';
  String reminderBeforeDays(int value) =>
      zh ? '提前 $value 天' : '$value day(s) before';
  String get reminderCustom => zh ? '自定义时间' : 'Custom time';
  String get reminderAbsolute => zh ? '绝对时间' : 'Absolute time';
  String reminderAt(String date, String clock) =>
      zh ? '$date $clock' : '$date at $clock';
  String get reminderNoAnchor => zh
      ? '这个对象没有定时截止或开始时间，只提供绝对提醒。'
      : 'This object has no timed anchor, so only absolute reminders are offered.';
  String get reminderAnchorLabel => zh ? '相对锚点' : 'Relative to';
  String get tagEditorTitle => zh ? '标签' : 'Tags';
  String get tagSearchHint => zh ? '搜索或新建标签' : 'Search or create a tag';
  String get createTag => zh ? '新建' : 'Create';
  String createTagNamed(String name) => zh ? '新建「$name」' : 'Create “$name”';
  String get selectedTags => zh ? '已选择' : 'Selected';
  String get availableTags => zh ? '可用标签' : 'Available';
  String get calendarPickerTitle => zh ? '选择日历' : 'Choose calendar';
  String get defaultCalendar => zh ? '默认' : 'Default';
  String get attachmentPickerTitle => zh ? '附件' : 'Attachments';
  String get addFile => zh ? '添加文件' : 'Add file';
  String get filePickFailed => zh ? '文件没有添加成功' : 'The file could not be added';
  String get removeFile => zh ? '移除文件' : 'Remove file';
  String get createdMeta => zh ? '创建' : 'Created';
  String get updatedMeta => zh ? '更新' : 'Updated';
  String metaLine(String created, String updated) =>
      zh ? '创建 $created · 更新 $updated' : 'Created $created · Updated $updated';
  String get eventNameLabel => zh ? '日程' : 'Event';
  String get todoNameLabel => zh ? '待办' : 'To-do';
  String get statusSection => zh ? '状态' : 'Status';
  String get applyChanges => zh ? '保存' : 'Save';
  String get discard => zh ? '取消' : 'Cancel';

  // ── Occurrence picker ───────────────────────────────────────────────────
  String get earlierThirtyDays => zh ? '更早 30 天' : 'Earlier 30 days';
  String get newerOccurrences => zh ? '较近的实例' : 'Newer occurrences';
  String get occurrenceWindowHint => zh
      ? '显示最近 30 天与未来 90 天的实例。'
      : 'Showing the last 30 days and the next 90 days.';
  String get selectedOccurrenceDone =>
      zh ? '这一次已完成' : 'This occurrence is done';

  static String _two(int value) => value.toString().padLeft(2, '0');

  static DateTime _dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);
}
