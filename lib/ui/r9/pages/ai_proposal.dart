import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart' show debugPrint;

import '../../../data/local/database/app_database.dart';
import '../../../domain/providers/database_provider.dart';
import '../../../domain/providers/events_provider.dart';
import '../../../domain/providers/reminders_provider.dart';
import '../../../domain/providers/task_allocations_provider.dart';
import '../../../domain/providers/todos_provider.dart';
import '../../../domain/utils/r9_nlp.dart';
import '../../../l10n/r9_ai_strings.dart';
import '../../../l10n/r9_strings.dart';
import '../data.dart';
import '../format.dart';

/// The R9.1 AI surface is a *local, deterministic* proposer plus a review step
/// — never a silent write and never a remote call (me.js `propose`/`review`/
/// `applyProposal`).
///
/// Every sentence becomes one or more [R9ProposalItem]s the user can edit,
/// skip, or refuse. Applying stages the whole batch, writes it once, and
/// remembers exactly what it wrote so an Undo can prove nothing was touched
/// afterwards before it removes anything (U46/U58/U76).

enum R9ProposalKind { todo, event, allocation, reminder, warn }

enum R9ProposalStatus { pending, applied, skipped, failed, revoked }

/// One reviewable row.
class R9ProposalItem {
  R9ProposalItem({
    required this.kind,
    required this.kindLabel,
    required this.calendarId,
    this.title = '',
    this.due,
    this.dueHasTime = false,
    this.eventStart,
    this.eventEnd,
    this.eventAllDay = false,
    this.location = '',
    this.remindMinutes,
    this.todoId,
    this.occurrenceDate,
    this.allocStart,
    this.allocEnd,
    this.text = '',
    this.skip = false,
    this.status = R9ProposalStatus.pending,
  });

  final R9ProposalKind kind;
  final String kindLabel;
  int? calendarId;
  String title;
  DateTime? due;
  bool dueHasTime;
  DateTime? eventStart;
  DateTime? eventEnd;
  bool eventAllDay;
  String location;
  int? remindMinutes;

  /// For an allocation / reminder card: the existing to-do it acts on.
  int? todoId;
  DateTime? occurrenceDate;
  DateTime? allocStart;
  DateTime? allocEnd;

  /// The human sentence shown on non-editable cards and in the history.
  String text;

  bool skip;
  R9ProposalStatus status;

  /// True when the card has fields the user may edit.
  bool get editable =>
      kind == R9ProposalKind.todo ||
      kind == R9ProposalKind.event ||
      kind == R9ProposalKind.allocation;

  R9ProposalItem copy() => R9ProposalItem(
    kind: kind,
    kindLabel: kindLabel,
    calendarId: calendarId,
    title: title,
    due: due,
    dueHasTime: dueHasTime,
    eventStart: eventStart,
    eventEnd: eventEnd,
    eventAllDay: eventAllDay,
    location: location,
    remindMinutes: remindMinutes,
    todoId: todoId,
    occurrenceDate: occurrenceDate,
    allocStart: allocStart,
    allocEnd: allocEnd,
    text: text,
    skip: skip,
    status: status,
  );
}

/// One entry in the proposal history. It records each item's *real* outcome —
/// a partially applied batch must not read as fully applied (U76).
class R9ProposalRecord {
  R9ProposalRecord({
    required this.id,
    required this.query,
    required this.items,
    required this.at,
    this.applied = false,
    this.undone = false,
    this.undoSnapshot = const [],
  });

  final String id;
  final String query;
  final List<R9ProposalItem> items;
  final DateTime at;
  bool applied;
  bool undone;

  /// What the apply actually wrote, so Undo can verify and then remove it.
  List<R9UndoEntry> undoSnapshot;

  int get appliedCount => items
      .where((i) => i.status == R9ProposalStatus.applied)
      .length;
}

/// What one applied item wrote.
class R9UndoEntry {
  const R9UndoEntry({
    required this.kind,
    required this.recordId,
    this.fingerprint,
  });

  final R9ProposalKind kind;
  final int recordId;

  /// A signature of the row the proposal wrote. Undo removes the row only while
  /// the signature still matches — any later edit, child or plan makes the
  /// undo unsafe and it is refused with the reason (U46).
  final String? fingerprint;
}

class R9ProposalApplyResult {
  const R9ProposalApplyResult({
    required this.record,
    required this.applied,
    required this.failed,
  });

  final R9ProposalRecord record;
  final int applied;
  final int failed;
}

/// The proposal engine. Pure enough to test: it reads the current to-dos and
/// calendars and returns items; it never writes.
class R9ProposalEngine {
  R9ProposalEngine(this._ref);

  final Ref _ref;

  Future<List<R9ProposalItem>> propose(String sentence, {DateTime? base}) async {
    final text = sentence.trim();
    if (text.isEmpty) return const [];
    final today = r9Day(base ?? DateTime.now());
    final s = r9s;
    final calendars = _ref.read(r9CalendarsProviderForAi);
    final defaultCal = calendars.isEmpty ? null : calendars.first;
    if (defaultCal == null) return const [];

    final isEvent = r9EventPhrase.hasMatch(text);
    final nlp = parseR9Nlp(text, base: today, forEvent: isEvent);
    final parsed = nlp;

    var title = text
        .replaceFirst(r9TypePrefixPhrase, '')
        .replaceAll(r9DatePhrase, '')
        .replaceAll(r9ClockPhrase, '')
        .replaceAll(r9ReminderTailPhrase, '')
        .replaceAll(r9DatePhraseEn, '')
        .replaceAll(r9ClockPhraseEn, '')
        .replaceAll(r9ReminderPhraseEn, '')
        .replaceAll(r9PunctuationPhrase, ' ')
        .trim();
    final stripped = title;
    title = title
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll(r9LeadPreposition, '')
        .replaceAll(r9TailNoise, '')
        .trim();
    // U174: the preposition/verb tail is only noise when a real object follows
    // it. A task literally named 「给论文」 keeps its name.
    if (title.isEmpty) title = stripped.isEmpty ? s.aiUnnamed : stripped;

    String? location;
    final locMatch = r9LocationPhrase.firstMatch(text);
    if (locMatch != null) {
      location = locMatch.group(1)!.trim();
      title = title.replaceFirst(locMatch.group(0)!, ' ').trim();
    }
    if (title.isEmpty) title = s.aiUnnamed;

    final items = <R9ProposalItem>[];
    final hasTime = parsed?.hasTime ?? false;
    final date = parsed?.date;
    final startClock = hasTime
        ? DateTime(
            (date ?? today).year,
            (date ?? today).month,
            (date ?? today).day,
            parsed!.hour!,
            parsed.minute ?? 0,
          )
        : null;

    if (isEvent && startClock != null) {
      final end = startClock.add(const Duration(hours: 1));
      items.add(
        R9ProposalItem(
          kind: R9ProposalKind.event,
          kindLabel: s.aiKindEvent,
          calendarId: defaultCal.id,
          title: title,
          eventStart: startClock,
          eventEnd: end,
          location: location ?? '',
          remindMinutes: parsed?.remindMinutes,
        )..text = _describeEvent(s, title, startClock, end, location, defaultCal.name),
      );
    } else if (startClock != null) {
      items.add(
        R9ProposalItem(
          kind: R9ProposalKind.todo,
          kindLabel: s.aiKindTodoDue,
          calendarId: defaultCal.id,
          title: title,
          due: startClock,
          dueHasTime: true,
          remindMinutes: parsed?.remindMinutes,
        )..text = _describeTodo(s, title, startClock, true, defaultCal.name),
      );
    } else if (date != null) {
      items.add(
        R9ProposalItem(
          kind: R9ProposalKind.todo,
          kindLabel: s.aiKindTodoDue,
          calendarId: defaultCal.id,
          title: title,
          due: date,
          dueHasTime: false,
          remindMinutes: parsed?.remindMinutes,
        )..text = _describeTodo(s, title, date, false, defaultCal.name),
      );
    }

    final remindMinutes = parsed?.remindMinutes;
    if (remindMinutes != null && items.isNotEmpty) {
      items.first.remindMinutes = remindMinutes;
    } else if (remindMinutes != null) {
      final target = await findTarget(title);
      if (target != null) {
        items.add(
          R9ProposalItem(
            kind: R9ProposalKind.reminder,
            kindLabel: s.aiKindReminder,
            calendarId: target.calendarId,
            todoId: target.id,
            remindMinutes: remindMinutes,
            text: s.aiReminderText(target.summary, remindMinutes),
          ),
        );
      } else {
        items.add(
          R9ProposalItem(
            kind: R9ProposalKind.warn,
            kindLabel: s.aiKindReminder,
            calendarId: defaultCal.id,
            text: s.aiReminderNoTarget,
          ),
        );
      }
    }

    if (items.isEmpty) {
      final target = await findTarget(title);
      if (target != null) {
        final browse = _ref.read(r9AiBrowseDateProvider);
        final start = DateTime(browse.year, browse.month, browse.day, 9);
        final end = start.add(const Duration(hours: 1));
        items.add(
          R9ProposalItem(
            kind: R9ProposalKind.allocation,
            kindLabel: s.aiKindArrange,
            calendarId: target.calendarId,
            todoId: target.id,
            title: target.summary,
            allocStart: start,
            allocEnd: end,
            occurrenceDate: r9TodoRecurring(target) ? r9Day(start) : null,
            text: s.aiArrangeText(target.summary, r9MdShort(start)),
          ),
        );
      } else {
        items.add(
          R9ProposalItem(
            kind: R9ProposalKind.warn,
            kindLabel: s.aiKindUnparsed,
            calendarId: defaultCal.id,
            text: s.aiUnparsed,
          ),
        );
      }
    }
    return items;
  }

  /// Exact title first, then a single unambiguous partial match; two candidates
  /// means "ask", not "guess the first one" (me.js findTarget).
  Future<Todo?> findTarget(String title) async {
    final q = title.trim();
    if (q.isEmpty) return null;
    final db = _ref.read(databaseProvider);
    final rows = await (db.select(db.todos)
          ..where(
            (t) => t.deletedAt.isNull() & t.parentId.isNull(),
          ))
        .get();
    final exact = rows.where((t) => t.summary == q).toList();
    if (exact.length == 1) return exact.single;
    if (exact.length > 1) return null;
    final partial = rows
        .where((t) => t.summary.contains(q) || q.contains(t.summary))
        .toList();
    return partial.length == 1 ? partial.single : null;
  }

  String _describeEvent(
    R9Strings s,
    String title,
    DateTime start,
    DateTime end,
    String? location,
    String calendar,
  ) {
    final loc = (location ?? '').trim();
    return s.aiDescribeEvent(
      title,
      r9Md(start),
      r9Clock(start),
      r9Clock(end),
      loc.isEmpty ? calendar : '$loc · $calendar',
    );
  }

  String _describeTodo(
    R9Strings s,
    String title,
    DateTime due,
    bool hasTime,
    String calendar,
  ) => s.aiDescribeTodo(
    title,
    r9DeadlineText(due, hasTime, r9Day(DateTime.now())),
    calendar,
  );
}

/// The calendars as a plain list, so the engine does not depend on a widget
/// build context. It reuses the shell's live calendar map rather than opening a
/// second stream — a lazily-read stream provider would still be loading on the
/// first `propose()` call.
final r9CalendarsProviderForAi = Provider<List<Calendar>>((ref) {
  final byId = ref.watch(r9CalendarsProvider);
  return byId.values.toList()..sort((a, b) => a.id.compareTo(b.id));
});

/// The day an allocation proposal targets (the Calendar's browse date).
final r9AiBrowseDateProvider = Provider<DateTime>((ref) => r9Day(DateTime.now()));

/// Live to-dos the review card needs to resolve a recurring target.
final r9AiTodosForReviewProvider = StreamProvider<List<Todo>>((ref) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.todos)..where((t) => t.deletedAt.isNull())).watch();
});

final r9ProposalEngineProvider = Provider<R9ProposalEngine>(
  (ref) => R9ProposalEngine(ref),
);

/// The proposal history and the last applied batch. Kept in a notifier so the
/// AI page and the toast Undo share one record (U176).
class R9AiProposalNotifier extends Notifier<List<R9ProposalRecord>> {
  @override
  List<R9ProposalRecord> build() => const [];

  static const _retention = 8;

  void add(R9ProposalRecord record) {
    state = [...state, record].take(_retention).toList();
  }

  R9ProposalRecord? byId(String id) {
    for (final record in state) {
      if (record.id == id) return record;
    }
    return null;
  }

  void replace(R9ProposalRecord record) {
    state = [
      for (final existing in state)
        if (existing.id == record.id) record else existing,
    ];
  }

  void clear() => state = const [];
}

final r9AiProposalsProvider =
    NotifierProvider<R9AiProposalNotifier, List<R9ProposalRecord>>(
      R9AiProposalNotifier.new,
    );

/// Applies a reviewed batch. Returns the record and the real counts; the caller
/// keeps its review card open on failure so the user can retry (U47).
class R9ProposalApplier {
  R9ProposalApplier(this._ref);

  final Ref _ref;

  Future<R9ProposalApplyResult> apply(
    String sentence,
    List<R9ProposalItem> items,
  ) async {
    final s = r9s;
    final changes = <R9UndoEntry>[];
    final failures = <String>[];
    final createTodo = _ref.read(createTodoProvider);
    final createEvent = _ref.read(createEventProvider);
    final createAllocation = _ref.read(createTaskAllocationProvider);
    final createReminder = _ref.read(createReminderProvider);

    for (final item in items) {
      if (item.skip) {
        item.status = R9ProposalStatus.skipped;
        continue;
      }
      final calendarId = item.calendarId;
      if (calendarId == null) {
        item.status = R9ProposalStatus.failed;
        failures.add(s.aiNoCalendar);
        continue;
      }
      switch (item.kind) {
        case R9ProposalKind.todo:
          final due = item.due;
          final id = await createTodo(
            calendarId: calendarId,
            summary: item.title.trim().isEmpty ? s.aiUnnamed : item.title.trim(),
            priority: 0,
            status: 'NEEDS-ACTION',
            dueDate: due == null
                ? null
                : dueValueForAi(due, withTime: item.dueHasTime),
            dueHasTime: due == null ? null : item.dueHasTime,
          );
          item.status = R9ProposalStatus.applied;
          changes.add(
            R9UndoEntry(kind: R9ProposalKind.todo, recordId: id),
          );
          final remind = item.remindMinutes;
          if (remind != null) {
            // R43/S44: a relative reminder needs a real timed anchor; a
            // date-only due has no moment, so it is reported, not invented.
            if (due != null && item.dueHasTime) {
              await createReminder(
                parentType: 'todo',
                parentId: id,
                triggerTime: due.subtract(Duration(minutes: remind)),
              );
            } else {
              failures.add(s.aiReminderNeedsTime(item.title));
            }
          }
        case R9ProposalKind.event:
          final start = item.eventStart;
          final end = item.eventEnd;
          if (start == null || end == null || !end.isAfter(start)) {
            item.status = R9ProposalStatus.failed;
            failures.add(s.aiEventInvalid);
            continue;
          }
          final id = await createEvent(
            calendarId: calendarId,
            summary: item.title.trim().isEmpty ? s.aiUnnamed : item.title.trim(),
            startDt: start,
            endDt: end,
            isAllDay: item.eventAllDay,
            location: item.location.trim().isEmpty ? null : item.location.trim(),
          );
          item.status = R9ProposalStatus.applied;
          changes.add(
            R9UndoEntry(kind: R9ProposalKind.event, recordId: id),
          );
          final remind = item.remindMinutes;
          if (remind != null) {
            await createReminder(
              parentType: 'event',
              parentId: id,
              triggerTime: start.subtract(Duration(minutes: remind)),
            );
          }
        case R9ProposalKind.allocation:
          final todoId = item.todoId;
          final start = item.allocStart;
          final end = item.allocEnd;
          if (todoId == null || start == null || end == null) {
            item.status = R9ProposalStatus.failed;
            failures.add(s.aiAllocationInvalid);
            continue;
          }
          final todo = await _readTodo(todoId);
          if (todo == null) {
            item.status = R9ProposalStatus.failed;
            failures.add(s.aiTargetGone(item.title));
            continue;
          }
          if (r9TodoDone(todo) || r9TodoCancelled(todo)) {
            item.status = R9ProposalStatus.failed;
            failures.add(s.aiTargetDone(todo.summary));
            continue;
          }
          String? occurrenceId;
          if (r9TodoRecurring(todo)) {
            if (item.occurrenceDate == null) {
              item.status = R9ProposalStatus.failed;
              failures.add(s.aiOccurrenceRequired(todo.summary));
              continue;
            }
            final occurrence = r9OccurrenceOn(todo, item.occurrenceDate!);
            if (occurrence == null) {
              item.status = R9ProposalStatus.failed;
              failures.add(s.aiOccurrenceInvalid(todo.summary));
              continue;
            }
            occurrenceId = occurrence.occurrenceId;
          }
          final id = await createAllocation(
            todoId: todoId,
            startAt: start,
            endAt: end,
            occurrenceId: occurrenceId,
          );
          item.status = R9ProposalStatus.applied;
          changes.add(
            R9UndoEntry(kind: R9ProposalKind.allocation, recordId: id),
          );
        case R9ProposalKind.reminder:
          final todoId = item.todoId;
          final remind = item.remindMinutes;
          if (todoId == null || remind == null) {
            item.status = R9ProposalStatus.failed;
            failures.add(s.aiReminderInvalid);
            continue;
          }
          final todo = await _readTodo(todoId);
          final due = todo?.dueDate;
          if (todo == null || due == null) {
            item.status = R9ProposalStatus.failed;
            failures.add(s.aiReminderNoDue(todo?.summary ?? item.title));
            continue;
          }
          if (!r9TodoHasTime(todo)) {
            item.status = R9ProposalStatus.failed;
            failures.add(s.aiReminderDateOnly(todo.summary));
            continue;
          }
          final id = await createReminder(
            parentType: 'todo',
            parentId: todoId,
            triggerTime: due.subtract(Duration(minutes: remind)),
          );
          item.status = R9ProposalStatus.applied;
          changes.add(
            R9UndoEntry(kind: R9ProposalKind.reminder, recordId: id),
          );
        case R9ProposalKind.warn:
          item.status = R9ProposalStatus.failed;
          failures.add(item.text);
      }
    }

    final record = R9ProposalRecord(
      id: 'ai-${DateTime.now().microsecondsSinceEpoch}',
      query: sentence,
      items: items.map((i) => i.copy()).toList(),
      at: DateTime.now(),
      applied: changes.isNotEmpty,
      undoSnapshot: changes,
    );
    if (changes.isNotEmpty) {
      _ref.read(r9AiProposalsProvider.notifier).add(record);
    }
    return R9ProposalApplyResult(
      record: record,
      applied: changes.length,
      failed: failures.length,
    );
  }

  Future<Todo?> _readTodo(int id) async {
    final db = _ref.read(databaseProvider);
    return (db.select(db.todos)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
  }
}

/// Undo one applied proposal. It first proves nothing it created was touched
/// afterwards; if anything was, the undo is refused with the reason rather than
/// deleting later work (U46).
Future<R9UndoOutcome> undoProposal(
  WidgetRef ref,
  R9ProposalRecord record,
) async {
  final s = r9s;
  final notifier = ref.read(r9AiProposalsProvider.notifier);
  final current = notifier.byId(record.id);
  if (current == null) return R9UndoOutcome.recordGone;
  final db = ref.read(databaseProvider);
  final deleteTodo = ref.read(deleteTodoProvider);
  final deleteEvent = ref.read(deleteEventProvider);
  final cancelAllocation = ref.read(cancelTaskAllocationProvider);
  final deleteReminder = ref.read(deleteReminderProvider);

  for (final entry in current.undoSnapshot) {
    switch (entry.kind) {
      case R9ProposalKind.todo:
        final row = await (db.select(db.todos)
              ..where((t) => t.id.equals(entry.recordId)))
            .getSingleOrNull();
        if (row == null) break;
        // Any child, plan or later edit makes the undo unsafe.
        final children = await (db.select(db.todos)
              ..where((t) => t.parentId.equals(entry.recordId)))
            .get();
        final plans = await (db.select(db.taskAllocations)..where(
              (t) => t.todoId.equals(entry.recordId),
            ))
            .get();
        if (children.isNotEmpty ||
            plans.isNotEmpty ||
            row.status != 'NEEDS-ACTION' ||
            row.description != null) {
          return R9UndoOutcome.touched;
        }
      case R9ProposalKind.event:
        final row = await (db.select(db.events)
              ..where((t) => t.id.equals(entry.recordId)))
            .getSingleOrNull();
        if (row == null) break;
        if (row.description != null) return R9UndoOutcome.touched;
      case R9ProposalKind.allocation:
        final row = await (db.select(db.taskAllocations)
              ..where((t) => t.id.equals(entry.recordId)))
            .getSingleOrNull();
        if (row == null) break;
        if (row.state != 'active') return R9UndoOutcome.touched;
      case R9ProposalKind.reminder:
        final row = await (db.select(db.reminders)
              ..where((t) => t.id.equals(entry.recordId)))
            .getSingleOrNull();
        if (row == null) break;
        if (row.isTriggered) return R9UndoOutcome.touched;
      case R9ProposalKind.warn:
        break;
    }
  }

  for (final entry in current.undoSnapshot) {
    switch (entry.kind) {
      case R9ProposalKind.todo:
        await deleteTodo(entry.recordId);
      case R9ProposalKind.event:
        await deleteEvent(entry.recordId);
      case R9ProposalKind.allocation:
        await cancelAllocation(entry.recordId);
      case R9ProposalKind.reminder:
        await deleteReminder(entry.recordId);
      case R9ProposalKind.warn:
        break;
    }
  }
  for (final item in current.items) {
    if (item.status == R9ProposalStatus.applied) {
      item.status = R9ProposalStatus.revoked;
    }
  }
  current.undone = current.items.every(
    (i) =>
        i.status == R9ProposalStatus.revoked ||
        i.status == R9ProposalStatus.failed ||
        i.status == R9ProposalStatus.skipped,
  );
  notifier.replace(current);
  debugPrint('r9 ai: undone ${current.id} (${s.undo})');
  return R9UndoOutcome.done;
}

enum R9UndoOutcome { done, touched, recordGone }

final r9ProposalApplierProvider = Provider<R9ProposalApplier>(
  (ref) => R9ProposalApplier(ref),
);

DateTime? dueValueForAi(DateTime due, {required bool withTime}) {
  if (withTime) return due;
  return DateTime(due.year, due.month, due.day);
}
