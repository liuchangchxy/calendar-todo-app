import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dayspark/core/theme/app_colors.dart';
import 'package:dayspark/core/theme/app_theme.dart';
import 'package:dayspark/core/theme/app_typography.dart';
import 'package:dayspark/core/utils/date_formatters.dart';
import 'package:dayspark/domain/providers/calendar_view_provider.dart';
import 'package:dayspark/domain/providers/events_provider.dart'
    show createEventProvider, calendarsProvider;
import 'package:dayspark/domain/providers/database_provider.dart';
import 'package:dayspark/domain/records/record_scope.dart';
import 'package:dayspark/domain/providers/reminders_provider.dart';
import 'package:dayspark/domain/providers/task_allocations_provider.dart';
import 'package:dayspark/domain/providers/todos_provider.dart';
import 'package:dayspark/data/local/database/app_database.dart';
import 'package:dayspark/l10n/app_localizations.dart';
import 'package:dayspark/domain/utils/default_calendar.dart';
import 'package:dayspark/domain/utils/due_semantics.dart';
import 'package:dayspark/ui/design/ds.dart';
import 'package:dayspark/ui/design/r9.dart';
import 'package:dayspark/ui/shell/workspace_scaffold.dart';
import 'package:dayspark/domain/providers/tags_provider.dart';
import 'package:dayspark/domain/providers/attachments_provider.dart';
import 'package:dayspark/domain/records/todo_recurrence.dart';
import 'package:dayspark/ui/widgets/attachment_list.dart';
import 'package:dayspark/ui/widgets/calendar/calendar_picker.dart';
import 'package:dayspark/ui/widgets/tag_chips.dart';
import 'package:dayspark/ui/widgets/todo/todo_occurrence_picker_sheet.dart';
import 'package:dayspark/ui/widgets/schedule/repeat_editor.dart';
import 'package:dayspark/ui/widgets/schedule/due_picker.dart';
import 'package:dayspark/ui/widgets/schedule/event_time_picker.dart';
import 'package:dayspark/ui/widgets/schedule/schedule_picker.dart';
import 'package:dayspark_recurrence/dayspark_recurrence.dart';
import 'package:timezone/timezone.dart' as tz;

/// The A″ composer: one sheet that writes exactly what the user expressed.
///
/// `dueDate` is only written from the 截止 row, a [TaskAllocation] only from a
/// chosen slot, and opening the sheet for a browsed day pre-fills neither — the
/// primary button says what will happen before the user taps it.
/// Which object the composer is creating. R9.1 has one composer behind the
/// bottom entry of all three workspaces; the workspace only decides which kind
/// it opens on. Switching keeps both drafts (spec §6.5).
enum ComposerKind { todo, event }

Future<void> showA2Composer(
  BuildContext context, {
  required DateTime contextDate,
  Todo? todo,
  String? occurrenceId,
  String? initialSummary,
  DateTime? initialStart,
  DateTime? initialEnd,
  ComposerKind initialKind = ComposerKind.todo,
}) {
  final composer = A2ComposerSheet(
    contextDate: contextDate,
    todo: todo,
    occurrenceId: occurrenceId,
    initialSummary: initialSummary,
    initialStart: initialStart,
    initialEnd: initialEnd,
    initialKind: todo == null ? initialKind : ComposerKind.todo,
  );
  // Desktop keeps its own overlay language: the prototype's draft card sits
  // at the bottom centre of the page — 680px, above the bar it replaced, with
  // the page still visible behind it — rather than a centred dialog. The
  // composer chooses its chrome from the same breakpoint, so the two calls
  // cannot disagree.
  //
  // A modal barrier would be a second scrim over the page for a surface that
  // is deliberately anchored to the bottom bar; the shell draws its own scrim
  // and the draft keeps the page's paper around it. Dismissing outside is
  // still a cancel, which must keep the draft (§6.7).
  if (isWorkspaceLayout(context)) {
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 160),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        return const SizedBox.shrink();
      },
      transitionBuilder: (dialogContext, animation, secondaryAnimation, child) {
        return composer;
      },
    );
  }
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Theme.of(context).extension<DsColors>()?.scrim,
    builder: (_) => composer,
  );
}

/// Everything the quick sheet has already taken from the user travels with it
/// into the full form. The route is the only channel between the two, so it
/// carries all of it.
String composerCreateRoute({
  DateTime? due,
  bool? dueHasTime,
  DateTime? start,
  DateTime? end,
  String? summary,
}) {
  final text = summary?.trim() ?? '';
  final query = <String, String>{
    if (due != null) 'due': '${due.millisecondsSinceEpoch}',
    if (due != null) 'dueHasTime': '$dueHasTime',
    if (start != null) 'start': '${start.millisecondsSinceEpoch}',
    if (end != null) 'end': '${end.millisecondsSinceEpoch}',
    if (text.isNotEmpty) 'summary': text,
  };
  if (query.isEmpty) return '/todo/new';
  return '/todo/new?${Uri(queryParameters: query).query}';
}

typedef _ReminderSelection = ({Duration? offset});

/// The in-progress Composer as it survives the sheet being dismissed.
///
/// §6.7: Esc, ×, the barrier and the back gesture only hide the sheet; the
/// draft is the user's work until they create the object or explicitly throw
/// it away. Kept in memory for the session, never written to the database.
class ComposerDraftSnapshot {
  const ComposerDraftSnapshot({
    required this.kind,
    required this.title,
    required this.location,
    required this.notes,
    required this.due,
    required this.dueHasTime,
    required this.start,
    required this.end,
    required this.calendarId,
    required this.priority,
    required this.todoReminderOffsets,
    required this.eventReminderOffsets,
    required this.eventStart,
    required this.eventEnd,
    required this.allDay,
    required this.eventRrule,
    required this.todoTagIds,
    required this.eventTagIds,
    required this.todoAttachments,
    required this.eventAttachments,
    required this.todoRrule,
    required this.todoStartDate,
    required this.moreOpen,
    required this.planOpen,
  });

  final ComposerKind kind;
  final String title;
  final String location;
  final String notes;
  final DateTime? due;
  final bool? dueHasTime;
  final DateTime? start;
  final DateTime? end;
  final int? calendarId;
  final int priority;
  final List<Duration> todoReminderOffsets;
  final List<Duration> eventReminderOffsets;
  final DateTime eventStart;
  final DateTime eventEnd;
  final bool allDay;
  final String? eventRrule;
  final Set<int> todoTagIds;
  final Set<int> eventTagIds;
  final List<DraftAttachment> todoAttachments;
  final List<DraftAttachment> eventAttachments;
  final String? todoRrule;
  final DateTime? todoStartDate;
  final bool moreOpen;
  final bool planOpen;
}

class ComposerDraftController extends StateNotifier<ComposerDraftSnapshot?> {
  ComposerDraftController() : super(null);

  ComposerDraftSnapshot? get current => state;

  void keep(ComposerDraftSnapshot draft) {
    if (!mounted) return;
    state = draft;
  }

  void discard() {
    if (!mounted) return;
    state = null;
  }
}

/// Session-scoped (not auto-disposed): a draft has to outlive the sheet.
final composerDraftProvider =
    StateNotifierProvider<ComposerDraftController, ComposerDraftSnapshot?>(
      (ref) => ComposerDraftController(),
    );

class A2ComposerSheet extends ConsumerStatefulWidget {
  const A2ComposerSheet({
    super.key,
    required this.contextDate,
    this.todo,
    this.occurrenceId,
    this.initialSummary,
    this.initialStart,
    this.initialEnd,
    this.initialKind = ComposerKind.todo,
  });

  final DateTime contextDate;
  final Todo? todo;

  /// The occurrence this composer is scheduling, when the detail was opened
  /// from one (R9.1 §13.1). Without it a recurring todo would ask again.
  final String? occurrenceId;

  /// A prefilled title for a brand-new item (§14.5): search offers "create a
  /// task/event with this title" when nothing matched. It is a title only —
  /// no due date, no allocation, no calendar inheritance.
  final String? initialSummary;
  final DateTime? initialStart;
  final DateTime? initialEnd;
  final ComposerKind initialKind;

  @override
  ConsumerState<A2ComposerSheet> createState() => _A2ComposerSheetState();
}

class _A2ComposerSheetState extends ConsumerState<A2ComposerSheet> {
  late final TextEditingController _title;

  /// Owns Enter on the title field. A multiline TextField does not expose
  /// "submit", so the key is handled on the Focus attached to it.
  late final FocusNode _titleFocus;
  late final TextEditingController _location;
  DateTime? _due;

  /// §5.5: whether [_due] carries a clock. Null means no deadline at all.
  bool? _dueHasTime;
  DateTime? _start;
  DateTime? _end;
  int? _calendarId;
  int _priority = 0;
  // §6.5: Reminders are a list in the formal Domain, and the same draft is
  // shared by both kinds. Storing the offsets per kind is what keeps an event
  // alarm from becoming a todo alarm when the user flips the switch.
  List<Duration> _todoReminderOffsets = const [];
  List<Duration> _eventReminderOffsets = const [];
  bool _planOpen = false;
  bool _saving = false;
  bool _writeFailed = false;
  String? _occurrenceId;
  Todo? _boundTodo;

  /// §6.7: true once the object was actually created. Only then (or on an
  /// explicit discard) may the session draft be thrown away.
  bool _completed = false;
  bool _restoredDraft = false;
  late final ComposerDraftController _draftStore;

  // ---- event draft (kept while the user switches back to todo) ----
  late ComposerKind _kind;
  late DateTime _eventStart;
  late DateTime _eventEnd;
  bool _allDay = false;
  String? _eventRrule;

  // ---- §6.5 expanded fields: one draft, not a second form ----
  // Notes, tags, attachments and Repeat are part of the same Composer Draft.
  // They used to live behind "…", which jumped to /todo/new or /event/new —
  // the spec forbids a second full form. They now expand in place.
  late final TextEditingController _notes;
  bool _moreOpen = false;
  Set<int> _todoTagIds = {};
  Set<int> _eventTagIds = {};
  List<DraftAttachment> _todoAttachments = const [];
  List<DraftAttachment> _eventAttachments = const [];
  String? _todoRrule;
  DateTime? _todoStartDate;

  // The mode is the binding, not a separate flag: switching to "create" drops
  // the todo so nothing can be written against it by accident.
  bool get _scheduling => _boundTodo != null;

  bool get _creatingEvent => !_scheduling && _kind == ComposerKind.event;

  /// The reminder set of the draft being edited. Each kind keeps its own, so
  /// a reminder picked for an event never silently becomes a todo reminder.
  List<Duration> get _reminderOffsets =>
      _creatingEvent ? _eventReminderOffsets : _todoReminderOffsets;

  void _setReminderOffsets(List<Duration> value) => setState(() {
    if (_creatingEvent) {
      _eventReminderOffsets = value;
    } else {
      _todoReminderOffsets = value;
    }
  });

  /// The object a reminder counts back from, per kind (§6.5): an event from
  /// its start, a todo from its plan or its deadline. Null means "no anchor
  /// yet", which is what the picker reports rather than inventing one.
  DateTime? get _reminderAnchor =>
      _creatingEvent ? _eventStart : (_start ?? _due);

  Set<int> get _tagIds => _creatingEvent ? _eventTagIds : _todoTagIds;

  void _setTagIds(Set<int> value) => setState(() {
    if (_creatingEvent) {
      _eventTagIds = value;
    } else {
      _todoTagIds = value;
    }
  });

  List<DraftAttachment> get _attachments =>
      _creatingEvent ? _eventAttachments : _todoAttachments;

  void _setAttachments(List<DraftAttachment> value) => setState(() {
    if (_creatingEvent) {
      _eventAttachments = value;
    } else {
      _todoAttachments = value;
    }
  });

  /// The repeat rule of the draft being edited; each kind owns its own.
  String? get _rrule => _creatingEvent ? _eventRrule : _todoRrule;

  void _setRrule(String? value) => setState(() {
    if (_creatingEvent) {
      _eventRrule = value;
    } else {
      _todoRrule = value;
    }
  });

  /// The date a repeat rule counts from — the only date each kind has.
  DateTime? get _repeatAnchor =>
      _creatingEvent ? _eventStart : (_todoStartDate ?? _due);

  bool get _dueChanged => _due != _boundTodo?.dueDate;

  static bool _isRecurring(Todo? todo) =>
      todo != null && todo.rrule != null && todo.rrule!.isNotEmpty;

  /// R9.1 §6.1: the calendar's composer opens on the browsed day — the nearest
  /// half hour when that day is today, otherwise 09:00–10:00.
  DateTime _defaultEventStart() {
    final day = widget.contextDate;
    final now = DateTime.now();
    final sameDay =
        day.year == now.year && day.month == now.month && day.day == now.day;
    if (!sameDay) return DateTime(day.year, day.month, day.day, 9);
    final minutes = now.minute < 30 ? 30 : 60;
    return DateTime(
      now.year,
      now.month,
      now.day,
      now.hour,
    ).add(Duration(minutes: minutes));
  }

  @override
  void initState() {
    super.initState();
    _draftStore = ref.read(composerDraftProvider.notifier);
    _title = TextEditingController();
    // Scoped to the title field: the IME composing state lives on this
    // controller, and Enter must only create when no candidate is open.
    _titleFocus = FocusNode(
      debugLabel: 'a2-composer-title',
      onKeyEvent: _onTitleKey,
    );
    _location = TextEditingController();
    _notes = TextEditingController();
    _boundTodo = widget.todo;
    _kind = widget.initialKind;
    _eventStart = widget.initialStart ?? _defaultEventStart();
    _eventEnd = widget.initialEnd ?? _eventStart.add(const Duration(hours: 1));
    // A create draft (no bound todo) is session state. Editing or scheduling
    // an existing object never adopts it — that would write one object's
    // fields onto another.
    final kept = widget.todo == null ? _draftStore.current : null;
    if (kept != null &&
        (widget.initialSummary == null ||
            kept.title.trim() == widget.initialSummary!.trim())) {
      _restore(kept);
      _restoredDraft = true;
      return;
    }
    _title.text = widget.todo?.summary ?? widget.initialSummary ?? '';
    _due = widget.todo?.dueDate;
    _dueHasTime = widget.todo == null
        ? null
        : dueHasClock(widget.todo!.dueDate, explicit: widget.todo!.dueHasTime);
    _start = widget.initialStart;
    _end = widget.initialEnd;
    _priority = widget.todo?.priority ?? 0;
    _calendarId = widget.todo?.calendarId;
    _occurrenceId = widget.occurrenceId;
    _planOpen = _start != null;
  }

  void _restore(ComposerDraftSnapshot draft) {
    _kind = draft.kind;
    _title.text = draft.title;
    _location.text = draft.location;
    _notes.text = draft.notes;
    _due = draft.due;
    _dueHasTime = draft.dueHasTime;
    _start = draft.start;
    _end = draft.end;
    _priority = draft.priority;
    _calendarId = draft.calendarId;
    _todoReminderOffsets = draft.todoReminderOffsets;
    _eventReminderOffsets = draft.eventReminderOffsets;
    _eventStart = draft.eventStart;
    _eventEnd = draft.eventEnd;
    _allDay = draft.allDay;
    _eventRrule = draft.eventRrule;
    _todoTagIds = {...draft.todoTagIds};
    _eventTagIds = {...draft.eventTagIds};
    _todoAttachments = draft.todoAttachments;
    _eventAttachments = draft.eventAttachments;
    _todoRrule = draft.todoRrule;
    _todoStartDate = draft.todoStartDate;
    _moreOpen = draft.moreOpen;
    _planOpen = draft.planOpen;
  }

  ComposerDraftSnapshot _snapshot() => ComposerDraftSnapshot(
    kind: _kind,
    title: _title.text,
    location: _location.text,
    notes: _notes.text,
    due: _due,
    dueHasTime: _dueHasTime,
    start: _start,
    end: _end,
    calendarId: _calendarId,
    priority: _priority,
    todoReminderOffsets: _todoReminderOffsets,
    eventReminderOffsets: _eventReminderOffsets,
    eventStart: _eventStart,
    eventEnd: _eventEnd,
    allDay: _allDay,
    eventRrule: _eventRrule,
    todoTagIds: {..._todoTagIds},
    eventTagIds: {..._eventTagIds},
    todoAttachments: _todoAttachments,
    eventAttachments: _eventAttachments,
    todoRrule: _todoRrule,
    todoStartDate: _todoStartDate,
    moreOpen: _moreOpen,
    planOpen: _planOpen,
  );

  /// True when the sheet holds something the user actually entered. A sheet
  /// opened and dismissed without typing is not a draft worth resurrecting.
  bool get _hasDraftContent =>
      _title.text.trim().isNotEmpty ||
      _notes.text.trim().isNotEmpty ||
      _location.text.trim().isNotEmpty ||
      _due != null ||
      _start != null ||
      _todoReminderOffsets.isNotEmpty ||
      _eventReminderOffsets.isNotEmpty ||
      _todoTagIds.isNotEmpty ||
      _eventTagIds.isNotEmpty ||
      _todoAttachments.isNotEmpty ||
      _eventAttachments.isNotEmpty ||
      _todoRrule != null ||
      _eventRrule != null;

  void _setKind(ComposerKind kind) {
    if (kind == _kind) return;
    setState(() => _kind = kind);
  }

  void _setMode(bool scheduling) {
    if (scheduling == _scheduling) return;
    setState(() {
      _boundTodo = scheduling ? widget.todo : null;
      // A different series has a different set of occurrences.
      _occurrenceId = null;
    });
  }

  void _setSlot(DateTime? start, DateTime? end) {
    setState(() {
      _start = start;
      _end = end;
      // The chosen occurrence belongs to the previous slot's day.
      _occurrenceId = null;
    });
  }

  @override
  void dispose() {
    // Dismissing the sheet keeps a create draft for the next open (§6.7).
    // Success and an explicit discard both clear it before we get here.
    // Capture the values now, write them after unmount: Riverpod forbids
    // modifying a provider during dispose.
    if (!_completed && widget.todo == null && _hasDraftContent) {
      final draft = _snapshot();
      Future.microtask(() => _draftStore.keep(draft));
    }
    _titleFocus.dispose();
    _title.dispose();
    _location.dispose();
    _notes.dispose();
    super.dispose();
  }

  String _md(DateTime d) => '${d.month}/${d.day}';

  String _mdhm(DateTime d) =>
      '${d.month}/${d.day} ${DateFormatters.formatTime(d)}';

  // §5.5: midnight can be an explicit date+time. The stored kind decides,
  // never the clock reading.
  bool _hasClock(DateTime d) => _dueHasTime ?? (d.hour != 0 || d.minute != 0);

  String _dueText(DateTime d) => _hasClock(d) ? _mdhm(d) : _md(d);

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// A deadline on the slot's own day only needs its clock time: the date is
  /// already carried by the plan half of the label. A date-only deadline keeps
  /// its date, or "00:00" would read as a time the user never set.
  String _dueTextAgainst(DateTime due, DateTime? slotDay) =>
      _hasClock(due) && slotDay != null && _sameDay(due, slotDay)
      ? DateFormatters.formatTime(due)
      : _dueText(due);

  String _range(DateTime start, DateTime end, {bool includeDate = false}) {
    final startClock = DateFormatters.formatTime(start);
    final endClock = DateFormatters.formatTime(end);
    if (!includeDate) return '$startClock–$endClock';
    final sameDay =
        start.year == end.year &&
        start.month == end.month &&
        start.day == end.day;
    if (sameDay) return '${_md(start)} $startClock–$endClock';
    return '${_md(start)} $startClock–${_md(end)} $endClock';
  }

  Future<void> _pickDue() async {
    final result = await showDuePicker(
      context,
      initial: _due ?? widget.contextDate,
      initialHasTime: _dueHasTime == true,
      allowClear: _due != null,
    );
    if (result == null || !mounted) return;
    setState(() {
      if (result.cleared) {
        _due = null;
        _dueHasTime = null;
      } else {
        _due = result.date;
        _dueHasTime = result.hasTime;
      }
    });
  }

  Future<void> _pickCustomSlot() async {
    final picked = await showSchedulePicker(
      context,
      initialStart:
          _start ??
          DateTime(
            widget.contextDate.year,
            widget.contextDate.month,
            widget.contextDate.day,
            9,
          ),
      initialEnd: _end,
    );
    if (picked == null || !mounted) return;
    _setSlot(picked.start, picked.end);
    setState(() => _planOpen = true);
  }

  Future<void> _pickReminder() async {
    final l = AppLocalizations.of(context)!;
    final options = <(Duration?, String)>[
      (null, l.remindNone),
      (Duration.zero, l.remindOnTime),
      (const Duration(minutes: 5), l.remindMinutesBefore(5)),
      (const Duration(minutes: 10), l.remindMinutesBefore(10)),
      (const Duration(minutes: 30), l.remindMinutesBefore(30)),
      (const Duration(hours: 1), l.remindHoursBefore(1)),
      (const Duration(days: 1), l.remindDaysBefore(1)),
    ];
    // `null` is the sheet being dismissed; choosing "No reminder" has to be a
    // value that survives the trip back, or the two are indistinguishable.
    final current = _reminderOffsets;
    final picked = await showDsSheet<_ReminderSelection>(
      context: context,
      title: l.reminder,
      body: Column(
        children: [
          for (final option in options)
            DsSettingRow(
              label: option.$2,
              selected: option.$1 != null && current.contains(option.$1),
              trailing: option.$1 != null && current.contains(option.$1)
                  ? Icon(
                      CupertinoIcons.checkmark,
                      size: 17,
                      color: context.ds.primary,
                    )
                  : null,
              onTap: () => Navigator.of(
                context,
              ).pop<_ReminderSelection>((offset: option.$1)),
            ),
        ],
      ),
    );
    if (picked == null || !mounted) return;
    if (picked.offset == null) {
      // The picker renders the empty choice as "No reminder"; the state it
      // writes is the same empty set the sheet started with.
      _setReminderOffsets(const []);
      return;
    }
    // The reminder is stored as an offset, but it can only exist if *this*
    // kind of draft has something to count from: an event counts from its
    // start, a todo from its plan or its deadline.
    if (_reminderAnchor == null) {
      _toast(l.reminderNeedsAnchor);
      return;
    }
    // One row picks one reminder: it replaces the set rather than stacking a
    // second alarm on a task the user believes has one.
    _setReminderOffsets([picked.offset!]);
  }

  Future<void> _pickCalendar() async {
    final picked = await pickCalendar(context, ref, selectedId: _calendarId);
    if (picked != null && mounted) setState(() => _calendarId = picked);
  }

  Future<void> _pickPriority() async {
    final l = AppLocalizations.of(context)!;
    final picked = await showDsSheet<int>(
      context: context,
      title: l.priority,
      body: Column(
        children: [
          for (final entry in [
            (0, l.priorityNone),
            (9, l.priorityLow),
            (5, l.priorityMedium),
            (1, l.priorityHigh),
          ])
            DsSettingRow(
              label: entry.$2,
              selected: _priority == entry.$1,
              onTap: () => Navigator.of(context).pop(entry.$1),
            ),
        ],
      ),
    );
    if (picked != null && mounted) setState(() => _priority = picked);
  }

  // ---- event time ----

  /// §5.7: start, end and All-day live in one temporary surface. Nothing is
  /// written unless the user applies it, and a cancelled picker leaves the
  /// draft exactly as it was.
  Future<void> _pickEventTime() async {
    final picked = await showEventTimePicker(
      context,
      start: _eventStart,
      end: _eventEnd,
      isAllDay: _allDay,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _eventStart = picked.start;
      _eventEnd = picked.end;
      _allDay = picked.isAllDay;
    });
  }

  String _eventRangeText(AppLocalizations l) {
    if (_allDay) {
      final endInclusive = _eventEnd.subtract(const Duration(days: 1));
      final sameDay = _sameDay(_eventStart, endInclusive);
      return sameDay
          ? '${_md(_eventStart)} · ${l.allDay}'
          : '${_md(_eventStart)}–${_md(endInclusive)} · ${l.allDay}';
    }
    return _range(_eventStart, _eventEnd, includeDate: true);
  }

  /// §5.6: planning a *new* task may cross midnight, but that block would be
  /// a single record spanning two days, which the Calendar treats as one
  /// entry. Planning an existing task is limited to its own day so the
  /// occurrence picker and the calendar agree on which day was asked for.
  ///
  /// §6.5: the Composer *is* the full draft. "More" expands the same draft in
  /// place — notes, tags, attachments, repeat — it never hops to a second
  /// form. Jumping to /todo/new or /event/new lost the sheet's other fields,
  /// and the spec forbids a second Full Form outright.
  void _toggleMore() => setState(() => _moreOpen = !_moreOpen);

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// The draft's promise is literal: the footer says Enter creates. In a
  /// multiline title field Enter would otherwise insert a newline, so it is
  /// handled here — except while an IME is composing, where Enter commits the
  /// candidate and must never create anything (the prototype's U74 rule).
  KeyEventResult _onTitleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final enter =
        event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.numpadEnter;
    if (!enter) return KeyEventResult.ignored;
    final composing = _title.value.composing.isValid;
    if (composing) return KeyEventResult.ignored;
    if (HardwareKeyboard.instance.isShiftPressed) return KeyEventResult.ignored;
    if (_canSave) {
      unawaited(_save());
    } else if (_title.text.trim().isEmpty) {
      _toast(AppLocalizations.of(context)!.composerNeedTitle);
    }
    return KeyEventResult.handled;
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context)!;
    final title = _title.text.trim();
    if (_saving) return;
    if (!_scheduling && title.isEmpty) return;
    if (_scheduling && (_start == null || _end == null)) return;
    if (_creatingEvent) return _saveEvent(title);
    setState(() {
      _saving = true;
      _writeFailed = false;
    });
    try {
      if (_scheduling) {
        final todo = _boundTodo!;
        final recurring = _isRecurring(todo);
        // A recurring series has no single occurrence to plan: the writer
        // refuses an allocation without one, so ask which instance this slot
        // belongs to (the picker opens on the planned day). Asking again after
        // a failed write would let a retry land on a different occurrence.
        if (recurring && _occurrenceId == null) {
          final picked = await TodoOccurrencePickerSheet.show(
            context,
            ref: ref,
            todo: todo,
            anchorDate: _start,
          );
          if (picked == null) {
            if (mounted) setState(() => _saving = false);
            return;
          }
          _occurrenceId = picked.occurrenceId;
        }
        if (!mounted) return;
        final start = _start!;
        final end = _end!;
        final due = _due;
        final writeDue = _dueChanged;
        await RecordScope.run(ref.read(databaseProvider), (tx) async {
          await ref.read(createTaskAllocationProvider)(
            todoId: todo.id,
            startAt: start,
            endAt: end,
            occurrenceId: recurring ? _occurrenceId : null,
          );
          // A recurring series carries its due date as part of the series
          // spec; writing the column alone is refused, so the row stays
          // read-only for those and only the block moves.
          if (writeDue && !recurring) {
            await ref.read(updateTodoProvider)(
              todo.id,
              TodosCompanion(dueDate: Value(due)),
            );
          }
        });
        if (!mounted) return;
        _landOn(start);
        Navigator.of(context).pop();
        _toast(l.planToDate(_md(start)));
        return;
      }
      final calendars = await ref.read(calendarsProvider.future);
      if (calendars.isEmpty) {
        _toast(l.noCalendar);
        setState(() => _saving = false);
        return;
      }
      final calendarId = _calendarId ?? defaultCalendarIdOf(calendars)!;
      final due = _due;
      final start = _start;
      final end = _end;
      final priority = _priority;
      final description = _notes.text.trim();
      final reminders = _todoReminderOffsets;
      final tags = _todoTagIds;
      final attachments = _todoAttachments;
      final bytes = await _resolveStagedBytes(attachments);
      if (!mounted) return;
      await RecordScope.run(ref.read(databaseProvider), (tx) async {
        final todoId = await ref.read(createTodoProvider)(
          calendarId: calendarId,
          summary: title,
          priority: priority,
          status: 'NEEDS-ACTION',
          dueDate: due,
          // The deadline picker says whether it carries a clock (§5.5); the
          // kind must not be inferred from a 00:00 hour.
          dueHasTime: due == null ? null : (_dueHasTime ?? false),
          description: description.isEmpty ? null : description,
          rrule: _todoRrule,
          recurrenceSpec: _todoRecurrenceSpec(),
        );
        if (start != null && end != null) {
          await ref.read(createTaskAllocationProvider)(
            todoId: todoId,
            startAt: start,
            endAt: end,
          );
        }
        await _writeAssociations(
          tx,
          parentType: 'todo',
          parentId: todoId,
          reminderAnchor: start ?? due,
          reminderOffsets: reminders,
          tagIds: tags,
          attachments: attachments,
          bytes: bytes,
        );
      });
      if (!mounted) return;
      if (start != null) {
        _landOn(start);
        _finishDraft();
        Navigator.of(context).pop();
        _toast(l.planToDate(_md(start)));
        return;
      }
      _finishDraft();
      Navigator.of(context).pop();
      _toast(l.todoCreated);
    } catch (error) {
      debugPrint('composer: save failed: $error');
      if (!mounted) return;
      // The draft is the user's work: keep the sheet, every field and the
      // chosen occurrence, and mark the write as not done so a retry is
      // obviously a retry.
      setState(() {
        _saving = false;
        _writeFailed = true;
      });
    }
  }

  /// The object exists: the draft has done its job.
  void _finishDraft() {
    _completed = true;
    _draftStore.discard();
  }

  /// §6.7: the user may also throw the draft away on purpose; that is the
  /// other event that clears it.
  void _discardDraft() {
    _draftStore.discard();
    _completed = true;
    Navigator.of(context).pop();
  }

  // ------------------------------------------------------- §6.5 draft writes

  /// Resolves the bytes of every staged attachment before the write starts.
  ///
  /// A source file that disappeared has to fail the save before anything is
  /// inserted, otherwise the sheet reports success over a row whose bytes were
  /// never captured. Mirrors what the full form does for its own draft.
  Future<List<List<int>?>> _resolveStagedBytes(
    List<DraftAttachment> items,
  ) async {
    final out = <List<int>?>[];
    for (final item in items) {
      if (item.id != null) {
        out.add(item.bytes);
        continue;
      }
      out.add(
        await ref.read(stageAttachmentProvider)(
          bytes: item.bytes,
          sourcePath: item.sourcePath,
          fileName: item.fileName,
        ),
      );
    }
    return out;
  }

  /// Writes the reminder set and attachments of a just-created object.
  Future<void> _writeAssociations(
    RecordScope tx, {
    required String parentType,
    required int parentId,
    required DateTime? reminderAnchor,
    required List<Duration> reminderOffsets,
    required Set<int> tagIds,
    required List<DraftAttachment> attachments,
    required List<List<int>?> bytes,
  }) async {
    if (reminderAnchor != null) {
      for (final offset in reminderOffsets) {
        await ref.read(createReminderProvider)(
          parentType: parentType,
          parentId: parentId,
          triggerTime: reminderAnchor.subtract(offset),
        );
      }
    }
    for (final tagId in tagIds) {
      if (parentType == 'event') {
        await ref.read(addTagToEventProvider)(eventId: parentId, tagId: tagId);
      } else {
        await ref.read(addTagToTodoProvider)(todoId: parentId, tagId: tagId);
      }
    }
    final stagedFiles = <String?>[];
    for (var i = 0; i < attachments.length; i++) {
      final item = attachments[i];
      final data = bytes[i];
      if (data == null) continue;
      await ref.read(insertAttachmentRowProvider)(
        tx,
        parentType: parentType,
        parentId: parentId,
        fileName: item.fileName,
        mimeType: item.mimeType,
        data: data,
        onFileWritten: stagedFiles.add,
      );
    }
  }

  RecurrenceSpec? _todoRecurrenceSpec() {
    final rule = _todoRrule;
    if (rule == null) return null;
    final date = _repeatAnchor;
    if (date == null) {
      throw StateError('Recurring Todo requires an anchor date.');
    }
    final local = date.toLocal();
    final asDate = date.hour == 0 && date.minute == 0;
    ensureTodoRecurrenceTimeZonesInitialized();
    return RecurrenceSpec.parse(
      anchor: RecurrenceAnchor(
        source: _todoStartDate != null
            ? RecurrenceAnchorSource.start
            : RecurrenceAnchorSource.due,
        value: asDate
            ? LocalDate(local.year, local.month, local.day)
            : LocalDateTime(
                local.year,
                local.month,
                local.day,
                local.hour,
                local.minute,
                local.second,
              ),
      ),
      // The zone is the device's; the user is never asked for one.
      timeZone: tz.local.name,
      rrule: rule.startsWith('RRULE:') ? rule.substring(6) : rule,
    );
  }

  Future<void> _saveEvent(String title) async {
    final l = AppLocalizations.of(context)!;
    setState(() {
      _saving = true;
      _writeFailed = false;
    });
    try {
      final calendars = await ref.read(calendarsProvider.future);
      if (calendars.isEmpty) {
        _toast(l.noCalendar);
        if (mounted) setState(() => _saving = false);
        return;
      }
      final calendarId = _calendarId ?? defaultCalendarIdOf(calendars)!;
      final start = _eventStart;
      final end = _eventEnd.isAfter(_eventStart)
          ? _eventEnd
          : _eventStart.add(const Duration(hours: 1));
      final location = _location.text.trim();
      final description = _notes.text.trim();
      final reminders = _eventReminderOffsets;
      final tags = _eventTagIds;
      final attachments = _eventAttachments;
      final bytes = await _resolveStagedBytes(attachments);
      if (!mounted) return;
      await RecordScope.run(ref.read(databaseProvider), (tx) async {
        final eventId = await ref.read(createEventProvider)(
          calendarId: calendarId,
          summary: title,
          startDt: start,
          endDt: end,
          isAllDay: _allDay,
          description: description.isEmpty ? null : description,
          location: location.isEmpty ? null : location,
          rrule: _eventRrule,
        );
        await _writeAssociations(
          tx,
          parentType: 'event',
          parentId: eventId,
          reminderAnchor: start,
          reminderOffsets: reminders,
          tagIds: tags,
          attachments: attachments,
          bytes: bytes,
        );
      });
      if (!mounted) return;
      _landOn(start);
      _finishDraft();
      Navigator.of(context).pop();
      _toast(l.eventCreated);
    } catch (error) {
      debugPrint('composer: event save failed: $error');
      if (!mounted) return;
      setState(() {
        _saving = false;
        _writeFailed = true;
      });
    }
  }

  /// A write the user asked for happened on [day]; leaving the calendar on the
  /// day they were looking at made them hunt for the block they just made.
  void _landOn(DateTime day) {
    ref.read(viewedDateProvider.notifier).state = DateTime(
      day.year,
      day.month,
      day.day,
    );
  }

  List<(DateTime, DateTime)> _recommendedSlots() {
    final day = widget.contextDate;
    DateTime at(int hour) => DateTime(day.year, day.month, day.day, hour);
    return [
      (at(9), at(10)),
      (at(12), at(13)),
      (at(14), at(15)),
      (at(16), at(17)),
      (at(19), at(20)),
    ];
  }

  /// The button is the promise: verb from the mode, then every field this
  /// save will actually write, values inline. Fields nobody touched are not
  /// named, and the order is fixed — plan before deadline.
  String _primaryLabel(AppLocalizations l) {
    if (_creatingEvent) {
      if (_title.text.trim().isEmpty) return l.composerCreateEvent;
      return '${l.addEventShort} · ${_eventRangeText(l)}';
    }
    final hasSlot = _start != null && _end != null;
    final ready = _scheduling ? hasSlot : _title.text.trim().isNotEmpty;
    // A disabled button must not promise a result it cannot produce: it asks
    // for the missing input instead. The empty create state names the action
    // the prototype's primary button shows.
    if (!ready) {
      return _scheduling ? l.composerNoSlot : l.composerCreateTodo;
    }
    final due = _due;
    // An existing task's deadline is only part of the promise when it moved;
    // a series carries its deadline in the recurrence spec, so it stays put.
    final writesDue = _scheduling
        ? due != null && _dueChanged && !_isRecurring(_boundTodo)
        : due != null;
    final plan = hasSlot ? _range(_start!, _end!, includeDate: true) : null;
    if (plan != null && writesDue) {
      // When the deadline lands on the slot's own day, the plan half can drop
      // its date and the deadline keeps only its clock: one day, said once.
      // On different days both halves keep their date.
      final sameDay = _sameDay(due, _start!);
      final planText = sameDay
          ? l.plannedShortRangeLabel(_range(_start!, _end!))
          : l.plannedShortRangeLabel(plan);
      final dueText = _dueTextAgainst(due, sameDay ? _start : null);
      final fields = '$planText · ${l.dueValueLabel(dueText)}';
      return '${_scheduling ? l.schedule : l.save} ($fields)';
    }
    if (plan != null) {
      // Scheduling says where the existing task goes ("安排到 …"), creating
      // says what a new one becomes ("计划执行到 …"). Both are existing keys;
      // they differ only in the verb, which is the whole point.
      return _scheduling ? l.planToDate(plan) : l.savePlannedTo(plan);
    }
    if (writesDue) return l.saveWithDueDate(_dueText(due));
    return l.saveToUnplanned;
  }

  bool get _canSave =>
      !_saving &&
      (_creatingEvent
          ? _title.text.trim().isNotEmpty
          : _scheduling
          ? _start != null && _end != null
          : _title.text.trim().isNotEmpty);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final ds = context.ds;
    final desktop = isWorkspaceLayout(context);
    final calendars = ref.watch(calendarsProvider).valueOrNull ?? const [];
    final shortcuts = <ShortcutActivator, VoidCallback>{
      // Escape is the desktop way out of a sheet. The create field already
      // owns focus; scheduling mode has no field, so the wrapper takes it.
      const SingleActivator(LogicalKeyboardKey.escape): () =>
          Navigator.of(context).maybePop(),
    };

    if (desktop) {
      // The prototype's draft card: 680px, anchored to the bottom centre over
      // the bar it replaced, with the page still visible around it. It is a
      // draft, not a dialog — no title row, no 50px field rows. The kind
      // switch, the title, the field chips, "更多" and the two actions are the
      // whole surface, and the primary button names what it will write.
      //
      // A modal route still owns the focus scope, so Tab cannot wander into
      // the page behind the draft, and Escape keeps the draft and closes.
      return CallbackShortcuts(
        bindings: shortcuts,
        child: Focus(
          autofocus: true,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: EdgeInsets.only(
                left: 26,
                right: 26,
                bottom: 18 + MediaQuery.viewInsetsOf(context).bottom,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: R9Size.composerWidth,
                ),
                child: _desktopDraft(ds, l, calendars),
              ),
            ),
          ),
        ),
      );
    }

    // The phone's draft is the same surface as the desktop's, one density
    // step up: 16px title, 30px chips, 38px actions, and a sheet radius. The
    // prototype's `m-cdraft` has no title row either — the kind switch, the
    // input, the chips and the actions are the whole draft.
    return CallbackShortcuts(
      bindings: shortcuts,
      child: Focus(
        autofocus: _scheduling,
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.92,
            ),
            decoration: BoxDecoration(
              color: ds.surface,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(18),
              ),
              border: Border(top: BorderSide(color: ds.line)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 6, 0),
                  child: Row(
                    children: [
                      if (widget.todo != null)
                        _ModeSwitch(
                          ds: ds,
                          l: l,
                          scheduling: _scheduling,
                          onMode: _setMode,
                        )
                      else
                        _DraftKindSwitch(
                          ds: ds,
                          l: l,
                          kind: _kind,
                          onKind: _setKind,
                        ),
                      const Spacer(),
                      _DraftIcon(
                        key: const ValueKey('a2-composer-more'),
                        icon: _moreOpen
                            ? CupertinoIcons.chevron_down
                            : CupertinoIcons.ellipsis,
                        tooltip: _scheduling
                            ? l.scheduleTodoDesc
                            : l.composerMore,
                        onPressed: _scheduling ? null : _toggleMore,
                        mobile: true,
                      ),
                      _DraftIcon(
                        key: const ValueKey('a2-composer-minimize'),
                        icon: CupertinoIcons.chevron_down,
                        tooltip: l.collapseLabel,
                        onPressed: () => Navigator.of(context).maybePop(),
                        mobile: true,
                      ),
                      _DraftIcon(
                        key: const ValueKey('a2-composer-discard'),
                        icon: CupertinoIcons.xmark,
                        tooltip: l.composerDiscardDraft,
                        onPressed: _discardDraft,
                        mobile: true,
                      ),
                    ],
                  ),
                ),
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
                    child: _draftBody(ds, l, calendars, mobile: true),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: ds.lineSoft)),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Row(
                      children: [
                        // The hint is the first thing to give way: the actions
                        // must never be pushed off a 390px footer. The hint
                        // takes what the buttons leave; a long promise label
                        // is capped so it cannot swallow the whole line.
                        Expanded(child: _draftHint(ds, l)),
                        const SizedBox(width: 8),
                        if (_writeFailed) ...[
                          Flexible(child: _writeFailureLabel(ds, l)),
                          const SizedBox(width: 8),
                        ],
                        _DraftButton(
                          label: l.cancel,
                          height: 38,
                          onPressed: () => Navigator.of(context).maybePop(),
                        ),
                        const SizedBox(width: 8),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 220),
                          child: IntrinsicWidth(
                            child: _DraftButton(
                              label: _primaryLabel(l),
                              primary: true,
                              height: 38,
                              onPressed: _canSave ? _save : null,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// One reminder is named by its own offset ("On time", "10 minutes
  /// before"); several become a count so the chip stays one line.
  String _reminderValue(AppLocalizations l) {
    final offsets = _reminderOffsets;
    if (offsets.isEmpty) return l.reminder;
    if (offsets.length > 1) return l.groupCountItems(offsets.length);
    final offset = offsets.single;
    if (offset == Duration.zero) return l.remindOnTime;
    if (offset.inMinutes < 60) return l.remindMinutesBefore(offset.inMinutes);
    if (offset.inHours < 24) return l.remindHoursBefore(offset.inHours);
    return l.remindDaysBefore(offset.inDays);
  }

  /// The draft's one body: banner, mode, title, the chip row that names every
  /// field, the quick slots when the plan chip is open, the event's location,
  /// and the expanded fields. Both platforms draw the same content; only the
  /// metrics change.
  Widget _draftBody(
    DsColors ds,
    AppLocalizations l,
    List<Calendar> calendars, {
    bool mobile = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_restoredDraft) ...[
          _draftBanner(ds, l),
          const SizedBox(height: 10),
        ],
        if (widget.todo != null) ...[
          // The draft's kind switch becomes schedule/create for an existing
          // task: both readings are possible, and the second would drop the
          // bind. A second row above this switch was the old sheet's chrome.
          const SizedBox(height: 2),
        ],
        _titleField(ds, l, mobile: mobile),
        if (_scheduling) ...[const SizedBox(height: 6), _boundNote(ds, l)],
        const SizedBox(height: 8),
        Wrap(
          spacing: mobile ? 6 : 5,
          runSpacing: mobile ? 6 : 5,
          children: _draftChips(ds, l, mobile: mobile),
        ),
        if (_planOpen && !_creatingEvent) ...[
          const SizedBox(height: 8),
          _slotChips(ds, l),
        ],
        if (_creatingEvent) ...[
          const SizedBox(height: 8),
          _locationField(ds, l),
        ],
        if (_moreOpen) _moreFields(ds, l, calendars),
        const SizedBox(height: 12),
      ],
    );
  }

  /// The prototype's chip row. Each chip opens the field it names; a chip with
  /// a value says the value. Scheduling an existing task only writes a slot,
  /// so it shows only that chip.
  List<Widget> _draftChips(
    DsColors ds,
    AppLocalizations l, {
    bool mobile = false,
  }) {
    if (_scheduling) {
      // Scheduling writes the slot and, when it moved, the deadline. The
      // other chips would promise writes the save does not perform.
      return [
        _DraftChip(
          key: const ValueKey('a2-composer-due'),
          label: _due != null ? '${l.deadline} ${_dueLabel(l)}' : l.setDeadline,
          icon: CupertinoIcons.flag,
          active: _due != null,
          mobile: mobile,
          onTap: _pickDue,
        ),
        _DraftChip(
          key: const ValueKey('a2-composer-plan'),
          label: _start != null
              ? _range(_start!, _end!, includeDate: true)
              : l.scheduleTime,
          icon: CupertinoIcons.clock,
          active: _start != null,
          mobile: mobile,
          onTap: () => setState(() => _planOpen = !_planOpen),
        ),
      ];
    }

    final chips = <Widget>[];
    if (_creatingEvent) {
      chips.addAll([
        _DraftChip(
          key: const ValueKey('a2-composer-event-time'),
          label: _eventRangeText(l),
          icon: CupertinoIcons.calendar,
          active: true,
          mobile: mobile,
          onTap: _pickEventTime,
        ),
        _DraftChip(
          key: const ValueKey('a2-composer-repeat'),
          label: _rrule == null ? l.repeat : l.repeatOn,
          icon: CupertinoIcons.repeat,
          active: _rrule != null,
          mobile: mobile,
          onTap: _toggleMore,
        ),
      ]);
    } else {
      chips.addAll([
        _DraftChip(
          key: const ValueKey('a2-composer-due'),
          label: _due != null ? '${l.deadline} ${_dueLabel(l)}' : l.setDeadline,
          icon: CupertinoIcons.flag,
          active: _due != null,
          mobile: mobile,
          onTap: _pickDue,
        ),
        _DraftChip(
          key: const ValueKey('a2-composer-plan'),
          label: _start != null
              ? _range(_start!, _end!, includeDate: true)
              : l.scheduleTime,
          icon: CupertinoIcons.clock,
          active: _start != null,
          mobile: mobile,
          onTap: () => setState(() => _planOpen = !_planOpen),
        ),
        _DraftChip(
          key: const ValueKey('a2-composer-priority'),
          label: switch (_priority) {
            1 => l.priorityHigh,
            5 => l.priorityMedium,
            9 => l.priorityLow,
            _ => l.composerNoPriority,
          },
          icon: CupertinoIcons.exclamationmark_triangle,
          active: _priority > 0,
          mobile: mobile,
          onTap: _pickPriority,
        ),
        _DraftChip(
          key: const ValueKey('a2-composer-repeat'),
          label: _rrule == null ? l.repeat : l.repeatOn,
          icon: CupertinoIcons.repeat,
          active: _rrule != null,
          mobile: mobile,
          onTap: _toggleMore,
        ),
      ]);
    }

    chips.addAll([
      _DraftChip(
        key: const ValueKey('a2-composer-tags'),
        label: _tagIds.isEmpty ? l.tags : l.groupCountItems(_tagIds.length),
        icon: CupertinoIcons.tag,
        active: _tagIds.isNotEmpty,
        mobile: mobile,
        onTap: _toggleMore,
      ),
      _DraftChip(
        key: const ValueKey('a2-composer-reminder'),
        label: _reminderOffsets.isEmpty ? l.reminder : _reminderValue(l),
        icon: CupertinoIcons.bell,
        active: _reminderOffsets.isNotEmpty,
        mobile: mobile,
        onTap: _pickReminder,
      ),
      _DraftChip(
        key: const ValueKey('a2-composer-attachment'),
        label: _attachments.isEmpty
            ? l.attachments
            : l.groupCountItems(_attachments.length),
        icon: CupertinoIcons.paperclip,
        active: _attachments.isNotEmpty,
        mobile: mobile,
        onTap: _toggleMore,
      ),
    ]);
    return chips;
  }

  /// The prototype's desktop draft (`cdraft`).
  ///
  /// One surface, one draft: the 待办/日程 segment and the ⌄/× controls on the
  /// top row, the title at 15/500, the field chips, "更多" in place, and the
  /// footer that says what Enter will do next to 取消/创建. It is deliberately
  /// shorter than the phone sheet: a window already shows the page behind it,
  /// so the draft spends its height on fields, not on a title row.
  Widget _desktopDraft(
    DsColors ds,
    AppLocalizations l,
    List<Calendar> calendars,
  ) {
    return Material(
      key: const ValueKey('a2-composer-desktop-draft'),
      color: Colors.transparent,
      child: Container(
        constraints: const BoxConstraints(maxHeight: 620),
        decoration: BoxDecoration(
          color: ds.surface,
          borderRadius: BorderRadius.circular(R9Size.r6),
          border: Border.all(color: ds.line),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF141410).withValues(alpha: 0.18),
              blurRadius: 48,
              offset: const Offset(0, 18),
            ),
            BoxShadow(
              color: const Color(0xFF141410).withValues(alpha: 0.06),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 8, 0),
              child: Row(
                children: [
                  if (widget.todo != null)
                    _ModeSwitch(
                      ds: ds,
                      l: l,
                      scheduling: _scheduling,
                      onMode: _setMode,
                    )
                  else
                    _DraftKindSwitch(
                      ds: ds,
                      l: l,
                      kind: _kind,
                      onKind: _setKind,
                    ),
                  const Spacer(),
                  _DraftIcon(
                    key: const ValueKey('a2-composer-more'),
                    icon: _moreOpen
                        ? CupertinoIcons.chevron_down
                        : CupertinoIcons.ellipsis,
                    tooltip: _scheduling ? l.scheduleTodoDesc : l.composerMore,
                    onPressed: _scheduling ? null : _toggleMore,
                  ),
                  _DraftIcon(
                    key: const ValueKey('a2-composer-minimize'),
                    icon: CupertinoIcons.chevron_down,
                    tooltip: l.collapseLabel,
                    // Hide the draft but keep it: the bar reopens the same
                    // work. Discarding is the × that follows, as in the
                    // prototype's min / discard pair.
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                  _DraftIcon(
                    key: const ValueKey('a2-composer-discard'),
                    icon: CupertinoIcons.xmark,
                    tooltip: l.composerDiscardDraft,
                    onPressed: _discardDraft,
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
                child: _draftBody(ds, l, calendars),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              child: Row(
                children: [
                  Expanded(child: _draftHint(ds, l)),
                  const SizedBox(width: 8),
                  if (_writeFailed) ...[
                    Flexible(child: _writeFailureLabel(ds, l)),
                    const SizedBox(width: 8),
                  ],
                  _DraftButton(
                    label: l.cancel,
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                  const SizedBox(width: 7),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 320),
                    child: IntrinsicWidth(
                      child: _DraftButton(
                        label: _primaryLabel(l),
                        primary: true,
                        onPressed: _canSave ? _save : null,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _draftHint(DsColors ds, AppLocalizations l) {
    final hint = _creatingEvent
        ? l.composerEventEnterHint
        : _start != null
        ? l.composerHintAlloc
        : l.composerTodoEnterHint;
    return Row(
      children: [
        Flexible(
          child: Text(
            hint,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: R9Type.hint.copyWith(color: ds.ink3),
          ),
        ),
      ],
    );
  }

  String _dueLabel(AppLocalizations l) {
    final due = _due;
    if (due == null) return '';
    return _hasClock(due) ? _mdhm(due) : _md(due);
  }

  /// §6.5: "…" expands the rest of the same draft; it never leaves the sheet.
  /// A failed write leaves the draft intact, so the button has to say that the
  /// next tap is a retry of something that did not land. Kept outside the
  /// button so neither chrome has to give the button unbounded width.
  Widget _writeFailureLabel(DsColors ds, AppLocalizations l) {
    return Text(
      l.widgetSaveFailed,
      key: const ValueKey('a2-composer-write-failed'),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 12,
        color: ds.danger,
        fontFamilyFallback: AppTypography.fallback,
      ),
    );
  }

  /// §6.7: make the restored state visible and give it the one explicit way
  /// out — otherwise the draft could only be cleared by creating an object
  /// the user no longer wants.
  Widget _draftBanner(DsColors ds, AppLocalizations l) {
    return Container(
      key: const ValueKey('a2-composer-draft-restored'),
      constraints: const BoxConstraints(minHeight: 36),
      padding: const EdgeInsets.only(left: 10, right: 4),
      decoration: BoxDecoration(
        color: ds.primarySoft,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        children: [
          Icon(CupertinoIcons.tray_arrow_down, size: 13, color: ds.primary),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              l.composerDraftRestored,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: ds.ink2,
                fontFamilyFallback: AppTypography.fallback,
              ),
            ),
          ),
          TextButton(
            key: const ValueKey('a2-composer-discard-draft'),
            onPressed: _discardDraft,
            style: TextButton.styleFrom(
              foregroundColor: ds.primary,
              minimumSize: const Size(0, 36),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              l.composerDiscardDraft,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                fontFamilyFallback: AppTypography.fallback,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// One row, one surface (§5.7). The range says whether it is all-day; the
  /// picker is where that flag and both boundaries are edited.
  Widget _locationField(DsColors ds, AppLocalizations l) {
    return Container(
      constraints: const BoxConstraints(minHeight: 44),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: ds.surface,
        border: Border.all(color: ds.line),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(CupertinoIcons.location, size: 14, color: ds.ink3),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              key: const ValueKey('a2-composer-location'),
              controller: _location,
              cursorColor: ds.primary,
              style: TextStyle(
                fontSize: 14,
                height: 1.45,
                color: ds.ink,
                fontFamilyFallback: AppTypography.fallback,
              ),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                hintText: l.locationHint,
                hintStyle: TextStyle(
                  fontSize: 14,
                  height: 1.45,
                  color: ds.ink3,
                  fontFamilyFallback: AppTypography.fallback,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// The read-only title says what; this line names the action and repeats the
  /// task, so "this is the existing task, nothing new is created" is said in
  /// words. There is no "will update «X»" key yet, so this is the closest
  /// existing-key composition.
  Widget _boundNote(DsColors ds, AppLocalizations l) {
    return Text(
      '${l.scheduleTodo} · ${_boundTodo!.summary}',
      key: const ValueKey('a2-composer-bound-note'),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 12,
        height: 1.5,
        color: ds.ink3,
        fontFamilyFallback: AppTypography.fallback,
      ),
    );
  }

  Widget _titleField(DsColors ds, AppLocalizations l, {bool mobile = false}) {
    final readOnly = _scheduling;
    final size = mobile ? 16.0 : 15.0;
    return Container(
      constraints: BoxConstraints(minHeight: mobile ? 34 : 30),
      padding: EdgeInsets.zero,
      child: readOnly
          ? Text(
              _boundTodo!.summary,
              style: TextStyle(
                fontSize: size,
                height: 1.45,
                color: ds.ink,
                fontFamilyFallback: AppTypography.fallback,
              ),
            )
          : TextField(
              key: const ValueKey('a2-composer-title'),
              controller: _title,
              autofocus: true,
              maxLines: null,
              // The prototype's draft submits on Enter and keeps Shift+Enter
              // for a line break. A multiline field cannot own that key in
              // Flutter, so the shortcut lives on the field's own Focus.
              focusNode: _titleFocus,
              cursorColor: ds.primary,
              style: TextStyle(
                fontSize: size,
                height: 1.45,
                fontWeight: FontWeight.w500,
                color: ds.ink,
                fontFamilyFallback: AppTypography.fallback,
              ),
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.zero,
                hintText: l.composerPlaceholder,
                hintStyle: TextStyle(
                  fontSize: size,
                  height: 1.45,
                  fontWeight: FontWeight.w400,
                  color: ds.ink3,
                  fontFamilyFallback: AppTypography.fallback,
                ),
              ),
            ),
    );
  }

  Widget _slotChips(DsColors ds, AppLocalizations l) {
    final slots = _recommendedSlots();
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 3,
      mainAxisSpacing: 6,
      crossAxisSpacing: 6,
      childAspectRatio: 2.4,
      children: [
        for (final slot in slots)
          _SlotChip(
            label: _range(slot.$1, slot.$2),
            selected: _start == slot.$1 && _end == slot.$2,
            onTap: () {
              final wasSelected = _start == slot.$1 && _end == slot.$2;
              _setSlot(
                wasSelected ? null : slot.$1,
                wasSelected ? null : slot.$2,
              );
            },
          ),
        _SlotChip(
          label: l.composerCustomSlot,
          selected:
              _start != null &&
              !slots.any((s) => s.$1 == _start && s.$2 == _end),
          muted: true,
          onTap: () {
            final customSelected =
                _start != null &&
                !slots.any((s) => s.$1 == _start && s.$2 == _end);
            if (customSelected) {
              _setSlot(null, null);
            } else {
              _pickCustomSlot();
            }
          },
        ),
      ],
    );
  }

  // ------------------------------------------------- §6.5 inline expansion

  /// The rest of the same draft: notes, tags, attachments and the repeat rule
  /// of whichever kind is being drafted. Everything here is still a draft —
  /// nothing is written until the primary button is pressed.
  Widget _moreFields(
    DsColors ds,
    AppLocalizations l,
    List<Calendar> calendars,
  ) {
    final label = TextStyle(
      fontSize: 12,
      height: 1.4,
      fontWeight: FontWeight.w600,
      color: ds.ink3,
      fontFamilyFallback: AppTypography.fallback,
    );
    // The calendar belongs to the more-fields block, not the chip row: the
    // prototype keeps the row for fields that carry a value at a glance. Only
    // live calendars are offered; the Default Calendar is the fallback, which
    // is also what a repeating series must name.
    final liveCalendars = [
      for (final calendar in calendars)
        if (calendar.isActive) calendar,
    ];
    final repeatCalendarId = _calendarId ?? defaultCalendarIdOf(liveCalendars);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 10),
        Text(l.notes, style: label),
        const SizedBox(height: 6),
        Container(
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: ds.surface,
            border: Border.all(color: ds.line),
            borderRadius: BorderRadius.circular(8),
          ),
          child: TextField(
            key: const ValueKey('a2-composer-notes-field'),
            controller: _notes,
            minLines: 2,
            maxLines: 5,
            cursorColor: ds.primary,
            style: TextStyle(
              fontSize: 14,
              height: 1.5,
              color: ds.ink,
              fontFamilyFallback: AppTypography.fallback,
            ),
            decoration: InputDecoration(
              isDense: true,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: EdgeInsets.zero,
              hintText: l.notesHint,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(l.tags, style: label),
        const SizedBox(height: 4),
        TagChips(
          parentType: _creatingEvent ? 'event' : 'todo',
          selectedIds: _tagIds,
          onSelectedIdsChanged: _setTagIds,
        ),
        const SizedBox(height: 10),
        RepeatRow(
          rrule: _rrule,
          anchorDate: _repeatAnchor,
          anchorLabel: null,
          needsDate: _repeatAnchor == null,
          onChanged: _setRrule,
          startDate: _creatingEvent ? null : _todoStartDate,
          onStartDateChanged: _creatingEvent
              ? null
              : (value) => setState(() {
                  _todoStartDate = value;
                  if (value == null) _todoRrule = null;
                }),
        ),
        if (repeatCalendarId != null)
          DsSettingRow(
            key: const ValueKey('a2-composer-calendar'),
            label: l.calendarField,
            value:
                (liveCalendars
                        .where((calendar) => calendar.id == repeatCalendarId)
                        .firstOrNull)
                    ?.name ??
                '',
            onTap: _pickCalendar,
          ),
        AttachmentList(
          parentType: _creatingEvent ? 'event' : 'todo',
          draft: _attachments,
          onDraftChanged: _setAttachments,
        ),
      ],
    );
  }
}

class _SlotChip extends StatelessWidget {
  const _SlotChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.muted = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        mouseCursor: SystemMouseCursors.click,
        hoverColor: ds.surface2,
        focusColor: ds.surface2,
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? ds.primarySoft : ds.surface,
            borderRadius: BorderRadius.circular(6),
            border: selected ? null : Border.all(color: ds.line),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              color: selected
                  ? ds.primary
                  : muted
                  ? ds.ink3
                  : ds.ink2,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              fontFeatures: AppTypography.tabular,
              fontFamilyFallback: AppTypography.fallback,
            ),
          ),
        ),
      ),
    );
  }
}

/// The draft's 待办/日程 switch: a 24-high segmented control on a surface-3
/// tray, as in the prototype. It is the same state as the phone sheet's
/// switcher, so switching here and there cannot diverge.
class _DraftKindSwitch extends StatelessWidget {
  const _DraftKindSwitch({
    required this.ds,
    required this.l,
    required this.kind,
    required this.onKind,
  });

  final DsColors ds;
  final AppLocalizations l;
  final ComposerKind kind;
  final ValueChanged<ComposerKind> onKind;

  @override
  Widget build(BuildContext context) {
    Widget option(ComposerKind value, String label) {
      final on = kind == value;
      return MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onKind(value),
          child: Container(
            height: 24,
            padding: const EdgeInsets.symmetric(horizontal: 9),
            decoration: BoxDecoration(
              color: on ? ds.surface : Colors.transparent,
              borderRadius: BorderRadius.circular(4),
              boxShadow: on
                  ? const [
                      BoxShadow(
                        color: Color(0x0D141410),
                        blurRadius: 2,
                        offset: Offset(0, 1),
                      ),
                    ]
                  : null,
            ),
            child: Center(
              child: Text(
                label,
                style: R9Type.meta.copyWith(
                  color: on ? ds.ink : ds.ink3,
                  fontWeight: on ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Semantics(
      container: true,
      label: l.composerKindLabel,
      child: Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: ds.surface3,
          borderRadius: BorderRadius.circular(R9Size.r3),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            option(ComposerKind.todo, l.todos),
            const SizedBox(width: 2),
            option(ComposerKind.event, l.events),
          ],
        ),
      ),
    );
  }
}

/// The same 24-high segment as the kind switch, for an existing task: create
/// a new one, or schedule this one. It replaces the old 44px row so the draft
/// keeps one row of chrome.
class _ModeSwitch extends StatelessWidget {
  const _ModeSwitch({
    required this.ds,
    required this.l,
    required this.scheduling,
    required this.onMode,
  });

  final DsColors ds;
  final AppLocalizations l;
  final bool scheduling;
  final ValueChanged<bool> onMode;

  @override
  Widget build(BuildContext context) {
    Widget option(bool value, String label) {
      final on = scheduling == value;
      return Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => onMode(value),
          borderRadius: BorderRadius.circular(4),
          child: Container(
            height: 24,
            padding: const EdgeInsets.symmetric(horizontal: 9),
            decoration: BoxDecoration(
              color: on ? ds.surface : Colors.transparent,
              borderRadius: BorderRadius.circular(4),
              boxShadow: on
                  ? const [
                      BoxShadow(
                        color: Color(0x0D141410),
                        blurRadius: 2,
                        offset: Offset(0, 1),
                      ),
                    ]
                  : null,
            ),
            child: Center(
              child: Text(
                label,
                style: R9Type.meta.copyWith(
                  color: on ? ds.ink : ds.ink3,
                  fontWeight: on ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Semantics(
      container: true,
      label: l.composerKindLabel,
      child: Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: ds.surface3,
          borderRadius: BorderRadius.circular(R9Size.r3),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            option(false, l.create),
            const SizedBox(width: 2),
            option(true, l.scheduleTodo),
          ],
        ),
      ),
    );
  }
}

/// A 27-high draft field chip: paper with a hairline, or `accent-soft` once
/// the field carries a value. The icon is 11px and muted; the label is 11.5.
class _DraftChip extends StatelessWidget {
  const _DraftChip({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
    this.active = false,
    this.mobile = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool active;
  final bool mobile;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(R9Size.r2),
        hoverColor: ds.surface2,
        focusColor: ds.surface2,
        child: Container(
          height: mobile ? 30 : 25,
          padding: EdgeInsets.symmetric(horizontal: mobile ? 10 : 8),
          decoration: BoxDecoration(
            color: active ? ds.primarySoft : ds.surface,
            borderRadius: BorderRadius.circular(R9Size.r2),
            border: active ? null : Border.all(color: ds.line),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 11, color: active ? ds.primary : ds.ink3),
              const SizedBox(width: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: R9Type.meta.copyWith(
                  fontSize: mobile ? 12 : 11,
                  color: active ? ds.primary : ds.ink2,
                  fontWeight: active ? FontWeight.w500 : FontWeight.w400,
                  fontFeatures: AppTypography.tabular,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The draft's small icon: 28 square (32 on a phone), muted, and a real
/// button so Tab reaches it and Enter/Space activate it.
class _DraftIcon extends StatelessWidget {
  const _DraftIcon({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.mobile = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool mobile;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final size = mobile ? 32.0 : 28.0;
    return Tooltip(
      message: tooltip,
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          minimumSize: Size(size, size),
          maximumSize: Size(size, size),
          padding: EdgeInsets.zero,
          foregroundColor: ds.ink3,
          disabledForegroundColor: ds.faint,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(R9Size.r2),
          ),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: Icon(icon, size: mobile ? 15 : 13),
      ),
    );
  }
}

/// The draft footer's two buttons. Secondary is a hairline ghost; primary is
/// ink with the paper label — the prototype's `btn.primary`, not the accent,
/// because the accent belongs to "now" on the page behind it.
class _DraftButton extends StatelessWidget {
  const _DraftButton({
    required this.label,
    required this.onPressed,
    this.primary = false,
    this.height = 28,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool primary;
  final double height;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final padding = EdgeInsets.symmetric(horizontal: primary ? 12 : 10);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(R9Size.r2),
    );
    final textStyle = R9Type.button.copyWith(
      fontWeight: primary ? FontWeight.w600 : FontWeight.w400,
      fontFeatures: AppTypography.tabular,
    );
    final labelWidget = Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: textStyle,
    );
    if (primary) {
      return FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: ds.ink,
          foregroundColor: ds.bg,
          disabledBackgroundColor: ds.surface3,
          disabledForegroundColor: ds.faint,
          minimumSize: Size(0, height),
          maximumSize: Size(double.infinity, height),
          padding: padding,
          shape: shape,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: labelWidget,
      );
    }
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: ds.ink3,
        minimumSize: Size(0, height),
        padding: padding,
        shape: shape,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: labelWidget,
    );
  }
}
