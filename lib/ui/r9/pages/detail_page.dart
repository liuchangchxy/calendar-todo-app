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
import '../../../domain/providers/database_provider.dart';
import '../../../domain/providers/events_provider.dart';
import '../../../domain/providers/reminders_provider.dart';
import '../../../domain/providers/tags_provider.dart';
import '../../../domain/providers/task_allocations_provider.dart';
import '../../../domain/providers/todos_provider.dart';
import '../../../domain/records/record_scope.dart';
import '../../../domain/records/todo_occurrence.dart';
import '../../../l10n/r9_editor_strings.dart';
import '../data.dart';
import '../feedback.dart';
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
    this.badge,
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

  /// `detail.js scopeBadge`: a `.badge.series` pill beside the kind —
  /// `系列` on a series entry, `本次 · 12/6` on one occurrence.
  final String? badge;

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

  /// `base.css .badge.series`: 17px tall, 10px 600, transparent fill with a
  /// hairline border and faint text — quieter than the chip row below.
  Widget _badge(BuildContext context) {
    final ds = context.r9;
    return Container(
      height: 17,
      padding: const EdgeInsets.symmetric(horizontal: 5),
      decoration: BoxDecoration(
        border: Border.all(color: ds.line),
        borderRadius: BorderRadius.circular(3),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(R9Icons.repeat, size: 10, color: ds.faint),
          const SizedBox(width: 3),
          Text(
            badge!,
            style: R9Type.micro.copyWith(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: ds.faint,
            ),
          ),
        ],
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
            child: Row(
              children: [
                _kind(context),
                if (badge != null) ...[
                  // `.dp-head{gap:8px}` plus `.badge.series{margin-left:2px}`.
                  const SizedBox(width: 10),
                  _badge(context),
                ],
              ],
            ),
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
          if (badge != null) ...[
            // `.dp-head{gap:8px}` plus `.badge.series{margin-left:2px}`.
            const SizedBox(width: 10),
            _badge(context),
          ],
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
    final subtasks =
        ref.watch(subtasksProvider(todo.id)).valueOrNull ?? const <Todo>[];
    final plans = allPlans
        .where(
          (row) =>
              row.state == 'active' &&
              (occurrenceId == null || row.occurrenceId == occurrenceId),
        )
        .toList();

    final occurrence = occurrenceId == null
        ? null
        : resolveTodoOccurrence(todo, occurrenceId!);
    final occurrenceState = _stateForOccurrence(states, todo, occurrenceId);
    final skipped = r9InstanceSkipped(occurrenceState);
    final done = occurrenceId != null
        ? r9InstanceCompleted(occurrenceState)
        : r9TodoDone(todo);
    final cancelled = r9TodoCancelled(todo);
    // The occurrence owns its deadline and value type. Falling back to the
    // series' `dueDate`/`dueHasTime` rebuilt a wall clock in the device zone
    // and made DATE instances look timed.
    final due = occurrence != null ? r9OccurrenceDue(occurrence) : todo.dueDate;
    final hasTime = occurrence != null
        ? r9OccurrenceHasTime(occurrence)
        : r9TodoHasTime(todo);
    final overdue = _isOverdue(due, hasTime, today, done || skipped, cancelled);
    final recurring = r9TodoRecurring(todo);
    final shownRule = todo.recurrenceRule ?? todo.rrule;
    // detail.js `scopeThis`: an occurrence is opened from one instance, so the
    // series-owned fields (title, due, priority, tags, attachments, repeat,
    // calendar, notes) are read-only and the plan list shows only this date.
    final scopeThis = occurrenceId != null;
    final occurrenceDay = scopeThis ? l.occurrenceDay(occurrenceId!) : null;
    final occurrenceDate = scopeThis
        ? _occurrenceDateFromId(occurrenceId!)
        : null;
    // detail.js `.dp-sub`: a series entry says 整个系列, an occurrence names its
    // date, a plain to-do prints its deadline; a subtask appends
    // `· 属于「parent」`.
    final subLine = scopeThis
        ? l.detailSubOccurrence(occurrenceDay!)
        : (recurring ? l.detailSubSeries : l.detailSubDay(due));
    final parentId = todo.parentId;
    final parentTitle = parentId == null
        ? null
        : ref.watch(liveTodoProvider(parentId)).valueOrNull?.summary;

    return Column(
      children: [
        _DetailHeader(
          // mobile.js `mobileSubPage`: `待办 · 本次` / `待办 · 系列` on a
          // series, plain `待办` otherwise.
          label: !recurring
              ? l.todo
              : scopeThis
              ? '${l.todo} · ${l.thisOccurrence}'
              : '${l.todo} · ${l.series}',
          kindLabel: l.todo,
          // detail.js scopeBadge: `系列` on a series entry, `本次 · 12/6` on
          // one occurrence; a plain to-do has no badge.
          badge: !recurring
              ? null
              : (scopeThis && occurrenceDate != null
                    ? l.occurrenceBadgeShort(l.monthDayShort(occurrenceDate))
                    : l.seriesShort),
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
              // detail.js `.dp-title`: the title is read-only on an occurrence
              // and carries the `.lockhint` pill `标题属于整个系列`.
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 14),
                      child: InkWell(
                        onTap: scopeThis
                            ? () => _showSnack(
                                context,
                                l.seriesFieldLockedFor(l.titleLabel),
                              )
                            : () => _rename(context, ref, todo.summary),
                        borderRadius: BorderRadius.circular(R9Size.r3),
                        child: Text(
                          todo.summary,
                          style:
                              (mobile
                                      ? R9Type.detailTitleMobile
                                      : R9Type.detailTitle)
                                  .copyWith(
                                    color: done || cancelled
                                        ? ds.faint
                                        : ds.ink,
                                    decoration: done
                                        ? TextDecoration.lineThrough
                                        : null,
                                    decorationColor: ds.faint,
                                  ),
                        ),
                      ),
                    ),
                  ),
                  if (scopeThis)
                    Padding(
                      padding: const EdgeInsets.only(top: 18, left: 8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(color: ds.line),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.lock_outline, size: 9, color: ds.faint),
                            const SizedBox(width: 3),
                            Text(
                              l.seriesTitleLocked,
                              style: R9Type.micro.copyWith(
                                fontSize: 10,
                                color: ds.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              // detail.js `dp-sub{padding:6px 0 0 32px}`: the date indents
              // under the title's text, not under its left edge. On the phone
              // `.dp-sub.padl0` drops the indent (the title has no glyph).
              Padding(
                padding: EdgeInsets.only(top: 6, left: mobile ? 0 : 32),
                child: Text(
                  parentTitle == null
                      ? subLine
                      : '$subLine · ${l.detailSubChild(parentTitle)}',
                  style: R9Type.meta.copyWith(fontSize: 11.5, color: ds.muted),
                ),
              ),
              if (done || cancelled || skipped) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (done)
                      R9Chip(label: l.completedBadge, tone: R9ChipTone.warn),
                    if (skipped) R9Chip(label: l.skippedBadge),
                    if (cancelled) R9Chip(label: l.cancelledBadge),
                  ],
                ),
              ],
              R9SectionHead(label: l.timeSection),
              // detail.js `.scopeline`: the repeat rule lives in the 时间
              // section as a `重复待办` badge + its rule, not as a chip row
              // under the title.
              if (recurring)
                _ScopeLine(
                  badge: l.repeatTodoBadge,
                  text: l.repeatSummary(shownRule),
                ),
              _DetailField(
                label: l.due,
                value: due == null ? l.noDue : l.detailDeadline(due, hasTime),
                icon: R9Icons.deadline,
                // detail.js `dueLine`: a real due date is warm (`.tx-warn`);
                // only an overdue one turns red (`.tx-err`).
                valueColor: due == null
                    ? null
                    : (overdue ? ds.danger : ds.warn),
                mutedValue: due == null,
                // `本次派生` marks a deadline inherited from the series; the
                // `已逾期` tag follows it on a late occurrence.
                valueTag: scopeThis && due != null
                    ? (overdue
                          ? '${l.derivedDueTag} · ${l.overdueSuffix}'
                          : l.derivedDueTag)
                    : null,
                valueTagColor: overdue ? ds.danger : ds.muted,
                onTap: () => _changeDue(context, ref, due, hasTime),
              ),
              _DetailField(
                label: l.planExecution,
                // detail.js: `1 段` on a series; on an occurrence it counts
                // both scopes — `本次 1 段 · 系列共 3 段`.
                value: scopeThis
                    ? (plans.isEmpty
                          ? l.planOccurrenceEmpty(allPlans.length)
                          : l.planOccurrenceField(
                              plans.length,
                              allPlans.length,
                            ))
                    : (plans.isEmpty
                          ? l.unscheduled
                          : l.planSegments(plans.length)),
                icon: R9Icons.plan,
                mutedValue: plans.isEmpty,
                onTap: () => _arrange(context, ref, due: due),
              ),
              _DetailField(
                label: l.repeat,
                value: recurring ? l.repeatSummary(shownRule) : l.repeatNever,
                icon: R9Icons.repeat,
                mutedValue: !recurring,
                onTap: scopeThis
                    ? () =>
                          _showSnack(context, l.seriesFieldLockedFor(l.repeat))
                    : () => _edit(context, ref),
              ),
              _DetailField(
                label: l.reminders,
                value: reminders.isEmpty
                    ? l.noReminders
                    : _reminderLine(l, reminders, today),
                icon: R9Icons.reminder,
                mutedValue: reminders.isEmpty,
                onTap: scopeThis
                    ? () => _showSnack(
                        context,
                        l.seriesFieldLockedFor(l.reminders),
                      )
                    : () => _edit(context, ref),
              ),
              R9SectionHead(label: l.organizer),
              _DetailField(
                label: l.calendar,
                value: _calendarName(calendars, todo.calendarId, l),
                icon: Icons.folder_outlined,
                onTap: scopeThis
                    ? () => _showSnack(
                        context,
                        l.seriesFieldLockedFor(l.calendar),
                      )
                    : () => _pickCalendar(context, ref),
              ),
              // SPEC §11.3: all four priority levels are direct controls, never
              // a chevron that opens a sheet which only looks clickable.
              // detail.js draws this as a `.field` row — `I('alert', 12)
              // 优先级` at the left, `.fv.prio-inline` (26px segments, 10px
              // padding) right-aligned — with the field's bottom hairline.
              // On an occurrence the segments are disabled (`scopeThis`).
              Container(
                constraints: BoxConstraints(
                  minHeight:
                      MediaQuery.sizeOf(context).width <
                          R9Size.desktopBreakpoint
                      ? 52
                      : 48,
                ),
                padding: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: ds.lineSoft)),
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final label = Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // The priority field leads with the shared flag, the
                        // same glyph a row and the composer use.
                        Icon(R9Icons.priority, size: 12, color: ds.faint),
                        const SizedBox(width: 6),
                        Text(
                          l.priority,
                          style: R9Type.fieldLabel.copyWith(color: ds.muted),
                        ),
                      ],
                    );
                    final segmented = R9Segmented<int>(
                      value: todo.priority,
                      inline: true,
                      disabled: scopeThis,
                      onChanged: (value) => _setPriority(context, ref, value),
                      options: [
                        R9SegmentedOption(0, l.priorityNone),
                        R9SegmentedOption(
                          1,
                          l.priorityLow,
                          tone: (c) => r9PriorityTone(c, 1),
                        ),
                        R9SegmentedOption(
                          2,
                          l.priorityMedium,
                          tone: (c) => r9PriorityTone(c, 2),
                        ),
                        R9SegmentedOption(
                          3,
                          l.priorityHigh,
                          tone: (c) => r9PriorityTone(c, 3),
                        ),
                      ],
                    );
                    // A narrow phone pane cannot fit the label and four
                    // segments on one line; it stacks them, left-aligned.
                    if (mobile && constraints.maxWidth < 330) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            label,
                            const SizedBox(height: 6),
                            segmented,
                          ],
                        ),
                      );
                    }
                    return Row(
                      children: [
                        label,
                        const SizedBox(width: 14),
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerRight,
                            // A 400px pane with wide labels (English, or the
                            // square-glyph test font) can outgrow the row;
                            // scaling the track down keeps the prototype's
                            // inline anatomy instead of overflowing.
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerRight,
                              child: segmented,
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              R9SectionHead(
                label: l.tags,
                topPadding: 10,
                action: R9TextAction(
                  label: l.tagHeadAction(tags.isNotEmpty),
                  onPressed: scopeThis
                      ? () =>
                            _showSnack(context, l.seriesFieldLockedFor(l.tags))
                      : () => _editTags(context, ref, tags),
                ),
              ),
              _TagsRow(
                tags: tags,
                l: l,
                mobile: mobile,
                onRemove: scopeThis
                    ? null
                    : (tag) => _removeTag(context, ref, tag),
              ),
              // The prototype lists every plan segment with its own cancel;
              // a count alone left users unable to release a slot they no
              // longer meant to hold. Its head action is a bare text link:
              // `新增` once a block exists, `+ 安排时间` while the list is empty.
              R9SectionHead(
                label: l.planExecution,
                // detail.js `.section-h .ct` on an occurrence: `仅 12/6 这一次`.
                count: scopeThis && occurrenceDate != null
                    ? l.planHeadOccurrence(l.monthDayShort(occurrenceDate))
                    : null,
                action: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // 建议时间 is a product addition (the prototype has no free
                    // slot search); it stays a quiet text link beside 新增.
                    R9TextAction(
                      label: l.suggestTimes,
                      onPressed: () => _suggestPlan(context, ref),
                    ),
                    const SizedBox(width: 16),
                    R9TextAction(
                      label: l.planHeadAction(plans.isNotEmpty),
                      onPressed: () => _arrange(context, ref, due: due),
                    ),
                  ],
                ),
              ),
              _PlansSection(
                plans: plans,
                l: l,
                emptyHint: scopeThis ? l.noPlansThisOccurrence : null,
                onEdit: (plan) => _reschedulePlan(context, ref, plan),
                onCancel: (plan) => _cancelPlan(context, ref, plan),
              ),
              // detail.js order: 计划执行 → 内容 → 子任务 → 附件.
              R9SectionHead(
                label: l.content,
                // detail.js `.section-h .ct` on an occurrence: `整个系列`.
                count: scopeThis ? l.seriesContentCount : null,
              ),
              _NotesBox(
                notes: todo.description,
                placeholder: l.notesHint,
                enabled: occurrenceId == null,
                onTap: () => _editNotes(context, ref, todo.description),
              ),
              // Subtasks are real to-dos with a parent; the prototype draws
              // them below 内容 with the count in the head (`.section-h .ct`)
              // and a bare text action.
              R9SectionHead(
                label: l.subtasks,
                // detail.js `.section-h .ct`: `0/1` beside the head, not a
                // separate progress line above the rows.
                count: subtasks.isEmpty
                    ? null
                    : l.subtaskHeadCount(
                        subtasks.where(r9TodoDone).length,
                        subtasks.length,
                      ),
                action: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (ref.watch(aiConfigProvider).valueOrNull != null) ...[
                      R9TextAction(
                        label: l.aiBreakdown,
                        onPressed: () => _aiBreakdown(context, ref),
                      ),
                      const SizedBox(width: 10),
                    ],
                    R9TextAction(
                      label: l.addSubtask,
                      onPressed: () => _addSubtask(context, ref, todo),
                    ),
                  ],
                ),
              ),
              _SubtasksSection(parent: todo, l: l, calendars: calendars),
              R9SectionHead(
                label: l.attachments,
                action: R9TextAction(
                  label: l.attachHeadAction,
                  icon: Icons.add,
                  onPressed: scopeThis
                      ? () => _showSnack(
                          context,
                          l.seriesFieldLockedFor(l.attachments),
                        )
                      : () => _addAttachment(context, ref),
                ),
              ),
              _AttachmentSection(
                attachments: attachments,
                l: l,
                onOpen: (attachment) =>
                    openR9Attachment(context, ref, attachment),
                onRemove: scopeThis
                    ? null
                    : (attachment) =>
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
        // detail.js keeps the scope note outside `.dp-body`, between the
        // scroll area and `.dp-foot`: a pinned `.dp-note` strip, so the scope
        // reminder stays visible no matter how far the body is scrolled. Only
        // the occurrence carries one — the series entry's own fields already
        // say what they are.
        if (occurrenceId != null)
          _DetailNoteBar(
            text: l.thisOccurrenceCompletionNote,
            action: l.switchToSeries,
            onAction: () =>
                ref.read(r9WorkspaceProvider.notifier).openTodo(todo.id),
          ),
        _TodoDetailFooter(
          done: done,
          mobile: mobile,
          // detail.js U122: the series entry has no single completion state —
          // its primary is a neutral 选择实例 that then acts on the chosen
          // occurrence; only a concrete occurrence shows 完成 / 取消完成.
          seriesEntry: recurring && occurrenceId == null,
          onToggle: () => _toggle(context, ref, done),
          onPickOccurrence: () => _pickOccurrenceToComplete(context, ref),
          onArrange: () => _arrange(context, ref, due: due),
          onEdit: () => _edit(context, ref),
          onTrash: () => _delete(context, ref),
          isOccurrence: occurrenceId != null,
          recurring: recurring,
          onSkipOccurrence: occurrenceId == null
              ? null
              : () => _skipOccurrence(context, ref, occurrenceId!),
          onViewSeries: occurrenceId == null
              ? null
              : () => ref.read(r9WorkspaceProvider.notifier).openTodo(todo.id),
          // detail.js `.dp-foot .scope` uses the short day: `完成只作用于 12/6`.
          scopeNote: occurrenceId == null || occurrenceDate == null
              ? null
              : l.completionOnlyThis(l.monthDayShort(occurrenceDate)),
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

  /// detail.js `pickOccurrence(..., mode: 'complete')`: the series footer's
  /// 选择实例 asks which date to complete, then completes exactly that one.
  Future<void> _pickOccurrenceToComplete(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final selected = await showR9OccurrencePicker(context, ref, todo: todo);
    if (selected == null || !context.mounted) return;
    await toggleTodoCompletion(
      context,
      ref,
      todo: todo,
      completed: true,
      occurrenceId: selected.occurrenceId,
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
    // A series entry has no single deadline; choose the occurrence first so
    // the suggestion is computed against the instance the user means, and so
    // the write below does not ask the same question again.
    var targetOccurrence = occurrenceId;
    ProjectedTaskInstance? pickedInstance;
    if (r9TodoRecurring(todo) && targetOccurrence == null) {
      pickedInstance = await showR9OccurrencePicker(context, ref, todo: todo);
      if (pickedInstance == null || !context.mounted) return;
      targetOccurrence = pickedInstance.occurrenceId;
    }
    final resolved =
        pickedInstance?.occurrence ??
        (targetOccurrence == null
            ? null
            : resolveTodoOccurrence(todo, targetOccurrence));
    final due = resolved != null ? r9OccurrenceDue(resolved) : todo.dueDate;
    final hasTime = resolved != null
        ? r9OccurrenceHasTime(resolved)
        : r9TodoHasTime(todo);
    // The search stops at the deadline: a free slot after "must be done by"
    // is not a useful suggestion. An already-past deadline falls back to the
    // ordinary planning week rather than an empty range.
    var rangeEnd = now.add(const Duration(days: 7));
    if (due != null && due.isAfter(now)) {
      final deadlineEnd = hasTime ? due : due.add(const Duration(days: 1));
      if (deadlineEnd.isBefore(rangeEnd)) rangeEnd = deadlineEnd;
    }
    final List<Map<String, dynamic>> slots;
    try {
      slots = await ref.read(suggestTimeSlotsProvider)(
        taskDescription: todo.summary,
        rangeStart: now,
        rangeEnd: rangeEnd,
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
                                  Icon(R9Icons.plan, size: 14, color: ds.muted),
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
    final occurrence = targetOccurrence;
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
    final selected = <int>{for (var i = 0; i < cleaned.length; i++) i};
    final confirmed = await showR9Sheet<bool>(
      context,
      desktopDialog: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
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
                        for (var i = 0; i < cleaned.length; i++)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                            child: Row(
                              children: [
                                R9Check(
                                  done: selected.contains(i),
                                  semanticLabel: cleaned[i],
                                  onTap: () => setSheetState(() {
                                    if (!selected.remove(i)) selected.add(i);
                                  }),
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    cleaned[i],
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
                        onPressed: selected.isEmpty
                            ? null
                            : () => Navigator.of(sheetContext).pop(true),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        );
      },
    );
    if (confirmed != true || !context.mounted) return;
    final chosen = [
      for (var i = 0; i < cleaned.length; i++)
        if (selected.contains(i)) cleaned[i],
    ];
    if (chosen.isEmpty) return;
    try {
      // One transaction for the whole breakdown: an interrupted write must
      // not leave half of the suggested subtasks behind.
      final db = ref.read(databaseProvider);
      await RecordScope.run(db, (tx) async {
        for (final title in chosen) {
          await ref.read(createTodoProvider)(
            calendarId: todo.calendarId,
            summary: title,
            priority: 0,
            status: 'NEEDS-ACTION',
            parentId: todo.id,
          );
        }
      });
      if (!context.mounted) return;
      _showSnack(context, l.breakdownAdded(chosen.length));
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
    final restore = ref.read(restoreTaskAllocationProvider);
    try {
      await ref.read(cancelTaskAllocationProvider)(plan.id);
      if (!context.mounted) return;
      // Undo restores the same row — id, sync identity and occurrence — not
      // a look-alike block with a fresh id.
      _showUndoSnack(
        context,
        l.planCancelled,
        l.undo,
        () => unawaited(restore(plan.id)),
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

  /// On an occurrence, the destructive action settles that instance only.
  /// The series row, its rule and every other date are untouched.
  Future<void> _skipOccurrence(
    BuildContext context,
    WidgetRef ref,
    String occurrenceId,
  ) async {
    final l = R9EditorStrings.of(context);
    final skip = ref.read(skipTodoInstanceProvider);
    try {
      await skip(todoId: todo.id, occurrenceId: occurrenceId, skipped: true);
      if (!context.mounted) return;
      ref.read(r9WorkspaceProvider.notifier).closeDetail();
      _showUndoSnack(
        context,
        l.skippedThisOccurrence(todo.summary),
        l.undo,
        () => unawaited(
          skip(todoId: todo.id, occurrenceId: occurrenceId, skipped: false),
        ),
      );
    } catch (error) {
      debugPrint('r9 detail: skip occurrence failed: $error');
      if (context.mounted) _showSnack(context, l.actionFailed);
    }
  }

  Future<void> _removeTag(BuildContext context, WidgetRef ref, Tag tag) async {
    final l = R9EditorStrings.of(context);
    if (occurrenceId != null) {
      _showSnack(context, l.seriesFieldLocked);
      return;
    }
    final addTag = ref.read(addTagToTodoProvider);
    try {
      await ref.read(removeTagFromTodoProvider)(todoId: todo.id, tagId: tag.id);
      if (!context.mounted) return;
      _showUndoSnack(
        context,
        l.tagRemoved,
        l.undo,
        () => unawaited(addTag(todoId: todo.id, tagId: tag.id)),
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
    required this.onPickOccurrence,
    required this.onArrange,
    required this.onEdit,
    required this.onTrash,
    required this.onViewSeries,
    required this.strings,
    this.isOccurrence = false,
    this.recurring = false,
    this.onSkipOccurrence,
    this.seriesEntry = false,
    this.scopeNote,
  });

  final bool done;
  final bool mobile;

  /// True on a concrete occurrence: the destructive action settles that
  /// instance ("skip") while the series-delete label names the whole series.
  final bool isOccurrence;
  final bool recurring;
  final VoidCallback? onSkipOccurrence;

  /// True on a recurring series opened from its list entry: the primary asks
  /// which instance to complete instead of claiming a series-wide state.
  final bool seriesEntry;
  final VoidCallback onToggle;
  final VoidCallback onPickOccurrence;
  final VoidCallback onArrange;
  final VoidCallback onEdit;
  final VoidCallback onTrash;
  final VoidCallback? onViewSeries;
  final R9EditorStrings strings;

  /// detail.js `.dp-foot .scope`: on an occurrence, `完成只作用于 12/7`.
  final String? scopeNote;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    // `.m-scroll>.dp-foot .btn` is 44px on the phone; `.dp-foot .btn` stays
    // 32px on desktop. The prototype's 完成 / 取消完成 is a plain label (the
    // footer already says what the primary does — no check glyph).
    final height = mobile ? 44.0 : 32.0;
    final primary = R9Button(
      // detail.js U122: a series entry's primary is a neutral
      // `选择实例`, not a 完成 that cannot apply to the whole series.
      label: seriesEntry
          ? strings.chooseOccurrence
          : (done ? strings.markIncomplete : strings.markComplete),
      variant: R9ButtonVariant.primary,
      height: height,
      onPressed: seriesEntry ? onPickOccurrence : onToggle,
    );
    final arrange = R9Button(
      label: strings.arrange,
      icon: R9Icons.plan,
      height: height,
      onPressed: onArrange,
    );
    final menu = PopupMenuButton<String>(
      tooltip: strings.moreActions,
      icon: Icon(Icons.more_horiz, size: 18, color: ds.muted),
      onSelected: (value) {
        switch (value) {
          case 'series':
            onViewSeries?.call();
          case 'skip':
            onSkipOccurrence?.call();
          case 'edit':
            onEdit();
          case 'trash':
            onTrash();
        }
      },
      itemBuilder: (context) => [
        if (onViewSeries != null)
          PopupMenuItem(value: 'series', child: Text(strings.viewSeries)),
        if (isOccurrence)
          PopupMenuItem(value: 'skip', child: Text(strings.skipThisOccurrence)),
        PopupMenuItem(value: 'edit', child: Text(strings.edit)),
        PopupMenuItem(
          value: 'trash',
          child: Text(
            // An occurrence's trash action can only mean the whole series;
            // say so instead of letting "Move to trash" imply this date.
            recurring ? strings.deleteSeries : strings.moveToTrash,
          ),
        ),
      ],
    );
    final scope = scopeNote == null
        ? null
        : Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            decoration: BoxDecoration(
              color: ds.surface,
              border: Border.all(color: ds.line),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              scopeNote!,
              style: R9Type.micro.copyWith(fontSize: 10.5, color: ds.muted),
            ),
          );
    // The action pair is scaled down only when it genuinely cannot fit. The
    // frozen prototype's Chinese labels fit the 400px pane, but English
    // ("Choose occurrence", "Arrange") can outgrow it; a FittedBox keeps the
    // buttons on one row instead of letting the RenderFlex overflow.
    final actions = Align(
      alignment: Alignment.centerLeft,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [primary, const SizedBox(width: 8), arrange],
        ),
      ),
    );

    return Container(
      padding: EdgeInsets.fromLTRB(16, 10, 12, mobile ? 12 : 10),
      decoration: BoxDecoration(
        color: ds.bg,
        border: Border(top: BorderSide(color: ds.line)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // English labels are wider than the frozen Chinese prototype. In a
          // 400px pane the scope pill squeezed the buttons into overflow, so
          // the pill moves to its own line while the actions keep the row.
          if (scope == null || constraints.maxWidth >= 420) {
            return Row(
              children: [
                Expanded(child: actions),
                if (scope != null) ...[scope, const SizedBox(width: 4)],
                menu,
              ],
            );
          }
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(alignment: Alignment.centerRight, child: scope),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(child: actions),
                  menu,
                ],
              ),
            ],
          );
        },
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
    this.scopeNote,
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

  /// detail.js `.dp-foot .scope`: the instance's real span, always shown —
  /// `12 月 6 日 – 12 月 9 日 · 全天`.
  final String? scopeNote;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    final changeTime = R9Button(
      label: strings.changeTime,
      icon: R9Icons.event,
      // `.m-scroll>.dp-foot .btn` lifts the phone action to 44px.
      height: mobile ? 44 : null,
      onPressed: onChangeTime,
    );
    final deleteOccurrence = isOccurrence && onDeleteOccurrence != null
        ? R9Button(
            label: strings.deleteThisOccurrence,
            height: mobile ? 44 : null,
            onPressed: onDeleteOccurrence,
          )
        : null;
    final menu = PopupMenuButton<String>(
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
          child: Text(recurring ? strings.deleteSeries : strings.moveToTrash),
        ),
      ],
    );
    final scope = scopeNote == null
        ? null
        : Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            decoration: BoxDecoration(
              color: ds.surface,
              border: Border.all(color: ds.line),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              scopeNote!,
              style: R9Type.micro.copyWith(fontSize: 10.5, color: ds.muted),
            ),
          );
    final actions = <Widget>[
      // detail.js keeps 改时间 in the footer on an occurrence but disables
      // it — time belongs to the series.
      changeTime,
      if (deleteOccurrence != null) ...[
        const SizedBox(width: 8),
        deleteOccurrence,
      ],
    ];

    return Container(
      padding: EdgeInsets.fromLTRB(16, 10, 12, mobile ? 12 : 10),
      decoration: BoxDecoration(
        color: ds.bg,
        border: Border(top: BorderSide(color: ds.line)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (scope == null || constraints.maxWidth >= 420) {
            return Row(
              children: [
                ...actions,
                const Spacer(),
                if (scope != null) ...[scope, const SizedBox(width: 4)],
                menu,
              ],
            );
          }
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(alignment: Alignment.centerRight, child: scope),
              const SizedBox(height: 6),
              Row(children: [...actions, const Spacer(), menu]),
            ],
          );
        },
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
          label: !recurring
              ? l.event
              : isOccurrence
              ? '${l.event} · ${l.thisOccurrence}'
              : '${l.event} · ${l.series}',
          kindLabel: l.event,
          // detail.js scopeBadge: `系列` on the series entry, `本次 · 12/6` on
          // one occurrence.
          badge: !recurring
              ? null
              : (isOccurrence
                    ? l.occurrenceBadgeShort(l.monthDayShort(start))
                    : l.seriesShort),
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
              // detail.js `.dp-title{padding-top:14px}`: the event title sits
              // on its own line, led by a 9px calendar-colour dot (the
              // prototype paints `.dp-title textarea` without a dot, but the
              // event needs its calendar identity at the top; the dot is the
              // same `.sw` mark the calendar row uses).
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 9),
                      child: R9Dot(color: color, size: 9),
                    ),
                    const SizedBox(width: 9),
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
                    // detail.js `.lockhint` on an occurrence: `本次只读`.
                    if (isOccurrence)
                      Padding(
                        padding: const EdgeInsets.only(top: 18, left: 8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            border: Border.all(color: ds.line),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.lock_outline,
                                size: 9,
                                color: ds.faint,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                l.occurrenceReadOnly,
                                style: R9Type.micro.copyWith(
                                  fontSize: 10,
                                  color: ds.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              // `.dp-sub`: the relative day and duration — `今天 · 1 小时 30
              // 分钟`; indented 32px on desktop (`.padl0` drops it on the
              // phone). The prototype has no chip row here: the series state
              // lives in the head badge and the 时间 section's scopeline, and
              // calendar / all-day / location each have their own field.
              Padding(
                padding: EdgeInsets.only(top: 6, left: mobile ? 0 : 32),
                child: Text(
                  l.detailSubEvent(
                    start,
                    today,
                    event.isAllDay ? l.allDay : r9DurationText(start, end),
                  ),
                  style: R9Type.meta.copyWith(fontSize: 11.5, color: ds.muted),
                ),
              ),
              R9SectionHead(label: l.timeSection),
              // detail.js `.scopeline`: the repeat rule leads 时间, and an
              // occurrence adds `本次日期 12 月 6 日` after it.
              if (recurring)
                _ScopeLine(
                  badge: l.repeatSummary(event.rrule),
                  text: isOccurrence
                      ? l.occurrenceDateLine(l.monthDay(start))
                      : null,
                ),
              // SPEC §12.4: the same Event Time Picker used by the composer —
              // never a Material DatePicker followed by a second TimePicker.
              // detail.js disables both fields on an occurrence: time belongs
              // to the series.
              _DetailField(
                label: l.start,
                value: event.isAllDay
                    ? l.monthDay(start)
                    : '${l.monthDay(start)} ${l.clock(start)}',
                icon: R9Icons.event,
                onTap: isOccurrence
                    ? () => _showSnack(context, l.seriesFieldLocked)
                    : () => _changeTime(context, ref),
              ),
              _DetailField(
                label: l.end,
                value: event.isAllDay
                    ? l.monthDay(end)
                    : '${l.monthDay(end)} ${l.clock(end)}',
                icon: R9Icons.event,
                onTap: isOccurrence
                    ? () => _showSnack(context, l.seriesFieldLocked)
                    : () => _changeTime(context, ref),
              ),
              // detail.js `.field` with `I('sun', 12) 全天` and a `.sw`
              // switch at the right edge — the same 48px row as the fields
              // above it, not a separate padded block.
              Container(
                constraints: BoxConstraints(
                  minHeight:
                      MediaQuery.sizeOf(context).width <
                          R9Size.desktopBreakpoint
                      ? 52
                      : 48,
                ),
                padding: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: ds.lineSoft)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.wb_sunny_outlined, size: 12, color: ds.faint),
                    const SizedBox(width: 6),
                    Text(
                      l.allDay,
                      style: R9Type.fieldLabel.copyWith(color: ds.muted),
                    ),
                    const Spacer(),
                    R9Switch(
                      value: event.isAllDay,
                      onChanged: isOccurrence
                          ? (_) => _showSnack(context, l.seriesFieldLocked)
                          : (value) => _setAllDay(context, ref, value),
                    ),
                  ],
                ),
              ),
              _DetailField(
                label: l.repeat,
                value: recurring ? l.repeatSummary(event.rrule) : l.repeatNever,
                icon: R9Icons.repeat,
                mutedValue: !recurring,
                onTap: isOccurrence
                    ? () => _showSnack(context, l.seriesFieldLocked)
                    : () => _edit(context, ref),
              ),
              _DetailField(
                label: l.reminders,
                value: reminders.isEmpty
                    ? l.noReminders
                    : _reminderLine(l, reminders, today),
                icon: R9Icons.reminder,
                mutedValue: reminders.isEmpty,
                // detail.js keeps the reminder editor reachable on an occurrence
                // (reminders hang on the series; the editor states that).
                onTap: () => _edit(context, ref),
              ),
              R9SectionHead(label: l.organizer),
              _DetailField(
                label: l.calendar,
                value: _calendarName(calendars, event.calendarId, l),
                icon: Icons.folder_outlined,
                onTap: isOccurrence ? null : () => _pickCalendar(context, ref),
              ),
              _DetailField(
                label: l.location,
                value: event.location == null || event.location!.isEmpty
                    ? l.noLocation
                    : event.location!,
                icon: Icons.place_outlined,
                mutedValue: event.location == null || event.location!.isEmpty,
                onTap: isOccurrence
                    ? () => _showSnack(context, l.seriesFieldLocked)
                    : () => _editLocation(context, ref, event.location),
              ),
              R9SectionHead(
                label: l.tags,
                topPadding: 10,
                action: R9TextAction(
                  label: l.tagHeadAction(tags.isNotEmpty),
                  onPressed: isOccurrence
                      ? () => _showSnack(context, l.seriesFieldLocked)
                      : () => _editTags(context, ref, tags),
                ),
              ),
              _TagsRow(
                tags: tags,
                l: l,
                mobile: mobile,
                onRemove: isOccurrence
                    ? null
                    : (tag) => _removeTag(context, ref, tag),
              ),
              R9SectionHead(label: l.content),
              _NotesBox(
                notes: event.description,
                placeholder: l.notesHint,
                enabled: !isOccurrence,
                onTap: () => isOccurrence
                    ? _showSnack(context, l.seriesFieldLocked)
                    : _editNotes(context, ref, event.description),
              ),
              R9SectionHead(
                label: l.attachments,
                action: R9TextAction(
                  label: l.attachHeadAction,
                  icon: Icons.add,
                  onPressed: isOccurrence
                      ? () => _showSnack(context, l.seriesFieldLocked)
                      : () => _edit(context, ref),
                ),
              ),
              _AttachmentSection(
                attachments: attachments,
                l: l,
                onOpen: (attachment) =>
                    openR9Attachment(context, ref, attachment),
                onRemove: isOccurrence
                    ? null
                    : (attachment) =>
                          _removeAttachment(context, ref, attachment),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
        // detail.js `note + foot`: the series/occurrence note is a pinned
        // `.dp-note` strip above the footer, not part of the scrolling body.
        // Its link toggles scope (`data-series`), remembering the instance
        // last viewed so 回到本次 lands on the same date.
        if (isOccurrence)
          _DetailNoteBar(
            text: l.eventOccurrenceNote,
            // detail.js: both event notes use the warm `.dp-note` strip
            // (only the todo occurrence note is `.info`).
            tone: _DetailNoteTone.warn,
            action: l.switchToSeriesSettings,
            onAction: () => ref
                .read(r9WorkspaceProvider.notifier)
                .toggleEventSeries(event.drifId),
          )
        else if (recurring)
          _DetailNoteBar(
            text: l.eventSeriesNote,
            tone: _DetailNoteTone.warn,
            action: l.backToOccurrence,
            onAction: () => ref
                .read(r9WorkspaceProvider.notifier)
                .toggleEventSeries(event.drifId, fallbackOccurrence: start),
          ),
        _EventDetailFooter(
          mobile: mobile,
          recurring: recurring,
          isOccurrence: isOccurrence,
          // detail.js `.dp-foot .scope`: the instance's real span, always
          // visible — `12 月 6 日 – 12 月 9 日 · 全天`.
          scopeNote: l.eventFootScope(start, end, event.isAllDay),
          onChangeTime: isOccurrence ? null : () => _changeTime(context, ref),
          onDeleteOccurrence: isOccurrence
              ? () => _deleteOccurrence(context, ref, start)
              : null,
          onDeleteSeries: () => _deleteSeries(context, ref),
          onEditMore: () => _edit(context, ref),
          onViewSeries: isOccurrence
              ? () => ref
                    .read(r9WorkspaceProvider.notifier)
                    .toggleEventSeries(event.drifId)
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
      EventsCompanion(location: Value(location.isEmpty ? null : location)),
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
    await _writeEvent(context, ref, EventsCompanion(calendarId: Value(picked)));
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
        await ref.read(addTagToEventProvider)(eventId: event.drifId, tagId: id);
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
    final addTag = ref.read(addTagToEventProvider);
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
        () => unawaited(addTag(eventId: event.drifId, tagId: tag.id)),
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
    final exclude = ref.read(excludeEventOccurrenceProvider);
    try {
      await exclude(id: event.drifId, occurrenceStart: start);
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
    this.valueTag,
    this.valueTagColor,
  });

  final String label;
  final String value;
  final IconData? icon;
  final VoidCallback? onTap;
  final Color? valueColor;
  final bool mutedValue;
  final String? valueTag;
  final Color? valueTagColor;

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
      valueTag: valueTag,
      valueTagColor: valueTagColor,
      // `.m-scroll>.dp-body .field{min-height:52px}`.
      minHeight: MediaQuery.sizeOf(context).width < R9Size.desktopBreakpoint
          ? 52
          : 48,
      trailing: onTap == null
          ? null
          : Icon(Icons.chevron_right, size: 14, color: ds.faint),
    );
  }
}

/// `base.css .scopeline`: `display:flex; align-items:center; gap:8px;
/// margin:4px 0 10px; font-size:11.5px; color:var(--muted)` — the series
/// repeat rule under 时间, led by the same quiet `.badge.series` pill the head
/// uses, not by a chip row under the title.
class _ScopeLine extends StatelessWidget {
  const _ScopeLine({required this.badge, this.text});

  final String badge;
  final String? text;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 10),
      child: Wrap(
        spacing: 8,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Container(
            height: 17,
            padding: const EdgeInsets.symmetric(horizontal: 5),
            decoration: BoxDecoration(
              border: Border.all(color: ds.line),
              borderRadius: BorderRadius.circular(3),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(R9Icons.repeat, size: 10, color: ds.faint),
                const SizedBox(width: 3),
                Text(
                  badge,
                  style: R9Type.micro.copyWith(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: ds.faint,
                  ),
                ),
              ],
            ),
          ),
          if (text != null)
            Text(
              text!,
              style: R9Type.meta.copyWith(fontSize: 11.5, color: ds.muted),
            ),
        ],
      ),
    );
  }
}

/// detail.js `.dp-note`: a pinned strip between the scrolling body and the
/// footer. `flex:none; padding:9px 16px; border-top:1px solid var(--border);
/// font-size:11.5px; line-height:1.5`; the series variant uses the warm
/// `--warn-soft` / `--warn` pair, the occurrence variant `.info` uses
/// `--surf2` / `--muted`. The optional `linkbtn` switches scope.
enum _DetailNoteTone { warn, info }

class _DetailNoteBar extends StatelessWidget {
  const _DetailNoteBar({
    required this.text,
    this.tone = _DetailNoteTone.info,
    this.action,
    this.onAction,
  });

  final String text;
  final _DetailNoteTone tone;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    final warn = tone == _DetailNoteTone.warn;
    final color = warn ? ds.warn : ds.muted;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
      decoration: BoxDecoration(
        color: warn ? ds.warnSoft : ds.surface2,
        border: Border(top: BorderSide(color: ds.line)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Icon(R9Icons.repeat, size: 11, color: color),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: text),
                  if (action != null && onAction != null)
                    WidgetSpan(
                      alignment: PlaceholderAlignment.baseline,
                      baseline: TextBaseline.alphabetic,
                      child: Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: InkWell(
                          onTap: onAction,
                          borderRadius: BorderRadius.circular(R9Size.r3),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Text(
                              action!,
                              style: R9Type.meta.copyWith(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: ds.primary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              style: R9Type.meta.copyWith(
                fontSize: 11.5,
                color: color,
                height: 1.5,
              ),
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

/// detail.js `.tagrow`: a bare wrap of chips, with no head of its own — the
/// 标签 `.section-h` (label + 编辑 text action) is drawn by the body above it.
/// On the phone `.m-scroll .chip` lifts the chips to 32px.
class _TagsRow extends StatelessWidget {
  const _TagsRow({
    required this.tags,
    required this.l,
    required this.mobile,
    this.onRemove,
  });

  final List<Tag> tags;
  final R9EditorStrings l;
  final bool mobile;

  /// Null on a series occurrence: the chip still renders, but its `×` is
  /// disabled — tags belong to the whole series (`detail.js scopeThis`).
  final ValueChanged<Tag>? onRemove;

  @override
  Widget build(BuildContext context) {
    if (tags.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: 4),
        child: _EmptyHint(l.noTags),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 2),
      child: Wrap(
        spacing: 5,
        runSpacing: 5,
        children: [
          for (final tag in tags)
            R9Chip(
              label: tag.name,
              large: mobile,
              leading: R9Dot(color: r9ColorFromHex(tag.color), size: 6),
              onRemove: onRemove == null ? null : () => onRemove!(tag),
            ),
        ],
      ),
    );
  }
}

class _AttachmentSection extends StatelessWidget {
  const _AttachmentSection({
    required this.attachments,
    required this.l,
    required this.onOpen,
    this.onRemove,
  });

  final List<Attachment> attachments;
  final R9EditorStrings l;
  final ValueChanged<Attachment> onOpen;

  /// Null on a series occurrence: attachments belong to the whole series, so
  /// the row keeps 打开 but loses its trash button (`detail.js readOnlyThis`).
  final ValueChanged<Attachment>? onRemove;

  @override
  Widget build(BuildContext context) {
    if (attachments.isEmpty) return _EmptyHint(l.noAttachments);
    final ds = context.r9;
    final mobile = MediaQuery.sizeOf(context).width < R9Size.desktopBreakpoint;
    // `.att` pads 9px vertically; `.m-scroll .att` lifts that to 12 and the
    // icon buttons to 40px.
    final actionSize = mobile ? 40.0 : 32.0;
    return Column(
      children: [
        for (final attachment in attachments)
          Container(
            constraints: BoxConstraints(minHeight: mobile ? 56 : 50),
            padding: EdgeInsets.symmetric(vertical: mobile ? 12 : 9),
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
                  size: actionSize,
                  tooltip: l.openAttachment,
                  onPressed: () => onOpen(attachment),
                ),
                if (onRemove != null)
                  R9IconButton(
                    icon: Icons.delete_outline,
                    iconSize: 15,
                    size: actionSize,
                    tooltip: l.removeAttachment,
                    onPressed: () => onRemove!(attachment),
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

/// Reads the nominal day (and clock, when the id carries one) out of a
/// canonical occurrence id: `v2:DATE:2026-12-06`,
/// `v1:DT:2026-12-06T21:00:00@Asia/Shanghai`, or the legacy
/// `v1:DATE:2026-12-06@Asia/Shanghai`. Returns null for anything malformed so
/// callers fall back to the series values instead of printing a raw id.
DateTime? _occurrenceDateFromId(String occurrenceId) {
  final match = RegExp(
    r'^v[12]:(?:DATE:|DT:)(\d{4}-\d{2}-\d{2})(?:T(\d{2}):(\d{2}):(\d{2}))?',
  ).firstMatch(occurrenceId);
  if (match == null) return null;
  final day = DateTime.tryParse(match.group(1)!);
  if (day == null) return null;
  final hour = int.tryParse(match.group(2) ?? '') ?? 0;
  final minute = int.tryParse(match.group(3) ?? '') ?? 0;
  return DateTime(day.year, day.month, day.day, hour, minute);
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
    ..showR9SnackBar(SnackBar(content: Text(message)));
}

void _showUndoSnack(
  BuildContext context,
  String message,
  String undoLabel,
  VoidCallback onUndo,
) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showR9SnackBar(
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
        ..showR9SnackBar(SnackBar(content: Text(l.subtaskAdded(trimmed))));
    }
  } catch (error) {
    debugPrint('r9 detail: create subtask failed: $error');
    if (context.mounted) {
      ScaffoldMessenger.maybeOf(context)
        ?..hideCurrentSnackBar()
        ..showR9SnackBar(SnackBar(content: Text(l.saveFailed)));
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
        ..showR9SnackBar(SnackBar(content: Text(l.saveFailed)));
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
    this.emptyHint,
  });

  final List<TaskAllocation> plans;
  final R9EditorStrings l;
  final ValueChanged<TaskAllocation> onEdit;
  final ValueChanged<TaskAllocation> onCancel;

  /// detail.js gives an occurrence with no block of its own its own copy.
  final String? emptyHint;

  @override
  Widget build(BuildContext context) {
    if (plans.isEmpty) return _EmptyHint(emptyHint ?? l.noPlans);
    final ds = context.r9;
    final ordered = [...plans]..sort((a, b) => a.startAt.compareTo(b.startAt));
    // `.m-scroll .alloc-row` lifts the row to 52px on the phone.
    final mobile = MediaQuery.sizeOf(context).width < R9Size.desktopBreakpoint;
    return Container(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: ds.lineSoft)),
      ),
      child: Column(
        children: [
          for (final plan in ordered)
            Builder(
              builder: (context) {
                final start = plan.startAt.toLocal();
                final end = plan.endAt.toLocal();
                final crossesDay = !r9SameDay(start, end);
                // detail.js `.alloc-row`: a two-line block — the date in 12px
                // semibold above the clock range in 10.5px muted — with the
                // duration and a cancel at the right edge. `.alloc-list` opens
                // with a hairline above the first row; `.m-scroll` lifts the
                // row to 52px on the phone.
                return Container(
                  constraints: BoxConstraints(minHeight: mobile ? 52 : 44),
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(color: ds.lineSoft)),
                  ),
                  child: Row(
                    children: [
                      const SizedBox(width: 2),
                      Expanded(
                        child: InkWell(
                          onTap: () => onEdit(plan),
                          borderRadius: BorderRadius.circular(R9Size.r3),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  l.monthDay(start),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: R9Type.button.copyWith(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: ds.ink,
                                  ),
                                ),
                                const SizedBox(height: 1),
                                Text(
                                  '${l.clock(start)}–${l.clock(end)}'
                                  '${crossesDay ? ' · ${l.monthDayShort(end)}' : ''}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: R9Type.micro.copyWith(
                                    fontSize: 10.5,
                                    color: ds.muted,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        r9DurationText(start, end),
                        style: R9Type.micro.copyWith(
                          fontSize: 10.5,
                          color: ds.muted,
                        ),
                      ),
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
      ),
    );
  }
}

class _SubtasksSection extends ConsumerWidget {
  const _SubtasksSection({
    required this.parent,
    required this.l,
    required this.calendars,
  });

  final Todo parent;
  final R9EditorStrings l;
  final Map<int, Calendar> calendars;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ds = context.r9;
    final subtasks =
        ref.watch(subtasksProvider(parent.id)).valueOrNull ?? const <Todo>[];
    if (subtasks.isEmpty) return _EmptyHint(l.noSubtasks);
    // `.sub-row{min-height:42px}` on desktop; `.m-scroll .sub-row` lifts the
    // phone row to 48px. `.sub-row` rows carry a bottom hairline.
    final mobile = MediaQuery.sizeOf(context).width < R9Size.desktopBreakpoint;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final subtask in subtasks)
          Container(
            constraints: BoxConstraints(minHeight: mobile ? 48 : 42),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: ds.lineSoft)),
            ),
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
                          fontSize: 12.5,
                          color: r9TodoDone(subtask) ? ds.faint : ds.ink,
                          decoration: r9TodoDone(subtask)
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                    ),
                  ),
                ),
                // `.sub-row .w3`: a 10.5px faint meta trailing the title —
                // `子待办 · 继承「日历」` or the repeating variant, which names
                // its own rule (detail.js sub-row).
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    _subtaskMeta(subtask),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                    style: R9Type.micro.copyWith(
                      fontSize: 10.5,
                      color: ds.faint,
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
        // detail.js `.ok-note` after the list: what a subtask does and does not
        // inherit from its parent.
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Text(
            l.subtaskInheritNote,
            style: R9Type.meta.copyWith(
              fontSize: 11,
              height: 1.6,
              color: ds.muted,
            ),
          ),
        ),
      ],
    );
  }

  String _subtaskMeta(Todo subtask) {
    final calendar = _calendarName(calendars, subtask.calendarId, l);
    final rule = subtask.recurrenceRule ?? subtask.rrule;
    if (rule != null && rule.isNotEmpty) {
      return l.subtaskMetaRepeating(r9RepeatLabel(rule), calendar);
    }
    return l.subtaskMeta(calendar);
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
