import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dayspark/core/theme/app_spacing.dart';
import 'package:dayspark/core/theme/app_colors.dart';
import 'package:dayspark/core/theme/app_theme.dart';
import 'package:dayspark/core/theme/app_typography.dart';
import 'package:dayspark/data/local/database/app_database.dart';
import 'package:dayspark/domain/providers/events_provider.dart';
import 'package:dayspark/domain/providers/todos_provider.dart';
import 'package:dayspark/domain/utils/due_semantics.dart';
import 'package:dayspark/l10n/app_localizations.dart';
import 'package:dayspark/ui/widgets/schedule/schedule_pickers.dart';

/// R9.1 §10 — Planning.
///
/// Not a copy of the Todo list: this is the bench where an unscheduled task is
/// put into time. It shows only unfinished todos with no active allocation,
/// sorted by the spec's four buckets and priority inside each bucket.
///
/// The rail is also the drag source for the calendar's time grid. A row opens
/// the Todo Detail; its right edge runs the Schedule Picker, which defaults to
/// the browsed day and does not invent a clock time.
class CalendarPlanningPanel extends ConsumerWidget {
  const CalendarPlanningPanel({
    super.key,
    required this.browseDate,
    required this.onOpenTodo,
    required this.onSchedule,
    this.onDragStarted,
    this.showHeader = true,
  });

  /// The shared Browse Date — the default day for the Schedule Picker.
  final DateTime browseDate;
  final void Function(Todo todo) onOpenTodo;
  final void Function(Todo todo) onSchedule;

  /// Lets the grid show a drop affordance while a planning row is in flight.
  final VoidCallback? onDragStarted;
  final bool showHeader;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final ds = context.ds;
    final async = ref.watch(unplannedTodosProvider);
    final calendars =
        ref.watch(calendarsProvider).valueOrNull ?? const <Calendar>[];
    final names = {for (final calendar in calendars) calendar.id: calendar.name};
    final rows = sortForDisplay(async.valueOrNull ?? const <Todo>[], DateTime.now());

    return Container(
      decoration: BoxDecoration(
        color: ds.surface,
        border: Border.all(color: ds.line),
        borderRadius: BorderRadius.circular(8),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showHeader)
            Container(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: ds.lineSoft)),
              ),
              child: Row(
                children: [
                  Text(
                    l.planningTitle,
                    style: AppTypography.small.copyWith(
                      color: ds.ink2,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${rows.length}',
                    style: AppTypography.small.copyWith(
                      color: ds.ink3,
                      fontFeatures: AppTypography.tabular,
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: rows.isEmpty
                ? _empty(context, l, ds)
                : ListView.builder(
                    key: const ValueKey('calendar-planning-list'),
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    itemCount: rows.length,
                    itemBuilder: (context, index) => _PlanningRow(
                      todo: rows[index],
                      calendarName: names[rows[index].calendarId],
                      onOpen: () => onOpenTodo(rows[index]),
                      onSchedule: () => onSchedule(rows[index]),
                      onDragStarted: onDragStarted,
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _empty(BuildContext context, AppLocalizations l, DsColors ds) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(CupertinoIcons.checkmark_circle, size: 22, color: ds.ink3),
            const SizedBox(height: AppSpacing.s2),
            Text(
              l.planningEmptyTitle,
              textAlign: TextAlign.center,
              style: AppTypography.small.copyWith(color: ds.ink2),
            ),
            const SizedBox(height: AppSpacing.s1),
            Text(
              l.planningEmptyHint,
              textAlign: TextAlign.center,
              style: AppTypography.small.copyWith(color: ds.ink3),
            ),
          ],
        ),
      ),
    );
  }

  /// §10.1: overdue-unplanned, due-today-unplanned, soonest due, no due —
  /// priority high→low inside each bucket. The sort is stable through the
  /// completion state because completed rows never enter this list.
  static List<Todo> sortForDisplay(List<Todo> rows, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    int bucket(Todo todo) {
      final due = todo.dueDate;
      if (due == null) return 3;
      final day = DateTime(due.year, due.month, due.day);
      if (day.isBefore(today)) return 0;
      if (day == today) return 1;
      return 2;
    }

    final list = [
      for (final todo in rows)
        if (todo.status != 'COMPLETED' && todo.status != 'CANCELLED') todo,
    ];
    list.sort((a, b) {
      final byBucket = bucket(a).compareTo(bucket(b));
      if (byBucket != 0) return byBucket;
      final byPriority = a.priority.compareTo(b.priority);
      if (byPriority != 0) return byPriority;
      final aDue = a.dueDate;
      final bDue = b.dueDate;
      if (aDue != null && bDue != null) return aDue.compareTo(bDue);
      return a.id.compareTo(b.id);
    });
    return list;
  }
}

class _PlanningRow extends StatelessWidget {
  const _PlanningRow({
    required this.todo,
    required this.calendarName,
    required this.onOpen,
    required this.onSchedule,
    required this.onDragStarted,
  });

  final Todo todo;
  final String? calendarName;
  final VoidCallback onOpen;
  final VoidCallback onSchedule;
  final VoidCallback? onDragStarted;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final ds = context.ds;
    final due = todo.dueDate;
    final dueLabel = due == null
        ? l.noDeadline
        : formatDeadline(
            context,
            due,
            hasClock: dueHasClock(due, explicit: todo.dueHasTime),
          );
    final meta = [
      dueLabel,
      if (calendarName != null) calendarName!,
    ].join(' · ');
    final row = Material(
      color: Colors.transparent,
      child: InkWell(
        key: ValueKey('planning-row-${todo.id}'),
        onTap: onOpen,
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: ds.lineSoft)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      todo.summary,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.small.copyWith(
                        color: ds.ink,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      meta,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        height: 15 / 11,
                        color: ds.ink3,
                        fontFamilyFallback: AppTypography.fallback,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              // The verb is sized as a touch target, not a word inside the row.
              SizedBox(
                width: 44,
                height: 44,
                child: Tooltip(
                  message: l.schedule,
                  child: InkWell(
                    key: ValueKey('planning-schedule-${todo.id}'),
                    borderRadius: BorderRadius.circular(6),
                    onTap: onSchedule,
                    child: Icon(
                      CupertinoIcons.time,
                      size: 16,
                      color: ds.ink2,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    // §9.4 / §10.2: dragging the row onto a real time slot creates the
    // allocation directly, with no second picker.
    return Draggable<Todo>(
      data: todo,
      dragAnchorStrategy: pointerDragAnchorStrategy,
      onDragStarted: onDragStarted,
      feedback: Material(
        color: Colors.transparent,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 260),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: ds.surface,
            border: Border.all(color: ds.primary),
            borderRadius: BorderRadius.circular(6),
            boxShadow: AppShadows.two(ds.brightness),
          ),
          child: Text(
            todo.summary,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.small.copyWith(color: ds.ink),
          ),
        ),
      ),
      childWhenDragging: Opacity(opacity: 0.4, child: row),
      child: row,
    );
  }
}
