import 'dart:async';

import 'package:dayspark_recurrence/dayspark_recurrence.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/local/database/app_database.dart';
import '../../../domain/models/calendar_event_adapter.dart';
import '../../../domain/providers/action_projection_provider.dart';
import '../../../domain/providers/ai_provider.dart';
import '../../../domain/providers/ai_scheduler_provider.dart';
import '../../../domain/providers/attachments_provider.dart';
import '../../../domain/providers/events_provider.dart';
import '../../../domain/providers/reminders_provider.dart';
import '../../../domain/providers/tags_provider.dart';
import '../../../domain/providers/task_allocations_provider.dart';
import '../../../domain/providers/todos_provider.dart';
import '../../../domain/records/todo_occurrence.dart';
import '../../../l10n/r9_editor_strings.dart';
import '../data.dart';
import '../format.dart';
import '../primitives.dart';
import '../state.dart';
import '../tokens.dart';
import 'editors.dart';
import 'pickers/date_pickers.dart';
import 'sheets.dart';

class R9DetailPane extends ConsumerWidget {
  const R9DetailPane({super.key, required this.mobile});

  final bool mobile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workspace = ref.watch(r9WorkspaceProvider);
    final ds = context.r9;
    final l = R9EditorStrings.of(context);

    final child = workspace.todoDetailId != null
        ? _TodoDetail(
            id: workspace.todoDetailId!,
            occurrenceId: workspace.todoOccurrence,
            mobile: mobile,
          )
        : workspace.eventDetailId != null
        ? _EventDetail(
            id: workspace.eventDetailId!,
            occurrenceStart: workspace.eventOccurrenceStart,
            mobile: mobile,
          )
        : Center(
            child: Text(
              l.nothingSelected,
              style: R9Type.body.copyWith(color: ds.muted),
            ),
          );

    if (mobile) {
      return ColoredBox(color: ds.bg, child: child);
    }
    return Container(
      width: R9Size.detailPaneWidth,
      decoration: BoxDecoration(
        color: ds.bg,
        border: Border(left: BorderSide(color: ds.line)),
      ),
      child: child,
    );
  }
}

/// `base.css .dp-head` — or, on the phone, the detail page's own
/// `.m-sub-top` band: a 44px back arrow, the kind centred, and a 40px spacer
/// (mobile.js `mobileSubPage` builds that band outside `detail.js`).
class _DetailHeader extends StatelessWidget {
  const _DetailHeader({
    required this.label,
    required this.mobile,
    required this.onClose,
    required this.onEdit,
    required this.editTooltip,
    this.showEdit = true,
    this.kindLabel,
  });

  final String label;
  final bool mobile;
  final VoidCallback onClose;
  final VoidCallback onEdit;
  final String editTooltip;
  final bool showEdit;

  /// The `.dp-head` kind when it differs from the band title (a recurring
  /// occurrence is titled "待办 · 本次" but its head still just says 待办).
  final String? kindLabel;

  Widget _kind(BuildContext context) {
    final ds = context.r9;
    return Text(
      kindLabel ?? label,
      style: R9Type.groupLabel.copyWith(
        fontSize: 10.5,
        letterSpacing: 0.7,
        color: ds.muted,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    if (mobile) {
      // mobile.js `mobileSubPage` draws its own `.m-sub-top` band above the
      // detail, and `detail.js`'s `.dp-head` (kind row) stays under it.
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: ds.line)),
            ),
            child: Row(
              children: [
                R9IconButton(
                  icon: Icons.arrow_back,
                  iconSize: 19,
                  onPressed: onClose,
                ),
                Expanded(
                  child: Center(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: R9Type.rowTitle.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: ds.ink,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 40),
              ],
            ),
          ),
          Container(
            constraints: const BoxConstraints(minHeight: 52),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: ds.lineSoft)),
            ),
            alignment: Alignment.centerLeft,
            child: _kind(context),
          ),
        ],
      );
    }
    return Container(
      // base.css `.dp-head`: `min-height:52px; padding:12px 16px` — the kind
      // sits at the leading edge and the 30px close button at the far right.
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: ds.lineSoft)),
      ),
      child: Row(
        children: [
          _kind(context),
          const Spacer(),
          if (showEdit)
            R9IconButton(
              icon: Icons.edit_outlined,
              iconSize: 16,
              tooltip: editTooltip,
              onPressed: onEdit,
            ),
          R9IconButton(icon: Icons.close, iconSize: 15, onPressed: onClose),
        ],
      ),
    );
  }
}

class _MissingDetail extends StatelessWidget {
  const _MissingDetail({
    required this.label,
    required this.mobile,
    required this.onClose,
    required this.message,
  });

  final String label;
  final bool mobile;
  final VoidCallback onClose;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _DetailHeader(
          label: label,
          mobile: mobile,
          onClose: onClose,
          onEdit: () {},
          editTooltip: '',
          showEdit: false,
        ),
        Expanded(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: R9Type.body.copyWith(color: context.r9.muted),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ── Todo detail ───────────────────────────────────────────────────────────

class _TodoDetail extends ConsumerWidget {
  const _TodoDetail({
    required this.id,
    required this.occurrenceId,
    required this.mobile,
  });

  final int id;
  final String? occurrenceId;
  final bool mobile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = R9EditorStrings.of(context);
    final async = ref.watch(liveTodoProvider(id));
    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => _MissingDetail(
        label: l.todo,
        mobile: mobile,
        onClose: () => ref.read(r9WorkspaceProvider.notifier).closeDetail(),
        message: l.todoLoadFailed,
      ),
      data: (todo) {
        if (todo == null) {
          return _MissingDetail(
            label: l.todo,
            mobile: mobile,
            onClose: () => ref.read(r9WorkspaceProvider.notifier).closeDetail(),
            message: l.todoGone,
          );
        }
        return _TodoDetailBody(
          todo: todo,
          occurrenceId: occurrenceId,
          mobile: mobile,
        );
      },
    );
  }
}

class _TodoDetailBody extends ConsumerWidget {
  const _TodoDetailBody({
    required this.todo,
    required this.occurrenceId,
    required this.mobile,
  });

  final Todo todo;
  final String? occurrenceId;
  final bool mobile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = R9EditorStrings.of(context);
    final ds = context.r9;
    final today = r9Day(ref.watch(r9ClockProvider));
    final calendars = ref.watch(r9CalendarsProvider);
    final states =
        ref.watch(actionTaskInstanceStatesProvider).valueOrNull ??
        const <TaskInstanceState>[];
    final reminders =
        ref.watch(todoRemindersProvider(todo.id)).valueOrNull ??
        const <Reminder>[];
    final attachments =
        ref.watch(todoAttachmentsProvider(todo.id)).valueOrNull ??
        const <Attachment>[];
    final tags =
        ref.watch(todoTagsProvider(todo.id)).valueOrNull ?? const <Tag>[];
    final allPlans =
        ref.watch(taskAllocationsForTodoProvider(todo.id)).valueOrNull ??
        const <TaskAllocation>[];
    final plans = allPlans
        .where(
          (row) =>
              row.state == 'active' &&
              (occurrenceId == null || row.occurrenceId == occurrenceId),
        )
        .toList();

    final occurrenceState = _stateForOccurrence(states, todo, occurrenceId);
    final done = occurrenceId != null
        ? occurrenceState?.status == 'completed'
        : r9TodoDone(todo);
    final cancelled = r9TodoCancelled(todo);
    final due = _occurrenceDue(todo, occurrenceId);
    final hasTime = r9TodoHasTime(todo);
    final overdue = _isOverdue(due, hasTime, today, done, cancelled);
    final recurring = r9TodoRecurring(todo);
    final shownRule = todo.recurrenceRule ?? todo.rrule;

    return Column(
      children: [
        _DetailHeader(
          label: occurrenceId != null
              ? '${l.todo} · ${l.thisOccurrence}'
              : l.todo,
          kindLabel: l.todo,
          mobile: mobile,
          onClose: () => ref.read(r9WorkspaceProvider.notifier).closeDetail(),
          onEdit: () {},
          editTooltip: '',
          showEdit: false,
        ),
        Expanded(
          child: ListView(
            // base.css `.dp-body {padding:4px 20px 20px}`; the phone's
            // `.m-scroll>.dp-body` starts at 0 and keeps the 16px gutters.
            padding: EdgeInsets.fromLTRB(
              mobile ? 16 : 20,
              mobile ? 0 : 4,
              mobile ? 16 : 20,
              20,
            ),
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: R9Check(
                      done: done,
                      semanticLabel: done ? l.markIncomplete : l.markComplete,
                      onTap: () => _toggle(context, ref, done),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: InkWell(
                      onTap: () => _rename(context, ref, todo.summary),
                      borderRadius: BorderRadius.circular(R9Size.r3),
                      child: Text(
                        todo.summary,
                        style:
                            (mobile
                                    ? R9Type.detailTitleMobile
                                    : R9Type.detailTitle)
                                .copyWith(
                                  color: done || cancelled ? ds.faint : ds.ink,
                                  decoration: done
                                      ? TextDecoration.lineThrough
                                      : null,
                                  decorationColor: ds.faint,
                                ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // detail.js `dp-sub`: the object's own date (`12 月 7 日`) or
              // `未排日期`; the clock belongs to the 截止 row, not this line.
              Text(
                due == null ? l.noDue : r9Md(due),
                style: R9Type.meta.copyWith(fontSize: 12, color: ds.muted),
              ),
              if (done || cancelled || recurring || occurrenceId != null) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (done)
                      R9Chip(label: l.completedBadge, tone: R9ChipTone.warn),
                    if (cancelled) R9Chip(label: l.cancelledBadge),
                    if (recurring)
                      R9Chip(
                        label: l.repeatSummary(shownRule),
                        icon: Icons.repeat,
                      ),
                    if (occurrenceId != null)
                      R9Chip(
                        label: l.occurrenceBadge(
                          l.occurrenceDay(occurrenceId!),
                        ),
                        soft: true,
                      ),
                  ],
                ),
              ],
              if (occurrenceId != null) ...[
                const SizedBox(height: 12),
                _InfoNote(l.thisOccurrenceCompletionNote),
              ] else if (recurring) ...[
                const SizedBox(height: 12),
                _InfoNote(l.todoSeriesNote),
              ],
              R9SectionHead(label: l.timeSection),
              _DetailField(
                label: l.due,
                value: due == null
                    ? l.noDue
                    : l.detailDeadline(due, hasTime),
                icon: Icons.schedule,
                valueColor: overdue ? ds.danger : null,
                mutedValue: due == null,
                onTap: () => _changeDue(context, ref, due, hasTime),
              ),
              _DetailField(
                label: l.planExecution,
                // detail.js: `1 段`, not `1 段计划` — the row's label already
                // says 计划执行.
                value: plans.isEmpty
                    ? l.unscheduled
                    : l.planSegments(plans.length),
                icon: Icons.check_box_outlined,
                mutedValue: plans.isEmpty,
                onTap: () => _arrange(context, ref, due: due),
              ),
              _DetailField(
                label: l.repeat,
                value: recurring ? l.repeatSummary(shownRule) : l.repeatNever,
                icon: Icons.repeat,
                mutedValue: !recurring,
                onTap: () => _edit(context, ref),
              ),
              _DetailField(
                label: l.reminders,
                value: reminders.isEmpty
                    ? l.noReminders
                    : _reminderLine(l, reminders, today),
                icon: Icons.notifications_none,
                mutedValue: reminders.isEmpty,
                onTap: () => _edit(context, ref),
              ),
              R9SectionHead(label: l.organizer),
              _DetailField(
                label: l.calendar,
                value: _calendarName(calendars, todo.calendarId, l),
                icon: Icons.folder_outlined,
                onTap: () => _pickCalendar(context, ref),
              ),
              // SPEC §11.3: all four priority levels are direct controls, never
              // a chevron that opens a sheet which only looks clickable.
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final label = Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.flag_outlined, size: 15, color: ds.muted),
                        const SizedBox(width: 8),
                        Text(
                          l.priority,
                          style: R9Type.body.copyWith(color: ds.ink2),
                        ),
                      ],
                    );
                    final segmented = R9Segmented<int>(
                      value: todo.priority,
                      onChanged: (value) => _setPriority(context, ref, value),
                      options: [
                        R9SegmentedOption(0, l.priorityNone),
                        R9SegmentedOption(1, l.priorityLow),
                        R9SegmentedOption(2, l.priorityMedium),
                        R9SegmentedOption(3, l.priorityHigh),
                      ],
                    );
                    // A narrow desktop detail pane (search, split view) cannot
                    // fit the label and four segments on one line.
                    if (constraints.maxWidth < 420) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [label, const SizedBox(height: 6), segmented],
                      );
                    }
                    return Row(
                      children: [label, const Spacer(), segmented],
                    );
                  },
                ),
              ),
              _TagsSection(
                tags: tags,
                l: l,
                onAdd: () => _editTags(context, ref, tags),
                onRemove: (tag) => _removeTag(context, ref, tag),
              ),
              // The prototype lists every plan segment with its own cancel;
              // a count alone left users unable to release a slot they no
              // longer meant to hold.
              R9SectionHead(
                label: l.planExecution,
                action: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    R9Button(
                      label: l.suggestTimes,
                      small: true,
                      variant: R9ButtonVariant.ghost,
                      onPressed: () => _suggestPlan(context, ref),
                    ),
                    const SizedBox(width: 4),
                    R9Button(
                      label: l.addPlan,
                      small: true,
                      onPressed: () => _arrange(context, ref, due: due),
                    ),
                  ],
                ),
              ),
              _PlansSection(
                plans: plans,
                l: l,
                onEdit: (plan) => _reschedulePlan(context, ref, plan),
                onCancel: (plan) => _cancelPlan(context, ref, plan),
              ),
              // detail.js order: 计划执行 → 内容 → 子任务 → 附件.
              R9SectionHead(label: l.content),
              _NotesBox(
                notes: todo.description,
                placeholder: l.notesHint,
                enabled: occurrenceId == null,
                onTap: () => _editNotes(context, ref, todo.description),
              ),
              // Subtasks are real to-dos with a parent; the prototype draws
              // them below 内容.
              R9SectionHead(
                label: l.subtasks,
                action: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (ref.watch(aiConfigProvider).valueOrNull != null) ...[
                      R9Button(
                        label: l.aiBreakdown,
                        small: true,
                        variant: R9ButtonVariant.ghost,
                        onPressed: () => _aiBreakdown(context, ref),
                      ),
                      const SizedBox(width: 4),
                    ],
                    R9Button(
                      label: l.addSubtask,
                      small: true,
                      onPressed: () => _addSubtask(context, ref, todo),
                    ),
                  ],
                ),
              ),
              _SubtasksSection(parent: todo, l: l),
              R9SectionHead(
                label: l.attachments,
                action: R9Button(
                  label: l.add,
                  small: true,
                  onPressed: () => _addAttachment(context, ref),
                ),
              ),
              _AttachmentSection(
                attachments: attachments,
                l: l,
                onOpen: (attachment) =>
                    openR9Attachment(context, ref, attachment),
                onRemove: (attachment) =>
                    _removeAttachment(context, ref, attachment),
              ),
              const SizedBox(height: 18),
              Text(
                l.metaLine(
                  l.dateAndClock(todo.createdAt),
                  l.dateAndClock(todo.updatedAt),
                ),
                style: R9Type.micro.copyWith(color: ds.faint),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
        _TodoDetailFooter(
          done: done,
          mobile: mobile,
          onToggle: () => _toggle(context, ref, done),
          onArrange: () => _arrange(context, ref, due: due),
          onEdit: () => _edit(context, ref),
          onTrash: () => _delete(context, ref),
          onViewSeries: occurrenceId == null
              ? null
              : () => ref.read(r9WorkspaceProvider.notifier).openTodo(todo.id),
          strings: l,
        ),
      ],
    );
  }

  Future<void> _edit(BuildContext context, WidgetRef ref) async {
    await showTodoEditor(context, ref, todo: todo, occurrenceId: occurrenceId);
  }

  Future<void> _rename(
    BuildContext context,
    WidgetRef ref,
    String current,
  ) async {
    final l = R9EditorStrings.of(context);
    final value = await _textInputDialog(
      context,
      title: l.editTitle,
      initial: current,
      hint: l.titleHintTodo,
    );
    if (!context.mounted) return;
    final summary = value?.trim() ?? '';
    if (summary.isEmpty || summary == current) return;
    try {
      await ref.read(updateTodoProvider)(
        todo.id,
        TodosCompanion(
          summary: Value(summary),
          updatedAt: Value(DateTime.now()),
        ),
      );
    } catch (error) {
      debugPrint('r9 detail: rename todo failed: $error');
      if (context.mounted) _showSnack(context, l.actionFailed);
    }
  }

  Future<void> _editNotes(
    BuildContext context,
    WidgetRef ref,
    String? current,
  ) async {
    final l = R9EditorStrings.of(context);
    final value = await _textInputDialog(
      context,
      title: l.editNotes,
      initial: current ?? '',
      hint: l.notesHint,
      multiline: true,
    );
    if (!context.mounted || value == null) return;
    final notes = value.trim();
    try {
      await ref.read(updateTodoProvider)(
        todo.id,
        TodosCompanion(
          description: Value(notes.isEmpty ? null : notes),
          updatedAt: Value(DateTime.now()),
        ),
      );
    } catch (error) {
      debugPrint('r9 detail: edit notes failed: $error');
      if (context.mounted) _showSnack(context, l.actionFailed);
    }
  }

  Future<void> _changeDue(
    BuildContext context,
    WidgetRef ref,
    DateTime? due,
    bool hasTime,
  ) async {
    final l = R9EditorStrings.of(context);
    if (occurrenceId != null) {
      _showSnack(context, l.seriesFieldLocked);
      return;
    }
    final now = DateTime.now();
    final value = await showR9DuePicker(
      context,
      initial: R9DueValue(due, hasTime),
      base: DateTime(now.year, now.month, now.day),
    );
    if (value == null || !context.mounted) return;
    final date = value.date;
    final stored = date == null
        ? null
        : value.hasTime
        ? date
        : DateTime(date.year, date.month, date.day);
    try {
      await ref.read(updateTodoProvider)(
        todo.id,
        TodosCompanion(
          dueDate: Value(stored),
          dueHasTime: Value(date == null ? null : value.hasTime),
          updatedAt: Value(DateTime.now()),
        ),
      );
    } catch (error) {
      debugPrint('r9 detail: change due failed: $error');
      if (context.mounted) _showSnack(context, l.actionFailed);
    }
  }

  Future<void> _pickCalendar(BuildContext context, WidgetRef ref) async {
    final l = R9EditorStrings.of(context);
    if (occurrenceId != null) {
      _showSnack(context, l.seriesFieldLocked);
      return;
    }
    final picked = await showR9CalendarPicker(
      context,
      ref,
      selected: todo.calendarId,
    );
    if (!context.mounted || picked == null || picked == todo.calendarId) {
      return;
    }
    try {
      await ref.read(updateTodoProvider)(
        todo.id,
        TodosCompanion(
          calendarId: Value(picked),
          updatedAt: Value(DateTime.now()),
        ),
      );
    } catch (error) {
      debugPrint('r9 detail: change calendar failed: $error');
      if (context.mounted) _showSnack(context, l.actionFailed);
    }
  }

  Future<void> _editTags(
    BuildContext context,
    WidgetRef ref,
    List<Tag> current,
  ) async {
    final l = R9EditorStrings.of(context);
    if (occurrenceId != null) {
      _showSnack(context, l.seriesFieldLocked);
      return;
    }
    final initial = current.map((tag) => tag.id).toSet();
    final picked = await showR9TagEditor(context, ref, initial: initial);
    if (!context.mounted || picked == null) return;
    try {
      for (final id in initial.difference(picked)) {
        await ref.read(removeTagFromTodoProvider)(todoId: todo.id, tagId: id);
      }
      for (final id in picked.difference(initial)) {
        await ref.read(addTagToTodoProvider)(todoId: todo.id, tagId: id);
      }
    } catch (error) {
      debugPrint('r9 detail: edit tags failed: $error');
      if (context.mounted) _showSnack(context, l.actionFailed);
    }
  }

  Future<void> _addAttachment(BuildContext context, WidgetRef ref) async {
    final l = R9EditorStrings.of(context);
    if (occurrenceId != null) {
      _showSnack(context, l.seriesFieldLocked);
      return;
    }
    try {
      final draft = await r9PickAttachmentDraft();
      if (draft == null || !context.mounted) return;
      await ref.read(createAttachmentProvider)(
        parentType: 'todo',
        parentId: todo.id,
        fileName: draft.fileName,
        mimeType: draft.mimeType,
        bytes: draft.bytes,
        sourcePath: draft.sourcePath,
      );
    } catch (error) {
      debugPrint('r9 detail: add attachment failed: $error');
      if (context.mounted) _showSnack(context, l.actionFailed);
    }
  }

  Future<void> _setPriority(
    BuildContext context,
    WidgetRef ref,
    int priority,
  ) async {
    if (priority == todo.priority) return;
    try {
      await ref.read(updateTodoProvider)(
        todo.id,
        TodosCompanion(
          priority: Value(priority),
          updatedAt: Value(DateTime.now()),
        ),
      );
    } catch (error) {
      debugPrint('r9 detail: set priority failed: $error');
      if (context.mounted) {
        _showSnack(context, R9EditorStrings.of(context).actionFailed);
      }
    }
  }

  Future<void> _toggle(BuildContext context, WidgetRef ref, bool done) async {
    await toggleTodoCompletion(
      context,
      ref,
      todo: todo,
      completed: !done,
      occurrenceId: occurrenceId,
    );
  }

  Future<void> _arrange(
    BuildContext context,
    WidgetRef ref, {
    DateTime? due,
  }) async {
    final l = R9EditorStrings.of(context);
    var target = occurrenceId;
    var targetDate = due;
    if (target == null && r9TodoRecurring(todo)) {
      final selected = await showR9OccurrencePicker(context, ref, todo: todo);
      if (selected == null || !context.mounted) return;
      target = selected.occurrenceId;
      targetDate = _occurrenceDate(selected) ?? due;
    }
    try {
      await showArrangeSheet(
        context,
        ref,
        todo: todo,
        occurrenceId: target,
        date: targetDate,
      );
    } catch (error) {
      debugPrint('r9 detail: arrange failed: $error');
      if (context.mounted) _showSnack(context, l.actionFailed);
    }
  }

  /// Deterministic free slots first, an optional model ranking second: the
  /// availability is never invented by the model, so the list is honest even
  /// with no AI configured.
  Future<void> _suggestPlan(BuildContext context, WidgetRef ref) async {
    final l = R9EditorStrings.of(context);
    final now = DateTime.now();
    final List<Map<String, dynamic>> slots;
    try {
      slots = await ref.read(suggestTimeSlotsProvider)(
        taskDescription: todo.summary,
        rangeStart: now,
        rangeEnd: now.add(const Duration(days: 7)),
      );
    } catch (error) {
      debugPrint('r9 detail: suggest slots failed: $error');
      if (context.mounted) _showSnack(context, l.actionFailed);
      return;
    }
    if (!context.mounted) return;
    if (slots.isEmpty) {
      _showSnack(context, l.noFreeSlots);
      return;
    }
    final picked = await showR9Sheet<Map<String, dynamic>>(
      context,
      desktopDialog: true,
      builder: (sheetContext) {
        final ds = sheetContext.r9;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l.suggestedSlots,
                      style: R9Type.sheetTitle.copyWith(color: ds.ink),
                    ),
                  ),
                  R9IconButton(
                    icon: Icons.close,
                    iconSize: 15,
                    onPressed: () => Navigator.of(sheetContext).pop(),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    for (final slot in slots)
                      Builder(
                        builder: (_) {
                          final start = DateTime.tryParse(
                            '${slot['start']}',
                          )?.toLocal();
                          final end = DateTime.tryParse(
                            '${slot['end']}',
                          )?.toLocal();
                          if (start == null || end == null) {
                            return const SizedBox.shrink();
                          }
                          final reason = slot['reason'];
                          return InkWell(
                            onTap: () => Navigator.of(sheetContext).pop(slot),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 12,
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.schedule,
                                    size: 14,
                                    color: ds.muted,
                                  ),
                                  const SizedBox(width: 9),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          l.planRange(start, end),
                                          style: R9Type.body.copyWith(
                                            fontSize: 13,
                                            color: ds.ink2,
                                          ),
                                        ),
                                        Text(
                                          reason is String &&
                                                  reason.isNotEmpty &&
                                                  reason !=
                                                      'Available free slot'
                                              ? reason
                                              : l.freeSlot,
                                          style: R9Type.micro.copyWith(
                                            color: ds.muted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
        );
      },
    );
    if (picked == null || !context.mounted) return;
    final start = DateTime.tryParse('${picked['start']}')?.toLocal();
    final end = DateTime.tryParse('${picked['end']}')?.toLocal();
    if (start == null || end == null) return;
    // The list is computed against busy time; re-check right before the write
    // so a slot taken in between is not double-booked.
    final free = await ref.read(validateSlotAvailabilityProvider)(
      start: start,
      end: end,
    );
    if (!context.mounted) return;
    if (!free) {
      _showSnack(context, l.slotBusy);
      return;
    }
    String? occurrence;
    if (r9TodoRecurring(todo)) {
      final selected = await showR9OccurrencePicker(
        context,
        ref,
        todo: todo,
      );
      if (selected == null || !context.mounted) return;
      occurrence = selected.occurrenceId;
    }
    try {
      await ref.read(createTaskAllocationProvider)(
        todoId: todo.id,
        startAt: start,
        endAt: end,
        occurrenceId: occurrence,
      );
      if (!context.mounted) return;
      _showSnack(context, l.planRange(start, end));
    } catch (error) {
      debugPrint('r9 detail: accept suggested slot failed: $error');
      if (context.mounted) _showSnack(context, l.actionFailed);
    }
  }

  Future<void> _aiBreakdown(BuildContext context, WidgetRef ref) async {
    final l = R9EditorStrings.of(context);
    final List<String> titles;
    try {
      titles = await ref.read(suggestTaskBreakdownProvider)(todo.summary);
    } catch (error) {
      debugPrint('r9 detail: ai breakdown failed: $error');
      if (context.mounted) _showSnack(context, l.aiBreakdownFailed);
      return;
    }
    if (!context.mounted) return;
    final cleaned = titles
        .map((title) => title.trim())
        .where((title) => title.isNotEmpty)
        .toList();
    if (cleaned.isEmpty) {
      _showSnack(context, l.breakdownEmpty);
      return;
    }
    final confirmed = await showR9Sheet<bool>(
      context,
      desktopDialog: true,
      builder: (sheetContext) {
        final ds = sheetContext.r9;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 6),
              child: Text(
                l.aiBreakdown,
                style: R9Type.sheetTitle.copyWith(color: ds.ink),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                l.breakdownIntro,
                style: R9Type.meta.copyWith(color: ds.muted),
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final title in cleaned)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                        child: Row(
                          children: [
                            Icon(
                              Icons.subdirectory_arrow_right,
                              size: 14,
                              color: ds.muted,
                            ),
                            const SizedBox(width: 7),
                            Expanded(
                              child: Text(
                                title,
                                style: R9Type.body.copyWith(
                                  fontSize: 13,
                                  color: ds.ink2,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
              child: Row(
                children: [
                  const Spacer(),
                  R9Button(
                    label: l.cancel,
                    variant: R9ButtonVariant.ghost,
                    onPressed: () => Navigator.of(sheetContext).pop(false),
                  ),
                  const SizedBox(width: 8),
                  R9Button(
                    label: l.breakdownConfirm,
                    variant: R9ButtonVariant.primary,
                    onPressed: () => Navigator.of(sheetContext).pop(true),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !context.mounted) return;
    try {
      for (final title in cleaned) {
        await ref.read(createTodoProvider)(
          calendarId: todo.calendarId,
          summary: title,
          priority: 0,
          status: 'NEEDS-ACTION',
          parentId: todo.id,
        );
      }
      if (!context.mounted) return;
      _showSnack(context, l.breakdownAdded(cleaned.length));
    } catch (error) {
      debugPrint('r9 detail: create broken-down subtasks failed: $error');
      if (context.mounted) _showSnack(context, l.saveFailed);
    }
  }

  Future<void> _reschedulePlan(
    BuildContext context,
    WidgetRef ref,
    TaskAllocation plan,
  ) async {
    final l = R9EditorStrings.of(context);
    try {
      await showArrangeSheet(
        context,
        ref,
        todo: todo,
        occurrenceId: plan.occurrenceId,
        editing: plan,
      );
    } catch (error) {
      debugPrint('r9 detail: reschedule plan failed: $error');
      if (context.mounted) _showSnack(context, l.actionFailed);
    }
  }

  Future<void> _cancelPlan(
    BuildContext context,
    WidgetRef ref,
    TaskAllocation plan,
  ) async {
    final l = R9EditorStrings.of(context);
    try {
      await ref.read(cancelTaskAllocationProvider)(plan.id);
      if (!context.mounted) return;
      // Undo restores the same row — id, sync identity and occurrence — not
      // a look-alike block with a fresh id.
      _showUndoSnack(
        context,
        l.planCancelled,
        l.undo,
        () => unawaited(ref.read(restoreTaskAllocationProvider)(plan.id)),
      );
    } catch (error) {
      debugPrint('r9 detail: cancel plan failed: $error');
      if (context.mounted) _showSnack(context, l.planCancelledFailed);
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l = R9EditorStrings.of(context);
    final restore = ref.read(restoreTodoProvider);
    try {
      await ref.read(deleteTodoProvider)(todo.id);
      if (!context.mounted) return;
      ref.read(r9WorkspaceProvider.notifier).closeDetail();
      _showUndoSnack(
        context,
        l.movedToTrashNamed(todo.summary),
        l.undo,
        () => unawaited(restore(todo.id)),
      );
    } catch (error) {
      debugPrint('r9 detail: todo delete failed: $error');
      if (context.mounted) _showSnack(context, l.deleteFailed);
    }
  }

  Future<void> _removeTag(BuildContext context, WidgetRef ref, Tag tag) async {
    final l = R9EditorStrings.of(context);
    if (occurrenceId != null) {
      _showSnack(context, l.seriesFieldLocked);
      return;
    }
    try {
      await ref.read(removeTagFromTodoProvider)(todoId: todo.id, tagId: tag.id);
      if (!context.mounted) return;
      _showUndoSnack(
        context,
        l.tagRemoved,
        l.undo,
        () => unawaited(
          ref.read(addTagToTodoProvider)(todoId: todo.id, tagId: tag.id),
        ),
      );
    } catch (error) {
      debugPrint('r9 detail: remove todo tag failed: $error');
      if (context.mounted) _showSnack(context, l.actionFailed);
    }
  }

  Future<void> _removeAttachment(
    BuildContext context,
    WidgetRef ref,
    Attachment attachment,
  ) async {
    final l = R9EditorStrings.of(context);
    if (occurrenceId != null) {
      _showSnack(context, l.seriesFieldLocked);
      return;
    }
    try {
      await ref.read(deleteAttachmentProvider)(attachment.id);
      if (!context.mounted) return;
      _showSnack(context, l.attachmentRemoved);
    } catch (error) {
      debugPrint('r9 detail: remove todo attachment failed: $error');
      if (context.mounted) _showSnack(context, l.actionFailed);
    }
  }
}

/// Fixed footer: the two primary actions stay reachable at any scroll position;
/// low-frequency actions live under ⋯ (SPEC §11.4).
class _TodoDetailFooter extends StatelessWidget {
  const _TodoDetailFooter({
    required this.done,
    required this.mobile,
    required this.onToggle,
    required this.onArrange,
    required this.onEdit,
    required this.onTrash,
    required this.onViewSeries,
    required this.strings,
  });

  final bool done;
  final bool mobile;
  final VoidCallback onToggle;
  final VoidCallback onArrange;
  final VoidCallback onEdit;
  final VoidCallback onTrash;
  final VoidCallback? onViewSeries;
  final R9EditorStrings strings;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return Container(
      padding: EdgeInsets.fromLTRB(16, 10, 12, mobile ? 12 : 10),
      decoration: BoxDecoration(
        color: ds.bg,
        border: Border(top: BorderSide(color: ds.line)),
      ),
      child: Row(
        children: [
          R9Button(
            label: done ? strings.markIncomplete : strings.markComplete,
            variant: R9ButtonVariant.primary,
            icon: done ? Icons.undo : Icons.check,
            onPressed: onToggle,
          ),
          const SizedBox(width: 8),
          R9Button(
            label: strings.arrange,
            icon: Icons.check_box_outlined,
            onPressed: onArrange,
          ),
          const Spacer(),
          PopupMenuButton<String>(
            tooltip: strings.moreActions,
            icon: Icon(Icons.more_horiz, size: 18, color: ds.muted),
            onSelected: (value) {
              switch (value) {
                case 'series':
                  onViewSeries?.call();
                case 'edit':
                  onEdit();
                case 'trash':
                  onTrash();
              }
            },
            itemBuilder: (context) => [
              if (onViewSeries != null)
                PopupMenuItem(
                  value: 'series',
                  child: Text(strings.viewSeries),
                ),
              PopupMenuItem(value: 'edit', child: Text(strings.edit)),
              PopupMenuItem(value: 'trash', child: Text(strings.moveToTrash)),
            ],
          ),
        ],
      ),
    );
  }
}

/// Event detail is the editor: one primary time action, everything rare under
/// ⋯. There is no second bottom "Edit" form (SPEC §12.2).
class _EventDetailFooter extends StatelessWidget {
  const _EventDetailFooter({
    required this.mobile,
    required this.recurring,
    required this.isOccurrence,
    required this.onChangeTime,
    required this.onDeleteOccurrence,
    required this.onDeleteSeries,
    required this.onEditMore,
    required this.onViewSeries,
    required this.strings,
  });

  final bool mobile;
  final bool recurring;
  final bool isOccurrence;
  final VoidCallback? onChangeTime;
  final VoidCallback? onDeleteOccurrence;
  final VoidCallback onDeleteSeries;
  final VoidCallback onEditMore;
  final VoidCallback? onViewSeries;
  final R9EditorStrings strings;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return Container(
      padding: EdgeInsets.fromLTRB(16, 10, 12, mobile ? 12 : 10),
      decoration: BoxDecoration(
        color: ds.bg,
        border: Border(top: BorderSide(color: ds.line)),
      ),
      child: Row(
        children: [
          if (onChangeTime != null)
            R9Button(
              label: strings.changeTime,
              icon: Icons.event_outlined,
              onPressed: onChangeTime,
            )
          else
            Text(
              strings.thisOccurrence,
              style: R9Type.meta.copyWith(color: ds.muted),
            ),
          const Spacer(),
          PopupMenuButton<String>(
            tooltip: strings.moreActions,
            icon: Icon(Icons.more_horiz, size: 18, color: ds.muted),
            onSelected: (value) {
              switch (value) {
                case 'series':
                  onViewSeries?.call();
                case 'occurrence':
                  onDeleteOccurrence?.call();
                case 'more':
                  onEditMore();
                case 'delete':
                  onDeleteSeries();
              }
            },
            itemBuilder: (context) => [
              if (onViewSeries != null)
                PopupMenuItem(value: 'series', child: Text(strings.viewSeries)),
              if (onDeleteOccurrence != null)
                PopupMenuItem(
                  value: 'occurrence',
                  child: Text(strings.deleteThisOccurrence),
                ),
              PopupMenuItem(value: 'more', child: Text(strings.editMoreFields)),
              PopupMenuItem(
                value: 'delete',
                child: Text(
                  recurring ? strings.deleteSeries : strings.moveToTrash,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Event detail ──────────────────────────────────────────────────────────

class _EventDetail extends ConsumerWidget {
  const _EventDetail({
    required this.id,
    required this.occurrenceStart,
    required this.mobile,
  });

  final int id;
  final DateTime? occurrenceStart;
  final bool mobile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = R9EditorStrings.of(context);
    final async = ref.watch(liveEventProvider(id));
    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => _MissingDetail(
        label: l.event,
        mobile: mobile,
        onClose: () => ref.read(r9WorkspaceProvider.notifier).closeDetail(),
        message: l.eventLoadFailed,
      ),
      data: (event) {
        if (event == null) {
          return _MissingDetail(
            label: l.event,
            mobile: mobile,
            onClose: () => ref.read(r9WorkspaceProvider.notifier).closeDetail(),
            message: l.eventGone,
          );
        }
        return _EventDetailBody(
          event: event,
          occurrenceStart: occurrenceStart,
          mobile: mobile,
        );
      },
    );
  }
}

class _EventDetailBody extends ConsumerWidget {
  const _EventDetailBody({
    required this.event,
    required this.occurrenceStart,
    required this.mobile,
  });

  final CalendaEventAdapter event;
  final DateTime? occurrenceStart;
  final bool mobile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = R9EditorStrings.of(context);
    final ds = context.r9;
    final today = r9Day(ref.watch(r9ClockProvider));
    final calendars = ref.watch(r9CalendarsProvider);
    final reminders =
        ref.watch(eventRemindersProvider(event.drifId)).valueOrNull ??
        const <Reminder>[];
    final attachments =
        ref.watch(eventAttachmentsProvider(event.drifId)).valueOrNull ??
        const <Attachment>[];
    final tags =
        ref.watch(eventTagsProvider(event.drifId)).valueOrNull ?? const <Tag>[];

    final recurring = event.rrule != null && event.rrule!.isNotEmpty;
    final isOccurrence = recurring && occurrenceStart != null;
    final start = occurrenceStart ?? event.start;
    final duration = event.end.difference(event.start);
    final end = start.add(duration);
    final color =
        event.color ?? r9CalendarColor(calendars, event.calendarId, context);

    return Column(
      children: [
        _DetailHeader(
          label: isOccurrence ? '${l.event} · ${l.thisOccurrence}' : l.event,
          kindLabel: l.event,
          mobile: mobile,
          onClose: () => ref.read(r9WorkspaceProvider.notifier).closeDetail(),
          onEdit: () {},
          editTooltip: '',
          showEdit: false,
        ),
        Expanded(
          child: ListView(
            // base.css `.dp-body {padding:4px 20px 20px}`; the phone's
            // `.m-scroll>.dp-body` starts at 0 and keeps the 16px gutters.
            padding: EdgeInsets.fromLTRB(
              mobile ? 16 : 20,
              mobile ? 0 : 4,
              mobile ? 16 : 20,
              20,
            ),
            children: [
              Row(
                children: [
                  R9Dot(color: color, size: 9),
                  const SizedBox(width: 8),
                  Expanded(
                    child: InkWell(
                      onTap: isOccurrence
                          ? null
                          : () => _rename(context, ref, event.title),
                      borderRadius: BorderRadius.circular(R9Size.r3),
                      child: Text(
                        event.title,
                        style:
                            (mobile
                                    ? R9Type.detailTitleMobile
                                    : R9Type.detailTitle)
                                .copyWith(color: ds.ink),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  R9Chip(
                    label: _calendarName(calendars, event.calendarId, l),
                    leading: R9Dot(color: color, size: 6),
                  ),
                  if (event.isAllDay) R9Chip(label: l.allDay),
                  if (recurring)
                    R9Chip(
                      label: l.repeatSummary(event.rrule),
                      icon: Icons.repeat,
                    ),
                  if (isOccurrence)
                    R9Chip(
                      label: l.occurrenceBadge(l.monthDay(start)),
                      soft: true,
                    ),
                  if (event.location != null && event.location!.isNotEmpty)
                    R9Chip(label: event.location!, icon: Icons.place_outlined),
                ],
              ),
              if (isOccurrence) ...[
                const SizedBox(height: 12),
                _InfoNote(l.eventOccurrenceNote),
              ] else if (recurring) ...[
                const SizedBox(height: 12),
                _InfoNote(l.eventSeriesNote),
              ],
              R9SectionHead(label: l.timeSection),
              // SPEC §12.4: the same Event Time Picker used by the composer —
              // never a Material DatePicker followed by a second TimePicker.
              _DetailField(
                label: l.start,
                value: event.isAllDay
                    ? l.monthDay(start)
                    : '${l.monthDay(start)} ${l.clock(start)}',
                icon: Icons.event_outlined,
                onTap: isOccurrence ? null : () => _changeTime(context, ref),
              ),
              _DetailField(
                label: l.end,
                value: event.isAllDay
                    ? l.monthDay(end)
                    : '${l.monthDay(end)} ${l.clock(end)}',
                icon: Icons.schedule,
                onTap: isOccurrence ? null : () => _changeTime(context, ref),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Icon(Icons.wb_sunny_outlined, size: 15, color: ds.muted),
                    const SizedBox(width: 8),
                    Text(
                      l.allDay,
                      style: R9Type.body.copyWith(color: ds.ink2),
                    ),
                    const Spacer(),
                    Switch(
                      value: event.isAllDay,
                      onChanged: isOccurrence
                          ? null
                          : (value) => _setAllDay(context, ref, value),
                    ),
                  ],
                ),
              ),
              _DetailField(
                label: l.repeat,
                value: recurring ? l.repeatSummary(event.rrule) : l.repeatNever,
                icon: Icons.repeat,
                mutedValue: !recurring,
                onTap: isOccurrence ? null : () => _edit(context, ref),
              ),
              _DetailField(
                label: l.reminders,
                value: reminders.isEmpty
                    ? l.noReminders
                    : _reminderLine(l, reminders, today),
                icon: Icons.notifications_none,
                mutedValue: reminders.isEmpty,
                onTap: () => _edit(context, ref),
              ),
              R9SectionHead(label: l.organizer),
              _DetailField(
                label: l.calendar,
                value: _calendarName(calendars, event.calendarId, l),
                icon: Icons.folder_outlined,
                onTap: () => _pickCalendar(context, ref),
              ),
              _DetailField(
                label: l.location,
                value: event.location == null || event.location!.isEmpty
                    ? l.noLocation
                    : event.location!,
                icon: Icons.place_outlined,
                mutedValue: event.location == null || event.location!.isEmpty,
                onTap: isOccurrence
                    ? null
                    : () => _editLocation(context, ref, event.location),
              ),
              _TagsSection(
                tags: tags,
                l: l,
                onAdd: () => _editTags(context, ref, tags),
                onRemove: (tag) => _removeTag(context, ref, tag),
              ),
              R9SectionHead(label: l.content),
              _NotesBox(
                notes: event.description,
                placeholder: l.notesHint,
                enabled: !isOccurrence,
                onTap: () => _editNotes(context, ref, event.description),
              ),
              R9SectionHead(
                label: l.attachments,
                action: R9Button(
                  label: l.add,
                  small: true,
                  onPressed: () => _edit(context, ref),
                ),
              ),
              _AttachmentSection(
                attachments: attachments,
                l: l,
                onOpen: (attachment) =>
                    openR9Attachment(context, ref, attachment),
                onRemove: (attachment) =>
                    _removeAttachment(context, ref, attachment),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
        _EventDetailFooter(
          mobile: mobile,
          recurring: recurring,
          isOccurrence: isOccurrence,
          onChangeTime: isOccurrence
              ? null
              : () => _changeTime(context, ref),
          onDeleteOccurrence: isOccurrence
              ? () => _deleteOccurrence(context, ref, start)
              : null,
          onDeleteSeries: () => _deleteSeries(context, ref),
          onEditMore: () => _edit(context, ref),
          onViewSeries: isOccurrence
              ? () => ref.read(r9WorkspaceProvider.notifier).openEvent(
                  event.drifId,
                )
              : null,
          strings: l,
        ),
      ],
    );
  }

  Future<void> _edit(BuildContext context, WidgetRef ref) async {
    await showEventEditor(
      context,
      ref,
      event: event,
      occurrenceStart: occurrenceStart,
    );
  }

  Future<void> _writeEvent(
    BuildContext context,
    WidgetRef ref,
    EventsCompanion data,
  ) async {
    final l = R9EditorStrings.of(context);
    try {
      await ref.read(updateEventProvider)(
        event.drifId,
        data.copyWith(updatedAt: Value(DateTime.now())),
      );
    } catch (error) {
      debugPrint('r9 event detail: update failed: $error');
      if (context.mounted) _showSnack(context, l.saveFailed);
    }
  }

  Future<void> _changeTime(BuildContext context, WidgetRef ref) async {
    final start = occurrenceStart ?? event.start;
    final value = await showR9EventTimePicker(
      context,
      start: start,
      end: start.add(event.end.difference(event.start)),
      allDay: event.isAllDay,
      base: DateTime.now(),
    );
    if (value == null || !context.mounted) return;
    await _writeEvent(
      context,
      ref,
      EventsCompanion(
        startDt: Value(value.start),
        endDt: Value(value.end),
        isAllDay: Value(value.allDay),
      ),
    );
  }

  Future<void> _setAllDay(
    BuildContext context,
    WidgetRef ref,
    bool allDay,
  ) async {
    if (allDay == event.isAllDay) return;
    final start = event.start;
    final end = event.end;
    final nextStart = allDay
        ? DateTime(start.year, start.month, start.day)
        : DateTime(start.year, start.month, start.day, 9);
    var nextEnd = allDay
        ? DateTime(end.year, end.month, end.day)
        : nextStart.add(const Duration(hours: 1));
    if (!nextEnd.isAfter(nextStart)) {
      nextEnd = allDay
          ? nextStart.add(const Duration(days: 1))
          : nextStart.add(const Duration(hours: 1));
    }
    await _writeEvent(
      context,
      ref,
      EventsCompanion(
        startDt: Value(nextStart),
        endDt: Value(nextEnd),
        isAllDay: Value(allDay),
      ),
    );
  }

  Future<void> _rename(
    BuildContext context,
    WidgetRef ref,
    String current,
  ) async {
    final l = R9EditorStrings.of(context);
    final value = await _textInputDialog(
      context,
      title: l.editTitle,
      initial: current,
      hint: l.titleHintEvent,
    );
    if (!context.mounted) return;
    final title = value?.trim() ?? '';
    if (title.isEmpty || title == current) return;
    await _writeEvent(context, ref, EventsCompanion(summary: Value(title)));
  }

  Future<void> _editLocation(
    BuildContext context,
    WidgetRef ref,
    String? current,
  ) async {
    final l = R9EditorStrings.of(context);
    final value = await _textInputDialog(
      context,
      title: l.location,
      initial: current ?? '',
      hint: l.location,
    );
    if (!context.mounted || value == null) return;
    final location = value.trim();
    await _writeEvent(
      context,
      ref,
      EventsCompanion(
        location: Value(location.isEmpty ? null : location),
      ),
    );
  }

  Future<void> _editNotes(
    BuildContext context,
    WidgetRef ref,
    String? current,
  ) async {
    final l = R9EditorStrings.of(context);
    final value = await _textInputDialog(
      context,
      title: l.editNotes,
      initial: current ?? '',
      hint: l.notesHint,
      multiline: true,
    );
    if (!context.mounted || value == null) return;
    final notes = value.trim();
    await _writeEvent(
      context,
      ref,
      EventsCompanion(description: Value(notes.isEmpty ? null : notes)),
    );
  }

  Future<void> _pickCalendar(BuildContext context, WidgetRef ref) async {
    final picked = await showR9CalendarPicker(
      context,
      ref,
      selected: event.calendarId,
    );
    if (!context.mounted || picked == null || picked == event.calendarId) {
      return;
    }
    await _writeEvent(
      context,
      ref,
      EventsCompanion(calendarId: Value(picked)),
    );
  }

  Future<void> _editTags(
    BuildContext context,
    WidgetRef ref,
    List<Tag> current,
  ) async {
    final initial = current.map((tag) => tag.id).toSet();
    final picked = await showR9TagEditor(context, ref, initial: initial);
    if (!context.mounted || picked == null) return;
    try {
      for (final id in initial.difference(picked)) {
        await ref.read(removeTagFromEventProvider)(
          eventId: event.drifId,
          tagId: id,
        );
      }
      for (final id in picked.difference(initial)) {
        await ref.read(addTagToEventProvider)(
          eventId: event.drifId,
          tagId: id,
        );
      }
    } catch (error) {
      debugPrint('r9 event detail: tags failed: $error');
      if (context.mounted) {
        _showSnack(context, R9EditorStrings.of(context).actionFailed);
      }
    }
  }

  Future<void> _removeTag(BuildContext context, WidgetRef ref, Tag tag) async {
    final l = R9EditorStrings.of(context);
    try {
      await ref.read(removeTagFromEventProvider)(
        eventId: event.drifId,
        tagId: tag.id,
      );
      if (!context.mounted) return;
      _showUndoSnack(
        context,
        l.tagRemoved,
        l.undo,
        () => unawaited(
          ref.read(addTagToEventProvider)(eventId: event.drifId, tagId: tag.id),
        ),
      );
    } catch (error) {
      debugPrint('r9 detail: remove event tag failed: $error');
      if (context.mounted) _showSnack(context, l.actionFailed);
    }
  }

  Future<void> _removeAttachment(
    BuildContext context,
    WidgetRef ref,
    Attachment attachment,
  ) async {
    final l = R9EditorStrings.of(context);
    try {
      await ref.read(deleteAttachmentProvider)(attachment.id);
      if (!context.mounted) return;
      _showSnack(context, l.attachmentRemoved);
    } catch (error) {
      debugPrint('r9 detail: remove event attachment failed: $error');
      if (context.mounted) _showSnack(context, l.actionFailed);
    }
  }

  Future<void> _deleteOccurrence(
    BuildContext context,
    WidgetRef ref,
    DateTime start,
  ) async {
    final l = R9EditorStrings.of(context);
    final include = ref.read(includeEventOccurrenceProvider);
    try {
      await ref.read(excludeEventOccurrenceProvider)(
        id: event.drifId,
        occurrenceStart: start,
      );
      if (!context.mounted) return;
      ref.read(r9WorkspaceProvider.notifier).closeDetail();
      _showUndoSnack(
        context,
        l.occurrenceDeleted(l.monthDay(start)),
        l.undo,
        () => unawaited(include(id: event.drifId, occurrenceStart: start)),
      );
    } catch (error) {
      debugPrint('r9 detail: delete event occurrence failed: $error');
      if (context.mounted) _showSnack(context, l.deleteFailed);
    }
  }

  Future<void> _deleteSeries(BuildContext context, WidgetRef ref) async {
    final l = R9EditorStrings.of(context);
    final recurring = event.rrule != null && event.rrule!.isNotEmpty;
    final restore = ref.read(restoreEventProvider);
    try {
      await ref.read(deleteEventProvider)(event.drifId);
      if (!context.mounted) return;
      ref.read(r9WorkspaceProvider.notifier).closeDetail();
      _showUndoSnack(
        context,
        recurring ? l.seriesDeleted : l.movedToTrashNamed(event.title),
        l.undo,
        () => unawaited(restore(event.drifId)),
      );
    } catch (error) {
      debugPrint('r9 detail: delete event failed: $error');
      if (context.mounted) _showSnack(context, l.deleteFailed);
    }
  }
}

// ── Shared detail pieces ─────────────────────────────────────────────────

class _DetailField extends StatelessWidget {
  const _DetailField({
    required this.label,
    required this.value,
    this.icon,
    this.onTap,
    this.valueColor,
    this.mutedValue = false,
  });

  final String label;
  final String value;
  final IconData? icon;
  final VoidCallback? onTap;
  final Color? valueColor;
  final bool mutedValue;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return R9Field(
      label: label,
      value: value,
      icon: icon,
      onTap: onTap,
      valueColor: valueColor,
      mutedValue: mutedValue,
      trailing: onTap == null
          ? null
          : Icon(Icons.chevron_right, size: 14, color: ds.faint),
    );
  }
}

class _InfoNote extends StatelessWidget {
  const _InfoNote(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return Container(
      padding: const EdgeInsets.fromLTRB(11, 9, 11, 9),
      decoration: BoxDecoration(
        color: ds.surface2,
        borderRadius: BorderRadius.circular(R9Size.r4),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, size: 13, color: ds.muted),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              text,
              style: R9Type.meta.copyWith(color: ds.muted, height: 1.55),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyHint extends StatelessWidget {
  const _EmptyHint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Text(text, style: R9Type.meta.copyWith(color: context.r9.faint)),
  );
}

class _NotesBox extends StatelessWidget {
  const _NotesBox({
    required this.notes,
    required this.placeholder,
    required this.enabled,
    required this.onTap,
  });

  final String? notes;
  final String placeholder;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    final body = notes?.trim() ?? '';
    // base.css `.notes`: a bordered, min-height 64px writing surface with the
    // placeholder inside it — not a bare line of text that only reads as empty.
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 64),
        margin: const EdgeInsets.only(top: 4),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: enabled ? ds.surface : ds.surface2,
          border: Border.all(color: ds.lineSoft),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          body.isEmpty ? placeholder : body,
          style: R9Type.body.copyWith(
            fontSize: 12.5,
            height: 1.65,
            color: body.isEmpty ? ds.faint : ds.ink2,
          ),
        ),
      ),
    );
  }
}

class _TagsSection extends StatelessWidget {
  const _TagsSection({
    required this.tags,
    required this.l,
    required this.onAdd,
    required this.onRemove,
  });

  final List<Tag> tags;
  final R9EditorStrings l;
  final VoidCallback onAdd;
  final ValueChanged<Tag> onRemove;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              l.tags,
              style: R9Type.fieldValue.copyWith(color: context.r9.ink2),
            ),
            const Spacer(),
            R9Button(label: l.add, small: true, onPressed: onAdd),
          ],
        ),
        const SizedBox(height: 8),
        if (tags.isEmpty)
          _EmptyHint(l.noTags)
        else
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final tag in tags)
                R9Chip(
                  label: tag.name,
                  leading: R9Dot(color: r9ColorFromHex(tag.color), size: 6),
                  onRemove: () => onRemove(tag),
                ),
            ],
          ),
      ],
    );
  }
}

class _AttachmentSection extends StatelessWidget {
  const _AttachmentSection({
    required this.attachments,
    required this.l,
    required this.onOpen,
    required this.onRemove,
  });

  final List<Attachment> attachments;
  final R9EditorStrings l;
  final ValueChanged<Attachment> onOpen;
  final ValueChanged<Attachment> onRemove;

  @override
  Widget build(BuildContext context) {
    if (attachments.isEmpty) return _EmptyHint(l.noAttachments);
    final ds = context.r9;
    return Column(
      children: [
        for (final attachment in attachments)
          Container(
            constraints: const BoxConstraints(minHeight: 50),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: ds.lineSoft)),
            ),
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: ds.surface3,
                    borderRadius: BorderRadius.circular(R9Size.r3),
                  ),
                  child: Icon(
                    Icons.insert_drive_file_outlined,
                    size: 14,
                    color: ds.muted,
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        attachment.fileName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: R9Type.body.copyWith(color: ds.ink2),
                      ),
                      Text(
                        [
                          if (attachment.fileSize > 0)
                            l.fileSize(attachment.fileSize),
                          attachment.serverFileRef != null
                              ? l.attachmentSynced
                              : l.attachmentLocalOnly,
                        ].join(' · '),
                        style: R9Type.micro.copyWith(color: ds.muted),
                      ),
                    ],
                  ),
                ),
                R9IconButton(
                  icon: Icons.open_in_new,
                  iconSize: 15,
                  tooltip: l.openAttachment,
                  onPressed: () => onOpen(attachment),
                ),
                R9IconButton(
                  icon: Icons.delete_outline,
                  iconSize: 15,
                  tooltip: l.removeAttachment,
                  onPressed: () => onRemove(attachment),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

// ── Helpers ───────────────────────────────────────────────────────────────

String _calendarName(Map<int, Calendar> calendars, int? id, R9EditorStrings l) {
  final calendar = id == null ? null : calendars[id];
  return calendar?.name ?? l.calendar;
}

TaskInstanceState? _stateForOccurrence(
  List<TaskInstanceState> states,
  Todo todo,
  String? occurrenceId,
) {
  if (occurrenceId == null) return null;
  final syncId = todo.syncId;
  for (final state in states) {
    if (state.occurrenceId != occurrenceId) continue;
    if (syncId != null && state.todoSyncId != syncId) continue;
    return state;
  }
  return null;
}

DateTime? _occurrenceDue(Todo todo, String? occurrenceId) {
  if (occurrenceId == null) return todo.dueDate;
  try {
    final occurrence = resolveTodoOccurrence(todo, occurrenceId);
    final nominal = occurrence?.nominalAnchor;
    final base = todo.dueDate;
    if (nominal is LocalDate) {
      return DateTime(
        nominal.year,
        nominal.month,
        nominal.day,
        base?.hour ?? 0,
        base?.minute ?? 0,
      );
    }
    if (nominal is LocalDateTime) {
      return DateTime(
        nominal.year,
        nominal.month,
        nominal.day,
        nominal.hour,
        nominal.minute,
      );
    }
  } catch (_) {
    // A malformed occurrence id falls back to the series deadline.
  }
  return todo.dueDate;
}

DateTime? _occurrenceDate(ProjectedTaskInstance item) {
  final nominal = item.occurrence.nominalAnchor;
  if (nominal is LocalDate) {
    return DateTime(nominal.year, nominal.month, nominal.day);
  }
  if (nominal is LocalDateTime) {
    return DateTime(
      nominal.year,
      nominal.month,
      nominal.day,
      nominal.hour,
      nominal.minute,
    );
  }
  return item.occurrence.resolvedStartInstant?.toLocal();
}

bool _isOverdue(
  DateTime? due,
  bool hasTime,
  DateTime today,
  bool done,
  bool cancelled,
) {
  if (due == null || done || cancelled) return false;
  if (r9SameDay(due, today)) {
    if (!hasTime) return false;
    return due.isBefore(DateTime.now());
  }
  return r9Day(due).isBefore(r9Day(today));
}

/// detail.js reminder field: always `N 条 · 今天 16:45` — the count, then the
/// absolute first trigger rendered relatively to today.
String _reminderLine(
  R9EditorStrings l,
  List<Reminder> reminders,
  DateTime today,
) {
  if (reminders.isEmpty) return l.noReminders;
  final sorted = [...reminders]
    ..sort((a, b) => a.triggerTime.compareTo(b.triggerTime));
  final first = sorted.first.triggerTime;
  return '${l.detailReminderCount(sorted.length)} · '
      '${l.reminderAt(l.relative(first, today), l.clock(first))}';
}

void _showSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

void _showUndoSnack(
  BuildContext context,
  String message,
  String undoLabel,
  VoidCallback onUndo,
) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        action: SnackBarAction(label: undoLabel, onPressed: onUndo),
      ),
    );
}

Future<void> _addSubtask(
  BuildContext context,
  WidgetRef ref,
  Todo parent,
) async {
  final l = R9EditorStrings.of(context);
  final title = await showDialog<String>(
    context: context,
    builder: (context) => _SubtaskDialog(l: l),
  );
  final trimmed = title?.trim() ?? '';
  if (trimmed.isEmpty) return;
  try {
    await ref.read(createTodoProvider)(
      calendarId: parent.calendarId,
      summary: trimmed,
      priority: 0,
      status: 'NEEDS-ACTION',
      parentId: parent.id,
    );
    if (context.mounted) {
      ScaffoldMessenger.maybeOf(context)
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l.subtaskAdded(trimmed))));
    }
  } catch (error) {
    debugPrint('r9 detail: create subtask failed: $error');
    if (context.mounted) {
      ScaffoldMessenger.maybeOf(context)
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l.saveFailed)));
    }
  }
}

Future<void> _removeSubtask(
  BuildContext context,
  WidgetRef ref,
  Todo subtask,
) async {
  final l = R9EditorStrings.of(context);
  try {
    await ref.read(deleteTodoProvider)(subtask.id);
    if (!context.mounted) return;
    _showUndoSnack(
      context,
      l.subtaskRemoved(subtask.summary),
      l.undo,
      () => ref.read(restoreTodoProvider)(subtask.id),
    );
  } catch (error) {
    debugPrint('r9 detail: delete subtask failed: $error');
    if (context.mounted) {
      ScaffoldMessenger.maybeOf(context)
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l.saveFailed)));
    }
  }
}

/// The parent's subtasks, drawn as real to-do rows: complete, open, delete.
class _PlansSection extends StatelessWidget {
  const _PlansSection({
    required this.plans,
    required this.l,
    required this.onEdit,
    required this.onCancel,
  });

  final List<TaskAllocation> plans;
  final R9EditorStrings l;
  final ValueChanged<TaskAllocation> onEdit;
  final ValueChanged<TaskAllocation> onCancel;

  @override
  Widget build(BuildContext context) {
    if (plans.isEmpty) return _EmptyHint(l.noPlans);
    final ds = context.r9;
    final ordered = [...plans]
      ..sort((a, b) => a.startAt.compareTo(b.startAt));
    return Column(
      children: [
        for (final plan in ordered)
          Builder(
            builder: (context) {
              final start = plan.startAt.toLocal();
              final end = plan.endAt.toLocal();
              return Container(
                constraints: const BoxConstraints(minHeight: 46),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: ds.lineSoft)),
                ),
                child: Row(
                  children: [
                    const SizedBox(width: 2),
                    Icon(
                      Icons.schedule,
                      size: 14,
                      color: ds.muted,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: InkWell(
                        onTap: () => onEdit(plan),
                        borderRadius: BorderRadius.circular(R9Size.r3),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Text(
                            l.planRange(start, end),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: R9Type.body.copyWith(
                              fontSize: 13,
                              color: ds.ink2,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Text(
                      r9DurationText(start, end),
                      style: R9Type.micro.copyWith(color: ds.faint),
                    ),
                    const SizedBox(width: 2),
                    R9IconButton(
                      icon: Icons.close,
                      iconSize: 14,
                      tooltip: l.cancelPlan,
                      onPressed: () => onCancel(plan),
                    ),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }
}

class _SubtasksSection extends ConsumerWidget {
  const _SubtasksSection({required this.parent, required this.l});

  final Todo parent;
  final R9EditorStrings l;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ds = context.r9;
    final subtasks =
        ref.watch(subtasksProvider(parent.id)).valueOrNull ?? const <Todo>[];
    if (subtasks.isEmpty) return _EmptyHint(l.noSubtasks);
    final done = subtasks.where(r9TodoDone).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 2),
          child: Text(
            l.subtaskProgress(done, subtasks.length),
            style: R9Type.micro.copyWith(fontSize: 10.5, color: ds.faint),
          ),
        ),
        for (final subtask in subtasks)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 1),
            child: Row(
              children: [
                R9Check(
                  done: r9TodoDone(subtask),
                  semanticLabel: l.subtaskCheck(subtask.summary),
                  onTap: () async {
                    try {
                      await ref.read(toggleTodoProvider)(
                        id: subtask.id,
                        isCompleted: !r9TodoDone(subtask),
                      );
                    } catch (error) {
                      debugPrint('r9 detail: toggle subtask failed: $error');
                    }
                  },
                ),
                Expanded(
                  child: InkWell(
                    onTap: () => ref
                        .read(r9WorkspaceProvider.notifier)
                        .openTodo(subtask.id),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      child: Text(
                        subtask.summary,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: R9Type.body.copyWith(
                          fontSize: 13,
                          color: r9TodoDone(subtask) ? ds.muted : ds.ink,
                          decoration: r9TodoDone(subtask)
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                    ),
                  ),
                ),
                R9IconButton(
                  icon: Icons.close,
                  iconSize: 14,
                  tooltip: l.removeSubtask,
                  onPressed: () => _removeSubtask(context, ref, subtask),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _SubtaskDialog extends StatefulWidget {
  const _SubtaskDialog({required this.l});

  final R9EditorStrings l;

  @override
  State<_SubtaskDialog> createState() => _SubtaskDialogState();
}

class _SubtaskDialogState extends State<_SubtaskDialog> {
  final _controller = TextEditingController();
  bool _empty = true;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      final empty = _controller.text.trim().isEmpty;
      if (empty != _empty) setState(() => _empty = empty);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (_empty) return;
    Navigator.of(context).pop(_controller.text);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.l.addSubtask),
      content: TextField(
        controller: _controller,
        autofocus: true,
        onSubmitted: (_) => _submit(),
        decoration: InputDecoration(
          hintText: widget.l.subtaskHint,
          errorText: _empty ? widget.l.subtaskEmptyTitle : null,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(widget.l.cancel),
        ),
        TextButton(
          onPressed: _empty ? null : _submit,
          child: Text(widget.l.add),
        ),
      ],
    );
  }
}


Future<String?> _textInputDialog(
  BuildContext context, {
  required String title,
  String initial = '',
  String? hint,
  bool multiline = false,
}) {
  final controller = TextEditingController(text: initial);
  final l = R9EditorStrings.of(context);
  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: controller,
        autofocus: true,
        minLines: multiline ? 3 : 1,
        maxLines: multiline ? 8 : 1,
        decoration: InputDecoration(hintText: hint),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(controller.text),
          child: Text(l.save),
        ),
      ],
    ),
  );
}
