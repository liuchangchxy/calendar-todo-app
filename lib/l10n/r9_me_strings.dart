import 'r9_settings_strings.dart';

/// The 我的 hub's grouping and captions (me.js `ME_GROUPS`).
///
/// The hub is a *directory*, not a settings list: every entry opens its own
/// sub-page and shows one live value so the hub itself answers "what is my
/// state right now" without a tap.
extension R9MeStrings on R9SettingsStrings {
  String get meTitle => tr('我的', 'Me');
  String get meAccountGroup => tr('账号与服务', 'Account & services');
  String get meManageGroup => tr('管理', 'Manage');
  String get mePrefsGroup => tr('偏好', 'Preferences');
  String get meDataGroup => tr('数据与应用', 'Data & app');

  String get meNotSignedIn => tr('未登录', 'Not signed in');
  String get meLocalAccount => tr('本地账号', 'Local account');
  String get meSignInToSync => tr('登录后可同步', 'Sign in to sync');
  String get loggedInWaiting => tr('已登录 · 等待首次同步', 'Signed in · waiting for first sync');
  String get loggedInSynced => tr('已登录 · 已同步', 'Signed in · synced');

  String get meEntryAccount => tr('账号与同步', 'Account & sync');
  String get meEntryAi => tr('AI 助手', 'AI assistant');
  String get meEntryCalendar => tr('日历', 'Calendars');
  String get meEntryTags => tr('标签', 'Tags');
  String get meEntryTrash => tr('回收站', 'Trash');
  String get meEntryAppearance => tr('外观', 'Appearance');
  String get meEntryTodo => tr('待办', 'Todos');
  String get meEntryNotify => tr('通知', 'Notifications');
  String get meEntryData => tr('数据', 'Data');
  String get meEntryAbout => tr('关于', 'About');

  String get meAiOn => tr('已启用', 'On');
  String get meAiOff => tr('已关闭', 'Off');
  String meCount(int count) =>
      tr('$count 个', '$count');
  String meItems(int count) => tr('$count 项', '$count');
  String get meShowDone => tr('显示已完成', 'Completed shown');
  String get meHideDone => tr('隐藏已完成', 'Completed hidden');
  String get meNotifyLabel => tr('浏览器通知', 'Browser notifications');
  String get meDataLabel => tr('ICS · 备份', 'ICS · Backup');
  String get meAboutLabel => tr('R9.1', 'R9.1');
  String get meHubNote => tr(
    '每个入口进入独立子页；返回后回到这里原来的位置。「通用」不是移动端入口。',
    'Each entry opens its own sub-page and returns you here. “General” is not a hub entry.',
  );
}
