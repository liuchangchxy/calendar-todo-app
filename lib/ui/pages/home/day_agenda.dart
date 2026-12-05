import 'package:flutter/material.dart';

import 'package:dayspark/data/local/database/app_database.dart';
import 'package:dayspark/domain/utils/due_semantics.dart';
import 'package:dayspark/domain/models/calendar_event_adapter.dart';
import 'package:dayspark/domain/providers/task_allocations_provider.dart';
import 'package:dayspark/domain/records/todo_occurrence.dart';

/// One row of a day projection, whatever produced it.
///
/// The domain keeps Event time, TaskAllocation and `Todo.dueDate` apart; this
/// type is where they meet for display, and its [kind] is what stops the UI
/// from ever rendering one of them as another.
enum DayItemKind { event, allocation, deadline, instance }

class DayItem {
  const DayItem({
    required this.kind,
    required this.title,
    this.start,
    this.end,
    this.todo,
    this.event,
    this.allocation,
    this.occurrenceId,
    this.calendarName,
    this.calendarColor,
    this.completed = false,
    this.allDay = false,
  });

  final DayItemKind kind;
  final String title;

  /// Null for a bare deadline and for a DATE-valued recurring instance: those
  /// are facts about a day, not spans inside it.
  final DateTime? start;
  final DateTime? end;

  final Todo? todo;
  final CalendaEventAdapter? event;
  final TaskAllocationCalendarItem? allocation;
  final String? occurrenceId;
  final String? calendarName;
  final Color? calendarColor;
  final bool completed;
  final bool allDay;

  bool get isTimed => start != null && !allDay;
  int get todoId => todo?.id ?? allocation?.todo.id ?? -1;
}

/// The day as the app shows it.
///
/// The timeline keeps the allocation leading and the deadline as secondary
/// metadata, so one obligation is not drawn twice as a span. The attention
/// lists are different: R9.1 prints a deadline even when the same Todo is
/// planned, because "when is it due" and "when will I do it" are two facts
/// (SPEC rule 20). [attentionDueTodos] therefore keeps the planned rows.
class DayAgenda {
  const DayAgenda({
    required this.day,
    required this.events,
    required this.allocations,
    required this.dueTodos,
    required this.overdueTodos,
    required this.instances,
    this.attentionDueTodos,
    this.attentionOverdueTodos,
  });

  final DateTime day;
  final List<DayItem> events;
  final List<DayItem> allocations;
  final List<DayItem> dueTodos;
  final List<DayItem> overdueTodos;
  final List<DayItem> instances;

  /// Due today including rows that already have a plan, plus today's pending
  /// recurring instances. Null means "same as [dueTodos]" for direct
  /// constructions in tests.
  final List<DayItem>? attentionDueTodos;

  /// Overdue including rows that already have a plan.
  final List<DayItem>? attentionOverdueTodos;

  List<DayItem> get attentionDue => attentionDueTodos ?? dueTodos;
  List<DayItem> get attentionOverdue => attentionOverdueTodos ?? overdueTodos;

  bool get isEmpty =>
      events.isEmpty &&
      allocations.isEmpty &&
      dueTodos.isEmpty &&
      overdueTodos.isEmpty &&
      instances.isEmpty;

  /// Everything that occupies the day's timeline, in clock order.
  List<DayItem> get timed {
    final all = [...events, ...allocations]
      ..sort((a, b) => a.start!.compareTo(b.start!));
    return all;
  }

  factory DayAgenda.build({
    required DateTime day,
    required List<CalendaEventAdapter> events,
    required List<TaskAllocationCalendarItem> allocations,
    required List<Todo> dueTodos,
    List<Todo> overdueTodos = const [],
    List<ProjectedTaskInstance> instances = const [],
    Map<int, String> calendarNames = const {},
    Map<int, Color> calendarColors = const {},
    DateTime? now,
  }) {
    final target = DateTime(day.year, day.month, day.day);
    final dayStart = target;
    final dayEnd = target.add(const Duration(days: 1));
    final dayEvents = <DayItem>[
      for (final event in events)
        if (event.start.isBefore(dayEnd) && event.end.isAfter(dayStart))
          DayItem(
            kind: DayItemKind.event,
            title: event.title,
            start: event.start,
            end: event.end,
            event: event,
            allDay: event.isAllDay,
            calendarName: calendarNames[event.calendarId],
            calendarColor: event.color ?? calendarColors[event.calendarId],
          ),
    ];
    final dayAllocations = <DayItem>[
      for (final item in allocations)
        if (item.allocation.startAt.toLocal().year == target.year &&
            item.allocation.startAt.toLocal().month == target.month &&
            item.allocation.startAt.toLocal().day == target.day)
          DayItem(
            kind: DayItemKind.allocation,
            title: item.todo.summary,
            start: item.allocation.startAt.toLocal(),
            end: item.allocation.endAt.toLocal(),
            todo: item.todo,
            allocation: item,
            occurrenceId: item.allocation.occurrenceId,
            calendarName: calendarNames[item.todo.calendarId],
            calendarColor: calendarColors[item.todo.calendarId],
            completed: item.todo.status == 'COMPLETED',
          ),
    ];

    // A planned occurrence is the same obligation as its pending instance:
    // the allocation leads, the instance row stays out.
    final plannedOccurrences = <String>{
      for (final item in dayAllocations)
        if (item.allocation?.allocation.occurrenceId != null)
          item.allocation!.allocation.occurrenceId!,
    };

    DayItem deadlineRow(Todo todo) {
      final due = todo.dueDate;
      final hasTime = dueHasClock(due, explicit: todo.dueHasTime);
      return DayItem(
        kind: DayItemKind.deadline,
        title: todo.summary,
        start: hasTime ? due : null,
        todo: todo,
        calendarName: calendarNames[todo.calendarId],
        calendarColor: calendarColors[todo.calendarId],
        completed: todo.status == 'COMPLETED',
      );
    }

    // Stable: the source list is already in the user's manual order, and a
    // timed deadline only refines it rather than reshuffling equal ones.
    List<DayItem> orderByTime(List<DayItem> items) {
      final indexed =
          <(int, DayItem)>[
            for (var index = 0; index < items.length; index++)
              (index, items[index]),
          ]..sort((a, b) {
            final at = a.$2.start;
            final bt = b.$2.start;
            if (at == null && bt == null) return a.$1.compareTo(b.$1);
            if (at == null) return 1;
            if (bt == null) return -1;
            final byTime = at.compareTo(bt);
            if (byTime != 0) return byTime;
            // R9.1 ties are decided by priority (high first), then source order.
            final byPriority =
                (b.$2.todo?.priority ?? 0) - (a.$2.todo?.priority ?? 0);
            return byPriority != 0 ? byPriority : a.$1.compareTo(b.$1);
          });
      return <DayItem>[for (final pair in indexed) pair.$2];
    }

    // The timeline prints the deadline even when the todo already has a plan,
    // exactly as R9.1's `.tl-due` does next to the allocation block.
    final due = <DayItem>[for (final todo in dueTodos) deadlineRow(todo)];
    final orderedDue = orderByTime(due);

    final overdue = <DayItem>[
      for (final todo in overdueTodos) deadlineRow(todo),
    ];

    final recurring = <DayItem>[
      for (final instance in instances)
        if (instance.isPending &&
            !plannedOccurrences.contains(instance.occurrenceId))
          DayItem(
            kind: DayItemKind.instance,
            title: instance.todo.summary,
            start: instance.occurrence.resolvedStartInstant?.toLocal(),
            todo: instance.todo,
            occurrenceId: instance.occurrenceId,
            calendarName: calendarNames[instance.todo.calendarId],
            calendarColor: calendarColors[instance.todo.calendarId],
          ),
    ];

    // R9.1 B13: a same-day timed deadline whose clock has passed is overdue
    // for the rest of its own day, never both "due today" and "overdue". The
    // timeline still marks it (dueTodos below keeps every row), but the two
    // attention groups stay mutually exclusive.
    bool clockPassed(DayItem item) {
      if (now == null) return false;
      final start = item.start?.toLocal();
      if (start == null || item.allDay) return false;
      if (start.year != target.year ||
          start.month != target.month ||
          start.day != target.day) {
        return false;
      }
      final hasClock = item.kind == DayItemKind.instance
          ? true
          : dueHasClock(item.todo?.dueDate, explicit: item.todo?.dueHasTime);
      return hasClock && start.isBefore(now);
    }

    final movedOverdue = <DayItem>[];
    final activeDue = <DayItem>[];
    for (final item in due) {
      (clockPassed(item) ? movedOverdue : activeDue).add(item);
    }
    final activeRecurring = <DayItem>[];
    for (final item in recurring) {
      (clockPassed(item) ? movedOverdue : activeRecurring).add(item);
    }

    final attentionDue = orderByTime(<DayItem>[
      ...activeDue,
      ...activeRecurring,
    ]);
    final attentionOverdue = orderByTime(<DayItem>[
      for (final todo in overdueTodos) deadlineRow(todo),
      ...movedOverdue,
    ]);

    return DayAgenda(
      day: target,
      events: dayEvents,
      allocations: dayAllocations,
      dueTodos: orderedDue,
      overdueTodos: overdue,
      instances: recurring,
      attentionDueTodos: attentionDue,
      attentionOverdueTodos: attentionOverdue,
    );
  }
}
