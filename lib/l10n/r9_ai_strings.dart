import 'r9_strings.dart';

/// Localized copy for the R9 AI proposal surface (search-ai.js / me.js).
///
/// Kept under `l10n/` so the AI page and proposal engine carry no bare copy and
/// both languages stay reviewable together.
extension R9AiStrings on R9Strings {
  String get aiLocalTitle => zh ? 'AI 助手' : 'AI assistant';
  String get aiModeProposal => zh ? '提案' : 'Proposals';
  String get aiModeChat => zh ? '对话' : 'Chat';
  String get aiChatIntro => zh
      ? '与已配置的远端模型对话。对话不写数据；要写入事项，请用「提案」。'
      : 'Talk to the configured remote model. Chat never writes data — use Proposals to create items.';
  String get aiChatEmpty => zh ? '还没有对话' : 'No conversation yet';
  String get aiChatEmptyBody => zh
      ? '问日程、让它帮你拆解任务，或直接描述你今天的安排。'
      : 'Ask about your schedule, break a task down, or describe your day.';
  String get aiChatPlaceholder => zh ? '问点什么…' : 'Ask anything…';
  String get aiChatSend => zh ? '发送' : 'Send';
  String get aiChatClear => zh ? '清空对话' : 'Clear chat';
  String get aiChatClearConfirm => zh
      ? '清空后本轮对话不可恢复。'
      : 'This conversation cannot be recovered after clearing.';
  String get aiChatNeedEnable => zh
      ? 'AI 助手当前未启用。到设置里打开开关并填写模型配置后即可对话。'
      : 'The AI assistant is off. Enable it in Settings and add a model configuration to chat.';
  String get aiChatNeedConfig => zh
      ? '还没有模型配置。填写 Base URL、API Key 与模型后即可对话。'
      : 'No model configured yet. Add a base URL, API key and model to start chatting.';
  String get aiChatOpenSettings => zh ? '打开 AI 设置' : 'Open AI settings';
  String get aiChatFailed =>
      zh ? '这条消息没有发送成功。' : 'This message did not go through.';
  String get aiChatRetry => zh ? '重试' : 'Retry';
  String get aiChatThinking => zh ? '正在回复…' : 'Replying…';
  String get aiHistoryNote => zh
      ? '提案记录只保存在本机，最多保留最近 8 条。'
      : 'Proposal history is stored on this device, keeping the latest 8 entries.';
  String get aiLocalIntro => zh
      ? '把自然语言变成可审阅的提案：本地规则解析始终可用，不联网也能生成。'
      : 'Turn a sentence into reviewable proposals. Local rule parsing always works, even offline.';
  String get aiOneLine => zh ? '一句话' : 'One sentence';
  String get aiOneLineHint => zh
      ? '明天下午三点写论文，提醒我提前 15 分钟'
      : 'Write the paper tomorrow at 3pm, remind me 15 minutes before';
  String get aiGenerate => zh ? '生成提案' : 'Generate proposal';
  String get aiConfig => zh ? '配置' : 'Configure';
  String get aiConfigTitle => zh ? '模型配置' : 'Model settings';
  String get aiProvider => zh ? '提供方' : 'Provider';
  String get aiBaseUrl => zh ? 'Base URL' : 'Base URL';
  String get aiApiKey => zh ? 'API Key' : 'API Key';
  String get aiApiKeyHint => zh
      ? '保存在系统安全存储中，只用于你配置的端点'
      : 'Stored in the system keychain, sent only to the endpoint you configure';
  String get aiDetect => zh ? '检测模型' : 'Test model';
  String get aiDetectToast => zh
      ? '配置和对话已接入真实远端模型；本地提案解析始终可用。'
      : 'Configuration and chat use a real remote model; local proposal parsing always works.';
  String get aiSaveConfig => zh ? '保存配置' : 'Save settings';
  String get aiHistory => zh ? '提案记录' : 'Proposal history';
  String get aiNoProposals => zh ? '还没有提案' : 'No proposals yet';
  String get aiNoProposalsBody => zh
      ? '输入一句话，例如「明天下午三点写论文，提醒我提前 15 分钟」。所有结果都先进入 Review，确认后才写入。'
      : 'Type a sentence such as “Write the paper tomorrow at 3pm, remind me 15 minutes before”. Everything goes through Review before anything is written.';
  String get aiReviewTitle => zh ? 'Review 提案' : 'Review proposal';
  String get aiApplyAll => zh ? '应用到应用' : 'Apply';
  String get aiItemSkipped => zh ? '跳过' : 'Skipped';
  String get aiItemFailed => zh ? '未写入' : 'Not written';
  String get aiItemRevoked => zh ? '已撤销' : 'Undone';
  String get aiItemApplied => zh ? '已应用' : 'Applied';
  String get aiItemNotApplied => zh ? '未应用' : 'Not applied';
  String get aiSkipItem => zh ? '不包括' : 'Exclude';
  String get aiRestoreItem => zh ? '恢复' : 'Restore';
  String get aiReviewNote => zh
      ? '整批一次事务写入；任一条失败则全部不写入。每条提醒单独显示触发时刻与提前量，可单独排除；不会静默写入。'
      : 'The whole batch is written in one transaction: if any item fails, nothing is written. Every reminder shows its own trigger and lead and can be excluded alone — nothing is written silently.';
  String get aiFieldTitle => zh ? '标题' : 'Title';
  String get aiFieldStart => zh ? '开始' : 'Start';
  String get aiFieldEnd => zh ? '结束' : 'End';
  String get aiFieldDue => zh ? '截止' : 'Due';
  String get aiFieldPlace => zh ? '地点' : 'Place';
  String get aiFieldCalendar => zh ? '日历' : 'Calendar';
  String get aiFieldReminder => zh ? '提醒' : 'Reminder';
  String get aiFieldLead => zh ? '提前量' : 'Lead';
  String get aiFieldTrigger => zh ? '触发时刻' : 'Fires at';
  String get aiFieldTime => zh ? '时间' : 'Time';
  String get aiFieldTarget => zh ? '目标' : 'Target';
  String get aiNoDate => zh ? '无日期' : 'No date';
  String get aiReminderNone => zh ? '无' : 'None';
  String aiReminderMinutes(int minutes) =>
      zh ? '提前 $minutes 分钟' : '$minutes min before';
  String aiReminderLead(int minutes) {
    if (minutes % 1440 == 0) {
      final days = minutes ~/ 1440;
      return zh ? '提前 $days 天' : '$days ${days == 1 ? 'day' : 'days'} before';
    }
    if (minutes % 60 == 0) {
      final hours = minutes ~/ 60;
      return zh
          ? '提前 $hours 小时'
          : '$hours ${hours == 1 ? 'hour' : 'hours'} before';
    }
    return zh ? '提前 $minutes 分钟' : '$minutes min before';
  }

  String aiReminderFiresAt(String at) => zh ? '触发 $at' : 'Fires $at';
  String aiReminderAttachedText(String title, int minutes) => zh
      ? '为「$title」加提醒：${aiReminderLead(minutes)}'
      : 'Add a reminder to “$title”: ${aiReminderLead(minutes)}';
  String aiReminderNoAnchor(String title) => zh
      ? '「$title」没有定时截止或开始时刻，无法计算这条提醒的触发时刻。'
      : '“$title” has no timed due or start, so this reminder has no trigger moment.';
  String aiReminderPast(String target, String trigger) => zh
      ? '「$target」的提醒时刻 $trigger 已经过去；请调整提前量或父对象时间，未写入。'
      : 'The reminder for “$target” would fire at $trigger, which has already passed; adjust the lead or the parent time. Nothing was written.';
  String aiReminderAfterParent(String target) => zh
      ? '「$target」的提醒必须早于父对象时间，未写入。'
      : 'The reminder for “$target” must fall before its parent time. Nothing was written.';
  String aiReminderLeadInvalid(String raw) => zh
      ? '无法使用提醒提前量「$raw」；提前量需大于 0 且不超过 366 天，未写入。'
      : 'The reminder lead “$raw” cannot be used; a lead must be greater than zero and at most 366 days. Nothing was written.';
  String get aiTitleEmpty => zh
      ? '标题不能为空；请填写标题，或点右侧 × 去掉这一项。'
      : 'A title is required — fill it in, or remove the item with ×.';
  String get aiTimeInvalid => zh
      ? '时间需要包含日期和具体时刻，例如「2026-12-10 15:00」或「明天 15:00」。'
      : 'A time needs a date and a clock, e.g. “2026-12-10 15:00” or “tomorrow 15:00”.';
  String get aiTimeNeedsClock => zh
      ? '定时日程的开始需要具体时刻；只有全天日程可以只写日期。'
      : 'A timed event needs a clock on the start; only an all-day event may carry a date alone.';
  String get aiEndNeedsClock =>
      zh ? '定时日程的结束需要具体时刻。' : 'A timed event needs a clock on the end.';
  String get aiEndBeforeStart =>
      zh ? '结束需要晚于开始。' : 'The end must be after the start.';
  String get aiDueInvalid => zh
      ? '截止需要包含真实日期，例如「2026-12-10」或「明天 18:00」；无截止请填「无」。'
      : 'A due needs a real date, e.g. “2026-12-10” or “tomorrow 18:00”; type “none” to clear it.';
  String get aiAllocInvalid => zh
      ? '计划时间无法解析；请填写如「2026-12-01 09:00–10:00」。'
      : 'Could not read the plan time; use “2026-12-01 09:00–10:00”.';
  String get aiAllocNeedsOccurrence =>
      zh ? '这是重复待办，请选择这一次的日期。' : 'This repeats — choose which occurrence.';
  String get aiChooseOccurrence => zh ? '选择日期…' : 'Choose a date…';
  String aiOccurrenceChosen(String date) => zh ? '已选 $date' : 'Chosen $date';
  String get aiOccurrenceNone => zh ? '还没有选择这一次' : 'No occurrence chosen yet';
  String aiApplied(int count, int skipped) => skipped > 0
      ? (zh
            ? '已应用 $count 项提案（跳过 $skipped 项）'
            : 'Applied $count items ($skipped skipped)')
      : (zh ? '已应用 $count 项提案' : 'Applied $count items');
  String get aiNothingApplied => zh ? '没有可应用的内容' : 'Nothing to apply';
  String aiSomeFailed(String first) =>
      zh ? '有未写入的项：$first' : 'Some items were not written: $first';
  String get aiUndoThis => zh ? '撤销本次' : 'Undo';
  String get aiUndone => zh ? '已撤销本次提案' : 'Proposal undone';
  String get aiUndoTouched => zh
      ? '这次提案创建的内容之后已有修改；撤销会覆盖新工作，因此不再可用'
      : 'The proposal’s output has been edited since; undoing would overwrite newer work, so it is no longer available';
  String get aiUndoGone =>
      zh ? '对应记录已不在最近历史中' : 'That record has left the recent history';
  String get aiUndoIdentityChanged => zh
      ? '数据身份已经变化，这条历史不再对应当前数据，撤销已阻止'
      : 'The data identity has changed, so this entry no longer belongs to the current data. Undo was blocked.';
  String get aiUnnamed => zh ? '未命名事项' : 'Untitled';
  String get aiKindEvent => zh ? '日程' : 'Event';
  String get aiKindTodoDue => zh ? '待办·截止' : 'To-do · due';
  String get aiKindReminder => zh ? '提醒' : 'Reminder';
  String get aiKindArrange => zh ? '安排' : 'Schedule';
  String get aiKindUnparsed => zh ? '无法解析' : 'Unparsed';
  String get aiReminderNoTarget => zh
      ? '想为哪条待办提醒？没有找到匹配的待办，也没有可用的定时锚点；相对提醒需要一条带时刻截止的目标，也可以改用绝对时间的提醒。'
      : 'Which to-do should be reminded? No matching to-do and no timed anchor were found; a relative reminder needs a target with a clock, or use an absolute reminder.';
  String get aiUnparsed => zh
      ? '没有找到匹配的待办，也没有识别到日期；请写明日期，或在下方选择目标对象。'
      : 'No matching to-do and no date were found. Name a date, or pick a target below.';
  String aiReminderText(String title, int minutes) => zh
      ? '为「$title」加提醒：提前 $minutes 分钟'
      : 'Add a reminder to “$title”: $minutes min before';
  String aiArrangeText(String title, String date) => zh
      ? '为「$title」安排到 $date 09:00–10:00（不改截止，不动已有计划）'
      : 'Schedule “$title” for $date 09:00–10:00 (due and existing plans untouched)';
  String aiDescribeEvent(
    String title,
    String date,
    String start,
    String end,
    String tail,
  ) => zh
      ? '创建日程「$title」 $date $start–$end · $tail'
      : 'Create event “$title” $date $start–$end · $tail';
  String aiDescribeTodo(String title, String due, String calendar) => zh
      ? '创建待办「$title」 截止 $due · $calendar'
      : 'Create to-do “$title” due $due · $calendar';
  String get aiNoCalendar =>
      zh ? '还没有日历，无法写入。' : 'No calendar to write into yet.';
  String aiReminderNeedsTime(String title) => zh
      ? '「$title」没有定时截止，相对提醒未写入；可改为绝对提醒。'
      : '“$title” has no timed due, so the relative reminder was not written; use an absolute reminder.';
  String get aiEventInvalid => zh
      ? '日程的开始或结束无效，未写入。'
      : 'The event start or end is invalid; nothing was written.';
  String get aiAllocationInvalid => zh
      ? '计划时间区间无效，未写入。'
      : 'The plan interval is invalid; nothing was written.';
  String aiTargetGone(String title) => zh
      ? '「$title」：目标待办已不存在，未写入。'
      : '“$title”: the target to-do is gone; nothing was written.';
  String aiTargetDone(String title) => zh
      ? '「$title」已完成，不能安排。'
      : '“$title” is finished and cannot be scheduled.';
  String aiOccurrenceRequired(String title) => zh
      ? '「$title」是重复待办；请先在审核里选择这一次的日期，未写入。'
      : '“$title” repeats; choose which occurrence in review first — nothing was written.';
  String aiOccurrenceInvalid(String title) => zh
      ? '「$title」选中的日期已不是这个系列的实例；请重新选择这一次。'
      : 'The chosen date is no longer an instance of “$title”; choose again.';
  String get aiReminderInvalid => zh
      ? '提醒缺少目标或提前量，未写入。'
      : 'The reminder is missing a target or lead time; nothing was written.';
  String aiReminderNoDue(String title) => zh
      ? '「$title」没有截止时间，无法换算提醒，未写入。'
      : '“$title” has no due, so the reminder cannot be computed; nothing was written.';
  String aiReminderDateOnly(String title) => zh
      ? '「$title」的截止只有日期、没有时刻；相对提醒未写入，可改为绝对提醒。'
      : '“$title” is due on a date without a clock; the relative reminder was not written — use an absolute reminder.';
}
