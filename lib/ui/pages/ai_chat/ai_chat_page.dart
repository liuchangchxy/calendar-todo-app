import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:dayspark/data/local/database/app_database.dart';
import 'package:dayspark/domain/providers/ai_provider.dart';
import 'package:dayspark/domain/providers/ai_scheduler_provider.dart';
import 'package:dayspark/domain/providers/database_provider.dart';
import 'package:dayspark/domain/providers/events_provider.dart';
import 'package:dayspark/domain/providers/feature_flags_provider.dart';
import 'package:dayspark/domain/providers/task_allocations_provider.dart';
import 'package:dayspark/domain/providers/todos_provider.dart';
import 'package:dayspark/domain/providers/reminders_provider.dart';
import 'package:dayspark/domain/utils/default_calendar.dart';
import 'package:dayspark/domain/records/todo_occurrence.dart';
import 'package:dayspark/ui/widgets/todo/todo_occurrence_picker_sheet.dart';
import 'package:dayspark/core/utils/date_formatters.dart';
import 'package:dayspark/ui/widgets/schedule/schedule_pickers.dart';
import 'package:dayspark/l10n/app_localizations.dart';
import 'package:dayspark/ui/design/ds.dart';
import 'package:dayspark/ui/shell/workspace_page.dart';
import 'package:dayspark/ui/widgets/ai_config_dialog.dart';
import 'package:dayspark/core/theme/app_spacing.dart';
import 'package:dayspark/core/theme/app_theme.dart';
import 'package:dayspark/core/theme/app_typography.dart';
import 'package:dayspark/core/utils/color_utils.dart';

class AiChatPage extends ConsumerStatefulWidget {
  const AiChatPage({super.key});

  @override
  ConsumerState<AiChatPage> createState() => _AiChatPageState();
}

class _AiChatPageState extends ConsumerState<AiChatPage> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  bool _sending = false;
  bool _writing = false;

  /// §18.2: a proposal with no explicit calendar inherits the Default
  /// Calendar — never "whatever happened to be first". The user still sees
  /// the inherited calendar in the review, and can change it there; this
  /// sheet is that change, not a mandatory step.
  Future<int?> _chooseCalendar(
    List<Calendar> calendars, {
    required int selectedId,
  }) async {
    if (calendars.length <= 1) return selectedId;
    return showDialog<int>(
      context: context,
      builder: (ctx) {
        final l = AppLocalizations.of(ctx)!;
        return DsDialog(
          title: l.calendar,
          width: 420,
          actions: [
            const Spacer(),
            DsButton(
              label: l.cancel,
              tone: DsButtonTone.ghost,
              onPressed: () => Navigator.of(ctx).pop(null),
            ),
          ],
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final calendar in calendars)
                DsSettingRow(
                  label: calendar.name,
                  leading: DsDot(
                    color: ColorUtils.parseHex(calendar.color),
                    size: 8,
                  ),
                  selected: calendar.id == selectedId,
                  onTap: () => Navigator.of(ctx).pop(calendar.id),
                ),
            ],
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _confirmClear(AppLocalizations l) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => DsDialog(
        title: l.clearChat,
        width: 420,
        actions: [
          const Spacer(),
          DsButton(
            label: l.cancel,
            tone: DsButtonTone.ghost,
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          const SizedBox(width: AppSpacing.s2),
          DsButton(
            label: l.clearChatAction,
            tone: DsButtonTone.danger,
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
        child: Text(
          l.clearChatConfirm,
          style: TextStyle(fontSize: 14, height: 1.55, color: context.ds.ink2),
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    ref.read(aiChatProvider.notifier).clear();
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _sending) return;

    _controller.clear();
    setState(() => _sending = true);

    await ref.read(aiChatProvider.notifier).sendMessage(text);

    if (!mounted) return;
    setState(() => _sending = false);
    _scrollToBottom();
  }

  Future<void> _retry() async {
    if (_sending) return;
    setState(() => _sending = true);
    await ref.read(aiChatProvider.notifier).retry();
    if (!mounted) return;
    setState(() => _sending = false);
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final messages = ref.watch(aiChatProvider);
    final configured = ref.watch(isAiConfiguredProvider);
    final flags = ref.watch(featureFlagsProvider);
    final enabled =
        flags.valueOrNull?.isEnabled(FeatureFlag.aiAssistant) ?? false;
    final loading = flags.isLoading || configured.isLoading;

    return WorkspacePage(
      title: l.aiAssistant,
      maxContentWidth: 860,
      actions: [
        if (messages.isNotEmpty)
          DsIconButton(
            icon: CupertinoIcons.delete,
            size: 18,
            compact: true,
            // Clearing is not undoable, so it asks once.
            onPressed: () => _confirmClear(l),
            tooltip: l.clearChat,
          ),
      ],
      child: loading
          ? const Center(child: CircularProgressIndicator())
          : !enabled
          ? DsEmpty(
              icon: CupertinoIcons.chat_bubble_2,
              title: l.aiNotConfigured,
              message: l.aiNotConfiguredHint,
              action: DsButton(
                label: l.aiSetup,
                icon: CupertinoIcons.settings,
                small: true,
                onPressed: () => showAiConfigDialog(context, ref),
              ),
            )
          : configured.valueOrNull != true
          ? DsEmpty(
              icon: CupertinoIcons.chat_bubble_2,
              title: l.aichatNoKeyTitle,
              message: l.aichatNoKeyHint,
              action: DsButton(
                label: l.aichatSetupKey,
                icon: CupertinoIcons.settings,
                small: true,
                onPressed: () => showAiConfigDialog(context, ref),
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: messages.isEmpty
                      ? DsEmpty(
                          icon: CupertinoIcons.sparkles,
                          title: l.aiHint,
                          message: l.aiExample,
                        )
                      : ListView.builder(
                          controller: _scrollController,
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.s4,
                            AppSpacing.s4,
                            AppSpacing.s4,
                            AppSpacing.s2,
                          ),
                          itemCount: messages.length,
                          itemBuilder: (context, index) {
                            final msg = messages[index];
                            final isUser = msg.role == 'user';
                            return Align(
                              alignment: isUser
                                  ? Alignment.centerRight
                                  : Alignment.centerLeft,
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 4),
                                padding: EdgeInsets.fromLTRB(
                                  isUser ? AppSpacing.s3 + 2 : 0,
                                  AppSpacing.s2,
                                  isUser ? AppSpacing.s3 + 2 : 0,
                                  AppSpacing.s2,
                                ),
                                constraints: BoxConstraints(
                                  maxWidth: (() {
                                    final maxBubbleWidth =
                                        MediaQuery.of(context).size.width *
                                        0.78;
                                    return maxBubbleWidth > 600
                                        ? 600.0
                                        : maxBubbleWidth;
                                  })(),
                                ),
                                // §18.3: the transcript is the R9 content
                                // panel — a hairline and spacing, not a
                                // coloured chat-bubble family. The user's
                                // line is simply right-aligned.
                                decoration: isUser
                                    ? null
                                    : BoxDecoration(
                                        border: Border(
                                          top: BorderSide(
                                            color: context.ds.lineSoft,
                                          ),
                                        ),
                                      ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (msg.isError)
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            l.aiError,
                                            style: AppTypography.body.copyWith(
                                              height: 1.6,
                                              color: context.ds.danger,
                                            ),
                                          ),
                                          // Only the latest failure can be
                                          // retried: it is the request whose
                                          // user message is still last.
                                          if (index == messages.length - 1) ...[
                                            const SizedBox(
                                              height: AppSpacing.sm,
                                            ),
                                            DsButton(
                                              label: l.retry,
                                              icon: CupertinoIcons.refresh,
                                              tone: DsButtonTone.ghost,
                                              small: true,
                                              onPressed: _sending
                                                  ? null
                                                  : _retry,
                                            ),
                                          ],
                                        ],
                                      )
                                    else
                                      SelectableText(
                                        msg.content,
                                        style: AppTypography.body.copyWith(
                                          height: 1.6,
                                          color: context.ds.ink,
                                        ),
                                      ),
                                    // Answers are actions only while they are
                                    // the latest one: an old reply's buttons
                                    // would write rows the conversation has
                                    // already moved past.
                                    if (!isUser &&
                                        !msg.isError &&
                                        index == messages.length - 1) ...[
                                      const SizedBox(height: AppSpacing.sm),
                                      Wrap(
                                        spacing: AppSpacing.sm,
                                        runSpacing: 4,
                                        children: [
                                          _QuickActionChip(
                                            icon: CupertinoIcons
                                                .calendar_badge_plus,
                                            label: l.addEventShort,
                                            onTap: _writing
                                                ? null
                                                : () => _tryCreateFromChat(
                                                    ref,
                                                    msg.content,
                                                    'event',
                                                    promptInput:
                                                        index > 0 &&
                                                            messages[index - 1]
                                                                    .role ==
                                                                'user'
                                                        ? messages[index - 1]
                                                              .content
                                                        : null,
                                                  ),
                                          ),
                                          _QuickActionChip(
                                            icon: CupertinoIcons
                                                .checkmark_rectangle,
                                            label: l.addTodoShort,
                                            onTap: _writing
                                                ? null
                                                : () => _tryCreateFromChat(
                                                    ref,
                                                    msg.content,
                                                    'todo',
                                                    promptInput:
                                                        index > 0 &&
                                                            messages[index - 1]
                                                                    .role ==
                                                                'user'
                                                        ? messages[index - 1]
                                                              .content
                                                        : null,
                                                  ),
                                          ),
                                          _QuickActionChip(
                                            icon: CupertinoIcons.clock,
                                            label: l.schedule,
                                            onTap: _writing
                                                ? null
                                                : () => _suggestSchedule(
                                                    context,
                                                    ref,
                                                    msg.content,
                                                  ),
                                          ),
                                          _QuickActionChip(
                                            icon: CupertinoIcons
                                                .checkmark_rectangle,
                                            label: l.breakDown,
                                            onTap: _writing
                                                ? null
                                                : () => _breakDownTask(
                                                    context,
                                                    ref,
                                                    msg.content,
                                                  ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
                Container(
                  decoration: BoxDecoration(
                    color: context.ds.bg,
                    border: Border(top: BorderSide(color: context.ds.line)),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.s3,
                        AppSpacing.s2,
                        AppSpacing.s3,
                        AppSpacing.s2,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: DsTextField(
                              controller: _controller,
                              hint: l.typeMessage,
                              textInputAction: TextInputAction.send,
                              onSubmitted: (_) => _send(),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.s2),
                          MouseRegion(
                            cursor: SystemMouseCursors.click,
                            child: GestureDetector(
                              onTap: _sending ? null : _send,
                              child: Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: _sending
                                      ? context.ds.surface3
                                      : context.ds.primary,
                                  borderRadius: BorderRadius.circular(
                                    AppRadii.sm + 2,
                                  ),
                                ),
                                child: _sending
                                    ? Padding(
                                        padding: const EdgeInsets.all(11),
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: context.ds.ink3,
                                        ),
                                      )
                                    : Icon(
                                        CupertinoIcons.arrow_up,
                                        size: 18,
                                        color: context.ds.onPrimary,
                                      ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Future<void> _suggestSchedule(
    BuildContext context,
    WidgetRef ref,
    String content,
  ) async {
    final l = AppLocalizations.of(context)!;
    try {
      final db = ref.read(databaseProvider);
      final todos =
          await (db.select(db.todos)
                ..where(
                  (t) =>
                      t.deletedAt.isNull() &
                      t.status.isNotIn(const ['COMPLETED', 'CANCELLED']),
                )
                ..orderBy([
                  (t) => OrderingTerm.asc(t.dueDate),
                  (t) => OrderingTerm.desc(t.priority),
                ]))
              .get();

      if (!context.mounted) return;
      if (todos.isEmpty) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l.noSchedulableTodos)));
        return;
      }

      // Step 1: User selects an existing Todo to schedule
      final chosenTodo = await showDsSheet<Todo>(
        context: context,
        title: l.selectTodoToSchedule,
        body: Builder(
          builder: (sheetContext) {
            final ds = sheetContext.ds;
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final todo in todos)
                  DsRow(
                    title: todo.summary,
                    leading: Icon(
                      todo.rrule != null && todo.rrule!.isNotEmpty
                          ? CupertinoIcons.repeat
                          : CupertinoIcons.circle,
                      size: 18,
                      color: ds.ink3,
                    ),
                    meta: Text(
                      todo.rrule != null && todo.rrule!.isNotEmpty
                          ? l.recurringTask
                          : (todo.dueDate != null
                                ? '${l.dueDate}: ${DateFormatters.formatShortDate(todo.dueDate!)}'
                                : l.noDueDate),
                      style: AppTypography.small.copyWith(color: ds.ink3),
                    ),
                    onTap: () => Navigator.of(sheetContext).pop(todo),
                  ),
              ],
            );
          },
        ),
        actions: [
          const Spacer(),
          Builder(
            builder: (ctx) => DsButton(
              label: l.cancel,
              tone: DsButtonTone.ghost,
              onPressed: () => Navigator.of(ctx).pop(),
            ),
          ),
        ],
      );

      if (chosenTodo == null || !context.mounted) return;

      // Step 2: If recurring series, select the exact occurrence
      String? occurrenceId;
      String? occurrenceLabel;
      if (chosenTodo.rrule != null && chosenTodo.rrule!.isNotEmpty) {
        final selectedInstance = await TodoOccurrencePickerSheet.show(
          context,
          ref: ref,
          todo: chosenTodo,
        );
        if (selectedInstance == null || !context.mounted) return;
        occurrenceId = selectedInstance.occurrenceId;
        occurrenceLabel = formatOccurrenceAnchor(
          context,
          selectedInstance.occurrence.displayLabel,
        );
      }

      // Step 3: Fetch deterministic suggestions
      final now = DateTime.now();
      final suggestions = await ref.read(suggestTimeSlotsProvider)(
        taskDescription: chosenTodo.summary,
        rangeStart: now,
        rangeEnd: civilDateAddDays(now, 7),
      );

      if (!context.mounted) return;
      if (suggestions.isEmpty) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l.noTimeSlots)));
        return;
      }

      // Step 4: User selects a slot
      final selectedSlot = await showDsSheet<Map<String, dynamic>>(
        context: context,
        title: l.suggestedTimeSlots,
        body: Builder(
          builder: (sheetContext) {
            final ds = sheetContext.ds;
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final s in suggestions)
                  Builder(
                    builder: (_) {
                      final startStr = s['start'] as String? ?? '';
                      final endStr = s['end'] as String? ?? '';
                      final start = DateTime.tryParse(startStr);
                      final end = DateTime.tryParse(endStr);
                      final label = (start != null && end != null)
                          ? DateFormatters.formatTaskAllocationRange(
                              start,
                              end,
                              includeDate: true,
                            )
                          : '$startStr - $endStr';
                      final reason = s['reason'] as String?;
                      return DsRow(
                        title: label,
                        meta: reason == null
                            ? null
                            : Text(
                                reason,
                                style: AppTypography.small.copyWith(
                                  color: ds.ink3,
                                ),
                              ),
                        onTap: () => Navigator.of(sheetContext).pop(s),
                      );
                    },
                  ),
              ],
            );
          },
        ),
        actions: [
          const Spacer(),
          Builder(
            builder: (ctx) => DsButton(
              label: l.cancel,
              tone: DsButtonTone.ghost,
              onPressed: () => Navigator.of(ctx).pop(),
            ),
          ),
        ],
      );

      if (selectedSlot == null || !context.mounted) return;

      final start = DateTime.tryParse(selectedSlot['start'] as String? ?? '');
      final end = DateTime.tryParse(selectedSlot['end'] as String? ?? '');
      if (start == null || end == null) return;

      // Step 5: Explicit confirmation before write
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) {
          final ds = ctx.ds;
          return DsDialog(
            title: l.scheduleTodo,
            width: 460,
            actions: [
              const Spacer(),
              DsButton(
                label: l.cancel,
                tone: DsButtonTone.ghost,
                onPressed: () => Navigator.of(ctx).pop(false),
              ),
              const SizedBox(width: AppSpacing.s2),
              DsButton(
                label: l.schedule,
                onPressed: () => Navigator.of(ctx).pop(true),
              ),
            ],
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  chosenTodo.summary,
                  style: AppTypography.bodyStrong.copyWith(color: ds.ink),
                ),
                if (occurrenceLabel != null) ...[
                  const SizedBox(height: AppSpacing.s1),
                  Text(
                    '${l.recurringTask}: $occurrenceLabel',
                    style: AppTypography.small.copyWith(color: ds.ink3),
                  ),
                ],
                const SizedBox(height: AppSpacing.s2),
                Text(
                  DateFormatters.formatTaskAllocationRange(
                    start,
                    end,
                    includeDate: true,
                  ),
                  style: AppTypography.body.copyWith(color: ds.ink2),
                ),
              ],
            ),
          );
        },
      );

      if (confirmed != true || !context.mounted) return;

      // Step 6: Write-time authoritative conflict revalidation (TOCTOU defense)
      final isStillFree = await ref.read(validateSlotAvailabilityProvider)(
        start: start,
        end: end,
      );

      if (!isStillFree) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l.timeSlotConflict),
            backgroundColor: context.ds.danger,
          ),
        );
        return;
      }

      // Step 7: Create TaskAllocation - zero Event created, dueDate untouched
      await ref.read(createTaskAllocationProvider)(
        todoId: chosenTodo.id,
        startAt: start,
        endAt: end,
        occurrenceId: occurrenceId,
      );

      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l.scheduledTodoSuccess(chosenTodo.summary))),
      );
    } catch (e) {
      debugPrint('ai_chat: scheduleTask error: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l.schedulingFailed)));
      }
    }
  }

  Future<void> _breakDownTask(
    BuildContext context,
    WidgetRef ref,
    String content,
  ) async {
    final l = AppLocalizations.of(context)!;
    try {
      final subtasks = await ref.read(suggestTaskBreakdownProvider)(content);
      if (!context.mounted) return;
      if (subtasks.isEmpty) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l.noSubtaskSuggestions)));
        return;
      }
      showDsSheet<void>(
        context: context,
        title: l.taskBreakdown,
        body: Builder(
          builder: (sheetContext) {
            final ds = sheetContext.ds;
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final s in subtasks)
                  DsRow(
                    title: s,
                    leading: Icon(
                      CupertinoIcons.checkmark_circle,
                      size: 18,
                      color: ds.ink3,
                    ),
                    onTap: () async {
                      Navigator.of(sheetContext).pop();
                      // §18.2: a suggestion is a proposal, not a write.
                      // Tapping it opens the same review every other AI
                      // create uses; nothing lands until Apply.
                      try {
                        final calendars = await ref.read(
                          calendarsProvider.future,
                        );
                        if (!mounted || calendars.isEmpty) return;
                        final calId = defaultCalendarIdOf(calendars);
                        if (calId == null) return;
                        final review = await _reviewProposal(
                          l,
                          title: l.newTodo,
                          summary: s,
                          calendars: calendars,
                          initialCalendarId: calId,
                          calendarInherited: true,
                          rows: const [],
                        );
                        if (review == null || !mounted) return;
                        if (review.modify) {
                          _openFullForm(
                            Uri(
                              path: '/todo/new',
                              queryParameters: {
                                'summary': s,
                                'calendarId': '${review.calendarId}',
                              },
                            ).toString(),
                          );
                          return;
                        }
                        await ref
                            .read(createTodoProvider)
                            .call(
                              calendarId: review.calendarId,
                              summary: s,
                              // A suggested subtask carries no priority signal;
                              // 5 would claim the assistant judged it medium.
                              priority: 0,
                              status: 'NEEDS-ACTION',
                            );
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(l.todoCreatedShort)),
                          );
                        }
                      } catch (e) {
                        debugPrint('ai_chat: createTodoFromAction error: $e');
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(l.failedCreateTodo)),
                          );
                        }
                      }
                    },
                  ),
              ],
            );
          },
        ),
        actions: [
          const Spacer(),
          Builder(
            builder: (ctx) => DsButton(
              label: l.cancel,
              tone: DsButtonTone.ghost,
              onPressed: () => Navigator.of(ctx).pop(),
            ),
          ),
        ],
      );
    } catch (e) {
      debugPrint('ai_chat: breakDownTask error: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l.breakdownFailed)));
      }
    }
  }

  Future<void> _tryCreateFromChat(
    WidgetRef ref,
    String content,
    String type, {
    String? promptInput,
  }) async {
    if (_writing) return;
    // The flag covers the parse too, not only the write: two taps in a row
    // would otherwise queue two confirmations, and the user agreeing to both
    // would land the same task twice.
    setState(() => _writing = true);
    final config = ref.read(aiConfigProvider).value;
    if (config == null) {
      if (mounted) setState(() => _writing = false);
      return;
    }
    final l = AppLocalizations.of(context)!;

    // Use explicit promptInput if provided; otherwise fallback to finding the message
    var input = promptInput ?? content;
    if (promptInput == null) {
      final messages = ref.read(aiChatProvider);
      final idx = messages.indexWhere((m) => m.content == content);
      if (idx > 0) input = messages[idx - 1].content;
    }

    try {
      final result = await ref.read(parseNaturalLanguageProvider)(
        config: config,
        input: input,
        type: type,
      );
      if (!mounted) return;

      final messenger = ScaffoldMessenger.of(context);
      final calendars = await ref.read(calendarsProvider.future);
      if (!mounted || calendars.isEmpty) {
        messenger.showSnackBar(SnackBar(content: Text(l.noCalendar)));
        return;
      }

      if (type == 'event') {
        final start = result['start'] != null
            ? DateTime.parse(result['start'] as String)
            : DateTime.now();
        final end = result['end'] != null
            ? DateTime.parse(result['end'] as String)
            : start.add(const Duration(hours: 1));
        final summary = result['summary'] as String? ?? l.newEvent;
        // §18.2: an explicit calendar wins; otherwise the Default Calendar is
        // inherited and named in the review. The proposal is editable before
        // it is applied — Modify opens the same full form a manual create
        // would, pre-filled with exactly what was understood.
        final inherited = result['calendar'] is String
            ? calendars
                  .where(
                    (c) =>
                        c.name.toLowerCase() ==
                        (result['calendar'] as String).toLowerCase(),
                  )
                  .firstOrNull
            : null;
        final initialCalId = inherited?.id ?? defaultCalendarIdOf(calendars);
        if (initialCalId == null) return;

        final review = await _reviewProposal(
          l,
          title: l.newEvent,
          summary: summary,
          calendars: calendars,
          initialCalendarId: initialCalId,
          calendarInherited: inherited == null,
          rows: [
            (l.startTime, formatMoment(context, start)),
            (l.endTime, formatMoment(context, end)),
            if (_defaultReminderText(l, start, event: true).isNotEmpty)
              (l.reminders, _defaultReminderText(l, start, event: true)),
          ],
        );
        if (review == null || !mounted) return;
        if (review.modify) {
          _openFullForm(
            Uri(
              path: '/event/new',
              queryParameters: {
                'start': '${start.millisecondsSinceEpoch}',
                'end': '${end.millisecondsSinceEpoch}',
                'allDay': '${result['is_all_day'] == true}',
                'summary': summary,
                if (result['location'] is String &&
                    (result['location'] as String).isNotEmpty)
                  'location': result['location'] as String,
                'calendarId': '${review.calendarId}',
              },
            ).toString(),
          );
          return;
        }

        await _write(() async {
          final eventId = await ref.read(createEventProvider)(
            calendarId: review.calendarId,
            summary: summary,
            startDt: start,
            endDt: end,
            isAllDay: result['is_all_day'] == true,
            description: result['description'] as String?,
            location: result['location'] as String?,
          );
          await ref.read(addDefaultEventRemindersProvider)(
            eventId: eventId,
            startDt: start,
          );
        }, success: l.eventCreatedShort);
      } else {
        final dueDate = result['due_date'] != null
            ? DateTime.parse(result['due_date'] as String)
            : null;
        final summary = result['summary'] as String? ?? l.newTodo;
        final inherited = result['calendar'] is String
            ? calendars
                  .where(
                    (c) =>
                        c.name.toLowerCase() ==
                        (result['calendar'] as String).toLowerCase(),
                  )
                  .firstOrNull
            : null;
        final initialCalId = inherited?.id ?? defaultCalendarIdOf(calendars);
        if (initialCalId == null) return;

        final review = await _reviewProposal(
          l,
          title: l.newTodo,
          summary: summary,
          calendars: calendars,
          initialCalendarId: initialCalId,
          calendarInherited: inherited == null,
          rows: [
            (
              l.deadlineRow,
              dueDate == null ? l.noDueDate : formatDeadline(context, dueDate),
            ),
            if (dueDate != null)
              if (_defaultReminderText(l, dueDate, event: false).isNotEmpty)
                (l.reminders, _defaultReminderText(l, dueDate, event: false)),
          ],
        );
        if (review == null || !mounted) return;
        if (review.modify) {
          _openFullForm(
            Uri(
              path: '/todo/new',
              queryParameters: {
                if (dueDate != null) 'due': '${dueDate.millisecondsSinceEpoch}',
                'summary': summary,
                'calendarId': '${review.calendarId}',
              },
            ).toString(),
          );
          return;
        }

        await _write(() async {
          final todoId = await ref
              .read(createTodoProvider)
              .call(
                calendarId: review.calendarId,
                summary: summary,
                priority: result['priority'] is int
                    ? result['priority'] as int
                    : 0,
                status: 'NEEDS-ACTION',
                dueDate: dueDate,
                // §23: a proposal that names a day, not a moment, must not be
                // stored with a clock the user never chose.
                dueHasTime: dueDate != null && result['due_has_time'] == true,
                description: result['description'] as String?,
              );
          await ref.read(addDefaultTodoRemindersProvider)(
            todoId: todoId,
            dueDate: dueDate,
          );
        }, success: l.todoCreatedShort);
      }
    } catch (e) {
      debugPrint('ai_chat: createFromAI error: $e');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l.failedAction)));
      }
    } finally {
      if (mounted) setState(() => _writing = false);
    }
  }

  /// The reminders Apply will create, so the review does not hide a write.
  /// Only future triggers are named, because the create path skips past ones.
  String _defaultReminderText(
    AppLocalizations l,
    DateTime anchor, {
    required bool event,
  }) {
    final offsets = event
        ? const [Duration(minutes: 5), Duration(minutes: 15)]
        : const [Duration(hours: 1), Duration(days: 1)];
    final now = DateTime.now();
    final parts = <String>[
      for (final offset in offsets)
        if (anchor.subtract(offset).isAfter(now))
          offset.inDays >= 1
              ? l.reminderBeforeDays(offset.inDays)
              : offset.inHours >= 1
              ? l.reminderBeforeHours(offset.inHours)
              : l.reminderBeforeMinutes(offset.inMinutes),
    ];
    return parts.join(' · ');
  }

  /// §18.2 Proposal → Review/Modify → Apply.
  ///
  /// Nothing is written before this returns an applied result. The review
  /// names every field the write would carry — including the calendar,
  /// inherited or not — and offers two real exits: Modify (the manual form,
  /// pre-filled) and Apply. Cancel writes nothing. Changing the calendar
  /// inside the review keeps the proposal open: the picker is a second
  /// dialog, and its answer updates this one instead of cancelling it.
  Future<({int calendarId, bool modify})?> _reviewProposal(
    AppLocalizations l, {
    required String title,
    required String summary,
    required List<Calendar> calendars,
    required int initialCalendarId,
    required bool calendarInherited,
    required List<(String, String)> rows,
  }) async {
    var calendarId = initialCalendarId;
    var inherited = calendarInherited;
    final result = await showDialog<({int calendarId, bool modify})>(
      context: context,
      builder: (ctx) {
        final ds = ctx.ds;
        return StatefulBuilder(
          builder: (ctx, setLocal) {
            final calendar = calendars
                .where((c) => c.id == calendarId)
                .firstOrNull;
            return DsDialog(
              key: const ValueKey('ai-proposal-review'),
              title: title,
              width: 520,
              actions: [
                const Spacer(),
                DsButton(
                  label: l.cancel,
                  tone: DsButtonTone.ghost,
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
                const SizedBox(width: AppSpacing.s2),
                DsButton(
                  label: l.modify,
                  tone: DsButtonTone.secondary,
                  key: const ValueKey('ai-proposal-modify'),
                  onPressed: () => Navigator.of(
                    ctx,
                  ).pop((calendarId: calendarId, modify: true)),
                ),
                const SizedBox(width: AppSpacing.s2),
                DsButton(
                  label: l.apply,
                  key: const ValueKey('ai-proposal-apply'),
                  onPressed: () => Navigator.of(
                    ctx,
                  ).pop((calendarId: calendarId, modify: false)),
                ),
              ],
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    summary,
                    style: AppTypography.bodyStrong.copyWith(color: ds.ink),
                  ),
                  const SizedBox(height: AppSpacing.s3),
                  DsGroup(
                    margin: EdgeInsets.zero,
                    children: [
                      ...rows.map(
                        (row) => DsSettingRow(label: row.$1, value: row.$2),
                      ),
                      DsSettingRow(
                        key: const ValueKey('ai-proposal-calendar'),
                        label: l.calendar,
                        value: calendar?.name ?? l.noCalendar,
                        onTap: calendars.length <= 1
                            ? null
                            : () async {
                                final picked = await _chooseCalendar(
                                  calendars,
                                  selectedId: calendarId,
                                );
                                if (picked == null) return;
                                setLocal(() {
                                  calendarId = picked;
                                  // The user has chosen; it is no longer an
                                  // inherited default, so stop saying so.
                                  inherited = false;
                                });
                              },
                      ),
                    ],
                  ),
                  if (inherited) ...[
                    const SizedBox(height: AppSpacing.s2),
                    Text(
                      l.aiProposalInheritedCalendar,
                      style: AppTypography.small.copyWith(color: ds.ink3),
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
    if (result == null) return null;
    if (result.modify) {
      // The caller owns the navigation: it happens after the page-local
      // dialog and any `setState` it still owes, not from inside the
      // builder's synchronous pop.
      return (calendarId: result.calendarId, modify: true);
    }
    return result;
  }

  /// Pushes the manual full form, prefilled. Shared by the review's Modify.
  void _openFullForm(String location) {
    if (!mounted) return;
    GoRouter.of(context).push(location);
  }

  /// One write at a time: the chips are disabled while a row is being saved,
  /// so a second tap cannot create a duplicate.
  Future<void> _write(
    Future<void> Function() action, {
    required String success,
  }) async {
    setState(() => _writing = true);
    try {
      await action();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(success)));
    } catch (e) {
      debugPrint('ai_chat: write failed: $e');
      if (!mounted) return;
      final l = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l.failedAction)));
    } finally {
      if (mounted) setState(() => _writing = false);
    }
  }
}

class _QuickActionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  const _QuickActionChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return DsChip(
      label: label,
      leading: Icon(icon, size: 13, color: context.ds.ink2),
      compact: true,
      onTap: onTap,
    );
  }
}
