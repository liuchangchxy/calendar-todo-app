import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:shared_preferences/shared_preferences.dart';

import '../../../data/local/database/app_database.dart';
import '../../../domain/providers/database_provider.dart';
import '../../../domain/providers/events_provider.dart';
import '../../../domain/providers/reminders_provider.dart';
import '../../../domain/providers/task_allocations_provider.dart';
import '../../../domain/providers/todos_provider.dart';
import '../../../domain/records/record_scope.dart';
import '../../../domain/utils/r9_nlp.dart';
import '../../../l10n/r9_ai_strings.dart';
import '../../../l10n/r9_strings.dart';
import '../data.dart';
import '../format.dart';
import '../state.dart';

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
    this.attachKey,
    this.parentKey,
    this.reminderAnchor,
    this.error,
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

  /// The lead time of a reminder card, or a legacy single reminder carried by
  /// its parent item.
  int? remindMinutes;

  /// For an allocation / reminder card: the existing to-do it acts on.
  int? todoId;
  DateTime? occurrenceDate;
  DateTime? allocStart;
  DateTime? allocEnd;

  /// A stable key on a parent card so reminder cards created from the same
  /// sentence can name it before the parent row exists.
  final String? attachKey;

  /// On a reminder card: the [attachKey] of the parent card in this batch.
  final String? parentKey;

  /// On a reminder card for an existing to-do: the moment the lead is counted
  /// from (the series' due date, or a chosen occurrence's own due).
  DateTime? reminderAnchor;

  /// Why apply refused this card. Shown on the row; never a silent drop.
  String? error;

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
    attachKey: attachKey,
    parentKey: parentKey,
    reminderAnchor: reminderAnchor,
    error: error,
    skip: skip,
    status: status,
  );

  Map<String, dynamic> toJson() => {
    'kind': kind.index,
    'kindLabel': kindLabel,
    'calendarId': calendarId,
    'title': title,
    'due': due?.microsecondsSinceEpoch,
    'dueHasTime': dueHasTime,
    'eventStart': eventStart?.microsecondsSinceEpoch,
    'eventEnd': eventEnd?.microsecondsSinceEpoch,
    'eventAllDay': eventAllDay,
    'location': location,
    'remindMinutes': remindMinutes,
    'todoId': todoId,
    'occurrenceDate': occurrenceDate?.microsecondsSinceEpoch,
    'allocStart': allocStart?.microsecondsSinceEpoch,
    'allocEnd': allocEnd?.microsecondsSinceEpoch,
    'text': text,
    'attachKey': attachKey,
    'parentKey': parentKey,
    'reminderAnchor': reminderAnchor?.microsecondsSinceEpoch,
    'error': error,
    'skip': skip,
    'status': status.index,
  };

  static R9ProposalItem fromJson(Map<String, dynamic> json) => R9ProposalItem(
    kind: _kindAt(json['kind']),
    kindLabel: json['kindLabel'] as String? ?? '',
    calendarId: json['calendarId'] as int?,
    title: json['title'] as String? ?? '',
    due: _dateAt(json['due']),
    dueHasTime: json['dueHasTime'] as bool? ?? false,
    eventStart: _dateAt(json['eventStart']),
    eventEnd: _dateAt(json['eventEnd']),
    eventAllDay: json['eventAllDay'] as bool? ?? false,
    location: json['location'] as String? ?? '',
    remindMinutes: json['remindMinutes'] as int?,
    todoId: json['todoId'] as int?,
    occurrenceDate: _dateAt(json['occurrenceDate']),
    allocStart: _dateAt(json['allocStart']),
    allocEnd: _dateAt(json['allocEnd']),
    text: json['text'] as String? ?? '',
    attachKey: json['attachKey'] as String?,
    parentKey: json['parentKey'] as String?,
    reminderAnchor: _dateAt(json['reminderAnchor']),
    error: json['error'] as String?,
    skip: json['skip'] as bool? ?? false,
    status: _statusAt(json['status']),
  );
}

R9ProposalKind _kindAt(Object? raw) {
  final index = raw is int ? raw : int.tryParse('$raw') ?? 0;
  return index >= 0 && index < R9ProposalKind.values.length
      ? R9ProposalKind.values[index]
      : R9ProposalKind.warn;
}

R9ProposalStatus _statusAt(Object? raw) {
  final index = raw is int ? raw : int.tryParse('$raw') ?? 0;
  return index >= 0 && index < R9ProposalStatus.values.length
      ? R9ProposalStatus.values[index]
      : R9ProposalStatus.pending;
}

DateTime? _dateAt(Object? raw) {
  final micros = raw is int ? raw : int.tryParse('$raw') ?? 0;
  return raw == null ? null : DateTime.fromMicrosecondsSinceEpoch(micros);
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
    this.identity,
  });

  final String id;
  final String query;
  final List<R9ProposalItem> items;
  final DateTime at;
  bool applied;
  bool undone;

  /// The data identity the proposal wrote into. Local row ids are reused
  /// across accounts and restores, so an undo from another identity must be
  /// refused instead of deleting a same-numbered row in a different dataset.
  final String? identity;

  /// What the apply actually wrote, so Undo can verify and then remove it.
  List<R9UndoEntry> undoSnapshot;

  int get appliedCount =>
      items.where((i) => i.status == R9ProposalStatus.applied).length;

  Map<String, dynamic> toJson() => {
    'id': id,
    'query': query,
    'items': [for (final item in items) item.toJson()],
    'at': at.microsecondsSinceEpoch,
    'applied': applied,
    'undone': undone,
    'undoSnapshot': [for (final entry in undoSnapshot) entry.toJson()],
    'identity': identity,
  };

  static R9ProposalRecord fromJson(Map<String, dynamic> json) =>
      R9ProposalRecord(
        id: json['id'] as String? ?? '',
        query: json['query'] as String? ?? '',
        items: [
          for (final item in (json['items'] as List<dynamic>? ?? const []))
            R9ProposalItem.fromJson(item as Map<String, dynamic>),
        ],
        at: _dateAt(json['at']) ?? DateTime.now(),
        applied: json['applied'] as bool? ?? false,
        undone: json['undone'] as bool? ?? false,
        undoSnapshot: [
          for (final entry
              in (json['undoSnapshot'] as List<dynamic>? ?? const []))
            R9UndoEntry.fromJson(entry as Map<String, dynamic>),
        ],
        identity: json['identity'] as String?,
      );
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

  Map<String, dynamic> toJson() => {
    'kind': kind.index,
    'recordId': recordId,
    'fingerprint': fingerprint,
  };

  static R9UndoEntry fromJson(Map<String, dynamic> json) => R9UndoEntry(
    kind: _kindAt(json['kind']),
    recordId: json['recordId'] as int? ?? 0,
    fingerprint: json['fingerprint'] as String?,
  );
}

class R9ProposalApplyResult {
  const R9ProposalApplyResult({
    required this.record,
    required this.applied,
    required this.failed,
    this.failures = const [],
  });

  final R9ProposalRecord record;
  final int applied;
  final int failed;

  /// One reason per refused card, in sentence order. Apply is all-or-nothing,
  /// so a non-empty list always means nothing was written.
  final List<String> failures;
}

/// Signatures used by Undo. A proposal records the exact row it wrote; Undo
/// removes a row only while the whole row still matches that signature.
///
/// Checking only `description`, status or children missed the ordinary edit
/// path — retitling a proposal-created to-do, changing its deadline or moving
/// it to another calendar left every old check green and Undo deleted the
/// user's later work. The signature covers every field the user can change,
/// plus `updatedAt` as a cheap backstop.
abstract final class R9RowFingerprint {
  static String? todo(Todo? row) => row == null
      ? null
      : jsonEncode({
          'calendar': row.calendarId,
          'summary': row.summary,
          'due': row.dueDate?.microsecondsSinceEpoch,
          'hasTime': row.dueHasTime,
          'start': row.startDate?.microsecondsSinceEpoch,
          'priority': row.priority,
          'status': row.status,
          'description': row.description,
          'rrule': row.rrule,
          'parent': row.parentId,
          'completed': row.completedAt?.microsecondsSinceEpoch,
          'percent': row.percentComplete,
          'deleted': row.deletedAt?.microsecondsSinceEpoch,
          'updated': row.updatedAt.microsecondsSinceEpoch,
        });

  static String? event(Event? row) => row == null
      ? null
      : jsonEncode({
          'calendar': row.calendarId,
          'summary': row.summary,
          'start': row.startDt.microsecondsSinceEpoch,
          'end': row.endDt.microsecondsSinceEpoch,
          'allDay': row.isAllDay,
          'description': row.description,
          'location': row.location,
          'rrule': row.rrule,
          'exdates': row.exdates,
          'deleted': row.deletedAt?.microsecondsSinceEpoch,
          'updated': row.updatedAt.microsecondsSinceEpoch,
        });

  static String? allocation(TaskAllocation? row) => row == null
      ? null
      : jsonEncode({
          'todo': row.todoId,
          'occurrence': row.occurrenceId,
          'start': row.startAt.microsecondsSinceEpoch,
          'end': row.endAt.microsecondsSinceEpoch,
          'state': row.state,
          'updated': row.updatedAt.microsecondsSinceEpoch,
        });

  static String? reminder(Reminder? row) => row == null
      ? null
      : jsonEncode({
          'parentType': row.parentType,
          'parentId': row.parentId,
          'trigger': row.triggerTime.microsecondsSinceEpoch,
          'triggered': row.isTriggered,
        });
}

/// The proposal engine. Pure enough to test: it reads the current to-dos and
/// calendars and returns items; it never writes.
class R9ProposalEngine {
  R9ProposalEngine(this._ref);

  final Ref _ref;

  Future<List<R9ProposalItem>> propose(
    String sentence, {
    DateTime? base,
  }) async {
    final text = sentence.trim();
    if (text.isEmpty) return const [];
    final today = r9Day(base ?? DateTime.now());
    final s = r9s;
    final calendars = _ref.read(r9CalendarsProviderForAi);
    // The product's rule: an item without an explicit calendar inherits the
    // Default Calendar, never "whichever row happens to be first".
    final defaultCal = calendars.isEmpty
        ? null
        : calendars.firstWhere(
            (calendar) => calendar.isDefault,
            orElse: () => calendars.first,
          );
    if (defaultCal == null) return const [];

    final isEvent = r9EventPhrase.hasMatch(text);
    final nlp = parseR9Nlp(text, base: today, forEvent: isEvent);
    final parsed = nlp;
    final hasReminderCue = r9ReminderCuePhrase.hasMatch(text);

    var title = text
        .replaceFirst(r9TypePrefixPhrase, '')
        .replaceAll(r9DatePhrase, '')
        .replaceAll(r9ClockPhrase, '')
        .replaceAll(r9ReminderTailPhrase, '')
        .replaceAll(r9DatePhraseEn, '')
        .replaceAll(r9ClockPhraseEn, '')
        .replaceAll(r9ReminderPhraseEn, '');
    // Lead phrases often sit before the reminder verb (「提前一天和提前一小时
    // 提醒我」), so they survive the tail cut and must be removed explicitly.
    title = stripR9ReminderLeads(
      title,
      allowBareSuffix: hasReminderCue,
    ).replaceAll(r9PunctuationPhrase, ' ').trim();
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

    final leads = parsed?.remindMinutesList ?? const <int>[];
    final leadErrors = parsed?.reminderErrors ?? const <String>[];
    final parentKey = leads.isEmpty ? null : 'item-0';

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
            attachKey: parentKey,
          )
          ..text = _describeEvent(
            s,
            title,
            startClock,
            end,
            location,
            defaultCal.name,
          ),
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
          attachKey: parentKey,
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
          attachKey: parentKey,
        )..text = _describeTodo(s, title, date, false, defaultCal.name),
      );
    }

    // Each lead becomes its own review row: the user sees the trigger moment
    // and the relative lead for every reminder and may exclude one alone.
    if (items.isNotEmpty) {
      final parent = items.first;
      final anchor = parent.kind == R9ProposalKind.event
          ? parent.eventStart
          : parent.due;
      for (final lead in leads) {
        items.add(
          R9ProposalItem(
            kind: R9ProposalKind.reminder,
            kindLabel: s.aiKindReminder,
            calendarId: parent.calendarId,
            title: parent.title,
            parentKey: parent.attachKey,
            remindMinutes: lead,
            reminderAnchor: anchor,
            text: s.aiReminderAttachedText(parent.title, lead),
          ),
        );
      }
    } else if (leads.isNotEmpty) {
      final target = await findTarget(title);
      if (target != null) {
        final recurring = r9TodoRecurring(target);
        final occurrence = recurring && date != null
            ? r9OccurrenceOn(target, date)
            : null;
        final anchor = occurrence != null
            ? r9OccurrenceDue(occurrence)
            : target.dueDate;
        for (final lead in leads) {
          items.add(
            R9ProposalItem(
              kind: R9ProposalKind.reminder,
              kindLabel: s.aiKindReminder,
              calendarId: target.calendarId,
              title: target.summary,
              todoId: target.id,
              remindMinutes: lead,
              occurrenceDate: occurrence == null ? null : r9Day(date!),
              reminderAnchor: anchor,
              text: s.aiReminderText(target.summary, lead),
            ),
          );
        }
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

    // A recognised-but-unusable lead is a visible row, never a silent drop.
    for (final raw in leadErrors) {
      items.add(
        R9ProposalItem(
          kind: R9ProposalKind.warn,
          kindLabel: s.aiKindReminder,
          calendarId: defaultCal.id,
          text: s.aiReminderLeadInvalid(raw),
        ),
      );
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
    final rows = await (db.select(
      db.todos,
    )..where((t) => t.deletedAt.isNull() & t.parentId.isNull())).get();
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
final r9AiBrowseDateProvider = Provider<DateTime>(
  (ref) => r9Day(ref.watch(r9WorkspaceProvider).browseDate),
);

/// Live to-dos the review card needs to resolve a recurring target.
final r9AiTodosForReviewProvider = StreamProvider<List<Todo>>((ref) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.todos)..where((t) => t.deletedAt.isNull())).watch();
});

final r9ProposalEngineProvider = Provider<R9ProposalEngine>(
  (ref) => R9ProposalEngine(ref),
);

/// The proposal history and the last applied batch. Kept in a notifier so the
/// AI page and the toast Undo share one record (U176), and persisted so the
/// history survives a restart instead of vanishing with the page.
class R9AiProposalNotifier extends Notifier<List<R9ProposalRecord>> {
  @override
  List<R9ProposalRecord> build() {
    _load();
    return const [];
  }

  static const _retention = 8;
  static const _prefsKey = 'r9_ai_proposals_v1';
  bool _loading = false;

  Future<void> _load() async {
    if (_loading) return;
    _loading = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is! List) return;
      final restored = <R9ProposalRecord>[
        for (final entry in decoded)
          if (entry is Map<String, dynamic>) R9ProposalRecord.fromJson(entry),
      ];
      // A proposal applied while storage was loading must not be dropped.
      final merged = [...restored, ...state];
      state = merged.length > _retention
          ? merged.sublist(merged.length - _retention)
          : merged;
    } catch (error) {
      debugPrint('r9 ai: proposal history load failed: $error');
    }
  }

  void add(R9ProposalRecord record) {
    // Keep the newest eight. `take(8)` on the append order kept the oldest
    // eight forever, so a user's later proposals never reached the history.
    final next = [...state, record];
    state = next.length > _retention
        ? next.sublist(next.length - _retention)
        : next;
    _persist();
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
    _persist();
  }

  void clear() {
    state = const [];
    _persist();
  }

  void _persist() {
    final payload = jsonEncode([for (final r in state) r.toJson()]);
    SharedPreferences.getInstance()
        .then((prefs) {
          prefs.setString(_prefsKey, payload);
        })
        .catchError((Object error) {
          debugPrint('r9 ai: proposal history save failed: $error');
        });
  }
}

final r9AiProposalsProvider =
    NotifierProvider<R9AiProposalNotifier, List<R9ProposalRecord>>(
      R9AiProposalNotifier.new,
    );

/// A card that passed validation, with the values apply must write. [anchor]
/// is the reminder's relative reference (parent due/start or the chosen
/// occurrence's own due); [occurrenceId] is the allocation's instance identity.
class _R9WritePlan {
  const _R9WritePlan({this.anchor, this.writeAnchor, this.occurrenceId});

  /// The moment used to validate this write (a chosen occurrence's own due).
  final DateTime? anchor;

  /// The parent reference the stored rule is relative to. Null means [anchor]
  /// already is that reference; a recurring target passes the series' due so
  /// the row keeps the same `trigger = reference − offset` projection on every
  /// device while the planner projects the rule across occurrences.
  final DateTime? writeAnchor;
  final String? occurrenceId;
}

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
    final now = DateTime.now();
    final changes = <R9UndoEntry>[];
    final failures = <String>[];
    final identity = await _proposalDataIdentity();
    final createTodo = _ref.read(createTodoProvider);
    final createEvent = _ref.read(createEventProvider);
    final createAllocation = _ref.read(createTaskAllocationProvider);
    final createReminder = _ref.read(createReminderProvider);
    final db = _ref.read(databaseProvider);

    final parents = <String, R9ProposalItem>{
      for (final item in items)
        if (item.attachKey != null) item.attachKey!: item,
    };
    final plans = <int, _R9WritePlan>{};

    for (final item in items) {
      item.status = R9ProposalStatus.pending;
      item.error = null;
    }

    void fail(R9ProposalItem item, String message) {
      item.status = R9ProposalStatus.failed;
      item.error = message;
      failures.add(message);
    }

    // ── Validate the whole batch before writing anything ──────────────────
    // Validation and writes are separate passes inside one review action, so
    // an unusable card is reported with every other problem and nothing lands
    // (§18.2: all or nothing).
    for (var i = 0; i < items.length; i++) {
      final item = items[i];
      if (item.skip) {
        item.status = R9ProposalStatus.skipped;
        continue;
      }
      switch (item.kind) {
        case R9ProposalKind.todo:
          if (item.calendarId == null) {
            fail(item, s.aiNoCalendar);
            continue;
          }
          plans[i] = _R9WritePlan();
        case R9ProposalKind.event:
          if (item.calendarId == null) {
            fail(item, s.aiNoCalendar);
            continue;
          }
          final start = item.eventStart;
          final end = item.eventEnd;
          if (start == null || end == null || !end.isAfter(start)) {
            fail(item, s.aiEventInvalid);
            continue;
          }
          plans[i] = _R9WritePlan();
        case R9ProposalKind.allocation:
          final todoId = item.todoId;
          final start = item.allocStart;
          final end = item.allocEnd;
          if (todoId == null || start == null || end == null) {
            fail(item, s.aiAllocationInvalid);
            continue;
          }
          final todo = await _readTodo(todoId);
          if (todo == null || todo.deletedAt != null) {
            fail(item, s.aiTargetGone(item.title));
            continue;
          }
          if (r9TodoDone(todo) || r9TodoCancelled(todo)) {
            fail(item, s.aiTargetDone(todo.summary));
            continue;
          }
          String? occurrenceId;
          if (r9TodoRecurring(todo)) {
            if (item.occurrenceDate == null) {
              fail(item, s.aiOccurrenceRequired(todo.summary));
              continue;
            }
            final occurrence = r9OccurrenceOn(todo, item.occurrenceDate!);
            if (occurrence == null) {
              fail(item, s.aiOccurrenceInvalid(todo.summary));
              continue;
            }
            occurrenceId = occurrence.occurrenceId;
          }
          plans[i] = _R9WritePlan(occurrenceId: occurrenceId);
        case R9ProposalKind.reminder:
          final lead = item.remindMinutes;
          if (lead == null || lead <= 0) {
            fail(item, s.aiReminderInvalid);
            continue;
          }
          DateTime? anchor;
          DateTime? writeAnchor;
          if (item.parentKey != null) {
            final parent = parents[item.parentKey];
            if (parent == null) {
              fail(item, s.aiReminderInvalid);
              continue;
            }
            // A skipped parent cannot exist, so its reminders go with it —
            // an explicit exclusion, not a silent write.
            if (parent.skip) {
              item.status = R9ProposalStatus.skipped;
              continue;
            }
            if (parent.kind == R9ProposalKind.todo) {
              final due = parent.due;
              if (due == null || !parent.dueHasTime) {
                fail(
                  item,
                  s.aiReminderNeedsTime(
                    parent.title.trim().isEmpty ? s.aiUnnamed : parent.title,
                  ),
                );
                continue;
              }
              anchor = due;
            } else if (parent.kind == R9ProposalKind.event) {
              anchor = parent.eventStart;
              if (anchor == null) {
                fail(item, s.aiEventInvalid);
                continue;
              }
            } else {
              fail(item, s.aiReminderInvalid);
              continue;
            }
          } else {
            final todoId = item.todoId;
            if (todoId == null) {
              fail(item, s.aiReminderInvalid);
              continue;
            }
            final todo = await _readTodo(todoId);
            if (todo == null || todo.deletedAt != null) {
              fail(item, s.aiTargetGone(item.title));
              continue;
            }
            if (r9TodoDone(todo) || r9TodoCancelled(todo)) {
              fail(item, s.aiTargetDone(todo.summary));
              continue;
            }
            if (todo.dueDate == null) {
              fail(item, s.aiReminderNoDue(todo.summary));
              continue;
            }
            if (r9TodoRecurring(todo)) {
              // §13.1: a reminder on a recurring to-do must name the
              // occurrence it was proposed from; the rule then projects across
              // the series by its stored offset.
              if (item.occurrenceDate == null) {
                fail(item, s.aiOccurrenceRequired(todo.summary));
                continue;
              }
              final occurrence = r9OccurrenceOn(todo, item.occurrenceDate!);
              if (occurrence == null) {
                fail(item, s.aiOccurrenceInvalid(todo.summary));
                continue;
              }
              if (!r9OccurrenceHasTime(occurrence)) {
                fail(item, s.aiReminderDateOnly(todo.summary));
                continue;
              }
              anchor = r9OccurrenceDue(occurrence);
              if (anchor == null) {
                fail(item, s.aiReminderNoDue(todo.summary));
                continue;
              }
              // Keep the row's projection on the series' own reference; the
              // occurrence only fixes which instance the proposal was made
              // from. The planner expands the rule to every valid instance.
              writeAnchor = todo.dueDate;
            } else if (!r9TodoHasTime(todo)) {
              fail(item, s.aiReminderDateOnly(todo.summary));
              continue;
            } else {
              anchor = todo.dueDate;
            }
          }
          final trigger = anchor!.subtract(Duration(minutes: lead));
          if (!trigger.isBefore(anchor)) {
            fail(item, s.aiReminderAfterParent(item.title));
            continue;
          }
          if (!trigger.isAfter(now)) {
            fail(
              item,
              s.aiReminderPast(
                item.title,
                '${r9Md(trigger)} ${r9Clock(trigger)}',
              ),
            );
            continue;
          }
          plans[i] = _R9WritePlan(anchor: anchor, writeAnchor: writeAnchor);
        case R9ProposalKind.warn:
          fail(item, item.text.isEmpty ? s.aiNothingApplied : item.text);
      }
    }

    R9ProposalRecord buildRecord({required bool applied}) => R9ProposalRecord(
      id: 'ai-${DateTime.now().microsecondsSinceEpoch}',
      query: sentence,
      items: items.map((i) => i.copy()).toList(),
      at: DateTime.now(),
      applied: applied && changes.isNotEmpty,
      undoSnapshot: List<R9UndoEntry>.of(changes),
      identity: identity,
    );

    if (failures.isNotEmpty) {
      return R9ProposalApplyResult(
        record: buildRecord(applied: false),
        applied: 0,
        failed: failures.length,
        failures: List<String>.of(failures),
      );
    }

    // ── Write the validated batch in one transaction ──────────────────────
    R9ProposalRecord? record;
    try {
      await RecordScope.run(db, (tx) async {
        final parentIds = <String, int>{};
        for (var i = 0; i < items.length; i++) {
          final item = items[i];
          if (item.skip || item.status == R9ProposalStatus.skipped) continue;
          final plan = plans[i]!;
          switch (item.kind) {
            case R9ProposalKind.todo:
              final due = item.due;
              final id = await createTodo(
                calendarId: item.calendarId!,
                summary: item.title.trim().isEmpty
                    ? s.aiUnnamed
                    : item.title.trim(),
                priority: 0,
                status: 'NEEDS-ACTION',
                dueDate: due == null
                    ? null
                    : dueValueForAi(due, withTime: item.dueHasTime),
                dueHasTime: due == null ? null : item.dueHasTime,
              );
              if (item.attachKey != null) parentIds[item.attachKey!] = id;
              item.status = R9ProposalStatus.applied;
              changes.add(
                R9UndoEntry(
                  kind: R9ProposalKind.todo,
                  recordId: id,
                  fingerprint: R9RowFingerprint.todo(await _readTodo(id)),
                ),
              );
            case R9ProposalKind.event:
              final id = await createEvent(
                calendarId: item.calendarId!,
                summary: item.title.trim().isEmpty
                    ? s.aiUnnamed
                    : item.title.trim(),
                startDt: item.eventStart!,
                endDt: item.eventEnd!,
                isAllDay: item.eventAllDay,
                location: item.location.trim().isEmpty
                    ? null
                    : item.location.trim(),
              );
              if (item.attachKey != null) parentIds[item.attachKey!] = id;
              item.status = R9ProposalStatus.applied;
              changes.add(
                R9UndoEntry(
                  kind: R9ProposalKind.event,
                  recordId: id,
                  fingerprint: R9RowFingerprint.event(await _readEvent(id)),
                ),
              );
            case R9ProposalKind.allocation:
              final id = await createAllocation(
                todoId: item.todoId!,
                startAt: item.allocStart!,
                endAt: item.allocEnd!,
                occurrenceId: plan.occurrenceId,
              );
              item.status = R9ProposalStatus.applied;
              changes.add(
                R9UndoEntry(
                  kind: R9ProposalKind.allocation,
                  recordId: id,
                  fingerprint: R9RowFingerprint.allocation(
                    await _readAllocation(id),
                  ),
                ),
              );
            case R9ProposalKind.reminder:
              final String parentType;
              final int parentId;
              if (item.parentKey != null) {
                final parent = parents[item.parentKey]!;
                parentType = parent.kind == R9ProposalKind.event
                    ? 'event'
                    : 'todo';
                final id = parentIds[item.parentKey];
                if (id == null) {
                  throw StateError('reminder parent was not written');
                }
                parentId = id;
              } else {
                parentType = 'todo';
                parentId = item.todoId!;
              }
              final anchor = plan.writeAnchor ?? plan.anchor!;
              final reminderId = await createReminder(
                parentType: parentType,
                parentId: parentId,
                triggerTime: anchor.subtract(
                  Duration(minutes: item.remindMinutes!),
                ),
                reference: anchor,
              );
              item.status = R9ProposalStatus.applied;
              changes.add(
                R9UndoEntry(
                  kind: R9ProposalKind.reminder,
                  recordId: reminderId,
                  fingerprint: R9RowFingerprint.reminder(
                    await _readReminder(reminderId),
                  ),
                ),
              );
            case R9ProposalKind.warn:
              break;
          }
        }
        record = buildRecord(applied: true);
      });
    } catch (error) {
      // The transaction rolled back. Nothing it staged survives, so the card
      // keeps every entry and the user can correct it and retry (U47).
      debugPrint('r9 ai review: apply failed: $error');
      for (final item in items) {
        if (item.status == R9ProposalStatus.applied) {
          item.status = R9ProposalStatus.pending;
        }
      }
      changes.clear();
      failures.add(s.aiSomeFailed(error.toString()));
      record = buildRecord(applied: false);
    }
    final appliedRecord = record;
    if (appliedRecord != null && changes.isNotEmpty) {
      _ref.read(r9AiProposalsProvider.notifier).add(appliedRecord);
    }
    return R9ProposalApplyResult(
      record: appliedRecord ?? buildRecord(applied: false),
      applied: changes.length,
      failed: failures.length,
      failures: List<String>.of(failures),
    );
  }

  Future<Todo?> _readTodo(int id) async {
    final db = _ref.read(databaseProvider);
    return (db.select(
      db.todos,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<Event?> _readEvent(int id) async {
    final db = _ref.read(databaseProvider);
    return (db.select(
      db.events,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<TaskAllocation?> _readAllocation(int id) async {
    final db = _ref.read(databaseProvider);
    return (db.select(
      db.taskAllocations,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<Reminder?> _readReminder(int id) async {
    final db = _ref.read(databaseProvider);
    return (db.select(
      db.reminders,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
  }
}

/// Undo one applied proposal. It first proves nothing it created was touched
/// afterwards; if anything was, the undo is refused with the reason rather than
/// deleting later work (U46).
class _UndoTouched implements Exception {
  const _UndoTouched();
}

Future<String> _proposalDataIdentity() async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getString('last_sync_identity') ?? 'local';
}

/// Undo one applied proposal. It first proves nothing it created was touched
/// afterwards; if anything was, the undo is refused with the reason rather than
/// deleting later work (U46).
///
/// Validation and deletion share one transaction: a row cannot change between
/// the proof and the delete, so a concurrent edit in this session cannot slip
/// through the check. The record's data identity is checked first — local ids
/// are reused across accounts and restores, and the same number in another
/// dataset is a different record.
Future<R9UndoOutcome> undoProposal(
  WidgetRef ref,
  R9ProposalRecord record,
) async {
  final s = r9s;
  final notifier = ref.read(r9AiProposalsProvider.notifier);
  final current = notifier.byId(record.id);
  if (current == null) return R9UndoOutcome.recordGone;
  final identity = await _proposalDataIdentity();
  if (current.identity != identity) return R9UndoOutcome.identityChanged;
  final db = ref.read(databaseProvider);
  final deleteTodo = ref.read(deleteTodoProvider);
  final deleteEvent = ref.read(deleteEventProvider);
  final cancelAllocation = ref.read(cancelTaskAllocationProvider);
  final deleteReminder = ref.read(deleteReminderProvider);
  // Reminders the proposal itself wrote belong to the undo, not to later work.
  final proposalReminderIds = <int>{
    for (final entry in current.undoSnapshot)
      if (entry.kind == R9ProposalKind.reminder) entry.recordId,
  };

  try {
    await RecordScope.run(db, (tx) async {
      for (final entry in current.undoSnapshot) {
        switch (entry.kind) {
          case R9ProposalKind.todo:
            final row = await (db.select(
              db.todos,
            )..where((t) => t.id.equals(entry.recordId))).getSingleOrNull();
            if (row == null) break;
            // Any later edit — title, deadline, calendar, status — invalidates
            // the signature. Child rows and plans are checked separately.
            if (entry.fingerprint != null &&
                R9RowFingerprint.todo(row) != entry.fingerprint) {
              throw const _UndoTouched();
            }
            final children = await (db.select(
              db.todos,
            )..where((t) => t.parentId.equals(entry.recordId))).get();
            final plans = await (db.select(
              db.taskAllocations,
            )..where((t) => t.todoId.equals(entry.recordId))).get();
            final tags = await (db.select(
              db.todoTags,
            )..where((t) => t.todoId.equals(entry.recordId))).get();
            final attachments =
                await (db.select(db.attachments)..where(
                      (t) =>
                          t.parentType.equals('todo') &
                          t.parentId.equals(entry.recordId),
                    ))
                    .get();
            final reminders =
                await (db.select(db.reminders)..where(
                      (t) =>
                          t.parentType.equals('todo') &
                          t.parentId.equals(entry.recordId),
                    ))
                    .get();
            if (children.isNotEmpty ||
                plans.isNotEmpty ||
                tags.isNotEmpty ||
                attachments.isNotEmpty ||
                reminders.any(
                  (reminder) => !proposalReminderIds.contains(reminder.id),
                ) ||
                row.status != 'NEEDS-ACTION' ||
                row.description != null) {
              throw const _UndoTouched();
            }
          case R9ProposalKind.event:
            final row = await (db.select(
              db.events,
            )..where((t) => t.id.equals(entry.recordId))).getSingleOrNull();
            if (row == null) break;
            if (entry.fingerprint != null &&
                R9RowFingerprint.event(row) != entry.fingerprint) {
              throw const _UndoTouched();
            }
            final tags = await (db.select(
              db.eventTags,
            )..where((t) => t.eventId.equals(entry.recordId))).get();
            final attachments =
                await (db.select(db.attachments)..where(
                      (t) =>
                          t.parentType.equals('event') &
                          t.parentId.equals(entry.recordId),
                    ))
                    .get();
            final reminders =
                await (db.select(db.reminders)..where(
                      (t) =>
                          t.parentType.equals('event') &
                          t.parentId.equals(entry.recordId),
                    ))
                    .get();
            if (tags.isNotEmpty ||
                attachments.isNotEmpty ||
                reminders.any(
                  (reminder) => !proposalReminderIds.contains(reminder.id),
                ) ||
                row.description != null) {
              throw const _UndoTouched();
            }
          case R9ProposalKind.allocation:
            final row = await (db.select(
              db.taskAllocations,
            )..where((t) => t.id.equals(entry.recordId))).getSingleOrNull();
            if (row == null) break;
            if (entry.fingerprint != null &&
                R9RowFingerprint.allocation(row) != entry.fingerprint) {
              throw const _UndoTouched();
            }
            if (row.state != 'active') throw const _UndoTouched();
          case R9ProposalKind.reminder:
            final row = await (db.select(
              db.reminders,
            )..where((t) => t.id.equals(entry.recordId))).getSingleOrNull();
            if (row == null) break;
            if (entry.fingerprint != null &&
                R9RowFingerprint.reminder(row) != entry.fingerprint) {
              throw const _UndoTouched();
            }
            if (row.isTriggered) throw const _UndoTouched();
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
    });
  } on _UndoTouched {
    return R9UndoOutcome.touched;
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

enum R9UndoOutcome { done, touched, recordGone, identityChanged }

final r9ProposalApplierProvider = Provider<R9ProposalApplier>(
  (ref) => R9ProposalApplier(ref),
);

DateTime? dueValueForAi(DateTime due, {required bool withTime}) {
  if (withTime) return due;
  return DateTime(due.year, due.month, due.day);
}
