// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get preview => '预览';

  @override
  String get legacyRepeatFrom => '重复开始';

  @override
  String get legacyRecurrencePreview => '后续日期预览';

  @override
  String get selectTodoOccurrence => '选择重复事项';

  @override
  String get earlierThirtyDays => '更早 30 天';

  @override
  String get newerOccurrences => '较新的实例';

  @override
  String get legacyRecurrenceRequiresConfirmation => '请先确认此重复规则，再安排某一次重复事项。';

  @override
  String get unsupportedRecurrence => '此重复规则暂不支持展开和安排。';

  @override
  String get unsupportedLegacyRecurrence => '导入的重复规则语法无效或暂不支持，不能安排其实例。';

  @override
  String get noOccurrencesAvailable => '未来 90 天内没有可选的重复事项。';

  @override
  String get occurrenceWindowHint => '这里只显示未来 90 天内的实例；重复系列可能仍会在此范围之外继续。';

  @override
  String get orphanTaskAllocation => '对应的重复事项已不存在，原安排时间仍予保留。';

  @override
  String get confirmLegacyRecurrenceTitle => '确认重复待办';

  @override
  String get confirmLegacyRecurrenceBody => '这条重复待办是在旧版本导入的，没有记录从哪天开始重复。选一次那个日期，其余由应用推算。';

  @override
  String get legacyAnchorEvidence => '已保存的日期和时间';

  @override
  String get dateOnly => '仅日期';

  @override
  String get dateAndTime => '日期和时间';

  @override
  String get recurrenceRule => '重复规则';

  @override
  String get recurrenceZoneBelongsToSeries => '此时区属于整个重复系列。';

  @override
  String get recurrenceAnchor => '重复系列锚点';

  @override
  String get recurrenceEditAllocationWarning => '修改重复规则、锚点或时区不会移动已有时间安排；部分安排可能不再属于当前系列。';

  @override
  String get recurrenceTimezoneHorizonError => '当前时区数据暂不支持计算该日期范围。';

  @override
  String get recurrenceOccurrenceLimitError => '符合条件的重复实例超出当前选择器上限，请缩小日期范围。';

  @override
  String get appName => '灵光';

  @override
  String get calendarUnavailable => '目标日历不可用，请重新选择日历。';

  @override
  String get loadMore => '加载更多';

  @override
  String get allCalendars => '全部日历';

  @override
  String get targetCalendar => '目标日历';

  @override
  String get manageCalendars => '日历管理';

  @override
  String get myCalendars => '我的日历';

  @override
  String get allTags => '全部标签';

  @override
  String categoryCount(int count) {
    return '$count 个';
  }

  @override
  String get newCalendar => '新建日历';

  @override
  String get navigationError => '导航错误';

  @override
  String pageNotFound(String uri) {
    return '页面未找到或加载失败：$uri';
  }

  @override
  String get returnToHome => '返回首页';

  @override
  String get eventNotFound => '日程未找到';

  @override
  String get missingEventParam => '这个链接没有带上日程，请从日历打开。';

  @override
  String get todoNotFound => '待办未找到';

  @override
  String get missingTodoParam => '这个链接没有带上待办，请从清单打开。';

  @override
  String get editCalendar => '编辑日历';

  @override
  String get deleteCalendar => '删除日历';

  @override
  String get calendarName => '日历名称';

  @override
  String get cannotDeleteOnlyCalendar => '无法删除唯一的日历';

  @override
  String get calendar => '日历';

  @override
  String get calendarsShown => '显示哪些日历';

  @override
  String get allCalendarsShown => '全部日历';

  @override
  String get todos => '待办';

  @override
  String get settings => '设置';

  @override
  String get search => '搜索';

  @override
  String get searchTasksAndEvents => '搜索任务与事件';

  @override
  String get newEvent => '新建日程';

  @override
  String get newTodo => '新建待办';

  @override
  String get newItem => '新建';

  @override
  String get editEvent => '编辑日程';

  @override
  String get editTodo => '编辑待办';

  @override
  String get save => '保存';

  @override
  String get cancel => '取消';

  @override
  String get delete => '删除';

  @override
  String get remove => '移除';

  @override
  String get create => '创建';

  @override
  String get title => '标题';

  @override
  String get description => '备注';

  @override
  String get location => '地点';

  @override
  String get locationHint => '添加地点';

  @override
  String get startDate => '重复开始';

  @override
  String get startAfterDeadline => '开始日期不能晚于截止时间。';

  @override
  String get endDate => '结束日期';

  @override
  String get dueDate => '截止日期';

  @override
  String get dueTime => '具体时间';

  @override
  String get allDay => '全天';

  @override
  String get plannedShort => '计划';

  @override
  String overdueDays(int count) {
    return '逾期 $count 天';
  }

  @override
  String dayItemCount(int count) {
    return '$count 项';
  }

  @override
  String deadlineLane(int count) {
    return '截止（不占用时间） · $count';
  }

  @override
  String get noPlansDay => '没有安排';

  @override
  String get priority => '优先级';

  @override
  String get priorityNone => '无';

  @override
  String get priorityLow => '低';

  @override
  String get priorityMedium => '中';

  @override
  String get priorityHigh => '高';

  @override
  String get tags => '标签';

  @override
  String tagRemoved(String name) {
    return '已移除标签「$name」';
  }

  @override
  String get manageTags => '管理标签';

  @override
  String get createTag => '创建标签';

  @override
  String get deleteTag => '删除标签';

  @override
  String get tagName => '标签名称';

  @override
  String get noTags => '暂无标签';

  @override
  String get recurringOccurrenceSeriesNotice => '你正在查看重复待办的「本次」。完成与安排只作用于这一次；标题、截止、日历、优先级、标签、备注、提醒与重复规则属于整个系列。';

  @override
  String get recurringOccurrenceScopeShort => '本次';

  @override
  String get recurringEventOccurrenceNotice => '本次只读：要修改标题、时间、日历、标签或提醒，请切到整个系列。';

  @override
  String get dayView => '日视图';

  @override
  String get agendaEmptyHint => '这天没有安排。单击日期只更新这份摘要；要进入时间网格，点「日视图」或双击日期格。';

  @override
  String get plannedExecution => '计划执行';

  @override
  String get dueMarkerMeta => '截止 · 不占时间轴';

  @override
  String get planningTitle => '计划';

  @override
  String get planningEmptyTitle => '所有待办都已安排';

  @override
  String get planningEmptyHint => '未安排的任务会出现在这里，拖到时间槽即可计划。';

  @override
  String get planningOpen => '打开计划';

  @override
  String get modeAll => '全部';

  @override
  String get modeDue => '截止';

  @override
  String get addTag => '添加标签';

  @override
  String get editTags => '编辑';

  @override
  String get noTagsYet => '暂无标签';

  @override
  String get eventSeriesAction => '编辑系列';

  @override
  String get openInCalendar => '在日历中打开';

  @override
  String get recurringOccurrenceScope => '本次修改只作用于这一次；系列内容请切到系列。';

  @override
  String get recurringViewSeries => '查看系列';

  @override
  String get notConfigured => '未配置';

  @override
  String get aiConfig => 'AI 配置';

  @override
  String get aiEnable => '启用';

  @override
  String get aiAssistant => 'AI 助手';

  @override
  String get openAssistant => '打开助手';

  @override
  String get apiKey => 'API 密钥';

  @override
  String get baseUrl => '接口地址';

  @override
  String get model => '模型';

  @override
  String get manualModel => '手动模型';

  @override
  String get aiHint => '让我帮你创建日程或待办';

  @override
  String get aiExample => '比如「明天下午3点和张三开会」';

  @override
  String get aiNotConfigured => 'AI 未配置';

  @override
  String get aiGoToSettings => '前往「设置 > AI」配置你的 API 密钥';

  @override
  String get notifications => '通知';

  @override
  String get appearance => '通用';

  @override
  String get theme => '主题';

  @override
  String get themeSystem => '跟随系统';

  @override
  String get themeLight => '浅色模式';

  @override
  String get themeDark => '深色模式';

  @override
  String get about => '关于';

  @override
  String get noPendingTodos => '暂无待办';

  @override
  String get tapToCreate => '点击 + 新建一个';

  @override
  String get noResults => '没有找到结果';

  @override
  String get enterTitle => '请输入标题';

  @override
  String get noCalendar => '没有可用的日历，请先在设置中添加。';

  @override
  String get confirmDelete => '确定要删除吗？';

  @override
  String get clearChat => '清空对话';

  @override
  String get typeMessage => '输入消息…';

  @override
  String get today => '今天';

  @override
  String get day => '日';

  @override
  String get week => '周';

  @override
  String get month => '月';

  @override
  String get overdue => '逾期';

  @override
  String get tomorrow => '明天';

  @override
  String get notSet => '未设置';

  @override
  String get events => '日程';

  @override
  String get upcoming => '接下来';

  @override
  String get quickAdd => '快速添加';

  @override
  String get notSynced => '未同步';

  @override
  String get completedLabel => '已完成';

  @override
  String get nextOpening => '下一个空档';

  @override
  String todayStillOpen(int count) {
    return '今天还有 $count 项';
  }

  @override
  String durationHours(int hours) {
    return '$hours 小时';
  }

  @override
  String durationMinutes(int minutes) {
    return '$minutes 分';
  }

  @override
  String durationHoursMinutes(int hours, int minutes) {
    return '$hours 小时 $minutes 分';
  }

  @override
  String freeFor(String duration) {
    return '空闲 $duration';
  }

  @override
  String get timelineTitle => '今日时间线';

  @override
  String get scheduledLabel => '已排';

  @override
  String get freeLabel => '空闲';

  @override
  String remainingMinutes(int minutes) {
    return '还剩 $minutes 分钟';
  }

  @override
  String eventsAndFree(int count) {
    return '$count 项日程';
  }

  @override
  String get nextUp => '接下来';

  @override
  String syncedAt(String time) {
    return '已同步 $time';
  }

  @override
  String get meLabel => '账号';

  @override
  String get aiShort => 'AI';

  @override
  String get aiSetup => '设置 AI';

  @override
  String get accentLabel => '强调色';

  @override
  String get defaultCalendarLabel => '默认日历';

  @override
  String get completedTodosLabel => '已完成待办';

  @override
  String get shown => '显示';

  @override
  String get hidden => '隐藏';

  @override
  String get todayEventsHeader => '今日日程';

  @override
  String get widgetNoPlans => '今天没有安排';

  @override
  String get widgetTodos => '待办';

  @override
  String get widgetAll => '全部';

  @override
  String get widgetNoTodos => '没有待办';

  @override
  String get widgetAllTodosDone => '今天的待办都完成了';

  @override
  String get widgetAllPlansDone => '今天的安排都完成了';

  @override
  String get widgetLater => '接下来';

  @override
  String get widgetDueToday => '今天要做';

  @override
  String widgetCompletedCount(int count) {
    return '已完成 $count';
  }

  @override
  String widgetMoreCount(int count) {
    return '还有 $count 项';
  }

  @override
  String widgetOverdueCount(int count) {
    return '$count 项逾期';
  }

  @override
  String get widgetSelectedDayEmpty => '这一天没有安排';

  @override
  String get widgetCompletedCountTemplate => '已完成 %n';

  @override
  String get widgetMoreCountTemplate => '还有 %n 项';

  @override
  String get widgetOverdueCountTemplate => '%n 项逾期';

  @override
  String get widgetBackToMonth => '月';

  @override
  String get widgetOpenToUpdate => '打开 DaySpark 以更新';

  @override
  String get widgetStale => '数据待更新';

  @override
  String get widgetAddTodo => '+ 待办';

  @override
  String get widgetAddEvent => '+ 日程';

  @override
  String get widgetQuickAddHint => '添加待办';

  @override
  String get widgetSaveFailed => '保存失败，请重试';

  @override
  String get eventCreated => '日程已创建';

  @override
  String get todoCreated => '待办已创建';

  @override
  String get importExport => '导入/导出';

  @override
  String get export => '导出';

  @override
  String get fullBackup => 'DaySpark 备份';

  @override
  String get fullBackupDesc => '包含全部数据和附件文件';

  @override
  String get restore => '恢复';

  @override
  String get dataTaskImportDesc => '从其他日历应用导入日程与待办。';

  @override
  String get dataTaskExportDesc => '把所有日历导出为一个 .ics 文件，供其他应用使用。';

  @override
  String get dataTaskBackupDesc => '一个包含全部数据与附件文件的文件，用于迁移或留档。';

  @override
  String get dataTaskRestoreDesc => '先验证 DaySpark 备份、查看摘要，再恢复到本机。';

  @override
  String get restoreBackup => '从 DaySpark 备份恢复';

  @override
  String get restoreInvalidFile => '这个文件不是有效的 DaySpark 备份';

  @override
  String backupExportedAt(String date) {
    return '导出于 $date';
  }

  @override
  String get restoreOlderPackageNote => '这份备份早于计划与实例状态：其中的时间安排与单次完成状态不会被恢复。';

  @override
  String get duplicates => '重复';

  @override
  String get failedRows => '失败';

  @override
  String get importDuplicatesNote => '本机已有的重复条目会被跳过，不会导入第二份。';

  @override
  String get importedRows => '已导入';

  @override
  String get recurringInstances => '重复实例';

  @override
  String get backupRestored => '备份已恢复';

  @override
  String get restoreFailed => '恢复失败';

  @override
  String get import => '导入';

  @override
  String get advancedFeatures => '高级功能';

  @override
  String get attachments => '附件';

  @override
  String get calendarData => '导入或导出日历 .ics 文件';

  @override
  String get add => '添加';

  @override
  String exportedTo(String path) {
    return '已导出到 $path';
  }

  @override
  String get exportFailed => '导出失败';

  @override
  String get noCalendarToImport => '没有可用的日历来导入数据';

  @override
  String get importFailed => '导入失败';

  @override
  String importedResult(int events, int todos) {
    return '已导入 $events 条日程和 $todos 条待办';
  }

  @override
  String importedResultWithFailed(int events, int todos, int failed) {
    return '已导入 $events 条日程和 $todos 条待办（$failed 条失败）';
  }

  @override
  String get importExportDesc => '将日程和待办导出为 .ics 文件，或从 .ics 文件导入。';

  @override
  String get error => '出错了，请重试。';

  @override
  String get endBeforeStart => '结束时间必须晚于开始时间';

  @override
  String get aiNotConfiguredHint => 'AI 尚未启用。打开设置，启用并填入你自己的 API key。';

  @override
  String get aiError => 'AI 没有完成这次请求';

  @override
  String aiFilled(String fields) {
    return '已填入：$fields';
  }

  @override
  String deleteEventConfirm(String title) {
    return '确定删除「$title」吗？';
  }

  @override
  String deleteRecurringEventConfirm(String title) {
    return '确定删除整个重复日程「$title」及其全部实例吗？';
  }

  @override
  String get recurringSeriesNotice => '这是重复日程。保存会修改整个系列；下面的时间是系列起始，不是你点开的那一次。暂不支持只修改单次实例。';

  @override
  String get allDayDragDisabled => '全天日程无法通过拖拽移动';

  @override
  String get retry => '重试';

  @override
  String get noTimeSlots => '暂无可用的时间建议';

  @override
  String get suggestedTimeSlots => '推荐时间段';

  @override
  String get setAsDue => '设为截止';

  @override
  String get scheduleTime => '安排时间';

  @override
  String get setAsEventTime => '设为日程时间';

  @override
  String get ignoreSuggestion => '忽略';

  @override
  String get timeSlotConflict => '所选时间段已被占用或已过期，请重新选择时间。';

  @override
  String get schedulingFailed => '安排没有完成';

  @override
  String get noSubtaskSuggestions => '暂无子任务建议';

  @override
  String get taskBreakdown => '任务拆分';

  @override
  String get todoCreatedShort => '待办已创建';

  @override
  String get failedCreateTodo => '创建待办失败';

  @override
  String get breakdownFailed => '拆分没有完成';

  @override
  String get eventCreatedShort => '日程已创建';

  @override
  String get failedAction => '操作没有完成';

  @override
  String get modify => '修改';

  @override
  String get apply => '应用';

  @override
  String get aiProposalInheritedCalendar => '日历继承自默认日历，点击可更改。';

  @override
  String get noAttachments => '暂无附件';

  @override
  String get openTask => '未完成';

  @override
  String get completed => '已完成';

  @override
  String get dayAfterTomorrow => '后天';

  @override
  String get nextWeek => '下周';

  @override
  String get thisWeekend => '本周末';

  @override
  String get nextDaySuffix => '次日';

  @override
  String get existingThatDay => '当天已有安排';

  @override
  String get timeLabel => '时间';

  @override
  String get custom => '自定义';

  @override
  String get allTasks => '全部待办';

  @override
  String get noDueDate => '无截止日期';

  @override
  String get moveToToday => '移到今天';

  @override
  String moveToTodayPrompt(int count) {
    return '有 $count 条待办已逾期，是否将截止日期移到今天？';
  }

  @override
  String movedToToday(int count) {
    return '已将 $count 条待办移到今天';
  }

  @override
  String get skip => '跳过';

  @override
  String get pendingTodos => '待处理';

  @override
  String get goToToday => '回到今天';

  @override
  String get ok => '确定';

  @override
  String get defaultTab => '启动时打开';

  @override
  String get inbox => '未安排';

  @override
  String get trash => '回收站';

  @override
  String get emptyTrash => '清空回收站';

  @override
  String get restoreTodo => '恢复';

  @override
  String get permanentDelete => '永久删除';

  @override
  String get trashEmpty => '回收站为空';

  @override
  String get moveToTrash => '移到回收站';

  @override
  String get confirmPermanentDelete => '永久删除？此操作无法撤销。';

  @override
  String get confirmEmptyTrash => '确定永久删除回收站中的所有项目？';

  @override
  String get yesterday => '昨天';

  @override
  String get noDate => '无日期';

  @override
  String dateLabel(int month, int day) {
    return '$month月$day日';
  }

  @override
  String pageDateSpaced(String month, String day) {
    return '$month 月 $day 日';
  }

  @override
  String get openUpdatePage => '查看更新';

  @override
  String get checkUpdate => '检查更新';

  @override
  String get upToDate => '已是最新版本';

  @override
  String newVersionAvailable(String version) {
    return '发现新版本：$version';
  }

  @override
  String get currentVersion => '当前版本';

  @override
  String get starOnGithub => '在 GitHub 上 Star';

  @override
  String get reportIssue => '反馈问题';

  @override
  String get aiProvider => '服务商';

  @override
  String get customProvider => '自定义';

  @override
  String get detectModels => '探测模型';

  @override
  String get detectingModels => '探测中…';

  @override
  String get noModelsFound => '未找到模型';

  @override
  String get modelDetectFailed => '连接不上这个服务商。请检查地址和 API Key。';

  @override
  String get selectModel => '选择模型';

  @override
  String get data => '数据';

  @override
  String get tutorial => '教程';

  @override
  String get undo => '撤销';

  @override
  String get deleted => '已删除';

  @override
  String deletedOn(String date) {
    return '删除于 $date';
  }

  @override
  String snoozedFor(String duration) {
    return '已延后 $duration';
  }

  @override
  String get markComplete => '标记完成';

  @override
  String get snooze => '延后';

  @override
  String get themeColor => '主题色';

  @override
  String get resetColor => '重置';

  @override
  String get colorRed => '红色';

  @override
  String get colorAmber => '琥珀色';

  @override
  String get colorGreen => '绿色';

  @override
  String get colorBlue => '蓝色';

  @override
  String get colorPurple => '紫色';

  @override
  String get colorPink => '粉色';

  @override
  String get colorGray => '灰色';

  @override
  String get colorTeal => '青色';

  @override
  String get colorOrange => '橙色';

  @override
  String get colorIndigo => '靛蓝色';

  @override
  String get feedback => '反馈';

  @override
  String get feedbackHint => '描述你的反馈或 Bug…';

  @override
  String get feedbackSubmit => '提交反馈';

  @override
  String get feedbackCopied => '反馈已复制到剪贴板';

  @override
  String get whatsNew => '更新内容';

  @override
  String get changelogDismiss => '确定';

  @override
  String get addEventShort => '添加日程';

  @override
  String get addTodoShort => '添加待办';

  @override
  String get schedule => '安排';

  @override
  String get breakDown => '拆分任务';

  @override
  String get eventReminder => '日程提醒';

  @override
  String get todoReminder => '待办提醒';

  @override
  String get snoozedReminder => '已延后的提醒';

  @override
  String get eventStartingSoon => '日程即将开始';

  @override
  String get taskDueSoon => '待办即将到期';

  @override
  String get addAttachment => '添加附件';

  @override
  String get openAttachment => '打开附件';

  @override
  String get attachmentLocalOnly => '未上传';

  @override
  String get attachmentUnavailable => '该附件尚未同步到本设备';

  @override
  String attachmentReady(String name) {
    return '附件已保存：$name';
  }

  @override
  String get attachmentFailed => '附件操作失败';

  @override
  String get editTag => '编辑标签';

  @override
  String get thirdPartyLicenses => '第三方开源许可';

  @override
  String get security => '安全';

  @override
  String get recurringDragDisabled => '重复日程无法通过拖拽移动';

  @override
  String get eventMoved => '日程已移动';

  @override
  String get notificationPermission => '通知权限';

  @override
  String get notificationPermissionDesc => '允许 DaySpark 发送提醒通知';

  @override
  String get notificationPermissionAsked => '已请求，若没弹出请到系统设置里开启';

  @override
  String get systemAlarm => '系统闹钟';

  @override
  String get systemAlarmDesc => '提醒时播放闹钟铃声';

  @override
  String get exactAlarmTitle => '精确定时权限';

  @override
  String get exactAlarmDesc => '授予后提醒才能准点响';

  @override
  String get keyboardInput => '键盘输入';

  @override
  String get timeHint => 'HH:mm';

  @override
  String get aiParse => 'AI 解析';

  @override
  String get language => '语言';

  @override
  String get languageSystem => '跟随系统';

  @override
  String get languageZh => '中文';

  @override
  String get languageEn => 'English';

  @override
  String get reminders => '提醒';

  @override
  String reminderBeforeMinutes(int count) {
    return '提前 $count 分钟';
  }

  @override
  String reminderBeforeHours(int count) {
    return '提前 $count 小时';
  }

  @override
  String reminderBeforeDays(int count) {
    return '提前 $count 天';
  }

  @override
  String get reminderRemoved => '已删除提醒';

  @override
  String get addReminder => '添加提醒';

  @override
  String get noReminders => '未设置提醒';

  @override
  String get reminderTriggerTime => '提醒时间';

  @override
  String get reminder => '提醒';

  @override
  String get subtasks => '子任务';

  @override
  String get addSubtask => '添加子任务';

  @override
  String get noSubtasks => '无子任务';

  @override
  String nMore(int count) {
    return '+$count';
  }

  @override
  String get subtaskHint => '子任务文本';

  @override
  String rateLimited(String repo) {
    return '请求频繁。请访问 github.com/$repo/releases 手动检查。';
  }

  @override
  String get connectionTimedOut => '连接超时，请检查网络。';

  @override
  String updateCheckFailed(String repo) {
    return '检查更新失败。请访问 github.com/$repo/releases。';
  }

  @override
  String get gitHub => 'GitHub';

  @override
  String get openTodoDetails => '打开待办详情';

  @override
  String get highPriority => '高优先级';

  @override
  String get mediumPriority => '中优先级';

  @override
  String get markIncomplete => '标记为未完成';

  @override
  String tagWith(String name) {
    return '标签：$name';
  }

  @override
  String get openEventDetails => '打开日程详情';

  @override
  String get previousPeriod => '上一页';

  @override
  String get nextPeriod => '下一页';

  @override
  String get account => '同步';

  @override
  String get serverUrl => '同步服务器';

  @override
  String get serverUrlInvalid => '请输入有效的 http(s) 地址';

  @override
  String get email => '邮箱';

  @override
  String get emailInvalid => '请输入有效的邮箱';

  @override
  String get password => '密码';

  @override
  String get passwordRequired => '请输入密码';

  @override
  String get passwordTooShort => '密码至少 8 位';

  @override
  String get login => '登录';

  @override
  String get register => '注册';

  @override
  String get logout => '退出登录';

  @override
  String get emailAlreadyRegistered => '该邮箱已注册';

  @override
  String get invalidCredentials => '邮箱或密码错误';

  @override
  String get authFailed => '登录失败，请检查服务器地址后重试';

  @override
  String get syncNow => '立即同步';

  @override
  String get syncTooltip => '同步';

  @override
  String get syncing => '同步中…';

  @override
  String get syncPulling => '拉取中…';

  @override
  String get syncPhaseIdle => '空闲';

  @override
  String get syncPhaseError => '同步错误';

  @override
  String get signInAgain => '重新登录';

  @override
  String get reauthBody => '本地改动已保存在此设备，重新登录后继续同步。';

  @override
  String get synced => '已同步';

  @override
  String get accountSignedIn => '已登录';

  @override
  String get syncStatusLabel => '同步状态';

  @override
  String get offlineShort => '离线';

  @override
  String get syncOfflinePending => '离线，本地改动待同步';

  @override
  String get syncActionRequired => '需要处理：请重新登录';

  @override
  String get syncActionRejected => '需要处理';

  @override
  String get lastSyncLabel => '上次同步';

  @override
  String get neverSynced => '从未';

  @override
  String lastSync(String time) {
    return '上次同步：$time';
  }

  @override
  String syncRejected(String codes) {
    return '已拒绝：$codes';
  }

  @override
  String get justNow => '刚刚';

  @override
  String minutesAgo(int minutes) {
    return '$minutes 分钟前';
  }

  @override
  String hoursAgo(int hours) {
    return '$hours 小时前';
  }

  @override
  String get sixThings => '六件事';

  @override
  String get sixThingsDesc => '今日清单最多显示六项，超出折叠展开';

  @override
  String moreItems(int count) {
    return '更多 ($count)';
  }

  @override
  String get collapseList => '收起';

  @override
  String get hideCompleted => '隐藏已完成';

  @override
  String get hideCompletedDesc => '在待办列表中隐藏已完成条目';

  @override
  String get advancedSettings => '高级';

  @override
  String get emptySlotSemantics => '空白时间段，点按新建日程';

  @override
  String get emptyCalendarHint => '点按空白处，新建第一条日程';

  @override
  String get holidayRestBadge => '休';

  @override
  String get holidayWorkBadge => '班';

  @override
  String get termLiChun => '立春';

  @override
  String get termYuShui => '雨水';

  @override
  String get termJingZhe => '惊蛰';

  @override
  String get termChunFen => '春分';

  @override
  String get termQingMing => '清明';

  @override
  String get termGuYu => '谷雨';

  @override
  String get termLiXia => '立夏';

  @override
  String get termXiaoMan => '小满';

  @override
  String get termMangZhong => '芒种';

  @override
  String get termXiaZhi => '夏至';

  @override
  String get termXiaoShu => '小暑';

  @override
  String get termDaShu => '大暑';

  @override
  String get termLiQiu => '立秋';

  @override
  String get termChuShu => '处暑';

  @override
  String get termBaiLu => '白露';

  @override
  String get termQiuFen => '秋分';

  @override
  String get termHanLu => '寒露';

  @override
  String get termShuangJiang => '霜降';

  @override
  String get termLiDong => '立冬';

  @override
  String get termXiaoXue => '小雪';

  @override
  String get termDaXue => '大雪';

  @override
  String get termDongZhi => '冬至';

  @override
  String get termXiaoHan => '小寒';

  @override
  String get termDaHan => '大寒';

  @override
  String get searchEmptyTitle => '搜索你的日历';

  @override
  String get searchEmptyHint => '按标题、备注、地点、标签或日历找日程和待办。';

  @override
  String get searchSuggestions => '未安排里的';

  @override
  String get trashEmptyHint => '删掉的日程和待办会先留在这里，直到你彻底清空。';

  @override
  String get trashEmptyAction => '回到待办';

  @override
  String get aichatNoKeyTitle => '先接上 AI';

  @override
  String get aichatNoKeyHint => 'DaySpark 用你自己的 API key。去「设置 → AI 助手」填一个，再回来。';

  @override
  String get aichatSetupKey => '去填 key';

  @override
  String get tagsEmptyAction => '新建标签';

  @override
  String get tagEmptyHint => '用标签给待办分类，之后可以按标签筛选。';

  @override
  String get connectedDevices => '已连接设备';

  @override
  String get devicesEmpty => '还没有设备上报过。';

  @override
  String get deviceUnknownName => '未命名设备';

  @override
  String deviceLastSeen(String time) {
    return '最后活跃 $time';
  }

  @override
  String get devicesLoadFailed => '设备列表加载失败';

  @override
  String get taskAllocations => '时间安排';

  @override
  String get addTaskAllocation => '安排时间';

  @override
  String get noTaskAllocations => '暂无时间安排';

  @override
  String get cancelTaskAllocation => '取消安排';

  @override
  String get cancelledTaskAllocation => '已取消';

  @override
  String get scheduleTodo => '安排待办';

  @override
  String get scheduleTodoDesc => '把已有待办安排到这个时间';

  @override
  String get createEventOption => '新建日程';

  @override
  String get createEventDesc => '在这个时间新建一条日程';

  @override
  String get selectTodoToSchedule => '选择要安排的待办';

  @override
  String get noSchedulableTodos => '暂无可安排的待办';

  @override
  String get action => '今天';

  @override
  String get scheduledSection => '计划执行';

  @override
  String get dueTodaySection => '今天截止';

  @override
  String get unplannedInbox => '未安排';

  @override
  String unplannedCount(int count) {
    return '未安排 $count 项';
  }

  @override
  String unplannedWeakCount(int count) {
    return '还有 $count 个未安排待办';
  }

  @override
  String get unplannedWeakGoToday => '挑一件安排到今天';

  @override
  String get unplannedWeakGo => '去安排';

  @override
  String get todayTimeline => '今日安排';

  @override
  String get emptyActionHint => '今日暂无日程、任务安排或截止事项。';

  @override
  String scheduledTodoSuccess(String summary) {
    return '已安排：$summary';
  }

  @override
  String deadlinePrefix(String date) {
    return '截止 $date';
  }

  @override
  String get deadlineToday => '今日截止';

  @override
  String get eventLabel => '日程';

  @override
  String get completedTodaySection => '已完成';

  @override
  String get recurringNeedConfirmation => '重复任务待确认';

  @override
  String recurringNeedConfirmationCount(int count) {
    return '$count 项重复任务待确认';
  }

  @override
  String get earlierMissed => '更早未完成…';

  @override
  String get earlierHistory => '更早历史…';

  @override
  String get todayTasks => '今日任务';

  @override
  String get missed => '遗漏的重复待办';

  @override
  String missedTimes(int count) {
    return '遗漏 $count 次';
  }

  @override
  String missedOccurrences(int count) {
    return '已遗漏 $count';
  }

  @override
  String get recurringTask => '重复';

  @override
  String get actionNow => '现在';

  @override
  String get actionDetails => '详情';

  @override
  String get calendarDeadlineLane => '截止';

  @override
  String get calendarLegendEvent => '事件';

  @override
  String get calendarLegendAllocation => '执行时间';

  @override
  String get actionAll => '全部';

  @override
  String get edit => '编辑';

  @override
  String get done => '完成';

  @override
  String get close => '关闭';

  @override
  String get todoDetails => '待办';

  @override
  String get eventDetails => '日程';

  @override
  String get deadline => '截止';

  @override
  String get deadlineTime => '截止时间';

  @override
  String get executionSchedule => '计划执行';

  @override
  String get addExecution => '添加执行时间';

  @override
  String get notScheduled => '未安排';

  @override
  String get execution => '执行';

  @override
  String get repeat => '重复';

  @override
  String get repeatOn => '重复中';

  @override
  String get repeatAdvanced => '重复选项';

  @override
  String get seriesTimeZoneShort => '全部重复使用的时区';

  @override
  String get startsAtHint => '最早可以开始做的日子';

  @override
  String get noDeadline => '无截止';

  @override
  String get setDeadline => '设置截止';

  @override
  String get scheduleNow => '立即安排';

  @override
  String get actionNothingNow => '现在没有需要你处理的事';

  @override
  String get actionNothingNowHint => '有日程或截止事项时，当天会出现在这里。';

  @override
  String get actionEmptyDay => '今天还没有安排';

  @override
  String get nowNothingRunning => '现在没有进行中的安排';

  @override
  String get recurringNeedsRepair => '有重复待办需要一次性确认';

  @override
  String get recurringNeedsRepairHint => '这些是导入进来的，缺少时区。打开其中一条确认重复方式即可。';

  @override
  String get recurringBroken => '有一条重复待办无法计算';

  @override
  String get recurringBrokenHint => '它的重复规则已失效。打开它重新设置。';

  @override
  String untilTime(String time) {
    return '至 $time';
  }

  @override
  String get laterToday => '接下来';

  @override
  String get nothingScheduled => '暂无安排';

  @override
  String minutesShort(Object count) {
    return '$count 分钟';
  }

  @override
  String hoursShort(Object count) {
    return '$count 小时';
  }

  @override
  String get repeatNever => '不重复';

  @override
  String get repeatDaily => '每天';

  @override
  String get repeatWeekly => '每周';

  @override
  String get repeatMonthly => '每月';

  @override
  String get repeatYearly => '每年';

  @override
  String get repeatCustom => '自定义重复…';

  @override
  String get repeatEndsNever => '不限结束';

  @override
  String repeatEndsOn(Object date) {
    return '$date 结束';
  }

  @override
  String repeatEndsAfter(Object count) {
    return '重复 $count 次后结束';
  }

  @override
  String repeatEveryN(Object count, Object unit) {
    return '每 $count $unit';
  }

  @override
  String repeatEveryNDays(Object count) {
    return '每 $count 天';
  }

  @override
  String repeatEveryNWeeks(Object count) {
    return '每 $count 周';
  }

  @override
  String repeatEveryNMonths(Object count) {
    return '每 $count 个月';
  }

  @override
  String repeatEveryNYears(Object count) {
    return '每 $count 年';
  }

  @override
  String get eventDuration => '时长';

  @override
  String get durationAllDay => '全天';

  @override
  String get executionBlock => '时段';

  @override
  String get executionWhen => '时间';

  @override
  String get startTime => '开始';

  @override
  String get endTime => '结束';

  @override
  String get repeatNeedsDate => '请先设置日期，才能设置重复。';

  @override
  String get recurringSeriesNoticeShort => '这是重复日程，修改会应用到每一次。';

  @override
  String get actionFailedRetry => '操作没有完成，请重试。';

  @override
  String get discardChanges => '放弃修改？';

  @override
  String get discardChangesBody => '这一项的修改还没有保存。';

  @override
  String get keepEditing => '继续编辑';

  @override
  String get discard => '放弃修改';

  @override
  String get clearDeadline => '清除截止';

  @override
  String get cancelSchedule => '取消安排';

  @override
  String get removeReminder => '移除提醒';

  @override
  String get removeAttachment => '移除附件';

  @override
  String get removeSubtask => '移除子任务';

  @override
  String get duration => '时长';

  @override
  String get lengthLabel => '时长';

  @override
  String get searchFailed => '搜索失败，请重试。';

  @override
  String get scheduledTimeLower => '计划执行';

  @override
  String get executionRow => '计划执行';

  @override
  String get deadlineRow => '截止';

  @override
  String get remindOnTime => '准时';

  @override
  String remindMinutesBefore(int count) {
    return '提前 $count 分钟';
  }

  @override
  String remindHoursBefore(int count) {
    return '提前 $count 小时';
  }

  @override
  String remindDaysBefore(int count) {
    return '提前 $count 天';
  }

  @override
  String get remindCustom => '自定义时间';

  @override
  String get reminderNeedsAnchor => '先设置截止时间或开始时间，提醒才能相对它计算。';

  @override
  String get actionEarlierToday => '今日早前';

  @override
  String get createTodoAndSchedule => '新建并安排';

  @override
  String calendarHasContents(int events, int todos) {
    return '这个日历里有 $events 条日程和 $todos 条待办。';
  }

  @override
  String get moveContentsTo => '移动到';

  @override
  String get deleteCalendarAndContents => '连同日历一起删除';

  @override
  String get importTo => '导入到';

  @override
  String get nothingToExport => '还没有可导出的内容';

  @override
  String get exportAllCalendars => '导出全部日历';

  @override
  String get accountLoadFailed => '账户信息加载失败。';

  @override
  String get copyFeedback => '复制反馈内容';

  @override
  String get submitOnGitHub => '在 GitHub 提交';

  @override
  String get clearChatAction => '清空';

  @override
  String get clearChatConfirm => '清空这段对话？清空后无法恢复。';

  @override
  String get couldNotOpenLink => '无法打开这个链接。';

  @override
  String get invalidTimeRange => '结束时间必须晚于开始时间。';

  @override
  String get deleteThisOccurrence => '仅此次';

  @override
  String get deleteWholeSeries => '整个系列';

  @override
  String get deleteScopeTitle => '删除哪些？';

  @override
  String get editOccurrenceNotice => '你正在编辑重复日程中的一次。';

  @override
  String repeatUntil(String date) {
    return '直到 $date';
  }

  @override
  String repeatEveryNWeekdays(String days, int interval) {
    return '每 $interval 周的 $days';
  }

  @override
  String repeatOnDays(String days) {
    return '每周的 $days';
  }

  @override
  String repeatMonthlyOnDay(int day) {
    return '每月 $day 日';
  }

  @override
  String get goneFromHere => '这一项已经不在了。';

  @override
  String get createTodoAndScheduleDesc => '新建一条待办，并直接安排在此时段';

  @override
  String get tagNameRequired => '标签名称不能为空。';

  @override
  String tagNameTooLong(int count) {
    return '标签名称最多 $count 个字符。';
  }

  @override
  String tagDeleteBody(String name) {
    return '删除标签「$name」？它也会从所有使用它的待办中移除。';
  }

  @override
  String get tagDuplicate => '已存在同名标签。';

  @override
  String get calendarNameRequired => '日历名称不能为空。';

  @override
  String get signOutConfirm => '退出登录？';

  @override
  String get signOutBody => '本机数据会保留，同步会暂停，直到你重新登录。';

  @override
  String get signOut => '退出登录';

  @override
  String get newTodoAction => '+ 待办';

  @override
  String get newEventAction => '+ 日程';

  @override
  String get syncExplanation => '使用你自托管的 DaySpark Sync Server，在多台设备之间同步日历与待办。';

  @override
  String get calendarField => '所属日历';

  @override
  String get calendarExplanation => '日历用于分组和颜色；把待办排进时间轴，请使用「计划执行」。';

  @override
  String get sectionTask => '任务';

  @override
  String get sectionTime => '时间';

  @override
  String get sectionReminder => '提醒';

  @override
  String get sectionOrganize => '整理';

  @override
  String get sectionContent => '内容';

  @override
  String get dataExchange => '日历数据交换';

  @override
  String get daysparkBackup => 'DaySpark 备份';

  @override
  String get importIcs => '导入 .ics';

  @override
  String get exportIcs => '导出 .ics';

  @override
  String get displayOptions => '显示';

  @override
  String get aiConfigured => '已配置';

  @override
  String get aiNotConfiguredShort => '未配置';

  @override
  String get defaultCalendarName => '个人';

  @override
  String get quickAddTodo => '添加待办';

  @override
  String get quickCreateHint => '输入待办标题';

  @override
  String get moreOptions => '更多';

  @override
  String get lessOptions => '收起';

  @override
  String get addTime => '添加时间';

  @override
  String get remindNone => '不提醒';

  @override
  String get notes => '备注';

  @override
  String get notesHint => '补充说明';

  @override
  String get openFullForm => '打开完整表单';

  @override
  String get moreSection => '更多';

  @override
  String get inProgress => '正在进行';

  @override
  String get executingPlan => '正在执行';

  @override
  String get createCalendarFromPicker => '+ 新建日历';

  @override
  String get byDate => '按日期';

  @override
  String get showCompleted => '显示已完成';

  @override
  String get filterAndDisplay => '筛选与显示';

  @override
  String get clearFilters => '清除';

  @override
  String get allLabel => '全部';

  @override
  String get unplannedViewEmptyTitle => '没有未安排的待办';

  @override
  String get unplannedViewEmptyHint => '每个待办都已经有执行时间。想找没排期的，切到“全部待办”。';

  @override
  String get todosSwitchMode => '切换视图';

  @override
  String get todosEmptyTitle => '这里还没有待办';

  @override
  String get todosEmptyHint => '把要做的事写下来，先不用决定什么时候做。';

  @override
  String get noPlannedExecution => '未安排';

  @override
  String get unplannedRailHint => '还没有执行时间的待办。安排一个，它今天就有位置。';

  @override
  String get unplannedRailEmpty => '所有待办都已安排。';

  @override
  String get allScheduled => '全部已安排';

  @override
  String get selectTodoPaneTitle => '选择一条待办';

  @override
  String get selectTodoPaneHint => '从左侧选择查看详情，或在顶部直接添加。';

  @override
  String filterCountLabel(int count) {
    return '$count 项筛选';
  }

  @override
  String todoAllContext(int count) {
    return '共 $count 项未完成';
  }

  @override
  String get calendarTags => '日历与标签';

  @override
  String get other => '其他';

  @override
  String get capturePlaceholder => '记一笔 · 回车直接进「未安排」';

  @override
  String get defaultCalendarBadge => '默认';

  @override
  String get setDefaultCalendar => '设为默认日历';

  @override
  String get languageChinese => '中文';

  @override
  String get notificationsPlatformDefault => '此平台使用系统默认通知设置，没有额外的应用内选项。';

  @override
  String get general => '通用';

  @override
  String get appearanceLabel => '外观';

  @override
  String get meTab => '我的';

  @override
  String get accountAndServices => '账号与服务';

  @override
  String get manageGroup => '管理';

  @override
  String get preferencesGroup => '偏好';

  @override
  String get dataAndAppGroup => '数据与应用';

  @override
  String get accountAndSync => '账号与同步';

  @override
  String get composerBarHint => '记一件事…';

  @override
  String get captureHintEnter => '⏎ 进未安排';

  @override
  String get captureHintSubmit => '加入';

  @override
  String get captureAddedToast => '已加入「未安排」· 继续输入';

  @override
  String get justAddedLabel => '刚加入';

  @override
  String groupCountItems(int count) {
    return '$count 项';
  }

  @override
  String expandRemaining(int count) {
    return '还有 $count 项 · 展开全部';
  }

  @override
  String get collapseLabel => '收起';

  @override
  String get sectionNow => '现在';

  @override
  String get sectionUpcoming => '接下来';

  @override
  String get sectionDueToday => '今天截止';

  @override
  String get sectionOverdueLabel => '已逾期';

  @override
  String todayDueCount(int count) {
    return '$count 项今天截止';
  }

  @override
  String todayOverdueCount(int count) {
    return '$count 项逾期';
  }

  @override
  String get activeNow => '正在进行';

  @override
  String get startingNext => '接下来';

  @override
  String nowClock(String time) {
    return '现在 $time';
  }

  @override
  String get planLabel => '计划';

  @override
  String get scheduleAction => '去安排';

  @override
  String get noExecutionSlot => '未安排执行时段';

  @override
  String plannedRangeLabel(String range) {
    return '计划执行 $range';
  }

  @override
  String scheduledAtLabel(String when) {
    return '$when 已安排';
  }

  @override
  String plannedShortRangeLabel(String range) {
    return '计划 $range';
  }

  @override
  String dueValueLabel(String value) {
    return '截止 $value';
  }

  @override
  String dueValueSuffix(String value) {
    return '$value 截止';
  }

  @override
  String dueTodayTimeLabel(String time) {
    return '截止今天 $time';
  }

  @override
  String get allDayLabel => '全天';

  @override
  String get emptyTodayTitle => '今天还没有安排';

  @override
  String get todayNeedsAttention => '需要处理';

  @override
  String get todaySchedule => '今天的时间';

  @override
  String get nowEmptyHint => '空白也是今天的一部分。';

  @override
  String get emptyTodayHint => '想好的事随时记下来，回车直接进「未安排」';

  @override
  String get emptyUnplannedTitle => '未安排里什么都没有';

  @override
  String get emptyUnplannedHint => '捕获一条，回车就进这里';

  @override
  String get emptyDateTitle => '这一天没有截止的待办';

  @override
  String get emptyDateHint => '换一天，或用下面的创建器记一条带截止的待办';

  @override
  String get allDueTodaySection => '今天截止';

  @override
  String get allPastDueSection => '已过截止';

  @override
  String get allLaterSection => '之后';

  @override
  String get allUnplannedNoDueSection => '无截止';

  @override
  String get allCompletedSection => '已完成';

  @override
  String get withDueUnplannedSection => '带截止 · 未安排';

  @override
  String get noDueSection => '无截止';

  @override
  String get datePlannedSection => '计划执行';

  @override
  String get dateDueSection => '截止';

  @override
  String get dateEventsSection => '事件';

  @override
  String todoUnplannedContext(int count, int withDue) {
    return '$count 项 · 含 $withDue 项带截止';
  }

  @override
  String todoAllSummary(int count, int active) {
    return '$count 项 · 进行中 $active';
  }

  @override
  String get byDateTitle => '按日期';

  @override
  String get byDateContext => '待办 · 与日历共享浏览日期';

  @override
  String get planThisDay => '安排到这一天';

  @override
  String planToDate(String date) {
    return '安排到 $date';
  }

  @override
  String inDaysCount(int count) {
    return '$count 天后';
  }

  @override
  String daysAgo(int count) {
    return '$count 天前';
  }

  @override
  String yearMonthTitle(String year, String month) {
    return '$year 年 $month';
  }

  @override
  String get yearLabel => '年';

  @override
  String get composerKindLabel => '对象类型：待办或日程';

  @override
  String get composerNeedTitle => '先写一个标题';

  @override
  String get composerPlaceholder => '要做什么？';

  @override
  String get saveToUnplanned => '保存到未安排';

  @override
  String savePlannedTo(String date) {
    return '计划执行到 $date';
  }

  @override
  String saveWithDueDate(String date) {
    return '保存（截止 $date）';
  }

  @override
  String get composerHintAlloc => '这是「计划执行」，不是截止；需要截止请单独设置。';

  @override
  String get composerEventEnterHint => '回车创建日程';

  @override
  String get composerTodoEnterHint => '回车创建待办 · 其余字段可稍后补';

  @override
  String get composerCreateTodo => '创建待办';

  @override
  String get composerCreateEvent => '创建日程';

  @override
  String get composerNoPriority => '无优先级';

  @override
  String get composerHintDue => '截止 = 最晚完成时间，过了算逾期；计划执行 = 你选定的执行时段。';

  @override
  String get composerNoSlot => '未选择时段';

  @override
  String get composerCustomSlot => '自定…';

  @override
  String get moreActions => '更多';

  @override
  String weekNumberLabel(int week) {
    return '第 $week 周';
  }

  @override
  String get daySegmentLabel => '日';

  @override
  String get captureQuickAddLabel => '记一笔';

  @override
  String get calendarTodayHint => '回到今天';

  @override
  String get unplannedGroupEmpty => '没有未安排的待办';

  @override
  String get pickDateHint => '选择日期';

  @override
  String get moreItemsHint => '更多';

  @override
  String get startPlanning => '去安排';

  @override
  String eventCountLabel(int count) {
    return '$count';
  }

  @override
  String get composerOptional => '可选';

  @override
  String get composerMore => '更多';

  @override
  String get composerDetails => '更多信息';

  @override
  String get composerDraftRestored => '已恢复未完成的草稿';

  @override
  String get composerDiscardDraft => '放弃草稿';

  @override
  String get previousDay => '前一天';

  @override
  String get nextDay => '后一天';

  @override
  String undoOccurrence(String label) {
    return '撤销 · $label';
  }

  @override
  String get backToNow => '回到现在';

  @override
  String dawnQuiet(String start, String end) {
    return '$start–$end · 凌晨无事';
  }

  @override
  String get slotRangeExistingEvent => '已有日程';

  @override
  String get slotRangeDefaultEditable => '默认，可改';

  @override
  String get slotEmptyCreateHint => '暂无可安排的待办，新建后会直接排到这个时段。';
}
