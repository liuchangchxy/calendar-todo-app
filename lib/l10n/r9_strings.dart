import 'r9_locale.dart';

/// Chinese/English copy for the R9 presentation layer.
///
/// The frozen prototype supplies the Chinese wording; the English column is a
/// faithful product translation, not a new voice. Keep both columns together so
/// a missing translation is visible at the definition site. Interpolated copy is
/// a method, everything else is a getter.
class R9Strings {
  const R9Strings();

  bool get zh => R9Locale.isZh;

  // ── Shared vocabulary ────────────────────────────────────────────────────
  String get today => zh ? '今天' : 'Today';
  String get tomorrow => zh ? '明天' : 'Tomorrow';
  String get yesterday => zh ? '昨天' : 'Yesterday';
  String get todo => zh ? '待办' : 'To-dos';
  String get event => zh ? '日程' : 'Events';
  String get calendar => zh ? '日历' : 'Calendar';
  String get calendars => zh ? '日历' : 'Calendars';
  String get tags => zh ? '标签' : 'Tags';
  String get search => zh ? '搜索' : 'Search';
  String get settings => zh ? '设置' : 'Settings';
  String get me => zh ? '我的' : 'Me';
  String get all => zh ? '全部' : 'All';
  String get none => zh ? '无' : 'None';
  String get cancel => zh ? '取消' : 'Cancel';
  String get close => zh ? '关闭' : 'Close';
  String get delete => zh ? '删除' : 'Delete';
  String get save => zh ? '保存' : 'Save';
  String get retry => zh ? '重试' : 'Retry';
  String get clear => zh ? '清除' : 'Clear';
  String get undo => zh ? '撤销' : 'Undo';
  String get apply => zh ? '应用' : 'Apply';
  String get more => zh ? '更多' : 'More';
  String get openDetail => zh ? '打开详情' : 'Open details';
  String get arrangeToTime => zh ? '安排到时间' : 'Schedule a time';
  String get moveToTrash => zh ? '移到回收站' : 'Move to trash';
  String get skipThisOccurrence => zh ? '跳过本次' : 'Skip this occurrence';
  String get deleteWholeSeries => zh ? '删除整个系列' : 'Delete whole series';
  String get skipFailed => zh ? '跳过失败，请重试' : 'Could not skip. Try again.';
  String get overdueNoTimeline => zh ? '逾期 · 不占时间轴' : 'Overdue · off timeline';
  String get dueNoTimeline => zh ? '截止 · 不占时间轴' : 'Due · off timeline';
  String get addTodoOrEvent => zh ? '记一件事……' : 'Jot something down…';
  String get addEventOrTodo => zh ? '记一件事……' : 'Jot something down…';
  String get defaultCreatesEvent => zh ? '默认创建日程' : 'Creates an event';
  String complete(String summary) => zh ? '完成 $summary' : 'Complete $summary';
  String uncomplete(String summary) =>
      zh ? '取消完成 $summary' : 'Mark $summary incomplete';
  String get notes => zh ? '备注' : 'Notes';
  String get allDay => zh ? '全天' : 'All day';
  String allDayRange(String start, String end) =>
      zh ? '$start 全天 – $end' : '$start all day – $end';
  String get plan => zh ? '计划' : 'Plan';
  String get series => zh ? '系列' : 'Series';
  String get date => zh ? '日期' : 'Date';
  String get start => zh ? '开始' : 'Start';
  String get end => zh ? '结束' : 'End';
  String get duration => zh ? '时长' : 'Duration';
  String get priority => zh ? '优先级' : 'Priority';
  String get noPriority => zh ? '无优先级' : 'No priority';
  String get low => zh ? '低' : 'Low';
  String get medium => zh ? '中' : 'Medium';
  String get high => zh ? '高' : 'High';
  String get completed => zh ? '已完成' : 'Done';
  String get overdue => zh ? '逾期' : 'Overdue';

  /// today.js `groupHead('overdue', '已逾期', …)` and mobile.js `.m-h` name
  /// Today's group “已逾期”; the Todo page's groups say “逾期”.
  String get overduePast => zh ? '已逾期' : 'Overdue';
  String get dueToday => zh ? '今天截止' : 'Due today';
  String get noDue => zh ? '无截止' : 'No deadline';
  String get unplanned => zh ? '未安排' : 'Unscheduled';
  String get allTodos => zh ? '全部' : 'All';
  String get due => zh ? '截止' : 'Due';
  String get filter => zh ? '筛选' : 'Filter';
  String get toSchedule => zh ? '待安排' : 'To schedule';
  String get backToToday => zh ? '回今天' : 'Back to today';
  String get prevWeek => zh ? '上一周' : 'Previous week';
  String get nextWeek => zh ? '下一周' : 'Next week';
  String get jumpToDate => zh ? '远跳' : 'Jump to date';
  String get filtered => zh ? '已筛选' : 'Filtered';
  String get createTodo => zh ? '创建待办' : 'New to-do';
  String get localOnly => zh ? '仅本机' : 'On this device';
  String get synced => zh ? '已同步' : 'Synced';
  String get syncing => zh ? '同步中' : 'Syncing';
  String get syncFailed => zh ? '同步失败' : 'Sync failed';
  String get syncWaiting => zh ? '等待同步' : 'Waiting to sync';
  String get syncOffline => zh ? '离线，等待同步' : 'Offline — waiting to sync';
  String get syncAuthRequired => zh ? '需要重新登录' : 'Sign in again';
  String get syncRejected => zh ? '部分更改未被接受' : 'Some changes were rejected';
  String get newShortcut => zh ? '按 N 新建' : 'Press N to create';
  String get toggleTheme => zh ? '切换深浅主题' : 'Toggle light / dark';
  String get aiAssistant => zh ? 'AI 助手' : 'AI assistant';
  String get accountAndSync => zh ? '账号与同步' : 'Account & sync';
  String get aboutDaySpark => zh ? '关于 DaySpark' : 'About DaySpark';
  String get versionLine =>
      zh ? 'DaySpark R9.1 · Flutter 重建' : 'DaySpark R9.1 · Flutter rebuild';

  // ── Formatting and relative time ────────────────────────────────────────
  String minutes(int value) => zh ? '$value 分钟' : '$value min';
  String hours(int value) => zh ? '$value 小时' : '${value}h';
  String hoursMinutes(int hours, int minutes) =>
      zh ? '$hours 小时 $minutes 分钟' : '${hours}h ${minutes}m';
  String overdueDays(int days) => zh ? '逾期 $days 天' : 'Overdue $days d';
  String nextWeekday(String weekday) => zh ? '下$weekday' : 'Next $weekday';
  String missedOn(String day) => zh ? '遗漏 $day' : 'Missed $day';
  String nowAt(String clock) => zh ? '现在 $clock' : 'Now $clock';
  String openItems(int count) => zh ? '$count 项未完成' : '$count open';
  String dueOn(String date) => zh ? '$date 截止' : 'Due $date';
  String countItems(int count) => zh ? '$count 项' : '$count items';
  String moreItems(int count) => zh ? '还有 $count 项' : '$count more';

  // ── Today ────────────────────────────────────────────────────────────────
  String get dataLoadError => zh ? '数据暂时无法读取' : 'Data is unavailable';
  String get recurrenceLoadError => zh
      ? '部分重复待办无法展开，请打开待办检查重复设置'
      : 'Some repeating tasks could not be expanded. Open them to check their repeat settings.';
  String get todayLoadError => zh ? '今天暂时读不出来' : 'Today is unavailable';
  String localDataError(Object error) =>
      zh ? '本地数据打开失败。$error' : 'Local data could not be opened. $error';
  String get nothingRunning =>
      zh ? '今天没有进行中的日程' : 'Nothing on the clock right now';
  String get blankPartOfToday =>
      zh ? '空白也是今天的一部分。' : 'Blank space is part of today.';
  String get missedRecurring => zh ? '遗漏的重复待办' : 'Missed repeats';
  String get nothingPlanned => zh ? '今天还没有安排' : 'Nothing planned yet';
  String get todayEmptyBody => zh
      ? '日程、计划执行和截止会按时间出现在这里。'
      : 'Events, plans and deadlines appear here in time order.';
  String get todayEmptyBodyWide => zh
      ? '日程、计划执行和截止会按时间出现在这里。从左栏挑一件安排，或直接在下方创建。'
      : 'Events, plans and deadlines appear here in time order. Pick one from the left, or create something below.';
  String get noDueToday => zh
      ? '今天没有截止的事项。空白是今天的一部分。'
      : 'Nothing is due today. Blank space is part of today.';

  /// Desktop Today's left column opens with this zone label (today.js `.zone`).
  String get attentionZone => zh ? '需要处理' : 'Needs attention';

  /// Phone Today's timeline section (mobile.js `今天的时间`), with its own
  /// "打开日历" action that switches to Calendar · Day.
  String get todayTimeline => zh ? '今天的时间' : "Today's timeline";
  String get openCalendar => zh ? '打开日历' : 'Open calendar';

  /// mobile.js prints a one-line hint when today's timeline is empty, not the
  /// full empty state the desktop column uses.
  String get noTimelineToday => zh ? '今天没有行程。' : 'Nothing on today’s timeline.';
  String get running => zh ? '正在进行' : 'Happening now';
  String get next => zh ? '接下来' : 'Up next';
  String get planSuffix => zh ? ' · 计划' : ' · Plan';
  String completedNamed(String summary) =>
      zh ? '已完成「$summary」' : 'Completed “$summary”';
  String markedIncomplete(String summary) =>
      zh ? '已恢复「$summary」' : 'Reopened “$summary”';
  String get completionFailed =>
      zh ? '完成状态没有写入，请重试' : 'Completion could not be saved. Retry.';
  String get snoozedReminder => zh ? '已稍后提醒：1 小时后' : 'Snoozed for 1 hour';
  String movedToTrash(String summary) =>
      zh ? '已移到回收站：$summary' : 'Moved to trash: $summary';
  String skippedInstance(String summary) =>
      zh ? '已跳过本次：$summary' : 'Skipped this instance: $summary';
  String unplannedDoor(int count) =>
      zh ? '还有 $count 个未安排待办' : '$count unscheduled to-dos waiting';
  String get pickOneForToday => zh ? '挑一件安排到今天' : 'Pick one for today';

  /// mobile.js `.m-weak` ends with just 去安排 — the phone row is too narrow
  /// for the desktop sentence.
  String get goArrange => zh ? '去安排' : 'Schedule';
  String headMeta(String clock, int due, int overdue) {
    if (zh) {
      return '$clock · $due 项今天截止'
          '${overdue > 0 ? ' · $overdue 项逾期' : ''}';
    }
    return '$clock · $due due today'
        '${overdue > 0 ? ' · $overdue overdue' : ''}';
  }

  // ── Todo ─────────────────────────────────────────────────────────────────
  String get dueUnplanned => zh ? '有截止但未安排' : 'Has a deadline, not scheduled';
  String get noDueUnplanned => zh ? '无截止未安排' : 'No deadline, not scheduled';
  String get recurringSeries => zh ? '重复系列' : 'Recurring series';
  String get later => zh ? '之后' : 'Later';
  String get allPlannedTitle => zh ? '所有待办都有计划执行时间' : 'Every to-do has a time';
  String get allPlannedBody => zh
      ? '没有可放进时间的未安排项。可以在日历里拖动或重排已有计划。'
      : 'Nothing is waiting to be placed. Drag or rearrange existing plans in the calendar.';
  String get noMatchingTodos => zh ? '还没有匹配的待办' : 'No matching to-dos';
  String get noMatchingBody => zh
      ? '清除筛选，或从下方创建器新建一条。'
      : 'Clear the filters, or create one with the bar below.';
  String noDueOn(String date) => zh ? '$date 没有截止' : 'Nothing due on $date';
  String get noDueOnBody => zh
      ? '截止是约束，不是每天必须有事。换一天，或创建一条带截止的待办。'
      : 'A deadline is a constraint, not a daily obligation. Try another day, or create one with a deadline.';
  String createWithDue(String date) =>
      zh ? '新建 $date 截止的待办' : 'New to-do due $date';

  // Row metadata (today.js `todoRowHTML` bits).
  String arrangedOn(String date, String start) =>
      zh ? '已安排 $date $start' : 'Planned $date $start';
  String missedTimes(int count) => zh ? '已遗漏 $count' : 'Missed $count';
  String completedOn(String date) => zh ? '完成于 $date' : 'Done $date';

  // The phone row spells the same facts differently (mobile.js `mRow`):
  // the plan trails its date ("12/7 15:00 已安排") and a miss counts
  // occurrences ("遗漏 3 次").
  String arrangedOnMobile(String date, String start) =>
      zh ? '$date $start 已安排' : 'Planned $date $start';
  String missedTimesMobile(int count) => zh ? '遗漏 $count 次' : 'Missed $count';
  String get chooseOccurrenceToComplete =>
      zh ? '选择要完成的实例' : 'Choose which occurrence to complete';
  String get doneWhichOccurrence => zh ? '完成哪一次？' : 'Which occurrence is done?';
  String get seriesNoDue =>
      zh ? '这个系列今天没有实例' : 'No instance today for this series';

  // ── Composer ─────────────────────────────────────────────────────────────
  String get eventTitle => zh ? '日程标题' : 'Event title';
  String get todoTitle => zh ? '待办标题' : 'To-do title';
  String get chooseCalendar => zh ? '选择日历' : 'Choose calendar';
  String get noTime => zh ? '不设时间' : 'No time';
  String get submitHint => zh ? '⌘/Ctrl + Enter 添加' : '⌘/Ctrl + Enter to add';
  String get adding => zh ? '添加中…' : 'Adding…';
  String get add => zh ? '添加' : 'Add';
  String added(String summary) => zh ? '已添加：$summary' : 'Added: $summary';
  String saveFailed(Object error) =>
      zh ? '保存失败：$error' : 'Could not save: $error';
  String get composerTodoHint => zh ? '要做什么？' : 'What needs doing?';
  String get composerEventHint => zh ? '日程标题' : 'Event title';
  String get createTodoAction => zh ? '创建待办' : 'Create to-do';
  String get createEventAction => zh ? '创建日程' : 'Create event';
  String get composerTodoFootHint => zh
      ? 'Enter 创建待办 · 其余字段可稍后补'
      : 'Enter creates the to-do · the rest can wait';
  String get composerEventFootHint =>
      zh ? 'Enter 创建日程' : 'Enter creates the event';
  String get setDue => zh ? '设置截止' : 'Set deadline';
  String dueChip(String label) => zh ? '截止 $label' : 'Due $label';
  String get scheduleTime => zh ? '安排时间' : 'Schedule';
  String planChip(String label) => zh ? '安排 $label' : 'Plan $label';
  String get setRepeat => zh ? '重复' : 'Repeat';
  String get setLocation => zh ? '地点' : 'Place';
  String get setTags => zh ? '标签' : 'Tags';
  String tagCount(int count) => zh ? '$count 个标签' : '$count tags';
  String get setReminders => zh ? '提醒' : 'Reminders';
  String reminderCount(int count) => zh ? '$count 条提醒' : '$count reminders';
  String get setAttachments => zh ? '附件' : 'Attachments';
  String attachmentCount(int count) => zh ? '$count 个附件' : '$count attachments';
  String get fromSearch => zh ? '来自搜索' : 'From search';
  String get moreFields => zh ? '展开更多字段' : 'More fields';
  String get fewerFields => zh ? '收起更多字段' : 'Fewer fields';
  String get minimizeComposer => zh ? '收起创建器' : 'Minimize';
  String get discardDraftAction => zh ? '放弃草稿' : 'Discard draft';
  String get draftExistsTitle => zh ? '现有草稿还在' : 'There is a live draft';
  String get draftExistsBody => zh
      ? '当前有一份未提交的草稿。继续新建会把它覆盖；继续编辑草稿则不会丢失任何内容。'
      : 'An unsubmitted draft is open. Creating a new object would replace it; continuing the draft loses nothing.';
  String get keepDraft => zh ? '保留草稿，继续编辑' : 'Keep the draft';
  String get discardAndNew => zh ? '放弃旧草稿并新建' : 'Discard it and create';
  String get continueDraft => zh ? '继续未完成的草稿' : 'Continue draft';
  String get draftExists => zh ? '有未完成草稿' : 'Draft in progress';
  String get composerNotesHint => zh ? '补充说明…' : 'Add notes…';
  String get defaultBadge => zh ? '默认' : 'Default';
  String nlpSetDue(String label) => zh ? '设为截止 $label' : 'Set deadline $label';
  String nlpReplaceDue(String label) =>
      zh ? '替换截止为 $label' : 'Replace deadline with $label';
  String nlpSetPlan(String label) => zh ? '安排时间 $label' : 'Schedule $label';
  String nlpReplacePlan(String label) =>
      zh ? '替换安排为 $label' : 'Replace plan with $label';
  String nlpSetEventTime(String label) =>
      zh ? '设为日程时间 $label' : 'Set event time $label';
  String nlpReplaceEventTime(String label) =>
      zh ? '替换日程时间为 $label' : 'Replace event time with $label';
  String get nlpIgnore => zh ? '忽略' : 'Ignore';
  String get nlpBadDate =>
      zh ? '这句话里的日期不存在，已忽略。' : 'That date does not exist. Ignored.';
  String get nlpBadTime =>
      zh ? '这句话里的时刻无效，已忽略。' : 'That clock reading is invalid. Ignored.';
  String get discardConfirmTitle => zh ? '放弃草稿？' : 'Discard draft?';
  String get discardConfirmBody => zh
      ? '当前未提交的内容会被丢弃，关闭创建器后也不会保留。'
      : 'The unsubmitted content will be lost, and it will not be kept when the composer closes.';
  String get draftDiscarded => zh ? '草稿已放弃' : 'Draft discarded';
  String get composerTitleRequired => zh ? '先写一个标题' : 'Add a title first';
  String get viewAction => zh ? '查看' : 'View';
  String get eventEndAfterStart =>
      zh ? '日程结束需要晚于开始' : 'An event must end after it starts';
  String get slotKeptExistingDraft => zh
      ? '已保留现有草稿；这段时间没有写入草稿。需要新对象请从「新建」或空槽重新开始。'
      : 'Your draft was kept; this time slot was not written into it. Start a new item to use the slot.';
  String get planOutsideRule => zh
      ? '这段计划不在当前重复规则的任何实例上；请调整计划日期或重复规则后再创建。'
      : 'That plan does not fall on any instance of the repeat rule. Adjust the date or the rule, then create.';
  String get planRuleMismatchTitle =>
      zh ? '计划与重复规则不符' : 'Plan does not match the repeat rule';
  String get adjustPlan => zh ? '返回修改' : 'Adjust';
  String get saveWithoutPlan => zh ? '仅保存待办' : 'Save to-do only';
  String get repeatNoOccurrence => zh
      ? '按当前重复规则，从这个日期起没有任何真实实例；请调整截止日期或重复规则。'
      : 'The repeat rule produces no real instance from that date. Adjust the deadline or the rule.';
  String get duePickerTitle => zh ? '截止' : 'Deadline';
  String get duePickerNote => zh
      ? '截止是约束，不是计划。计划执行时间在日历和 Today 时间轴上。'
      : 'A deadline is a constraint, not a plan. Plans live on the calendar and the Today timeline.';
  String get dateOnlyLabel => zh ? '仅日期' : 'Date only';
  String get dateAndTimeLabel => zh ? '日期+时间' : 'Date + time';
  String get thisWeekend => zh ? '本周末' : 'This weekend';
  String get nextMonday => zh ? '下周一' : 'Next Monday';
  String get clearDue => zh ? '清除截止' : 'Clear deadline';
  String get schedulePickerTitle => zh ? '计划执行时间' : 'Plan time';
  String get schedulePickerNote => zh
      ? '计划执行会出现在日历和 Today 时间轴上；截止时间不受影响。'
      : 'A plan appears on the calendar and Today timeline. The deadline is unaffected.';
  String get pickStartFirst => zh ? '先选一个开始时刻' : 'Pick a start time first';
  String get endBeforeStart =>
      zh ? '结束需要晚于开始' : 'The end must be after the start';
  String get crossesMidnight => zh ? '跨日' : 'Next day';
  String get busyToday => zh ? '当天已有安排' : 'Already planned that day';
  String get durationLabel => zh ? '时长' : 'Length';
  String durationMinutes(int minutes) => zh ? '$minutes 分钟' : '$minutes min';
  String get eventTimeTitle => zh ? '日程时间' : 'Event time';
  String get timedRange => zh ? '指定时段' : 'Timed';
  String get browsePickerNote =>
      zh ? '点日期立即生效 · 只改浏览，不写数据' : 'Tap a date to browse · nothing is written';
  String get farJump => zh ? '远跳' : 'Jump';
  String get thisMonth => zh ? '本月' : 'This month';
  String get previousMonth => zh ? '上个月' : 'Previous month';
  String get nextMonth => zh ? '下个月' : 'Next month';
  String get previousYear => zh ? '上一年' : 'Previous year';
  String get nextYear => zh ? '下一年' : 'Next year';
  String get applyTime => zh ? '应用' : 'Apply';

  // ── Sheets ───────────────────────────────────────────────────────────────
  String get filterTodos => zh ? '筛选待办' : 'Filter to-dos';
  String get filterNote => zh
      ? '筛选只作用于当前浏览；不会改任何待办的日历或标签。'
      : 'Filters only affect this view. No to-do calendar or tag is changed.';
  String get clearFilters => zh ? '清除筛选' : 'Clear filters';
  String arrangeTitle(String summary) =>
      zh ? '安排「$summary」' : 'Schedule “$summary”';
  String get min30 => zh ? '30 分钟' : '30 min';
  String get hour1 => zh ? '1 小时' : '1 hour';
  String get hour15 => zh ? '1.5 小时' : '1.5 hours';
  String get arrangeNote => zh
      ? '计划执行会出现在今天的日历和 Today 时间轴上；随时可以拖动或取消。'
      : 'A plan appears on the calendar and Today timeline. Drag or cancel it anytime.';
  String get arrange => zh ? '安排' : 'Schedule';
  String arranged(String date, String start, String end) =>
      zh ? '已安排 $date $start–$end' : 'Scheduled $date $start–$end';
  String get arrangeFailed =>
      zh ? '安排失败，请重试。' : 'Could not schedule it. Try again.';

  // ── Search ───────────────────────────────────────────────────────────────
  String get searchTitle => zh ? '搜索日程与待办' : 'Search events and to-dos';
  String get searchBody => zh
      ? '标题、备注、地点、标签和日历名都会匹配。输入关键词开始。'
      : 'Titles, notes, places, tags and calendar names all match. Start typing.';
  String todosCount(int count) => zh ? '待办 · $count' : 'To-dos · $count';
  String eventsCount(int count) => zh ? '日程 · $count' : 'Events · $count';
  String noResults(String query) =>
      zh ? '没有找到「$query」' : 'Nothing found for “$query”';
  String get noResultsBody => zh
      ? '换个关键词，或检查是否把相关日历隐藏了。'
      : 'Try another word, or check whether the calendar is hidden.';

  String get searchPlaceholder =>
      zh ? '搜索待办、日程、标签、日历…' : 'Search to-dos, events, tags, calendars…';
  String get searchPlaceholderMobile =>
      zh ? '搜索待办、日程、标签' : 'Search to-dos, events, tags';
  String get searchEmptyTitle => zh ? '搜索待办与日程' : 'Search to-dos and events';
  String get searchEmptyBody => zh
      ? '标题、备注、地点、日历名与标签都会命中；输入即搜，不用按回车。'
      : 'Titles, notes, places, calendar names and tags all match. Type to search — no Enter needed.';
  String get searchCanSearch => zh ? '可以搜' : 'What matches';
  String get searchHintTodo => zh ? '待办标题 · 备注' : 'To-do title · notes';
  String get searchHintEvent =>
      zh ? '日程标题 · 备注 · 地点' : 'Event title · notes · place';
  String get searchHintTag => zh ? '日历名 · 标签名' : 'Calendar name · tag name';
  String get searchNoFakeRecent => zh
      ? '空查询不会出现伪造的「最近搜索」；附件文件名不参与搜索。'
      : 'An empty query shows no fake “recent searches”, and attachment file names are not searched.';
  String get searchCreateTodo => zh ? '新建待办' : 'New to-do';
  String get searchCreateEvent => zh ? '新建日程' : 'New event';
  String searchCreateHint(String query) => zh
      ? '可以直接创建一个同名对象；类型由你选，不会因为标题像日程就自动建成日程。'
      : 'You can create an object with this name directly. You pick the type — a title that sounds like an event is not silently made one.';
  String searchMore(int count) =>
      zh ? '还有 $count 条，继续加载' : '$count more — keep loading';
  String get searchMorePlain => zh ? '继续加载' : 'Load more';
  String get searchOpenTip => zh ? '打开详情' : 'Open details';
  String get searchEscTip => zh ? 'Esc 关闭' : 'Esc closes';
  String get searchGlobalTip => zh ? '⌘K 全局搜索' : '⌘K global search';
  String get searchLiveFilter =>
      zh ? '本地数据 · 实时过滤' : 'Local data · live filter';
  String get searchTypeToSearch => zh ? '输入即可搜索' : 'Type to search';
  String get searchDueSuffix => zh ? '截止' : 'due';
  String get badgeTodo => zh ? '待办' : 'To-do';
  String get badgeRecurringTodo => zh ? '重复待办' : 'Repeating';
  String get badgeEvent => zh ? '日程' : 'Event';
  String get badgeRecurringEvent => zh ? '重复日程' : 'Repeating event';
  String get badgeDone => zh ? '已完成' : 'Done';
  String get searchLoading => zh ? '正在搜索…' : 'Searching…';
  String get searchFailed =>
      zh ? '搜索没有完成，请重试' : 'The search could not finish. Please retry.';
  String get searchFailedBody => zh
      ? '这不是“没有结果”。数据仍在，只是这次查询失败了。'
      : 'This is not “no results”. The data is still there — this query failed.';

  // ── AI ───────────────────────────────────────────────────────────────────
  String get openAiCompatible => zh ? 'OpenAI 兼容接口' : 'OpenAI-compatible API';
  String get aiConfigSaved => zh ? 'AI 配置已保存' : 'AI settings saved';
  String get aiIntro => zh
      ? '连接一个 OpenAI 兼容的 Chat Completions 接口。密钥只保存在本机安全存储里。'
      : 'Connect an OpenAI-compatible Chat Completions API. The key stays in this device’s secure storage.';
  String currentConfig(String baseUrl, String model) =>
      zh ? '当前：$baseUrl · $model' : 'Current: $baseUrl · $model';
  String get model => zh ? '模型' : 'Model';
  String get saving => zh ? '保存中…' : 'Saving…';
  String get saveConfig => zh ? '保存配置' : 'Save settings';
  String get deleteConfig => zh ? '删除配置' : 'Delete settings';
  String get askSomething => zh ? '问点什么' : 'Ask something';
  String get aiEmptyBody => zh
      ? 'AI 可以帮你梳理今天、拆解待办，或把一句话变成日程。'
      : 'AI can make sense of today, break down a to-do, or turn a sentence into an event.';
  String get inputMessage => zh ? '输入消息' : 'Message';
  String get send => zh ? '发送' : 'Send';
  String get clearChat => zh ? '清空对话' : 'Clear chat';
  String get clearChatConfirm => zh
      ? '清空后这段对话无法恢复。确定要清空吗？'
      : 'This conversation cannot be restored. Clear it?';
  String get clearChatAction => zh ? '清空' : 'Clear';
  String get aiNoResponse => zh
      ? 'AI 暂时没有响应。检查接口配置后重试。'
      : 'AI did not respond. Check the API settings and try again.';
  String get addAsTodo => zh ? '存为待办' : 'Save as to-do';
  String get addAsEvent => zh ? '存为日程' : 'Save as event';
  String get breakDown => zh ? '拆解' : 'Break down';
  String get breakdownTitle => zh ? '拆解为子任务' : 'Break into subtasks';
  String get noSteps => zh ? '没有可拆解的步骤' : 'No steps found';
  String get breakdownFailed =>
      zh ? '拆解失败，请稍后重试。' : 'Could not break it down. Try again.';
  String get parseFailed =>
      zh ? '没有理解这句话，换个说法试试。' : 'Could not understand that. Try rephrasing.';
  String get noCalendarYet =>
      zh ? '还没有日历，先创建一个。' : 'No calendar yet. Create one first.';
  String addAll(int count) => zh ? '添加 $count 项' : 'Add $count items';
  String addedCount(int count) => zh ? '已添加 $count 项' : 'Added $count items';

  // ── Me / account ─────────────────────────────────────────────────────────
  String get loginToSync => zh ? '登录后跨设备同步' : 'Sign in to sync across devices';
  String get loggedInWaiting =>
      zh ? '已登录 · 等待首次同步' : 'Signed in · waiting for first sync';
  String get loggedInSynced => zh ? '已登录 · 已同步' : 'Signed in · synced';
  String get account => zh ? '账号' : 'Account';
  String get server => zh ? '服务器' : 'Server';
  String get status => zh ? '状态' : 'Status';
  String get waitingFirstSync => zh ? '等待首次同步' : 'Waiting for first sync';
  String lastSync(String date, String clock) =>
      zh ? '上次同步 $date $clock' : 'Last sync $date $clock';
  String syncNotice(Object error) => zh ? '同步提示：$error' : 'Sync notice: $error';
  String get signOut => zh ? '退出登录' : 'Sign out';
  String get signOutNote => zh
      ? '退出后本机数据仍在；同步会停止，直到再次登录。'
      : 'Local data stays. Syncing stops until you sign in again.';
  String get loginIntro => zh
      ? '连接服务器后，Today、待办和日历会在设备之间同步。不登录时一切只保存在本机。'
      : 'Connect a server and Today, to-dos and calendars sync across devices. Without an account, everything stays on this device.';
  String get email => zh ? '邮箱' : 'Email';
  String get password => zh ? '密码' : 'Password';
  String get atLeast8 => zh ? '至少 8 位' : 'At least 8 characters';
  String get signIn => zh ? '登录' : 'Sign in';
  String get signUp => zh ? '注册' : 'Create account';
  String get loginNote => zh
      ? '登录会把本机已经存在的数据作为首次同步的基线；换账号时会重置同步游标，避免旧账号的待办混进新账号。'
      : 'Signing in uses existing local data as the first sync baseline. Switching accounts resets the sync cursor so the previous account’s to-dos cannot leak in.';
  String get invalidUrl => zh
      ? '服务器地址需要是完整的 http(s) 地址。'
      : 'Enter a complete http(s) server address.';
  String get invalidEmail =>
      zh ? '邮箱格式不对。' : 'That email address looks invalid.';
  String get passwordRequired => zh ? '请输入密码。' : 'Enter your password.';
  String get passwordTooShort =>
      zh ? '注册密码至少 8 位。' : 'A new password needs at least 8 characters.';
  String get emailExists =>
      zh ? '这个邮箱已经注册过了。' : 'That email is already registered.';
  String get invalidCredentials => zh ? '邮箱或密码不对。' : 'Wrong email or password.';
  String get connectionFailed => zh
      ? '连接失败，请检查服务器和网络。'
      : 'Could not connect. Check the server and network.';
  String get notConfigured => zh ? '未配置' : 'Not configured';
}

/// Process-wide accessor: the table is stateless and reads [R9Locale] live.
const R9Strings r9s = R9Strings();
