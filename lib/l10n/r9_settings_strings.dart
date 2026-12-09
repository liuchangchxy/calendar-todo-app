import 'dart:ui' show Locale;

/// R9.1 settings & management copy, in Simplified Chinese and English.
///
/// The settings subtree is fully localized: every user-visible string in
/// `lib/ui/r9/pages/settings*` comes from this table, never from a literal in
/// the widget tree. That keeps the raw-text guard honest and lets the whole
/// management surface switch language with the rest of the app.
class R9SettingsStrings {
  const R9SettingsStrings(this.locale);

  final Locale locale;

  bool get _en => locale.languageCode == 'en';

  String _t(String zh, String en) => _en ? en : zh;

  /// Public form of [_t] for extensions in sibling files (e.g. the Me hub).
  String tr(String zh, String en) => _t(zh, en);

  // ---------------------------------------------------------------- sections

  String get settingsTitle => _t('设置', 'Settings');
  String get backToWorkspace => _t('返回工作区', 'Back to workspace');
  String get back => _t('返回', 'Back');
  String get close => _t('关闭', 'Close');
  String get cancel => _t('取消', 'Cancel');
  String get save => _t('保存', 'Save');
  String get saving => _t('保存中…', 'Saving…');
  String get create => _t('创建', 'Create');
  String get delete => _t('删除', 'Delete');
  String get confirm => _t('确认', 'Confirm');
  String get ok => _t('知道了', 'OK');
  String get retry => _t('重试', 'Retry');
  String get error => _t('操作失败，请重试', 'Something went wrong. Try again.');
  String get loading => _t('加载中…', 'Loading…');
  String get notSet => _t('未设置', 'Not set');
  String get defaultBadge => _t('默认', 'Default');

  String get sectionGeneral => _t('通用', 'General');
  String get sectionAppearance => _t('外观', 'Appearance');
  String get sectionTodo => _t('待办', 'Todos');
  String get sectionCalendar => _t('日历', 'Calendars');
  String get sectionTags => _t('标签', 'Tags');
  String get sectionData => _t('数据', 'Data');
  String get sectionNotifications => _t('通知', 'Notifications');
  String get sectionTrash => _t('回收站', 'Trash');
  String get sectionAbout => _t('关于', 'About');
  String get sectionAccount => _t('账号与同步', 'Account & sync');
  String get sectionAi => _t('AI 助手', 'AI assistant');

  String itemsCount(int count) =>
      _t('$count 项', '$count item${count == 1 ? '' : 's'}');
  String countItems(int count) => itemsCount(count);

  // ----------------------------------------------------------------- general

  String get generalIntro => _t(
    '六项状态总览与快捷入口；具体控件在各自分类里。',
    'An overview of six live settings, with shortcuts into the section that owns each one.',
  );
  String get theme => _t('主题', 'Theme');
  String get accent => _t('强调色', 'Accent');
  String get language => _t('界面语言', 'Language');
  String get startup => _t('启动页面', 'Start page');
  String get defaultCalendar => _t('默认日历', 'Default calendar');
  String get completedTodos => _t('已完成待办', 'Completed todos');
  String get shown => _t('显示', 'Shown');
  String get hidden => _t('隐藏', 'Hidden');
  String get aiAssistant => _t('AI 助手', 'AI assistant');
  String get aiOn => _t('已开启', 'On');
  String get aiOff => _t('已关闭', 'Off');
  String get aiConfigEntry => _t('接口与模型', 'Endpoint & model');
  String get aiConfigReview => _t('AI 配置与审核', 'AI config & review');
  String get open => _t('打开', 'Open');
  String get aiOffNote => _t(
    '关闭后顶栏不再显示 AI 快捷键；入口仍在这里，随时可以重新启用。',
    'Turning the assistant off hides its top-bar shortcut. The entry stays here so it can be re-enabled at any time.',
  );
  String get accountAndSync => _t('账号与同步', 'Account & sync');
  String get accountLocalOnly => _t('仅本机', 'This device only');
  String get dataOverview => _t('数据概览', 'Data overview');
  String get statTodos => _t('待办', 'Todos');
  String get statEvents => _t('日程', 'Events');
  String get statCalendars => _t('日历', 'Calendars');
  String get statTags => _t('标签', 'Tags');
  String get statTrash => _t('回收站', 'Trash');

  // -------------------------------------------------------------- appearance

  String get appearanceIntro => _t(
    '主题、强调色、语言与启动页面。颜色体系沿用 R9。',
    'Theme, accent, language and start page. Colours follow the R9 system.',
  );
  String get themeSystem => _t('跟随系统', 'System');
  String get themeLight => _t('浅色', 'Light');
  String get themeDark => _t('深色', 'Dark');
  String get accentSection => _t('强调色', 'Accent');
  String get languageSystem => _t('跟随系统', 'System');
  String get languageZh => _t('简体中文', '简体中文');
  String get languageEn => _t('English', 'English');
  String get startupToday => _t('今天', 'Today');
  String get startupTodo => _t('待办', 'Todos');
  String get startupCalendar => _t('日历', 'Calendars');
  String get languageNote => _t(
    // The prototype freezes its UI to Chinese; the shipped app really switches
    // languages, so it keeps the honest copy instead of the prototype note.
    '界面语言会立即切换整套文案，并记住你的选择。',
    'The interface switches language immediately and remembers the choice.',
  );
  String get startupNote =>
      _t('下次打开应用时落在该页面。', 'The app opens on this page next time.');
  String get themeSection => _t('主题', 'Theme');
  String get languageSection => _t('界面语言', 'Language');
  String get startupSection => _t('启动页面', 'Start page');
  String accentName(String zhName, String enName) => _t(zhName, enName);

  // -------------------------------------------------------------------- todo

  String get todoIntro => _t(
    '只保留真正影响日常浏览的偏好。',
    'Only the preferences that change how the day-to-day list reads.',
  );
  String get showCompleted => _t('显示已完成待办', 'Show completed todos');
  String get hideCompleted => _t('隐藏已完成', 'Hide completed todos');
  String get sixThings => _t('六件事模式', 'Six Things mode');
  String get sixThingsDesc => _t(
    '在待办页只突出最重要的六件事。',
    'Keep the six most important items in focus on the Todos page.',
  );
  String get listCalendarName => _t('列表显示日历名', 'Show calendar name in lists');
  String get listCalendarNameDesc =>
      _t('每行副标题里显示它属于哪个日历。', 'Print which calendar each row belongs to.');
  String get listDueTime => _t('列表显示截止时间', 'Show deadline in lists');
  String get listDueTimeDesc =>
      _t('每行右侧显示截止日期与时间。', 'Print the deadline on the right of each row.');
  String get showCompletedNote => _t(
    '隐藏已完成只影响显示；完成与撤销仍然可用。',
    'Hiding completed rows only changes what is drawn; completing and undoing still work.',
  );
  String get sixThingsNote => _t(
    '六件事模式是一个已保存的开关，属于待办页的浏览方式。',
    'Six Things is a saved switch that changes how the Todos page is browsed.',
  );

  // ---------------------------------------------------------------- calendar

  String get calendarTitle => _t('日历', 'Calendars');
  String get calendarIntro => _t(
    '创建、改名、换色、设为默认与删除。默认日历决定新建对象的归属。',
    'Create, rename, recolour, set the default and delete. The default calendar decides where new objects land.',
  );
  String get myCalendars => _t('我的日历', 'My calendars');
  String get newCalendar => _t('新建日历', 'New calendar');
  String get editCalendar => _t('编辑日历', 'Edit calendar');
  String get calendarName => _t('名称', 'Name');
  String get calendarNameHint => _t('例如 项目 A', 'e.g. Project A');
  String get colorLabel => _t('颜色', 'Colour');
  String get setDefaultCalendar => _t('设为默认日历', 'Set as default');
  String get alreadyDefault => _t('已是默认', 'Already default');
  String get deleteCalendar => _t('删除这个日历', 'Delete this calendar');
  String get calendarDeleteNote => _t(
    '删除非空日历时只能「移动内容」或「连同内容移入回收站」。最后一个日历不能删除。',
    'A calendar with contents can only be deleted by moving them or sending them to the trash. The last calendar cannot be deleted.',
  );
  String get onlyCalendarNote => _t(
    '至少保留一个日历，最后一个不能删除。',
    'At least one calendar must remain; the last one cannot be deleted.',
  );
  String get visibleInCalendar => _t('在日历中显示', 'Show in Calendar');
  String get hiddenInCalendar => _t('已从日历隐藏', 'Hidden in Calendar');
  String get calendarVisibilityNote => _t(
    '显示/隐藏只影响「日历」与「今天」的浏览；待办页仍可管理这些对象，归属不变。',
    'Showing or hiding affects the Calendar and Today views; the Todo pages still let you manage those items, and ownership does not change.',
  );
  String get cannotHideLastCalendar =>
      _t('至少保留一个可见日历。', 'Keep at least one calendar visible.');
  String get moveContents => _t('移动内容', 'Move contents');
  String get moveContentsTo => _t('移动到哪个日历', 'Move contents to');
  String get deleteCalendarAndContents =>
      _t('连同内容移入回收站', 'Delete calendar and trash contents');
  String calendarHasContents(int count) => _t(
    '这个日历里还有 $count 项内容。删除前先决定如何处理它们。',
    'This calendar still holds $count item${count == 1 ? '' : 's'}. Decide what happens to them before deleting.',
  );
  String get calendarNameRequired => _t('请输入日历名称。', 'Enter a calendar name.');
  String get duplicateCalendar =>
      _t('已有同名日历。', 'A calendar with that name already exists.');
  String get cannotDeleteOnlyCalendar => _t(
    '至少保留一个日历，最后一个不能删除。',
    'At least one calendar must remain; the last one cannot be deleted.',
  );
  String createdCalendar(String name) =>
      _t('已创建日历「$name」', 'Created calendar “$name”');
  String renamedCalendar(String name) =>
      _t('已改名为「$name」', 'Renamed to “$name”');
  String get calendarColorUpdated => _t('已更新颜色', 'Colour updated');
  String defaultChanged(String name) =>
      _t('默认日历已改为「$name」', 'Default calendar is now “$name”');
  String deletedCalendar(String name) =>
      _t('已删除日历「$name」', 'Deleted calendar “$name”');

  // -------------------------------------------------------------------- tags

  String get tagsTitle => _t('标签', 'Tags');
  String get tagsIntro => _t(
    '名称与颜色都作用于所有引用它的待办与日程。',
    'The name and colour apply everywhere the tag is used, on todos and events alike.',
  );
  String get allTags => _t('全部标签', 'All tags');
  String get newTag => _t('新建标签', 'New tag');
  String get editTag => _t('编辑标签', 'Edit tag');
  String get tagName => _t('名称', 'Name');
  String get tagNameHint => _t('例如 论文', 'e.g. Thesis');
  String get deleteTag => _t('删除标签', 'Delete tag');
  String get noTags => _t('还没有标签', 'No tags yet');
  String get tagEmptyHint => _t(
    '新建标签后可在待办与日程里选用。',
    'Create a tag and it becomes available on todos and events.',
  );
  String tagUsageCount(int count) =>
      _t('$count 个对象使用', '$count object${count == 1 ? '' : 's'} use it');
  String tagDeleteBody(String name) => _t(
    '会从所有引用「$name」的对象上解除这个标签；对象本身不变。',
    '“$name” will be removed from every object that uses it; the objects themselves stay.',
  );
  String get tagNameRequired => _t('请输入标签名称。', 'Enter a tag name.');
  String get duplicateTag =>
      _t('已有同名标签。', 'A tag with that name already exists.');
  String get tagNameTooLong => _t('标签名称过长。', 'That tag name is too long.');
  String createdTag(String name) => _t('已创建标签「$name」', 'Created tag “$name”');
  String renamedTag(String name) => _t('已改名为「$name」', 'Renamed to “$name”');
  String deletedTag(String name) => _t('已删除标签「$name」', 'Deleted tag “$name”');

  // -------------------------------------------------------------------- data

  String get dataTitle => _t('数据', 'Data');
  String get dataIntro => _t(
    '导入、导出与恢复是四个独立工作流；都会先预览，再确认。',
    'Import, export and restore are four independent workflows, each previewed before anything is written.',
  );
  String get importIcs => _t('导入 ICS', 'Import ICS');
  String get exportIcs => _t('导出 ICS', 'Export ICS');
  String get exportBackup => _t('导出 DaySpark 备份', 'Export DaySpark backup');
  String get restoreBackup => _t('从备份恢复', 'Restore from backup');
  String get importIcsDesc =>
      _t('外部日历互操作', 'Bring in calendars from other apps');
  String get exportIcsDesc =>
      _t('用于其他日历应用', 'Open your calendars in another app');
  String get exportBackupDesc =>
      _t('完整 JSON 迁移包', 'A complete migration package');
  String get restoreBackupDesc => _t('校验后恢复当前数据', 'Validate, then restore');
  String get currentData => _t('当前数据', 'Current data');
  String get dataBackupNote => _t(
    '备份包含待办（含计划执行与重复状态）、日程、日历、标签与回收站；附件二进制与账号令牌不包含。',
    'Backups include todos (with planning and recurrence state), events, calendars, tags and the trash. Attachment binaries and account tokens are not included.',
  );
  String get exportFailed => _t('导出失败，请重试。', 'Export failed. Try again.');
  String get importFailed =>
      _t('导入失败，请检查文件后重试。', 'Import failed. Check the file and try again.');
  String get restoreFailed => _t(
    '恢复失败，现有数据没有改变。',
    'Restore failed. Your current data was not changed.',
  );
  String get restoreInvalidFile =>
      _t('这个文件不是有效的 DaySpark 备份。', 'That file is not a valid DaySpark backup.');
  String exportedTo(String path) => _t('已导出到 $path', 'Exported to $path');
  String get nothingToExport => _t('没有可导出的日历。', 'There is nothing to export.');
  String get noCalendarToImport =>
      _t('请先创建一个日历再导入。', 'Create a calendar before importing.');
  String get importTo => _t('导入到', 'Import into');
  String get chooseTargetCalendar => _t('选择目标日历', 'Choose a target calendar');
  String get previewTitle => _t('导入预览', 'Import preview');
  String get duplicates => _t('重复跳过', 'Duplicates skipped');
  String get failedRows => _t('无法读取', 'Unreadable rows');
  String get importedRows => _t('已导入', 'Imported');
  String get importConfirmNote => _t(
    '确认后才会写入任何数据。重复项会跳过，不会覆盖已有内容。',
    'Nothing is written until you confirm. Duplicates are skipped rather than overwritten.',
  );
  String get importResultTitle => _t('导入结果', 'Import result');
  String get restoreConfirmTitle => _t('从备份恢复', 'Restore from backup');
  String get restoreConfirmBody => _t(
    '将校验这个备份并恢复其中的日历、待办、日程与标签。现有数据会保留并合并；已永久删除的回收站内容不会回来。',
    'This backup will be validated, then its calendars, todos, events and tags restored. Existing data is kept and merged; items already permanently deleted do not come back.',
  );
  String get restoreDone => _t('备份已恢复。', 'Backup restored.');
  String get backupSummaryTitle => _t('备份内容', 'Backup contents');
  String get backupExportedAt => _t('导出于', 'Exported');
  String get backupVersion => _t('格式版本', 'Format version');
  String get remindersLabel => _t('提醒', 'Reminders');
  String get attachmentsLabel => _t('附件', 'Attachments');
  String get planningLabel => _t('计划执行', 'Planned blocks');
  String get instancesLabel => _t('重复实例', 'Recurring instances');
  String get trashLabel => _t('回收站', 'Trash');
  String get olderPackageNote => _t(
    '这是较旧的备份格式，不包含计划执行与每实例状态。',
    'This is an older backup format; it does not carry planning or per-occurrence state.',
  );
  String get importFailureNote =>
      _t('以下内容无法读取：', 'These rows could not be read:');

  // ----------------------------------------------------------- notifications

  String get notificationsTitle => _t('通知', 'Notifications');
  String get working => _t('正在处理', 'Working');
  String get notificationsIntro => _t(
    '平台通知能力；不支持时这一项仍然存在，只是内容不同。',
    'Platform notification capabilities. Unsupported platforms still see the section, with an honest explanation.',
  );
  String get platformCapability => _t('平台能力', 'Platform capability');
  String get notificationsAvailable =>
      _t('本机通知可用', 'Local notifications available');
  String get notificationsUnsupported =>
      _t('当前环境不支持本机通知', 'Local notifications are not available here');
  String get permissionLabel => _t('权限', 'Permission');
  String get permissionGranted => _t('已允许', 'Granted');
  String get permissionDenied => _t('已拒绝', 'Denied');
  String get permissionNotGranted =>
      _t('未允许（可在系统设置中开启）', 'Not allowed — enable it in system settings');
  String get permissionNotAsked => _t('尚未询问', 'Not asked yet');
  String get permissionUnsupported => _t('不可用', 'Unavailable');
  String get permissionSystemManaged => _t('由系统管理', 'Managed by the system');
  String get permissionRequested =>
      _t('已请求，请在系统设置中确认', 'Requested — confirm in system settings');
  String get alarmUnavailable =>
      _t('当前平台不支持系统闹钟。', 'System alarms are not available on this platform.');
  String get requestPermission =>
      _t('请求通知权限', 'Request notification permission');
  String get permissionAsked =>
      _t('已向系统请求通知权限。', 'The system permission prompt was requested.');
  String get systemAlarm => _t('系统闹钟', 'System alarm');
  String get systemAlarmDesc => _t(
    '在提醒时刻用系统闹钟响铃；关闭后只保留普通通知。',
    'Ring a system alarm at the reminder time; off keeps ordinary notifications only.',
  );
  String get exactAlarmTitle => _t('精确闹钟权限', 'Exact alarm permission');
  String get exactAlarmDesc => _t(
    'Android 12 及以上需要允许精确闹钟，提醒才能准时触发。',
    'Android 12+ needs exact alarms allowed for reminders to fire on time.',
  );
  String get notificationsPlatformDefault => _t(
    '当前平台没有额外的通知开关，提醒会按系统默认方式触达。',
    'This platform exposes no extra notification switch; reminders use the system default delivery.',
  );
  String get remindersSection => _t('提醒', 'Reminders');
  String get remindersNote => _t(
    '提醒作为绝对时间随事项保存，并在本机排程。默认规则：日程提前 5 分钟与 15 分钟，待办在截止前 1 小时与 1 天。具体提醒可在事项详情里调整。',
    'Reminders are saved as absolute instants and scheduled on this device. Defaults: events 5 and 15 minutes before; todos 1 hour and 1 day before the deadline. Adjust them per item in its detail view.',
  );
  String get notificationsPermissionNote => _t(
    '系统级定时通知、稍后提醒与通知栏操作属于原生能力；这里只展示平台实际提供的入口。',
    'Scheduled delivery, snooze and notification actions are native capabilities; this page only exposes what the platform actually provides.',
  );

  // ------------------------------------------------------------------- trash

  String get trashTitle => _t('回收站', 'Trash');
  String get trashIntro => _t(
    '分待办与日程；恢复时若原日历已不存在，必须先选择有效日历。',
    'Todos and events are listed separately. If the original calendar is gone, pick a live one before restoring.',
  );
  String get trashEmptyTitle => _t('回收站是空的', 'Trash is empty');
  String get trashEmptyHint => _t(
    '删除的待办和日程会出现在这里，可恢复或永久删除。',
    'Deleted todos and events appear here, ready to restore or remove permanently.',
  );
  String get emptyTrash => _t('清空回收站', 'Empty trash');
  String confirmEmptyTrash(int count) => _t(
    '回收站里的 $count 项会被永久删除，不能撤销。',
    'All $count item${count == 1 ? '' : 's'} in the trash will be permanently removed. This cannot be undone.',
  );
  String get permanentDelete => _t('永久删除', 'Delete permanently');
  String confirmPermanentDelete(String title) => _t(
    '「$title」将从回收站彻底移除，不能撤销。',
    '“$title” will be permanently removed from the trash. This cannot be undone.',
  );
  String get restore => _t('恢复', 'Restore');
  String get restoreTodo => _t('恢复待办', 'Restore todo');
  String get restoreEvent => _t('恢复日程', 'Restore event');
  String get calendarGone => _t('原日历已删除', 'Original calendar deleted');
  String get chooseRestoreCalendar => _t(
    '原日历已不存在，恢复前请选择一个仍存在的日历。',
    'The original calendar no longer exists. Choose a live calendar before restoring.',
  );
  String get chooseCalendar => _t('选择日历', 'Choose a calendar');
  String get restoreAsIndependent =>
      _t('作为独立待办恢复', 'Restore as an independent todo');
  String get parentInTrash => _t(
    '这个子任务的父任务也在回收站。先恢复父任务，或把它作为独立待办恢复。',
    'This subtask’s parent is also in the trash. Restore the parent first, or restore this as an independent todo.',
  );
  String get parentGone => _t(
    '这个子任务的父任务已被永久删除。可以把它作为独立待办恢复。',
    'This subtask’s parent was permanently deleted. It can be restored as an independent todo.',
  );
  String get todoKind => _t('待办', 'Todo');
  String get eventKind => _t('日程', 'Event');
  String deletedOn(String date) => _t('删除于 $date', 'Deleted $date');
  String restored(String title) => _t('已恢复「$title」', 'Restored “$title”');
  String permanentlyDeleted(String title) =>
      _t('已永久删除「$title」', 'Permanently deleted “$title”');
  String get trashEmptied => _t('回收站已清空', 'Trash emptied');

  String get undoAction => _t('撤销', 'Undo');
  String get undoDone => _t('已撤销', 'Undone');
  String undoFailed(String message) =>
      _t('撤销没有生效：$message', 'Undo did not take effect: $message');
  String get undoCannotLastCalendar =>
      _t('这是最后一个日历，不能撤销', 'This is the last calendar, so it cannot be undone.');
  String undoCannotDefaultCalendar(String name) => _t(
    '「$name」现在是默认日历；先换一个默认日历再撤销',
    '“$name” is now the default calendar. Set another default before undoing.',
  );
  String undoCannotUsedCalendar(String name) => _t(
    '「$name」里已经有内容；先移动或删除它们再撤销',
    '“$name” already holds records. Move or delete them before undoing.',
  );
  String undoCannotUsedTag(String name) => _t(
    '「$name」已经被对象使用；先解除引用再撤销',
    '“$name” is already in use. Detach it before undoing.',
  );
  String undoCannotDeleteWithContents(String name) => _t(
    '「$name」里已有内容，删除时一并移入了回收站；撤销会恢复一个不完整的日历，因此不再可用',
    '“$name” held records that went to the trash with it; undoing would restore an incomplete calendar, so it is no longer available.',
  );
  String undoRestoredIncomplete(String name) => _t(
    '「$name」恢复之后又有新的改动；撤销会丢掉这些内容，因此不再可用',
    '“$name” has new work since it was restored; undoing would discard it, so it is no longer available.',
  );
  String get undoRestoredTodo => _t('已恢复待办', 'Todo restored');
  String undoRestoreAgainDeleted(String name) => _t(
    '恢复之后「$name」已被再次删除；旧的撤销不再可用',
    '“$name” was deleted again after the restore, so the old undo is no longer available.',
  );

  // ------------------------------------------------------------------- about

  String get aboutTitle => _t('关于', 'About');
  String get aboutIntro =>
      _t('版本、链接与开源许可。', 'Version, links and open-source licences.');
  String get version => _t('版本', 'Version');
  String currentVersion(String version) =>
      _t('当前版本 $version', 'Current version $version');
  String get versionUnavailable =>
      _t('版本信息不可用', 'Version information unavailable');
  String get checkUpdate => _t('检查更新', 'Check for updates');
  String get checkingUpdate => _t('正在检查…', 'Checking…');
  String get upToDate => _t('已是最新版本', 'You are up to date');
  String updateAvailable(String tag) =>
      _t('发现新版本 $tag', 'New version available: $tag');
  String get noReleases =>
      _t('还没有发布记录。', 'No releases have been published yet.');
  String get updateCheckFailed =>
      _t('检查更新失败，请稍后再试。', 'Could not check for updates. Try again later.');
  String get rateLimited =>
      _t('请求过于频繁，请稍后再试。', 'Too many requests. Try again later.');
  String get openReleasePage => _t('打开更新页面', 'Open release page');
  String get updateNote => _t(
    '检查更新会读取项目的公开发布记录；没有更新服务时也会如实说明。',
    'The check reads the project’s public releases; when there is no update service it says so honestly.',
  );
  String get linksSection => _t('链接', 'Links');
  String get github => _t('GitHub 仓库', 'GitHub repository');
  String get feedback => _t('反馈', 'Feedback');
  String get copyLink => _t('复制链接', 'Copy link');
  String get linkCopied => _t('链接已复制', 'Link copied');
  String get copyFailed =>
      _t('复制失败：剪贴板不可用。', 'Copy failed: the clipboard is unavailable.');
  String get openInBrowser => _t('在浏览器中打开', 'Open in browser');
  String get couldNotOpenLink => _t('无法打开这个链接。', 'Could not open that link.');
  String get licensesSection => _t('开源许可', 'Open-source licences');
  String get licensesNote => _t(
    'DaySpark 本体 MIT；Flutter 与 Dart 使用各自的 BSD 许可。不加载远程字体或第三方图标库。',
    'DaySpark itself is MIT; Flutter and Dart ship under their respective BSD licences. No remote fonts or third-party icon packs are loaded.',
  );
  String get viewLicenses => _t('查看许可列表', 'View licences');
  String get feedbackTitle => _t('反馈', 'Feedback');
  String get feedbackHint =>
      _t('写下你遇到的问题或建议…', 'Describe the problem or idea…');
  String get copyFeedback => _t('复制反馈内容', 'Copy feedback');
  String get submitOnGithub => _t('在 GitHub 上提交', 'Open a GitHub issue');
  String get feedbackCopied => _t('反馈内容已复制', 'Feedback copied');
  String get specNote => _t(
    '实现依据《DaySpark R9.1 最终产品交互规格》；视觉沿用 R9。',
    'Built against the DaySpark R9.1 interaction specification; the visual language stays R9.',
  );

  // ----------------------------------------------------------------- account

  String get accountTitle => _t('账号与同步', 'Account & sync');
  String get accountIntro => _t(
    '选择同步方式，在设备之间同步。不配置也能完整使用本地功能。',
    'Choose how to sync between devices. Every local feature works without one.',
  );

  // ----------------------------------------------------------------- sources

  String get syncSourceTitle => _t('同步源', 'Sync source');
  String get syncSourceNote => _t(
    '一次只有一个同步源在运行。切换后会在新位置重新登记本机数据，本机内容不会删除。',
    'One source runs at a time. Switching re-registers local data at the new destination; local content is kept.',
  );
  String get sourceServerTitle => _t('自托管 Server', 'Self-hosted Server');
  String get sourceServerSubtitle => _t(
    '登录你运行的 DaySpark 服务端',
    'Sign in to the DaySpark server you run',
  );
  String get sourceWebDavTitle => _t('WebDAV', 'WebDAV');
  String get sourceWebDavSubtitle => _t(
    '在你自己拥有的网盘或目录里同步一个文件',
    'Sync one document on a drive or folder you own',
  );

  String get webDavAddress => _t('WebDAV 地址', 'WebDAV address');
  String get webDavAddressHint =>
      _t('https://dav.example.com', 'https://dav.example.com');
  String get webDavPath => _t('文档路径', 'Document path');
  String get webDavPathHint => '/dayspark/sync.json';
  String get webDavUsername => _t('用户名', 'Username');
  String get webDavUsernameHint => _t('可留空', 'Optional');
  String get webDavPassword => _t('密码', 'Password');
  String get webDavPasswordHint => _t('可留空', 'Optional');
  String get webDavSaved => _t('WebDAV 设置已保存', 'WebDAV settings saved');
  String get webDavInvalidAddress => _t(
    '地址需要是完整的 http(s) URL。',
    'The address must be a complete http(s) URL.',
  );
  String get webDavInvalidPath =>
      _t('文档路径需要以 / 开头。', 'The document path must start with /.');
  String get webDavTarget => _t('同步文件', 'Sync document');
  String get webDavNoEtag => _t(
    '这个服务端没有提供 ETag，无法安全地条件写入。请换一个支持 ETag 的 WebDAV 服务。',
    'This server exposes no ETag, so conditional writes cannot be safe. Use a WebDAV server that provides ETags.',
  );
  String get webDavFolderFailed => _t(
    '无法创建同步目录，请检查地址与权限。',
    'Could not create the sync folder. Check the address and permissions.',
  );
  String get webDavUnauthorized => _t(
    'WebDAV 拒绝了这个用户名或密码。',
    'WebDAV rejected that username or password.',
  );
  String get webDavSyncFailed => _t(
    '同步失败，请检查地址、网络与服务端。',
    'Sync failed. Check the address, network and server.',
  );
  String get webDavSecurityNote => _t(
    '用户名与密码保存在系统安全存储中，不写入业务数据、日志或仓库。',
    'The username and password stay in the platform secure storage; they are never written to business data, logs or the repository.',
  );
  String get webDavScopeNote => _t(
    '当前只有 WebDAV 与自托管 Server 可用；六家托管云盘的 OAuth 授权尚未实现。',
    'Only WebDAV and the self-hosted server are available today; OAuth for the six hosted drives is not implemented yet.',
  );

  String get serverUrl => _t('服务器', 'Server');
  String get serverUrlHint =>
      _t('https://sync.example.com', 'https://sync.example.com');
  String get email => _t('邮箱', 'Email');
  String get emailHint => _t('you@example.com', 'you@example.com');
  String get password => _t('密码', 'Password');
  String get passwordHint => _t('至少 8 位', 'At least 8 characters');
  String get login => _t('登录', 'Sign in');
  String get register => _t('注册', 'Register');
  String get logout => _t('退出登录', 'Sign out');
  String get signInAgain => _t('重新登录', 'Sign in again');
  String get confirmLogoutTitle => _t('退出登录？', 'Sign out?');
  String get confirmLogoutBody => _t(
    '本地数据会保留，但设备间同步会停止，直到再次登录。',
    'Local data is kept, but syncing stops until you sign in again.',
  );
  String get reauthBody => _t(
    '当前凭据已失效。重新登录会保留本机数据与待同步的改动，并从断点继续。',
    'The current credential is no longer valid. Signing in again keeps local data and pending changes, then resumes from where it stopped.',
  );
  String get accountSignedIn => _t('已登录', 'Signed in');
  String get syncStatusLabel => _t('同步状态', 'Sync status');
  String get lastSyncLabel => _t('上次同步', 'Last sync');
  String get neverSynced => _t('从未同步', 'Never');
  String get waitingFirstSync => _t('等待首次同步', 'Waiting for the first sync');
  String get syncNow => _t('立即同步', 'Sync now');
  String get serverLabel => _t('服务器', 'Server');
  String get changeServer => _t('更改', 'Change');
  String get changeServerTitle => _t('服务器地址', 'Server address');
  String get changeServerBody => _t(
    '切换服务器后需要重新登录；本机数据与待同步改动会保留。',
    'Changing the server requires signing in again. Local data and pending changes are kept.',
  );
  String get devices => _t('已连接设备', 'Connected devices');
  String get devicesEmpty => _t('还没有已连接设备。', 'No connected devices yet.');
  String get deviceUnknown => _t('未知设备', 'Unknown device');
  String get devicesLoadFailed =>
      _t('设备列表加载失败。', 'Could not load the device list.');
  String deviceLastSeen(String time) => _t('最近活跃 $time', 'Last active $time');
  String get accountLoadFailed =>
      _t('账号状态加载失败。', 'Could not load the account state.');
  String get localOnlyNote => _t(
    '本地优先：未登录时全部编辑能力仍可用，只是不会同步到其他设备。',
    'Local first: all editing works signed out, it just does not reach other devices.',
  );
  String get accountSignInNote => _t(
    '登录会把本机已有数据作为首次同步的基线；换账号时会重置同步游标，避免旧账号的内容混进新账号。',
    'Signing in treats existing local data as the baseline for the first sync. Switching accounts resets the sync cursor so content from the previous account cannot leak in.',
  );
  String get invalidUrl => _t(
    '服务器地址需要是完整的 http(s) 地址。',
    'The server address must be a complete http(s) URL.',
  );
  String get invalidEmail => _t('邮箱格式不对。', 'That email address is not valid.');
  String get passwordRequired => _t('请输入密码。', 'Enter a password.');
  String get passwordTooShort =>
      _t('注册密码至少 8 位。', 'Registration needs at least 8 characters.');
  String get emailExists =>
      _t('这个邮箱已经注册过了。', 'That email is already registered.');
  String get invalidCredentials =>
      _t('邮箱或密码不对。', 'The email or password is incorrect.');
  String get authFailed => _t(
    '连接失败，请检查服务器和网络。',
    'Could not connect. Check the server and your network.',
  );
  String get syncOfflinePending =>
      _t('离线，本地改动待同步', 'Offline · local changes waiting');
  String get syncActionRequired =>
      _t('需要你处理：重新登录', 'Action required: sign in again');
  String get syncSyncing => _t('同步中', 'Syncing');
  String get syncPhaseError => _t('同步出错', 'Sync error');
  String get syncSynced => _t('已同步', 'Synced');
  String get syncNotSynced => _t('尚未同步', 'Not synced yet');
  String get syncActionRejected =>
      _t('部分改动被服务器拒绝', 'Some changes were rejected by the server');

  // ---------------------------------------------------------------------- AI

  String get aiTitle => _t('AI 助手', 'AI assistant');
  String get aiIntro => _t(
    '连接一个 OpenAI 兼容的 Chat Completions 接口。密钥只保存在本机安全存储里。',
    'Connect an OpenAI-compatible Chat Completions endpoint. The key stays in this device’s secure storage.',
  );
  String get enableAi => _t('启用 AI 助手', 'Enable AI assistant');
  String get aiConfigTitle => _t('接口与模型', 'Endpoint & model');
  String get providerLabel => _t('提供方', 'Provider');
  String get providerValue => _t('OpenAI 兼容接口', 'OpenAI-compatible endpoint');
  String get customProvider => _t('自定义接口', 'Custom endpoint');
  String get chooseProvider => _t('选择提供方', 'Choose a provider');
  String get detectModels => _t('检测模型', 'Detect models');
  String get detecting => _t('检测中…', 'Detecting…');
  String get detectFailed => _t(
    '无法读取模型列表，请检查地址与密钥，或手动填写模型。',
    'Could not read the model list. Check the endpoint and key, or type a model.',
  );
  String get detectNeedsKey =>
      _t('检测模型需要先填写 API Key。', 'Detecting models needs an API key first.');
  String get detectedModels => _t('可用模型', 'Available models');
  String get noModelsFound => _t(
    '该接口没有返回模型列表，请手动填写。',
    'The endpoint returned no models; type one manually.',
  );
  String modelSelected(String model) => _t('已选择 $model', 'Selected $model');
  String get baseUrl => _t('Base URL', 'Base URL');
  String get apiKey => _t('API Key', 'API key');
  String get model => _t('模型', 'Model');
  String get saveConfig => _t('保存配置', 'Save configuration');
  String get clearConfig => _t('清除配置', 'Clear configuration');
  String get configSaved => _t('AI 配置已保存', 'AI configuration saved');
  String get configCleared => _t('AI 配置已清除', 'AI configuration cleared');
  String get configSaveFailed => _t('保存失败，请重试。', 'Could not save. Try again.');
  String get apiKeyRequired => _t('请填写 API Key。', 'Enter an API key.');
  String get notConfigured => _t('尚未配置', 'Not configured');
  String currentConfig(String baseUrl, String model) =>
      _t('当前：$baseUrl · $model', 'Current: $baseUrl · $model');
  String get aiConfigNote => _t(
    '保存的密钥不会离开本机。清除配置会同时删除密钥、地址与模型。',
    'The saved key never leaves this device. Clearing the configuration removes the key, endpoint and model together.',
  );
  String get aiToggleNote => _t(
    '关闭后顶栏 AI 入口会隐藏，但配置保留，可随时重新启用。',
    'Turning it off hides the top-bar AI entry. The configuration is kept and can be re-enabled at any time.',
  );

  // ---------------------------------------------------------------- helpers

  /// A language-neutral numeric date, so both locales read the same value.
  String shortDate(DateTime value) =>
      '${value.year}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

  /// A language-neutral numeric timestamp for sync and device rows.
  String shortDateTime(DateTime value) =>
      '${shortDate(value)} ${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
}
