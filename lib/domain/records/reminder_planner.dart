import 'package:rrule/rrule.dart';

import 'package:dayspark/data/local/database/app_database.dart';
import 'package:dayspark/domain/records/todo_occurrence.dart';
import 'package:dayspark/domain/records/todo_recurrence.dart';
import 'package:dayspark/domain/utils/recurring_event_helper.dart';
import 'package:dayspark/infrastructure/platform/notification_gateway.dart';
import 'package:dayspark_recurrence/dayspark_recurrence.dart';

/// Strings are baked into the OS notification at schedule time. Passing them
/// in keeps the planner pure and makes locale changes observable as a title/
/// body difference during reconciliation.
final class ReminderStrings {
  const ReminderStrings({
    required this.eventTitle,
    required this.todoTitle,
    required this.eventBody,
    required this.todoBody,
  });

  final String eventTitle;
  final String todoTitle;
  final String eventBody;
  final String todoBody;
}

/// A notification candidate before slot ids are assigned.
final class _Candidate {
  const _Candidate({
    required this.reminder,
    required this.occurrenceId,
    required this.fireAt,
    required this.title,
    required this.body,
  });

  final Reminder reminder;
  final String? occurrenceId;
  final DateTime fireAt;
  final String title;
  final String body;

  String get identity => '${reminder.id}|${occurrenceId ?? ''}';
}

/// The complete set of notifications that should exist right now.
final class ReminderPlan {
  const ReminderPlan(this.desired);

  final List<ScheduledNotification> desired;
}

/// Pure, IO-free planner.
///
/// Every reconciliation recomputes the desired set from database facts, so a
/// crash, restart or concurrent trigger cannot leave the reconciler without a
/// basis: the OS pending set is compared against a freshly computed plan.
final class ReminderPlanner {
  const ReminderPlanner._();

  static ReminderPlan plan({
    required List<Todo> todos,
    required List<Event> events,
    required List<Reminder> reminders,
    required List<TaskInstanceState> instanceStates,
    required DateTime now,
    required int budget,
    required ReminderStrings strings,
  }) {
    final todoById = {for (final todo in todos) todo.id: todo};
    final eventById = {for (final event in events) event.id: event};
    final statesByTodo = <String, Map<String, TaskInstanceState>>{};
    for (final state in instanceStates) {
      statesByTodo.putIfAbsent(
        state.todoSyncId,
        () => <String, TaskInstanceState>{},
      )[state.occurrenceId] = state;
    }

    final byReminder = <int, List<_Candidate>>{};
    for (final reminder in reminders) {
      final candidates = _candidatesFor(
        reminder,
        todoById: todoById,
        eventById: eventById,
        statesByTodo: statesByTodo,
        now: now,
        strings: strings,
      );
      if (candidates.isEmpty) continue;
      candidates.sort(_compareCandidates);
      byReminder[reminder.id] = candidates;
    }

    final selected = _select(byReminder, budget);
    return ReminderPlan(_assignSlots(selected));
  }

  /// True when a Snooze still refers to an occurrence that exists and has not
  /// been completed/skipped/excluded and whose parent/reminder are still live.
  ///
  /// Snoozes are checked independently of the future-candidate window: the
  /// occurrence has usually fired already, so it cannot be found by planning
  /// future occurrences.
  static bool isSnoozeStillValid({
    required List<Todo> todos,
    required List<Event> events,
    required List<Reminder> reminders,
    required List<TaskInstanceState> instanceStates,
    required int reminderId,
    required String? occurrenceId,
  }) {
    Reminder? reminder;
    for (final row in reminders) {
      if (row.id == reminderId) {
        reminder = row;
        break;
      }
    }
    if (reminder == null) return false;

    if (reminder.parentType == 'event') {
      Event? event;
      for (final row in events) {
        if (row.id == reminder.parentId) {
          event = row;
          break;
        }
      }
      if (event == null || event.deletedAt != null) return false;
      if (occurrenceId == null || occurrenceId.isEmpty) return true;
      final instant = DateTime.tryParse(occurrenceId);
      if (instant == null) return false;
      if (event.rrule == null || event.rrule!.isEmpty) return false;
      return _eventOccurrenceExists(event, instant);
    }

    Todo? todo;
    for (final row in todos) {
      if (row.id == reminder.parentId) {
        todo = row;
        break;
      }
    }
    if (todo == null || todo.deletedAt != null) return false;
    if (todo.status == 'COMPLETED' || todo.status == 'CANCELLED') return false;
    final recurrence = _expandableRecurrence(todo);
    if (recurrence == null) {
      // A non-recurring reminder's snooze has no occurrence identity; the
      // parent being live is all the validity it has.
      return occurrenceId == null || occurrenceId.isEmpty;
    }
    if (occurrenceId == null || occurrenceId.isEmpty) return true;
    if (!isOccurrenceStillValidForSeries(todo, occurrenceId)) return false;
    for (final state in instanceStates) {
      if (state.todoSyncId == todo.syncId &&
          state.occurrenceId == occurrenceId &&
          (state.status == 'completed' || state.status == 'skipped')) {
        return false;
      }
    }
    return true;
  }

  static List<_Candidate> _candidatesFor(
    Reminder reminder, {
    required Map<int, Todo> todoById,
    required Map<int, Event> eventById,
    required Map<String, Map<String, TaskInstanceState>> statesByTodo,
    required DateTime now,
    required ReminderStrings strings,
  }) {
    if (reminder.parentType == 'event') {
      final event = eventById[reminder.parentId];
      if (event == null || event.deletedAt != null) return const [];
      return _eventCandidates(
        event,
        reminder,
        now,
        strings.eventTitle,
        strings.eventBody,
      );
    }
    final todo = todoById[reminder.parentId];
    if (todo == null || todo.deletedAt != null) return const [];
    if (todo.status == 'COMPLETED' || todo.status == 'CANCELLED') {
      return const [];
    }
    return _todoCandidates(
      todo,
      reminder,
      statesByTodo[todo.syncId] ?? const {},
      now,
      strings.todoTitle,
      strings.todoBody,
    );
  }

  static List<_Candidate> _todoCandidates(
    Todo todo,
    Reminder reminder,
    Map<String, TaskInstanceState> states,
    DateTime now,
    String title,
    String body,
  ) {
    final reference = todo.dueDate;
    if (reference == null) return const [];
    final offset = _offsetFor(reminder, reference);
    final recurrence = _expandableRecurrence(todo);
    if (recurrence == null) {
      return reminder.triggerTime.isAfter(now)
          ? <_Candidate>[
              _Candidate(
                reminder: reminder,
                occurrenceId: null,
                fireAt: reminder.triggerTime,
                title: title,
                body: body,
              ),
            ]
          : const [];
    }

    var candidates = <_Candidate>[];
    var expanded = false;
    // trigger > now  ⇔  occurrence due > now + offset. Start the search a day
    // earlier so an occurrence whose reminder lands exactly now is not missed
    // by civil-day truncation.
    final windowStart = _civilDay(
      now.add(offset),
    ).subtract(const Duration(days: 1));
    // The engine throws when a window contains more occurrences than its
    // limit, so grow the window only until enough candidates are collected.
    // This is also what keeps sparse rules (yearly/interval 2) from being
    // missed: a 400-day window would return nothing, a wider one will not.
    for (final windowDays in const <int>[7, 30, 180, 730, 3650, 18250]) {
      TodoOccurrenceExpansion expansion;
      try {
        expansion = expandTodoOccurrences(
          todo,
          startInclusive: windowStart,
          endExclusive: windowStart.add(Duration(days: windowDays)),
          maxOccurrences: 200,
        );
      } catch (_) {
        // Too dense for this window; a later (smaller) window already had a
        // chance. Stop rather than aborting the whole plan.
        continue;
      }
      if (expansion.status == TodoOccurrenceExpansionStatus.expanded) {
        expanded = true;
        candidates = <_Candidate>[];
        for (final occurrence in expansion.occurrences) {
          final due = _todoOccurrenceDue(todo, occurrence);
          if (due == null) continue;
          final fireAt = due.subtract(offset);
          if (!fireAt.isAfter(now)) continue;
          final state = states[occurrence.occurrenceId];
          if (state?.status == 'completed' || state?.status == 'skipped') {
            continue;
          }
          candidates.add(
            _Candidate(
              reminder: reminder,
              occurrenceId: occurrence.occurrenceId,
              fireAt: fireAt,
              title: title,
              body: body,
            ),
          );
          if (candidates.length >= kMaxSeriesSlotsPerReminder) break;
        }
        if (candidates.length >= kMaxSeriesSlotsPerReminder) break;
        continue;
      }
      if (expansion.status == TodoOccurrenceExpansionStatus.notRecurring) {
        break;
      }
      // unsupported / legacy: the series cannot be expanded. Fall back to the
      // anchor path rather than silently dropping the reminder.
      break;
    }
    if (expanded) return candidates;
    // A recurrence we cannot expand still has the user's chosen reminder
    // instant. Scheduling one anchor-path notification is honest; cancelling
    // it is not. A series that expanded but produced no eligible instance has
    // genuinely ended, and must stay silent.
    return reminder.triggerTime.isAfter(now)
        ? <_Candidate>[
            _Candidate(
              reminder: reminder,
              occurrenceId: null,
              fireAt: reminder.triggerTime,
              title: title,
              body: body,
            ),
          ]
        : const [];
  }

  static List<_Candidate> _eventCandidates(
    Event event,
    Reminder reminder,
    DateTime now,
    String title,
    String body,
  ) {
    final offset = _offsetFor(reminder, event.startDt);
    if (event.rrule == null || event.rrule!.isEmpty) {
      return reminder.triggerTime.isAfter(now)
          ? <_Candidate>[
              _Candidate(
                reminder: reminder,
                occurrenceId: null,
                fireAt: reminder.triggerTime,
                title: title,
                body: body,
              ),
            ]
          : const [];
    }

    final exdates = parseExdates(event.exdates);
    final windowStart = now.add(offset).subtract(const Duration(days: 2));
    // Same growing-window rule as todos: a fixed 5-year horizon silently
    // dropped sparse series (FREQ=YEARLY;INTERVAL=6) even though their next
    // occurrence exists.
    var occurrences = <DateTime>[];
    var expanded = false;
    for (final windowDays in const <int>[7, 30, 180, 730, 3650, 18250]) {
      try {
        occurrences = _expandEvent(
          event,
          windowStart,
          windowStart.add(Duration(days: windowDays)),
          exdates,
        );
      } catch (_) {
        break;
      }
      expanded = true;
      if (occurrences.any((o) => o.subtract(offset).isAfter(now))) break;
    }
    final candidates = <_Candidate>[
      for (final occurrenceStart in occurrences)
        if (occurrenceStart.subtract(offset).isAfter(now))
          _Candidate(
            reminder: reminder,
            occurrenceId: occurrenceStart.toIso8601String(),
            fireAt: occurrenceStart.subtract(offset),
            title: title,
            body: body,
          ),
    ].take(kMaxSeriesSlotsPerReminder).toList();
    if (candidates.isNotEmpty) return candidates;
    // A bounded rule that expanded to nothing has genuinely ended (UNTIL/COUNT
    // in the past): stay silent. An unbounded one that produced no occurrence
    // is a horizon we could not reach — keep the user's anchor reminder rather
    // than cancelling it.
    if (expanded && !_isBoundedRule(event.rrule!)) return const [];
    return reminder.triggerTime.isAfter(now)
        ? <_Candidate>[
            _Candidate(
              reminder: reminder,
              occurrenceId: null,
              fireAt: reminder.triggerTime,
              title: title,
              body: body,
            ),
          ]
        : const [];
  }

  static bool _isBoundedRule(String raw) {
    try {
      final rule = RecurrenceRule.fromString(
        raw.trim().startsWith('RRULE:') ? raw.trim() : 'RRULE:${raw.trim()}',
      );
      return rule.until != null || rule.count != null;
    } catch (_) {
      return false;
    }
  }

  static List<DateTime> _expandEvent(
    Event event,
    DateTime windowStart,
    DateTime windowEnd,
    Set<DateTime> exdates,
  ) {
    final raw = event.rrule!.trim();
    final rule = RecurrenceRule.fromString(
      raw.startsWith('RRULE:') ? raw : 'RRULE:$raw',
    );
    // Event rows are wall-clock local values; the rrule package expands UTC
    // fields, so feed it the wall-clock fields with isUtc=true and convert the
    // result back the same way the calendar helper does.
    final startUtcFields = DateTime.utc(
      event.startDt.year,
      event.startDt.month,
      event.startDt.day,
      event.startDt.hour,
      event.startDt.minute,
      event.startDt.second,
    );
    final windowStartUtc = DateTime.utc(
      windowStart.year,
      windowStart.month,
      windowStart.day,
    );
    final windowEndUtc = DateTime.utc(
      windowEnd.year,
      windowEnd.month,
      windowEnd.day,
      23,
      59,
      59,
    );
    final result = <DateTime>[];
    // Skip every instance before the window instead of walking them one by
    // one: a daily series anchored years ago otherwise costs one iteration per
    // elapsed day on every reconcile. rrule's `after` fast-forwards the daily
    // case and still honours COUNT/UNTIL because it only drops results, not
    // occurrences. When DTSTART is itself after the window start, there is
    // nothing to skip (and rrule asserts `after >= start`).
    final after = windowStartUtc.isAfter(startUtcFields)
        ? windowStartUtc
        : null;
    for (final instance in rule.getInstances(
      start: startUtcFields,
      after: after,
      includeAfter: true,
    )) {
      if (instance.isAfter(windowEndUtc)) break;
      if (instance.isBefore(windowStartUtc)) continue;
      final occurrenceStart = DateTime(
        instance.year,
        instance.month,
        instance.day,
        instance.hour,
        instance.minute,
        instance.second,
      );
      if (isExcludedOccurrence(exdates, occurrenceStart)) continue;
      result.add(occurrenceStart);
      if (result.length >= 200) break;
    }
    return result;
  }

  static bool _eventOccurrenceExists(Event event, DateTime instant) {
    final exdates = parseExdates(event.exdates);
    if (isExcludedOccurrence(exdates, instant)) return false;
    try {
      final occurrences = _expandEvent(
        event,
        instant.subtract(const Duration(days: 2)),
        instant.add(const Duration(days: 2)),
        exdates,
      );
      for (final occurrence in occurrences) {
        if (occurrence.isAtSameMomentAs(instant)) return true;
      }
    } catch (_) {
      return false;
    }
    return false;
  }

  static DateTime? _todoOccurrenceDue(Todo todo, TodoOccurrence occurrence) {
    final recurrence = _expandableRecurrence(todo);
    if (recurrence == null) return null;
    final due = todo.dueDate;
    if (due == null) return null;
    final source = recurrence.spec!.anchor.source;

    if (source == RecurrenceAnchorSource.due) {
      final nominal = occurrence.nominalAnchor;
      if (nominal is LocalDate) {
        return DateTime(
          nominal.year,
          nominal.month,
          nominal.day,
          due.hour,
          due.minute,
          due.second,
        );
      }
      if (nominal is LocalDateTime) {
        // The authoritative instant is what the engine resolved in the series
        // timezone; rebuilding from nominal in the device timezone shifts the
        // reminder whenever the two differ (G02).
        final resolved = occurrence.resolvedStartInstant;
        if (resolved != null) return resolved.toLocal();
        return DateTime(
          nominal.year,
          nominal.month,
          nominal.day,
          nominal.hour,
          nominal.minute,
          nominal.second,
        );
      }
      return null;
    }

    // start-anchored series whose due differs: the reminder is anchored at the
    // user's due, so move the occurrence by the same series-relative delta.
    final start = todo.startDate;
    final delta = start == null ? Duration.zero : due.difference(start);
    final nominal = occurrence.nominalAnchor;
    if (nominal is LocalDate) {
      final base = DateTime(
        nominal.year,
        nominal.month,
        nominal.day,
        (start ?? due).hour,
        (start ?? due).minute,
        (start ?? due).second,
      );
      return base.add(delta);
    }
    if (nominal is LocalDateTime) {
      final resolved = occurrence.resolvedStartInstant;
      if (resolved != null) return resolved.toLocal().add(delta);
      return DateTime(
        nominal.year,
        nominal.month,
        nominal.day,
        nominal.hour,
        nominal.minute,
        nominal.second,
      ).add(delta);
    }
    return null;
  }

  static TodoRecurrence? _expandableRecurrence(Todo todo) {
    if (todo.syncId == null || todo.syncId!.isEmpty) return null;
    try {
      final recurrence = TodoRecurrence.fromTodo(todo);
      if (recurrence.spec == null || recurrence.isUnknownLegacy) return null;
      return recurrence;
    } catch (_) {
      return null;
    }
  }

  /// The reminder's rule. Stored explicitly so a parent move does not need to
  /// rewrite (or re-sync) the reminder: `trigger = reference − offset`.
  /// Legacy rows without the column fall back to the current pair.
  static Duration _offsetFor(Reminder reminder, DateTime reference) {
    final seconds = reminder.offsetSeconds;
    if (seconds != null) return Duration(seconds: seconds);
    return reference.difference(reminder.triggerTime);
  }

  static int _compareCandidates(_Candidate a, _Candidate b) {
    final byTime = a.fireAt.compareTo(b.fireAt);
    if (byTime != 0) return byTime;
    final byReminder = a.reminder.id.compareTo(b.reminder.id);
    if (byReminder != 0) return byReminder;
    return (a.occurrenceId ?? '').compareTo(b.occurrenceId ?? '');
  }

  /// Global budget with a fairness pass: every active reminder rule first gets
  /// its earliest slot, then the remaining capacity is filled earliest-first.
  /// This prevents one daily series from starving a yearly one.
  static List<_Candidate> _select(
    Map<int, List<_Candidate>> byReminder,
    int budget,
  ) {
    if (budget <= 0 || byReminder.isEmpty) return const [];
    final selected = <_Candidate>[];
    final perReminder = <int, int>{};

    final firsts = <_Candidate>[
      for (final entry in byReminder.entries)
        if (entry.value.isNotEmpty) entry.value.first,
    ]..sort(_compareCandidates);
    for (final candidate in firsts) {
      if (selected.length >= budget) break;
      selected.add(candidate);
      perReminder[candidate.reminder.id] = 1;
    }

    final rest = <_Candidate>[
      for (final entry in byReminder.entries)
        for (var i = 1; i < entry.value.length; i++) entry.value[i],
    ]..sort(_compareCandidates);
    final taken = {for (final c in selected) c.identity};
    for (final candidate in rest) {
      if (selected.length >= budget) break;
      if (taken.contains(candidate.identity)) continue;
      final count = perReminder[candidate.reminder.id] ?? 0;
      if (count >= kMaxSeriesSlotsPerReminder) continue;
      selected.add(candidate);
      taken.add(candidate.identity);
      perReminder[candidate.reminder.id] = count + 1;
    }
    return selected;
  }

  static List<ScheduledNotification> _assignSlots(List<_Candidate> selected) {
    final byReminder = <int, List<_Candidate>>{};
    for (final candidate in selected) {
      byReminder
          .putIfAbsent(candidate.reminder.id, () => <_Candidate>[])
          .add(candidate);
    }
    final result = <ScheduledNotification>[];
    for (final entry in byReminder.entries) {
      entry.value.sort(_compareCandidates);
      for (var rank = 0; rank < entry.value.length; rank++) {
        final candidate = entry.value[rank];
        result.add(
          ScheduledNotification(
            id: seriesSlotId(candidate.reminder.id, rank),
            fireAt: candidate.fireAt,
            title: candidate.title,
            body: candidate.body,
            payload: NotificationPayload(
              parentType: candidate.reminder.parentType,
              parentId: candidate.reminder.parentId,
              reminderId: candidate.reminder.id,
              occurrenceId: candidate.occurrenceId,
              kind: NotificationKind.series,
              fireAt: candidate.fireAt,
            ),
          ),
        );
      }
    }
    result.sort((a, b) => a.id.compareTo(b.id));
    return result;
  }

  static DateTime _civilDay(DateTime value) =>
      DateTime(value.year, value.month, value.day);
}
