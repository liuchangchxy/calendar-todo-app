import 'package:dayspark_recurrence/dayspark_recurrence.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/local/database/app_database.dart';
import '../../domain/providers/calendar_view_provider.dart';
import '../../domain/providers/database_provider.dart';
import '../../domain/providers/events_provider.dart';
import '../../domain/providers/task_allocations_provider.dart';
import '../../domain/providers/tags_provider.dart';
import '../../domain/records/todo_occurrence.dart';
import '../../domain/sync/sync_engine.dart';
import '../../domain/utils/recurring_event_helper.dart';
import '../../domain/models/calendar_event_adapter.dart';
import '../../l10n/r9_strings.dart';
import 'format.dart';
import 'tokens.dart';

/// The one sync state every surface (top bar, Me, Account) reads, so the
/// same real situation is not described three slightly different ways.
enum R9SyncState {
  localOnly,
  syncing,
  synced,
  waiting,
  offline,
  authRequired,
  rejected,
  failed,
}

/// Pending outbox rows are the difference between "nothing to send" and
/// "waiting to send"; a successful last round alone does not make the device
/// "synced" when local work is still queued.
final r9PendingSyncCountProvider = StreamProvider<int>((ref) {
  final db = ref.watch(databaseProvider);
  return db.select(db.syncOutbox).watch().map((rows) => rows.length);
});

R9SyncState r9SyncStateOf({
  required bool configured,
  required SyncStatus status,
  int pending = 0,
}) {
  if (!configured) return R9SyncState.localOnly;
  if (status.phase == SyncPhase.pushing || status.phase == SyncPhase.pulling) {
    return R9SyncState.syncing;
  }
  switch (status.lastFailure) {
    case SyncFailure.authRequired:
      return R9SyncState.authRequired;
    case SyncFailure.offline:
      return R9SyncState.offline;
    case SyncFailure.other:
      return R9SyncState.failed;
    case null:
      break;
  }
  if (status.phase == SyncPhase.error || status.lastError != null) {
    return R9SyncState.failed;
  }
  if (status.lastRejected.isNotEmpty) return R9SyncState.rejected;
  if (status.lastSyncAt == null || pending > 0) return R9SyncState.waiting;
  return R9SyncState.synced;
}

/// The calendars the app draws with, keyed by row id.
final r9CalendarsProvider = Provider<Map<int, Calendar>>((ref) {
  final async = ref.watch(calendarsProvider);
  return {
    for (final calendar in async.valueOrNull ?? const <Calendar>[])
      calendar.id: calendar,
  };
});

final r9HiddenCalendarsProvider = Provider<Set<int>>(
  (ref) => ref.watch(hiddenCalendarIdsProvider),
);

final r9TagsProvider = Provider<List<Tag>>((ref) {
  return ref.watch(tagsProvider).valueOrNull ?? const [];
});

final r9TodoTagMapProvider = Provider<Map<int, Set<int>>>((ref) {
  return ref.watch(todoTagIdsMapProvider).valueOrNull ?? const {};
});

Color r9ColorFromHex(String? hex, {Color fallback = const Color(0xFF5F7183)}) {
  if (hex == null) return fallback;
  final raw = hex.replaceAll('#', '').trim();
  if (raw.length != 6) return fallback;
  final value = int.tryParse(raw, radix: 16);
  return value == null ? fallback : Color(0xFF000000 | value);
}

Color r9CalendarColor(
  Map<int, Calendar> calendars,
  int? id,
  BuildContext context,
) {
  final calendar = id == null ? null : calendars[id];
  final fallback = calendar == null ? const Color(0xFF5F7183) : null;
  final base = r9ColorFromHex(
    calendar?.color,
    fallback: fallback ?? const Color(0xFF5F7183),
  );
  if (!context.r9Dark) return base;
  // Lift the calendar hue for dark paper without turning it into a pastel.
  final hsl = HSLColor.fromColor(base);
  return hsl.withLightness((hsl.lightness + 0.18).clamp(0.0, 0.82)).toColor();
}

String r9CalendarName(Map<int, Calendar> calendars, int? id) =>
    (id == null ? null : calendars[id])?.name ?? r9s.calendar;

bool r9TodoDone(Todo todo) => todo.status == 'COMPLETED';

bool r9TodoCancelled(Todo todo) => todo.status == 'CANCELLED';

bool r9TodoRecurring(Todo todo) =>
    (todo.rrule != null && todo.rrule!.isNotEmpty) ||
    (todo.recurrenceRule != null && todo.recurrenceRule!.isNotEmpty);

bool r9TodoHasTime(Todo todo) {
  if (todo.dueHasTime != null) return todo.dueHasTime!;
  final due = todo.dueDate;
  return due != null && (due.hour != 0 || due.minute != 0);
}

/// The one deadline rule, for a series row and for an instance row alike.
/// A date-only deadline is valid all day; a timed one is overdue once its
/// clock has passed.
bool r9DueOverdue(DateTime due, DateTime today, {required bool hasTime}) {
  if (r9SameDay(due, today)) {
    if (!hasTime) return false;
    return due.isBefore(DateTime.now());
  }
  return r9Day(due).isBefore(r9Day(today));
}

bool r9TodoOverdue(Todo todo, DateTime today) {
  final due = todo.dueDate;
  if (due == null || r9TodoDone(todo) || r9TodoCancelled(todo)) return false;
  return r9DueOverdue(due, today, hasTime: r9TodoHasTime(todo));
}

bool r9TodoDueToday(Todo todo, DateTime today) {
  final due = todo.dueDate;
  return due != null &&
      !r9TodoDone(todo) &&
      !r9TodoCancelled(todo) &&
      r9SameDay(due, today);
}

String r9DeadlineLabel(Todo todo, DateTime today) {
  final due = todo.dueDate;
  if (due == null) return r9s.noDue;
  return r9DeadlineLabelFor(due, today, hasTime: r9TodoHasTime(todo));
}

/// The same label, given a concrete deadline. A recurring instance passes its
/// own nominal date/time rather than the series' historical anchor.
String r9DeadlineLabelFor(
  DateTime due,
  DateTime today, {
  required bool hasTime,
}) {
  // core.js `dueChip`: a row prints the moment its deadline falls due — the
  // clock when it carries one, otherwise the day — never a day count. An
  // overdue deadline keeps its own date ("12/2 截止") and is toned red by the
  // row, so the list reads like a schedule rather than an age report.
  final clock = r9Clock(due);
  if (r9SameDay(due, today)) {
    return hasTime ? r9s.dueOn(clock) : r9s.dueToday;
  }
  if (r9Day(due).isBefore(r9Day(today))) {
    return r9s.dueOn(hasTime ? '${r9MdShort(due)} $clock' : r9MdShort(due));
  }
  final relative = r9RelativeDay(due, today);
  return r9s.dueOn(hasTime ? '$relative $clock' : relative);
}

/// The occurrence of [todo] that lands on [day], or null when the series has
/// none. Expansion failures are treated as "no occurrence" so one malformed
/// rule cannot take the list down.
TodoOccurrence? r9OccurrenceOn(Todo todo, DateTime day) {
  if (!r9TodoRecurring(todo)) return null;
  try {
    final start = r9Day(day);
    final expansion = expandTodoOccurrences(
      todo,
      startInclusive: start,
      endExclusive: r9AddDays(start, 1),
      maxOccurrences: 4,
    );
    if (expansion.status != TodoOccurrenceExpansionStatus.expanded) return null;
    return expansion.occurrences.isEmpty ? null : expansion.occurrences.first;
  } catch (_) {
    return null;
  }
}

DateTime? r9OccurrenceTime(TodoOccurrence occurrence) {
  final instant = occurrence.resolvedStartInstant;
  return instant?.toLocal();
}

/// The instance's own deadline, never the series anchor. A DATE occurrence
/// has a civil day; a DATE-TIME occurrence has its nominal wall clock.
DateTime? r9OccurrenceDue(TodoOccurrence occurrence) {
  final nominal = occurrence.nominalAnchor;
  if (nominal is LocalDate) {
    return DateTime(nominal.year, nominal.month, nominal.day);
  }
  // Prefer the resolved instant: it keeps a device in another zone from
  // reading the series' wall clock as its own.
  final instant = occurrence.resolvedStartInstant;
  if (instant != null) return instant.toLocal();
  if (nominal is LocalDateTime) {
    return DateTime(
      nominal.year,
      nominal.month,
      nominal.day,
      nominal.hour,
      nominal.minute,
    );
  }
  return null;
}

bool r9OccurrenceHasTime(TodoOccurrence occurrence) =>
    occurrence.nominalAnchor.valueType == RecurrenceValueType.dateTime;

/// The sparse instance-state key every surface must use. Today, Calendar,
/// Todo and the planning rail previously each rebuilt this string (or forgot
/// to), which is how a skipped instance stayed "pending" on some pages.
String r9OccurrenceStateKey(String? todoSyncId, String occurrenceId) =>
    '${todoSyncId ?? ''}:$occurrenceId';

String r9TodoOccurrenceKey(Todo todo, String occurrenceId) =>
    r9OccurrenceStateKey(todo.syncId, occurrenceId);

TaskInstanceState? r9InstanceStateFor(
  Map<String, TaskInstanceState> states,
  Todo todo,
  String? occurrenceId,
) {
  if (occurrenceId == null) return null;
  return states[r9TodoOccurrenceKey(todo, occurrenceId)];
}

bool r9InstanceCompleted(TaskInstanceState? state) =>
    state?.status == 'completed';

bool r9InstanceSkipped(TaskInstanceState? state) => state?.status == 'skipped';

/// A completed OR skipped instance is settled: it is no longer a pending
/// deadline and must not be counted, grouped or drawn as one.
bool r9InstanceSettled(TaskInstanceState? state) =>
    r9InstanceCompleted(state) || r9InstanceSkipped(state);

/// The one overdue rule for a recurring instance, judged by the instance's
/// own date/clock rather than the series' historical anchor.
bool r9OccurrenceOverdue(TodoOccurrence occurrence, DateTime today) {
  final due = r9OccurrenceDue(occurrence);
  return due != null &&
      r9DueOverdue(due, today, hasTime: r9OccurrenceHasTime(occurrence));
}

/// Expanded event instances for a visible window, with calendar colours.
List<CalendaEventAdapter> r9ExpandEvents(
  List<Event> rows,
  DateTime before,
  DateTime after,
  Map<int, Calendar> calendars,
  BuildContext context,
) {
  return expandRecurringEvents(
    rows,
    before: before,
    after: after,
    colorForCalendar: (id) => r9CalendarColor(calendars, id, context),
  );
}

/// Watch a date range as one range key; helper so pages do not hand-build it.
String r9RangeKey(DateTime start, DateTime end) =>
    '${start.millisecondsSinceEpoch}-${end.millisecondsSinceEpoch}';

/// The plan a row is actually placed at, printed as `已安排 3/4 09:00`.
///
/// A concrete occurrence shows ITS plan, never the series' earliest (U82);
/// only a series-level row (no occurrence) falls back to all of the series'
/// plans. The prototype sorts by plan date and takes the first.
DateTime? r9PlannedAtFor(
  List<TaskAllocationCalendarItem>? items, {
  String? occurrenceId,
  required bool recurring,
}) {
  if (items == null || items.isEmpty) return null;
  final pool = recurring && occurrenceId != null
      ? items
            .where((item) => item.allocation.occurrenceId == occurrenceId)
            .toList()
      : items;
  if (pool.isEmpty) return null;
  final ordered = pool.toList()
    ..sort((a, b) => a.allocation.startAt.compareTo(b.allocation.startAt));
  return ordered.first.allocation.startAt.toLocal();
}

/// The same lookup, keyed by to-do id — what a page builds once and passes to
/// every row.
DateTime? r9PlannedAtFromMap(
  Todo todo,
  Map<int, List<TaskAllocationCalendarItem>> allocationMap, {
  String? occurrenceId,
}) => r9PlannedAtFor(
  allocationMap[todo.id],
  occurrenceId: occurrenceId,
  recurring: r9TodoRecurring(todo),
);

R9DaySummary r9SummariseDay({
  required DateTime day,
  required List<CalendaEventAdapter> events,
  required List<TaskAllocationCalendarItem> allocations,
  required List<Todo> todos,
  required Set<int> hiddenCalendars,
}) {
  final dayStart = r9Day(day);
  final dayEnd = r9AddDays(dayStart, 1);
  final visibleEvents = events
      .where(
        (event) =>
            !hiddenCalendars.contains(event.calendarId) &&
            event.start.isBefore(dayEnd) &&
            event.end.isAfter(dayStart),
      )
      .toList();
  final visibleAllocations = allocations
      .where(
        (item) =>
            !hiddenCalendars.contains(item.todo.calendarId) &&
            item.allocation.startAt.toLocal().isBefore(dayEnd) &&
            item.allocation.endAt.toLocal().isAfter(dayStart),
      )
      .toList();
  final dues = todos
      .where(
        (todo) =>
            !hiddenCalendars.contains(todo.calendarId) &&
            todo.deletedAt == null &&
            todo.parentId == null &&
            !r9TodoDone(todo) &&
            !r9TodoCancelled(todo) &&
            todo.dueDate != null &&
            r9SameDay(todo.dueDate!, day),
      )
      .toList();
  return R9DaySummary(
    events: visibleEvents,
    allocations: visibleAllocations,
    dues: dues,
  );
}

class R9DaySummary {
  const R9DaySummary({
    required this.events,
    required this.allocations,
    required this.dues,
  });

  final List<CalendaEventAdapter> events;
  final List<TaskAllocationCalendarItem> allocations;
  final List<Todo> dues;

  bool get isEmpty => events.isEmpty && allocations.isEmpty && dues.isEmpty;
  int get markerCount => events.length + allocations.length + dues.length;
}
