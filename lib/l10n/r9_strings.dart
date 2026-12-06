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
  String get overdueNoTimeline => zh ? '逾期 · 不占时间轴' : 'Overdue · off timeline';
  String get dueNoTimeline => zh ? '截止 · 不占时间轴' : 'Due · off timeline';
  String get addTodoOrEvent => zh ? '添加待办或日程' : 'Add a to-do or event';
  String get addEventOrTodo => zh ? '添加日程或待办' : 'Add an event or to-do';
  String complete(String summary) =>
      zh ? '完成 $summary' : 'Complete $summary';
  String uncomplete(String summary) =>
      zh ? '取消完成 $summary' : 'Mark $summary incomplete';
  String get notes => zh ? '备注' : 'Notes';
  String get allDay => zh ? '全天' : 'All day';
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
  String nextWeekday(String weekday) =>
      zh ? '下$weekday' : 'Next $weekday';
  String missedOn(String day) => zh ? '遗漏 $day' : 'Missed $day';
  String nowAt(String clock) => zh ? '现在 $clock' : 'Now $clock';
  String openItems(int count) => zh ? '$count 项未完成' : '$count open';
  String dueOn(String date) => zh ? '$date 截止' : 'Due $date';
  String countItems(int count) => zh ? '$count 项' : '$count items';
  String moreItems(int count) => zh ? '还有 $count 项' : '$count more';

  // ── Today ────────────────────────────────────────────────────────────────
  String get todayLoadError => zh ? '今天暂时读不出来' : 'Today is unavailable';
  String localDataError(Object error) => zh
      ? '本地数据打开失败。$error'
      : 'Local data could not be opened. $error';
  String get nothingRunning =>
      zh ? '今天没有进行中的日程' : 'Nothing on the clock right now';
  String get blankPartOfToday =>
      zh ? '空白也是今天的一部分。' : 'Blank space is part of today.';
  String get missedRecurring =>
      zh ? '遗漏的重复待办' : 'Missed repeats';
  String get nothingPlanned => zh ? '今天还没有安排' : 'Nothing planned yet';
  String get todayEmptyBody =>
      zh ? '日程、计划执行和截止会按时间出现在这里。' : 'Events, plans and deadlines appear here in time order.';
  String get todayEmptyBodyWide => zh
      ? '日程、计划执行和截止会按时间出现在这里。从左栏挑一件安排，或直接在下方创建。'
      : 'Events, plans and deadlines appear here in time order. Pick one from the left, or create something below.';
  String get noDueToday =>
      zh ? '今天没有截止的事项。空白是今天的一部分。' : 'Nothing is due today. Blank space is part of today.';
  String get running => zh ? '正在进行' : 'Happening now';
  String get next => zh ? '接下来' : 'Up next';
  String get planSuffix => zh ? ' · 计划' : ' · Plan';
  String movedToTrash(String summary) =>
      zh ? '已移到回收站：$summary' : 'Moved to trash: $summary';
  String unplannedDoor(int count) => zh
      ? '还有 $count 个未安排待办'
      : '$count unscheduled to-dos waiting';
  String get pickOneForToday => zh ? '挑一件安排到今天' : 'Pick one for today';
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
  String get allPlannedTitle =>
      zh ? '所有待办都有计划执行时间' : 'Every to-do has a time';
  String get allPlannedBody => zh
      ? '没有可放进时间的未安排项。可以在日历里拖动或重排已有计划。'
      : 'Nothing is waiting to be placed. Drag or rearrange existing plans in the calendar.';
  String get noMatchingTodos =>
      zh ? '还没有匹配的待办' : 'No matching to-dos';
  String get noMatchingBody => zh
      ? '清除筛选，或从下方创建器新建一条。'
      : 'Clear the filters, or create one with the bar below.';
  String noDueOn(String date) =>
      zh ? '$date 没有截止' : 'Nothing due on $date';
  String get noDueOnBody => zh
      ? '截止是约束，不是每天必须有事。换一天，或创建一条带截止的待办。'
      : 'A deadline is a constraint, not a daily obligation. Try another day, or create one with a deadline.';
  String createWithDue(String date) => zh
      ? '新建 $date 截止的待办'
      : 'New to-do due $date';

  // ── Composer ─────────────────────────────────────────────────────────────
  String get eventTitle => zh ? '日程标题' : 'Event title';
  String get todoTitle => zh ? '待办标题' : 'To-do title';
  String get chooseCalendar => zh ? '选择日历' : 'Choose calendar';
  String get noTime => zh ? '不设时间' : 'No time';
  String get submitHint => zh ? '⌘/Ctrl + Enter 添加' : '⌘/Ctrl + Enter to add';
  String get adding => zh ? '添加中…' : 'Adding…';
  String get add => zh ? '添加' : 'Add';
  String added(String summary) =>
      zh ? '已添加：$summary' : 'Added: $summary';
  String saveFailed(Object error) =>
      zh ? '保存失败：$error' : 'Could not save: $error';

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
  String arranged(String date, String start, String end) => zh
      ? '已安排 $date $start–$end'
      : 'Scheduled $date $start–$end';

  // ── Search ───────────────────────────────────────────────────────────────
  String get searchTitle =>
      zh ? '搜索日程与待办' : 'Search events and to-dos';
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

  // ── AI ───────────────────────────────────────────────────────────────────
  String get openAiCompatible =>
      zh ? 'OpenAI 兼容接口' : 'OpenAI-compatible API';
  String get aiConfigSaved =>
      zh ? 'AI 配置已保存' : 'AI settings saved';
  String get aiIntro => zh
      ? '连接一个 OpenAI 兼容的 Chat Completions 接口。密钥只保存在本机安全存储里。'
      : 'Connect an OpenAI-compatible Chat Completions API. The key stays in this device’s secure storage.';
  String currentConfig(String baseUrl, String model) => zh
      ? '当前：$baseUrl · $model'
      : 'Current: $baseUrl · $model';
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
  String addAll(int count) =>
      zh ? '添加 $count 项' : 'Add $count items';
  String addedCount(int count) =>
      zh ? '已添加 $count 项' : 'Added $count items';

  // ── Me / account ─────────────────────────────────────────────────────────
  String get loginToSync =>
      zh ? '登录后跨设备同步' : 'Sign in to sync across devices';
  String get loggedInWaiting =>
      zh ? '已登录 · 等待首次同步' : 'Signed in · waiting for first sync';
  String get loggedInSynced =>
      zh ? '已登录 · 已同步' : 'Signed in · synced';
  String get account => zh ? '账号' : 'Account';
  String get server => zh ? '服务器' : 'Server';
  String get status => zh ? '状态' : 'Status';
  String get waitingFirstSync =>
      zh ? '等待首次同步' : 'Waiting for first sync';
  String lastSync(String date, String clock) =>
      zh ? '上次同步 $date $clock' : 'Last sync $date $clock';
  String syncNotice(Object error) =>
      zh ? '同步提示：$error' : 'Sync notice: $error';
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
  String get invalidUrl =>
      zh ? '服务器地址需要是完整的 http(s) 地址。' : 'Enter a complete http(s) server address.';
  String get invalidEmail => zh ? '邮箱格式不对。' : 'That email address looks invalid.';
  String get passwordRequired => zh ? '请输入密码。' : 'Enter your password.';
  String get passwordTooShort =>
      zh ? '注册密码至少 8 位。' : 'A new password needs at least 8 characters.';
  String get emailExists =>
      zh ? '这个邮箱已经注册过了。' : 'That email is already registered.';
  String get invalidCredentials =>
      zh ? '邮箱或密码不对。' : 'Wrong email or password.';
  String get connectionFailed =>
      zh ? '连接失败，请检查服务器和网络。' : 'Could not connect. Check the server and network.';
  String get notConfigured => zh ? '未配置' : 'Not configured';
}

/// Process-wide accessor: the table is stateless and reads [R9Locale] live.
const R9Strings r9s = R9Strings();
