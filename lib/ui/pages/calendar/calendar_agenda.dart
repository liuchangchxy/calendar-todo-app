import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:dayspark/core/theme/app_colors.dart';
import 'package:dayspark/core/theme/app_spacing.dart';
import 'package:dayspark/core/theme/app_theme.dart';
import 'package:dayspark/core/theme/app_typography.dart';
import 'package:dayspark/core/utils/date_formatters.dart';
import 'package:dayspark/domain/models/calendar_event_adapter.dart';
import 'package:dayspark/domain/providers/task_allocations_provider.dart';
import 'package:dayspark/l10n/app_localizations.dart';
import 'package:dayspark/ui/widgets/calendar/calendar_deadline_lane.dart';
import 'package:dayspark/ui/widgets/calendar/calendar_shared.dart';

/// R9.1 §9.3 — the Month view's Agenda.
///
/// A single click on a date cell only moves Browse Date and repaints this
/// summary; entering Day is an explicit act (the 日视图 button here, or a
/// double-click on a desktop cell). That is why this pane exists at all: the
/// click has to update something the user can read.
class CalendarAgenda extends StatelessWidget {
  const CalendarAgenda({
    super.key,
    required this.day,
    required this.now,
    required this.events,
    required this.allocations,
    required this.deadlines,
    required this.calendarNames,
    this.onDayView,
    this.onEvent,
    this.onAllocation,
    this.onDeadline,
    this.maxWidth,
  });

  final DateTime day;
  final DateTime now;
  final List<CalendaEventAdapter> events;
  final List<TaskAllocationCalendarItem> allocations;
  final List<CalendarDeadline> deadlines;
  final Map<int, String> calendarNames;
  final VoidCallback? onDayView;
  final void Function(CalendaEventAdapter event)? onEvent;
  final void Function(TaskAllocationCalendarItem item)? onAllocation;
  final void Function(CalendarDeadline deadline)? onDeadline;
  final double? maxWidth;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final ds = context.ds;
    final locale = Localizations.localeOf(context).toString();
    final target = calDayOf(day);
    final dayEnd = target.add(const Duration(days: 1));

    final items = <_AgendaEntry>[
      for (final event in events)
        if (event.start.isBefore(dayEnd) && event.end.isAfter(target))
          _AgendaEntry(
            kind: _AgendaKind.event,
            title: event.title,
            start: event.isAllDay ? null : event.start,
            end: event.isAllDay ? null : event.end,
            allDay: event.isAllDay,
            color: event.color,
            calendar: calendarNames[event.calendarId],
            event: event,
          ),
      for (final item in allocations)
        if (calSameDay(item.allocation.startAt.toLocal(), target))
          _AgendaEntry(
            kind: _AgendaKind.allocation,
            title: item.todo.summary,
            start: item.allocation.startAt.toLocal(),
            end: item.allocation.endAt.toLocal(),
            calendar: calendarNames[item.todo.calendarId],
            allocation: item,
          ),
      for (final deadline in deadlines)
        if (calSameDay(deadline.due, target))
          _AgendaEntry(
            kind: _AgendaKind.deadline,
            title: deadline.title,
            start: (deadline.hasClock ?? calDeadlineHasTime(deadline.due))
                ? deadline.due
                : null,
            deadline: deadline,
          ),
    ];
    // All-day events lead; timed entries follow in clock order; deadlines with
    // no clock close the list. A due is a constraint, not an occupied span.
    items.sort((a, b) {
      final rank = _rank(a).compareTo(_rank(b));
      if (rank != 0) return rank;
      final at = a.start;
      final bt = b.start;
      if (at == null || bt == null) return a.title.compareTo(b.title);
      return at.compareTo(bt);
    });

    return Container(
      constraints: maxWidth == null
          ? const BoxConstraints()
          : BoxConstraints(maxWidth: maxWidth!),
      decoration: BoxDecoration(
        color: ds.surface,
        border: Border.all(color: ds.line),
        borderRadius: BorderRadius.circular(8),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(14, 10, 8, 8),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: ds.lineSoft)),
            ),
            child: Row(
              children: [
                Text(
                  DateFormat.MMMd(locale).format(target),
                  style: AppTypography.small.copyWith(
                    color: ds.ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  DateFormat.E(locale).format(target),
                  style: AppTypography.small.copyWith(color: ds.ink3),
                ),
                const Spacer(),
                if (onDayView != null)
                  TextButton(
                    key: const ValueKey('calendar-agenda-day-view'),
                    onPressed: onDayView,
                    style: TextButton.styleFrom(
                      foregroundColor: ds.primary,
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: const Size(0, 32),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(l.dayView),
                        const SizedBox(width: 2),
                        const Icon(CupertinoIcons.chevron_right, size: 12),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: items.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(AppSpacing.s4),
                    child: Text(
                      l.agendaEmptyHint,
                      style: AppTypography.small.copyWith(color: ds.ink3),
                    ),
                  )
                : ListView.builder(
                    key: const ValueKey('calendar-agenda-list'),
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    itemCount: items.length,
                    itemBuilder: (context, index) =>
                        _row(context, l, ds, items[index]),
                  ),
          ),
        ],
      ),
    );
  }

  static int _rank(_AgendaEntry entry) {
    if (entry.kind == _AgendaKind.event && entry.allDay) return 0;
    if (entry.kind == _AgendaKind.deadline && entry.start == null) return 2;
    return 1;
  }

  Widget _row(
    BuildContext context,
    AppLocalizations l,
    DsColors ds,
    _AgendaEntry entry,
  ) {
    final time = entry.allDay
        ? l.allDay
        : entry.start == null
        ? ''
        : DateFormatters.formatTime(entry.start!);
    final color = switch (entry.kind) {
      _AgendaKind.event => entry.color ?? ds.primary,
      _AgendaKind.allocation => ds.work,
      _AgendaKind.deadline => ds.danger,
    };
    final String meta;
    switch (entry.kind) {
      case _AgendaKind.event:
        final end = entry.end;
        meta = [
          entry.allDay
              ? l.allDay
              : end == null
              ? ''
              : '$time – ${DateFormatters.formatTime(end)}',
          if (entry.calendar != null) entry.calendar!,
        ].where((part) => part.isNotEmpty).join(' · ');
      case _AgendaKind.allocation:
        final end = entry.end;
        meta = [
          end == null
              ? time
              : '$time – ${DateFormatters.formatTime(end)}',
          l.plannedExecution,
        ].join(' · ');
      case _AgendaKind.deadline:
        meta = l.dueMarkerMeta;
    }
    final onTap = switch (entry.kind) {
      _AgendaKind.event => entry.event == null
          ? null
          : () => onEvent?.call(entry.event!),
      _AgendaKind.allocation => entry.allocation == null
          ? null
          : () => onAllocation?.call(entry.allocation!),
      _AgendaKind.deadline => entry.deadline == null
          ? null
          : () => onDeadline?.call(entry.deadline!),
    };
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: ValueKey('agenda-${entry.kind.name}-${entry.title}-$time'),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 7, 14, 7),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: ds.lineSoft)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 42,
                child: Text(
                  time,
                  style: TextStyle(
                    fontSize: 11,
                    height: 15 / 11,
                    color: ds.ink3,
                    fontFeatures: AppTypography.tabular,
                    fontFamilyFallback: AppTypography.fallback,
                  ),
                ),
              ),
              Container(
                margin: const EdgeInsets.only(top: 4, right: 8),
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: entry.kind == _AgendaKind.allocation
                      ? Colors.transparent
                      : color,
                  border: entry.kind == _AgendaKind.allocation
                      ? Border.all(color: color, width: 1.4)
                      : null,
                  shape: BoxShape.circle,
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.small.copyWith(
                        color: ds.ink,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (meta.isNotEmpty) ...[
                      const SizedBox(height: 1),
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
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _AgendaKind { event, allocation, deadline }

class _AgendaEntry {
  _AgendaEntry({
    required this.kind,
    required this.title,
    this.start,
    this.end,
    this.allDay = false,
    this.color,
    this.calendar,
    this.event,
    this.allocation,
    this.deadline,
  });

  final _AgendaKind kind;
  final String title;
  final DateTime? start;
  final DateTime? end;
  final bool allDay;
  final Color? color;
  final String? calendar;
  final CalendaEventAdapter? event;
  final TaskAllocationCalendarItem? allocation;
  final CalendarDeadline? deadline;
}
