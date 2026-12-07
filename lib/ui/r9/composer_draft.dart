import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/utils/r9_nlp.dart';
import 'format.dart';
import 'state.dart';

/// The live composer draft.
///
/// The prototype keeps exactly one draft per session: closing the composer
/// hides it, it does not destroy it, and reopening continues where the user
/// left off. That contract is what makes "write half a to-do, go look at the
/// calendar, come back" work — so the draft lives in a provider, not in a
/// widget's `State`, and the surface is a pure projection of this value.
enum R9ComposerKind { todo, event }

enum R9ComposerOrigin { today, todo, calendar }

/// What produced the draft, so the surface can prefill the fields that entry
/// implies (a calendar slot fills a plan, Search marks the origin).
class R9ComposerSeed {
  const R9ComposerSeed({
    this.kind = R9ComposerKind.todo,
    this.origin = R9ComposerOrigin.today,
    this.date,
    this.start,
    this.end,
    this.allDay = false,
    this.title,
    this.notes,
    this.location,
    this.priority = 0,
    this.planStart,
    this.planEnd,
    this.due,
    this.dueHasTime = false,
    this.calendarId,
    this.fromSearch = false,
    this.fresh = false,
    this.replace = false,
  });

  final R9ComposerKind kind;
  final R9ComposerOrigin origin;
  final DateTime? date;
  final DateTime? start;
  final DateTime? end;
  final bool allDay;
  final String? title;
  final String? notes;
  final String? location;
  final int priority;
  final DateTime? planStart;
  final DateTime? planEnd;
  final DateTime? due;
  final bool dueHasTime;
  final int? calendarId;
  final bool fromSearch;

  /// True when the caller means "start over", as opposed to merely reopening.
  final bool fresh;

  /// True only after the user explicitly confirmed "放弃并新建". A fresh entry
  /// on its own still keeps a live draft; this is the one intent that replaces
  /// it. Without this flag the confirmation was a no-op and Search reopened
  /// the old draft the user had just agreed to abandon.
  final bool replace;

  /// The same request, carrying the user's confirmed replacement intent.
  R9ComposerSeed confirmReplace() => R9ComposerSeed(
    kind: kind,
    origin: origin,
    date: date,
    start: start,
    end: end,
    allDay: allDay,
    title: title,
    notes: notes,
    location: location,
    priority: priority,
    planStart: planStart,
    planEnd: planEnd,
    due: due,
    dueHasTime: dueHasTime,
    calendarId: calendarId,
    fromSearch: fromSearch,
    fresh: fresh,
    replace: true,
  );
}

/// One suggested field the natural-language parse offered.
enum R9SuggestionAction { due, plan, eventTime, ignore }

class R9Suggestion {
  const R9Suggestion({
    required this.action,
    required this.replace,
    required this.result,
    required this.source,
  });

  final R9SuggestionAction action;

  /// True when applying would overwrite a field the user set by hand, which the
  /// prototype always confirms before writing.
  final bool replace;
  final R9NlpResult result;

  /// The title text this suggestion was computed from. A suggestion is never
  /// applied to newer text it did not parse.
  final String source;
}

class R9ComposerDraft {
  const R9ComposerDraft({
    required this.kind,
    required this.origin,
    this.title = '',
    this.notes = '',
    this.calendarId,
    this.tags = const [],
    this.reminders = const [],
    this.attachments = const [],
    this.priority = 0,
    this.due,
    this.dueHasTime = false,
    this.repeatRule,
    this.planDate,
    this.planStart,
    this.planEnd,
    this.eventStart,
    this.eventEnd,
    this.eventAllDay = false,
    this.location = '',
    this.more = false,
    this.fromSearch = false,
    this.suggestions = const [],
    this.manualDue = false,
    this.manualPlan = false,
    this.manualEventTime = false,
    this.manualCalendar = false,
    this.editTodoId,
    this.editEventId,
  });

  final R9ComposerKind kind;
  final R9ComposerOrigin origin;
  final String title;
  final String notes;
  final int? calendarId;
  final List<int> tags;
  final List<DateTime> reminders;
  final List<R9ComposerAttachment> attachments;
  final int priority;

  /// A deadline is a constraint; it is never implied by opening the composer.
  final DateTime? due;
  final bool dueHasTime;
  final String? repeatRule;

  /// A plan is independent from the deadline and only exists when the user (or
  /// a calendar slot) asked for one.
  final DateTime? planDate;
  final DateTime? planStart;
  final DateTime? planEnd;

  final DateTime? eventStart;
  final DateTime? eventEnd;
  final bool eventAllDay;
  final String location;

  final bool more;
  final bool fromSearch;
  final List<R9Suggestion> suggestions;
  final bool manualDue;
  final bool manualPlan;
  final bool manualEventTime;
  final bool manualCalendar;

  final int? editTodoId;
  final int? editEventId;

  bool get isTodo => kind == R9ComposerKind.todo;
  bool get isEditing => editTodoId != null || editEventId != null;

  /// Any real edit counts — including a calendar, all-day or time change — so
  /// the bar can show a draft dot and closing never silently throws work away.
  bool get hasContent =>
      title.trim().isNotEmpty ||
      notes.trim().isNotEmpty ||
      tags.isNotEmpty ||
      reminders.isNotEmpty ||
      attachments.isNotEmpty ||
      due != null ||
      planStart != null ||
      priority > 0 ||
      repeatRule != null ||
      location.trim().isNotEmpty ||
      isEditing ||
      manualCalendar ||
      manualEventTime;

  bool get hasPlan => planStart != null && planEnd != null;

  R9ComposerDraft copyWith({
    R9ComposerKind? kind,
    R9ComposerOrigin? origin,
    String? title,
    String? notes,
    Object? calendarId = _unset,
    List<int>? tags,
    List<DateTime>? reminders,
    List<R9ComposerAttachment>? attachments,
    int? priority,
    Object? due = _unset,
    bool? dueHasTime,
    Object? repeatRule = _unset,
    Object? planDate = _unset,
    Object? planStart = _unset,
    Object? planEnd = _unset,
    Object? eventStart = _unset,
    Object? eventEnd = _unset,
    bool? eventAllDay,
    String? location,
    bool? more,
    bool? fromSearch,
    List<R9Suggestion>? suggestions,
    bool? manualDue,
    bool? manualPlan,
    bool? manualEventTime,
    bool? manualCalendar,
    Object? editTodoId = _unset,
    Object? editEventId = _unset,
  }) {
    return R9ComposerDraft(
      kind: kind ?? this.kind,
      origin: origin ?? this.origin,
      title: title ?? this.title,
      notes: notes ?? this.notes,
      calendarId: identical(calendarId, _unset)
          ? this.calendarId
          : calendarId as int?,
      tags: tags ?? this.tags,
      reminders: reminders ?? this.reminders,
      attachments: attachments ?? this.attachments,
      priority: priority ?? this.priority,
      due: identical(due, _unset) ? this.due : due as DateTime?,
      dueHasTime: dueHasTime ?? this.dueHasTime,
      repeatRule: identical(repeatRule, _unset)
          ? this.repeatRule
          : repeatRule as String?,
      planDate: identical(planDate, _unset)
          ? this.planDate
          : planDate as DateTime?,
      planStart: identical(planStart, _unset)
          ? this.planStart
          : planStart as DateTime?,
      planEnd: identical(planEnd, _unset) ? this.planEnd : planEnd as DateTime?,
      eventStart: identical(eventStart, _unset)
          ? this.eventStart
          : eventStart as DateTime?,
      eventEnd: identical(eventEnd, _unset)
          ? this.eventEnd
          : eventEnd as DateTime?,
      eventAllDay: eventAllDay ?? this.eventAllDay,
      location: location ?? this.location,
      more: more ?? this.more,
      fromSearch: fromSearch ?? this.fromSearch,
      suggestions: suggestions ?? this.suggestions,
      manualDue: manualDue ?? this.manualDue,
      manualPlan: manualPlan ?? this.manualPlan,
      manualEventTime: manualEventTime ?? this.manualEventTime,
      manualCalendar: manualCalendar ?? this.manualCalendar,
      editTodoId: identical(editTodoId, _unset)
          ? this.editTodoId
          : editTodoId as int?,
      editEventId: identical(editEventId, _unset)
          ? this.editEventId
          : editEventId as int?,
    );
  }
}

const Object _unset = Object();

/// A file the user attached but has not written yet.
class R9ComposerAttachment {
  const R9ComposerAttachment({
    required this.fileName,
    this.mimeType,
    this.fileSize = 0,
    this.bytes,
    this.sourcePath,
  });

  final String fileName;
  final String? mimeType;
  final int fileSize;
  final List<int>? bytes;
  final String? sourcePath;
}

class R9ComposerNotifier extends Notifier<R9ComposerDraft?> {
  @override
  R9ComposerDraft? build() => null;

  R9ComposerDraft _seed(R9ComposerSeed seed, {DateTime? now}) {
    now ??= DateTime.now();
    final today = r9Day(now);
    final date = r9Day(seed.date ?? today);
    final minutes = now.hour * 60 + now.minute;
    // Round up to the next half hour by advancing a real wall-clock instant.
    // `((minutes + 29) ~/ 30) * 30 % (24*60)` wrapped 23:45 back to 00:00 of
    // the *same* day — a start in the past and an event that looked like it
    // was created yesterday. Adding the minutes to today's midnight carries
    // the overflow into tomorrow, which is the honest "next half hour".
    final rounded = ((minutes + 29) ~/ 30) * 30;
    final nextHalfHour = DateTime(
      now.year,
      now.month,
      now.day,
    ).add(Duration(minutes: rounded));
    // SPEC §6.1: a composer opened on today proposes the next half hour; on
    // another date it proposes a plain 09:00–10:00 block instead of dragging
    // the current wall clock onto that day.
    final start =
        seed.start ??
        (r9SameDay(date, today)
            ? nextHalfHour
            : DateTime(date.year, date.month, date.day, 9));
    final end =
        seed.end ??
        (seed.allDay
            ? r9AddDays(r9Day(start), 1)
            : start.add(const Duration(hours: 1)));
    // A deep link's all-day `end` names the last *visible* day; the draft and
    // the database store the exclusive midnight after it. Normalise at this
    // boundary, where the external shape is known, so the event-time picker's
    // already-exclusive end is never shifted a second time.
    final normalizedEnd = seed.allDay && seed.end != null
        ? r9AddDays(r9Day(seed.end!), 1)
        : end;
    return R9ComposerDraft(
      kind: seed.kind,
      origin: seed.origin,
      title: seed.title ?? '',
      notes: seed.notes ?? '',
      location: seed.location ?? '',
      calendarId: seed.calendarId,
      priority: seed.priority,
      due: seed.due,
      dueHasTime: seed.dueHasTime,
      planDate: seed.planStart != null ? r9Day(seed.planStart!) : null,
      planStart: seed.planStart,
      planEnd: seed.planEnd,
      eventStart: start,
      eventEnd: normalizedEnd,
      eventAllDay: seed.allDay,
      fromSearch: seed.fromSearch,
      manualDue: seed.due != null,
      manualPlan: seed.planStart != null,
    );
  }

  /// Opens a fresh draft, or continues the existing one.
  ///
  /// Three intents are distinct: reopening continues, a fresh entry requests a
  /// new object but never silently throws a live draft away, and [replace]
  /// is the caller acting on the user's explicit "discard and start over".
  void open(R9ComposerSeed seed, {DateTime? now}) {
    final existing = state;
    if (existing != null && seed.replace) {
      state = _seed(seed, now: now);
      return;
    }
    if (existing != null && seed.fresh && existing.hasContent) return;
    if (existing != null && !seed.fresh) {
      var next = existing.copyWith(origin: seed.origin);
      if (seed.title != null && next.title.isEmpty) {
        next = next.copyWith(title: seed.title);
      }
      if ((seed.location ?? '').isNotEmpty && next.location.isEmpty) {
        next = next.copyWith(location: seed.location);
      }
      if (seed.calendarId != null && !next.manualCalendar) {
        next = next.copyWith(calendarId: seed.calendarId);
      }
      // A calendar slot only fills a draft that is still empty: it must never
      // overwrite an interval the user already set.
      if (seed.planStart != null && !next.hasContent && !next.hasPlan) {
        next = next.copyWith(
          planDate: r9Day(seed.planStart!),
          planStart: seed.planStart,
          planEnd: seed.planEnd,
          manualPlan: true,
        );
      }
      state = next;
      return;
    }
    state = _seed(seed, now: now);
  }

  void close() => state = null;

  void update(R9ComposerDraft Function(R9ComposerDraft draft) change) {
    final current = state;
    if (current == null) return;
    state = change(current);
  }

  void setTitle(String title) {
    final current = state;
    if (current == null) return;
    state = current.copyWith(
      title: title,
      suggestions: _suggestionsFor(current.copyWith(title: title)),
    );
  }

  void setKind(R9ComposerKind kind) {
    final current = state;
    if (current == null || current.kind == kind) return;
    final next = current.copyWith(kind: kind);
    state = next.copyWith(suggestions: _suggestionsFor(next));
  }

  /// Recompute suggestions after a manual field change, so a chip that would
  /// overwrite the new value is offered as an explicit replace.
  void refreshSuggestions() {
    final current = state;
    if (current == null) return;
    state = current.copyWith(suggestions: _suggestionsFor(current));
  }

  void applySuggestion(R9Suggestion suggestion) {
    final current = state;
    if (current == null) return;
    // A chip acts on the text it was computed from; if the title moved on,
    // recompute first rather than applying a stale parse.
    if (suggestion.source != current.title) {
      final fresh = _suggestionsFor(current);
      final match = fresh.where((item) => item.action == suggestion.action);
      if (match.isEmpty) {
        state = current.copyWith(suggestions: fresh);
        return;
      }
      return applySuggestion(match.first);
    }
    final nlp = suggestion.result;
    final date = nlp.date ?? r9Day(DateTime.now());
    final at = nlp.hasTime
        ? DateTime(date.year, date.month, date.day, nlp.hour!, nlp.minute ?? 0)
        : date;
    switch (suggestion.action) {
      case R9SuggestionAction.due:
        state = current.copyWith(
          due: at,
          dueHasTime: nlp.hasTime,
          manualDue: true,
          suggestions: const [],
        );
      case R9SuggestionAction.plan:
        state = current.copyWith(
          planDate: date,
          planStart: nlp.hasTime ? at : null,
          planEnd: nlp.hasTime ? at.add(const Duration(hours: 1)) : null,
          manualPlan: true,
          suggestions: const [],
        );
      case R9SuggestionAction.eventTime:
        state = current.copyWith(
          eventStart: at,
          eventEnd: at.add(const Duration(hours: 1)),
          eventAllDay: false,
          manualEventTime: true,
          suggestions: const [],
        );
      case R9SuggestionAction.ignore:
        state = current.copyWith(suggestions: const []);
    }
  }

  void dismissSuggestions() {
    final current = state;
    if (current == null) return;
    state = current.copyWith(suggestions: const []);
  }

  List<R9Suggestion> _suggestionsFor(R9ComposerDraft draft) {
    if (draft.title.trim().isEmpty) return const [];
    final nlp = parseR9Nlp(
      draft.title,
      base: r9Day(DateTime.now()),
      forEvent: draft.kind == R9ComposerKind.event,
    );
    if (nlp == null || !nlp.isUsable) return const [];
    if (draft.kind == R9ComposerKind.event) {
      return [
        R9Suggestion(
          action: R9SuggestionAction.eventTime,
          replace: draft.manualEventTime || draft.eventAllDay,
          result: nlp,
          source: draft.title,
        ),
        R9Suggestion(
          action: R9SuggestionAction.ignore,
          replace: false,
          result: nlp,
          source: draft.title,
        ),
      ];
    }
    return [
      R9Suggestion(
        action: R9SuggestionAction.due,
        replace: draft.manualDue || draft.due != null,
        result: nlp,
        source: draft.title,
      ),
      R9Suggestion(
        action: R9SuggestionAction.plan,
        replace: draft.manualPlan || draft.hasPlan,
        result: nlp,
        source: draft.title,
      ),
      R9Suggestion(
        action: R9SuggestionAction.ignore,
        replace: false,
        result: nlp,
        source: draft.title,
      ),
    ];
  }
}

final r9ComposerProvider =
    NotifierProvider<R9ComposerNotifier, R9ComposerDraft?>(
      R9ComposerNotifier.new,
    );

/// Whether the composer surface is expanded. The draft itself outlives this
/// flag: minimizing hides the card and the bar offers "continue draft".
final r9ComposerOpenProvider = StateProvider<bool>((ref) => false);

/// Opens the composer and expands its surface. The draft survives minimizing,
/// so this is also "continue draft".
void openR9Composer(WidgetRef ref, R9ComposerSeed seed) {
  ref.read(r9ComposerProvider.notifier).open(seed);
  ref.read(r9ComposerOpenProvider.notifier).state = true;
  final workspace = ref.read(r9WorkspaceProvider.notifier);
  workspace.closeOverlay();
}

R9ComposerOrigin r9ComposerOriginFor(R9View view) => switch (view) {
  R9View.today => R9ComposerOrigin.today,
  R9View.todo => R9ComposerOrigin.todo,
  R9View.calendar => R9ComposerOrigin.calendar,
  R9View.me => R9ComposerOrigin.today,
};
