import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../domain/providers/events_provider.dart';
import '../../../../domain/providers/task_allocations_provider.dart';
import '../../../../l10n/r9_strings.dart';
import '../../data.dart';
import '../../format.dart';
import '../../primitives.dart';
import '../../tokens.dart';

/// The four date surfaces from the frozen prototype (`pickers.js`).
///
/// They deliberately do not share one contract:
///  * browse writes immediately and never touches data;
///  * deadline / plan / event-time are drafts — only Apply writes.
///
/// Keeping them separate is what stops "look at another day" from silently
/// changing a deadline, which is the bug the prototype was built to avoid.

// ── Shared pieces ────────────────────────────────────────────────────────

bool _overlapsDay(DateTime start, DateTime end, DateTime day) {
  final dayStart = DateTime(day.year, day.month, day.day);
  final dayEnd = DateTime(day.year, day.month, day.day + 1);
  return start.isBefore(dayEnd) && end.isAfter(dayStart);
}

class _PickerShell extends StatelessWidget {
  const _PickerShell({
    required this.title,
    required this.child,
    this.footer,
    this.note,
  });

  final String title;
  final Widget child;
  final Widget? footer;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return Dialog(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 380,
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        child: Material(
          color: ds.surface,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(R9Size.r6),
            side: BorderSide(color: ds.line),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 8, 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: R9Type.sheetTitle.copyWith(color: ds.ink),
                      ),
                    ),
                    R9IconButton(
                      icon: Icons.close,
                      iconSize: 15,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
              Flexible(child: SingleChildScrollView(child: child)),
              if (note != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Text(
                    note!,
                    style: R9Type.micro.copyWith(color: ds.muted, height: 1.6),
                  ),
                ),
              if (footer != null)
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: ds.lineSoft)),
                  ),
                  child: footer,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A month grid that always shows six rows, Monday first.
class _MonthGrid extends StatefulWidget {
  const _MonthGrid({
    required this.month,
    required this.selected,
    required this.onSelect,
    this.marks,
    this.onMonthChanged,
  });

  final DateTime month;
  final DateTime? selected;
  final ValueChanged<DateTime> onSelect;

  /// Dates that carry content, drawn as a small dot.
  final Set<DateTime>? marks;
  final ValueChanged<DateTime>? onMonthChanged;

  @override
  State<_MonthGrid> createState() => _MonthGridState();
}

class _MonthGridState extends State<_MonthGrid> {
  late DateTime _month = r9StartOfMonth(widget.month);

  @override
  void didUpdateWidget(covariant _MonthGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.month != widget.month) {
      _month = r9StartOfMonth(widget.month);
    }
  }

  void _step(int months) {
    setState(() => _month = r9AddMonths(_month, months));
    widget.onMonthChanged?.call(_month);
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    final today = r9Day(DateTime.now());
    final grid = r9MonthGrid(_month);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              R9IconButton(
                icon: Icons.chevron_left,
                iconSize: 17,
                tooltip: r9s.previousMonth,
                onPressed: () => _step(-1),
              ),
              Expanded(
                child: Center(
                  child: Text(
                    r9MonthLabel(_month),
                    style: R9Type.rowTitle.copyWith(
                      fontWeight: FontWeight.w600,
                      color: ds.ink,
                    ),
                  ),
                ),
              ),
              R9IconButton(
                icon: Icons.chevron_right,
                iconSize: 17,
                tooltip: r9s.nextMonth,
                onPressed: () => _step(1),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              for (var i = 0; i < 7; i++)
                Expanded(
                  child: Center(
                    child: Text(
                      r9WeekdayNarrow(DateTime(2024, 1, 1 + i)),
                      style: R9Type.micro.copyWith(color: ds.faint),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 2),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Column(
            children: [
              for (var row = 0; row < 6; row++)
                Row(
                  children: [
                    for (var col = 0; col < 7; col++)
                      Expanded(
                        child: _cell(context, grid[row * 7 + col], today, ds),
                      ),
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _cell(
    BuildContext context,
    DateTime day,
    DateTime today,
    DsColors ds,
  ) {
    final selected =
        widget.selected != null && r9SameDay(widget.selected!, day);
    final isToday = r9SameDay(today, day);
    final outside = day.month != _month.month;
    final marked = widget.marks?.any((m) => r9SameDay(m, day)) ?? false;
    return GestureDetector(
      onTap: () => widget.onSelect(day),
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: 34,
        margin: const EdgeInsets.all(1),
        decoration: BoxDecoration(
          color: selected ? ds.ink : Colors.transparent,
          borderRadius: BorderRadius.circular(R9Size.r3),
          border: isToday && !selected
              ? Border.all(color: ds.primary.withValues(alpha: 0.6))
              : null,
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Text(
              '${day.day}',
              style: R9Type.fieldValue.copyWith(
                color: selected
                    ? ds.bg
                    : outside
                    ? ds.faint.withValues(alpha: 0.6)
                    : ds.ink2,
                fontWeight: isToday ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
            if (marked && !selected)
              Positioned(
                bottom: 4,
                child: Container(
                  width: 3,
                  height: 3,
                  decoration: BoxDecoration(
                    color: ds.primary,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

Widget _quickRow(BuildContext context, List<(String, VoidCallback)> actions) {
  return Padding(
    padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
    child: Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final (label, onTap) in actions)
          R9Chip(label: label, onTap: onTap),
      ],
    ),
  );
}

// ── Browse picker: immediate, read-only ──────────────────────────────────

Future<DateTime?> showR9BrowsePicker(
  BuildContext context, {
  required DateTime initial,
  Set<DateTime>? marks,
}) {
  return showDialog<DateTime>(
    context: context,
    barrierColor: context.r9.scrim,
    builder: (dialogContext) => _PickerShell(
      title: r9s.jumpToDate,
      note: r9s.browsePickerNote,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _quickRow(dialogContext, [
            (
              r9s.today,
              () => Navigator.of(dialogContext).pop(r9Day(DateTime.now())),
            ),
            (
              r9s.tomorrow,
              () => Navigator.of(
                dialogContext,
              ).pop(r9AddDays(r9Day(DateTime.now()), 1)),
            ),
            (
              r9s.nextMonday,
              () => Navigator.of(dialogContext).pop(
                r9AddDays(
                  r9Day(DateTime.now()),
                  7 - ((DateTime.now().weekday + 6) % 7),
                ),
              ),
            ),
          ]),
          _MonthGrid(
            month: initial,
            selected: initial,
            marks: marks,
            onSelect: (day) => Navigator.of(dialogContext).pop(r9Day(day)),
          ),
        ],
      ),
    ),
  );
}

// ── Deadline picker: draft, Apply writes ─────────────────────────────────

class R9DueValue {
  const R9DueValue(this.date, this.hasTime);
  const R9DueValue.none() : date = null, hasTime = false;

  final DateTime? date;
  final bool hasTime;

  bool get isEmpty => date == null;
}

Future<R9DueValue?> showR9DuePicker(
  BuildContext context, {
  required R9DueValue initial,
  required DateTime base,
}) {
  return showDialog<R9DueValue>(
    context: context,
    barrierColor: context.r9.scrim,
    builder: (_) => _DuePicker(initial: initial, base: base),
  );
}

class _DuePicker extends StatefulWidget {
  const _DuePicker({required this.initial, required this.base});

  final R9DueValue initial;
  final DateTime base;

  @override
  State<_DuePicker> createState() => _DuePickerState();
}

class _DuePickerState extends State<_DuePicker> {
  late DateTime? _date = widget.initial.date;
  late bool _hasTime = widget.initial.hasTime;
  late DateTime _month = widget.initial.date ?? widget.base;
  late DateTime _time = widget.initial.date != null && widget.initial.hasTime
      ? widget.initial.date!
      : DateTime(widget.base.year, widget.base.month, widget.base.day, 17);

  void _setDate(DateTime day) {
    setState(() {
      _date = day;
      _month = day;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    final today = r9Day(DateTime.now());
    return _PickerShell(
      title: r9s.duePickerTitle,
      note: r9s.duePickerNote,
      footer: Row(
        children: [
          if (_date != null)
            R9Button(
              label: r9s.clearDue,
              variant: R9ButtonVariant.ghost,
              onPressed: () =>
                  Navigator.of(context).pop(const R9DueValue.none()),
            ),
          const Spacer(),
          R9Button(
            label: r9s.cancel,
            variant: R9ButtonVariant.ghost,
            onPressed: () => Navigator.of(context).pop(),
          ),
          const SizedBox(width: 8),
          R9Button(
            label: r9s.apply,
            variant: R9ButtonVariant.primary,
            onPressed: () {
              final day = _date;
              if (day == null) return;
              final value = _hasTime
                  ? DateTime(
                      day.year,
                      day.month,
                      day.day,
                      _time.hour,
                      _time.minute,
                    )
                  : DateTime(day.year, day.month, day.day);
              Navigator.of(context).pop(R9DueValue(value, _hasTime));
            },
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _quickRow(context, [
            (r9s.today, () => _setDate(today)),
            (r9s.tomorrow, () => _setDate(r9AddDays(today, 1))),
            (
              r9s.thisWeekend,
              () => _setDate(r9AddDays(today, (6 - today.weekday + 7) % 7)),
            ),
            (
              r9s.nextMonday,
              () => _setDate(r9AddDays(today, 7 - ((today.weekday + 6) % 7))),
            ),
          ]),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: R9Segmented<bool>(
                value: _hasTime,
                onChanged: (value) => setState(() => _hasTime = value),
                options: [
                  R9SegmentedOption(false, r9s.dateOnlyLabel),
                  R9SegmentedOption(true, r9s.dateAndTimeLabel),
                ],
              ),
            ),
          ),
          if (_hasTime)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Row(
                children: [
                  Icon(R9Icons.deadline, size: 13, color: ds.faint),
                  const SizedBox(width: 6),
                  R9Chip(
                    label: r9Clock(_time),
                    onTap: () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime: TimeOfDay.fromDateTime(_time),
                      );
                      if (picked == null) return;
                      setState(() {
                        _time = DateTime(
                          _time.year,
                          _time.month,
                          _time.day,
                          picked.hour,
                          picked.minute,
                        );
                      });
                    },
                  ),
                ],
              ),
            ),
          const SizedBox(height: 4),
          _MonthGrid(
            month: _month,
            selected: _date,
            onSelect: _setDate,
            onMonthChanged: (month) => _month = month,
          ),
        ],
      ),
    );
  }
}

// ── Plan (schedule) picker: draft, busy list, cross-day ──────────────────

class R9PlanValue {
  const R9PlanValue({
    required this.date,
    required this.start,
    required this.end,
  });

  final DateTime date;
  final DateTime start;
  final DateTime end;
}

Future<R9PlanValue?> showR9SchedulePicker(
  BuildContext context,
  WidgetRef ref, {
  required DateTime date,
  DateTime? start,
  DateTime? end,
  int? excludeAllocationId,
}) {
  return showDialog<R9PlanValue>(
    context: context,
    barrierColor: context.r9.scrim,
    builder: (_) => _SchedulePicker(
      initialDate: date,
      initialStart: start,
      initialEnd: end,
      excludeAllocationId: excludeAllocationId,
    ),
  );
}

class _SchedulePicker extends ConsumerStatefulWidget {
  const _SchedulePicker({
    required this.initialDate,
    this.initialStart,
    this.initialEnd,
    this.excludeAllocationId,
  });

  final DateTime initialDate;
  final DateTime? initialStart;
  final DateTime? initialEnd;
  final int? excludeAllocationId;

  @override
  ConsumerState<_SchedulePicker> createState() => _SchedulePickerState();
}

class _SchedulePickerState extends ConsumerState<_SchedulePicker> {
  late DateTime _date = r9Day(widget.initialDate);
  late DateTime? _start = widget.initialStart;
  late int _minutes = widget.initialStart != null && widget.initialEnd != null
      ? widget.initialEnd!.difference(widget.initialStart!).inMinutes
      : 60;
  late DateTime _month = r9Day(widget.initialDate);
  String? _error;

  DateTime? get _end => _start?.add(Duration(minutes: _minutes));

  bool get _crossesMidnight =>
      _start != null && _end != null && !r9SameDay(_start!, _end!);

  void _pickStart(TimeOfDay time) {
    setState(() {
      _start = DateTime(
        _date.year,
        _date.month,
        _date.day,
        time.hour,
        time.minute,
      );
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    final start = _start;
    final end = _end;
    final day = r9Day(_date);
    final nextDay = r9AddDays(day, 1);
    final calendars = ref.watch(r9CalendarsProvider);
    final allocations =
        (ref
            .watch(taskAllocationsInDateRangeProvider(r9RangeKey(day, nextDay)))
            .valueOrNull
            ?.where((item) => item.allocation.id != widget.excludeAllocationId)
            .toList()) ??
        const <TaskAllocationCalendarItem>[];
    final events = r9ExpandEvents(
      ref
              .watch(
                eventCandidatesInDateRangeProvider(r9RangeKey(day, nextDay)),
              )
              .valueOrNull ??
          const [],
      day,
      nextDay,
      calendars,
      context,
    );
    // Occupancy is events *and* plans: a slot can be free of task plans and
    // still sit inside a meeting. Showing both is what makes the suggestion
    // safe; taking only the first five plans hid the rest of the day.
    final busy = <({DateTime start, DateTime end, String title, Color color})>[
      for (final item in allocations)
        (
          start: item.allocation.startAt.toLocal(),
          end: item.allocation.endAt.toLocal(),
          title: item.todo.summary,
          color: r9CalendarColor(calendars, item.todo.calendarId, context),
        ),
      for (final event in events)
        if (_overlapsDay(event.start, event.end, day))
          (
            start: event.start,
            end: event.end,
            title: event.title,
            color:
                event.color ??
                r9CalendarColor(calendars, event.calendarId, context),
          ),
    ]..sort((a, b) => a.start.compareTo(b.start));
    return _PickerShell(
      title: r9s.schedulePickerTitle,
      note: r9s.schedulePickerNote,
      footer: Row(
        children: [
          const Spacer(),
          R9Button(
            label: r9s.cancel,
            variant: R9ButtonVariant.ghost,
            onPressed: () => Navigator.of(context).pop(),
          ),
          const SizedBox(width: 8),
          R9Button(
            label: r9s.apply,
            variant: R9ButtonVariant.primary,
            onPressed: () {
              final from = _start;
              final to = _end;
              if (from == null || to == null) {
                setState(() => _error = r9s.pickStartFirst);
                return;
              }
              if (!to.isAfter(from)) {
                setState(() => _error = r9s.endBeforeStart);
                return;
              }
              Navigator.of(
                context,
              ).pop(R9PlanValue(date: _date, start: from, end: to));
            },
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                R9Chip(
                  label: '${r9Md(_date)} ${r9WeekdayShort(_date)}',
                  icon: Icons.calendar_today_outlined,
                ),
                R9Chip(
                  label: start == null ? r9s.start : r9Clock(start),
                  icon: R9Icons.event,
                  selected: start != null,
                  onTap: () async {
                    final picked = await showTimePicker(
                      context: context,
                      initialTime: start == null
                          ? const TimeOfDay(hour: 9, minute: 0)
                          : TimeOfDay.fromDateTime(start),
                    );
                    if (picked != null) _pickStart(picked);
                  },
                ),
                Text('–', style: R9Type.meta.copyWith(color: ds.faint)),
                R9Chip(
                  label: end == null
                      ? r9s.end
                      : '${r9Clock(end)}${_crossesMidnight ? ' +1' : ''}',
                  icon: Icons.timelapse,
                  selected: end != null,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (final minutes in const [30, 60, 90, 120, 240])
                  R9Chip(
                    label: r9s.durationMinutes(minutes),
                    selected: _minutes == minutes,
                    onTap: () => setState(() {
                      _minutes = minutes;
                      _error = null;
                    }),
                  ),
                if (_crossesMidnight)
                  R9Chip(label: r9s.crossesMidnight, tone: R9ChipTone.warn),
              ],
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Text(
                _error!,
                style: R9Type.meta.copyWith(color: ds.danger),
              ),
            ),
          if (busy.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Text(
                r9s.busyToday,
                style: R9Type.micro.copyWith(
                  color: ds.muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            for (final item in busy)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 3, 16, 3),
                child: Row(
                  children: [
                    R9Dot(color: item.color, size: 6),
                    const SizedBox(width: 6),
                    Text(
                      '${r9Clock(item.start)}'
                      '–${r9Clock(item.end)}',
                      style: R9Type.micro.copyWith(color: ds.faint),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        item.title,
                        overflow: TextOverflow.ellipsis,
                        style: R9Type.micro.copyWith(color: ds.ink2),
                      ),
                    ),
                  ],
                ),
              ),
          ],
          const SizedBox(height: 4),
          _MonthGrid(
            month: _month,
            selected: _date,
            onSelect: (day) => setState(() {
              _date = day;
              _month = day;
              if (_start != null) {
                _start = DateTime(
                  day.year,
                  day.month,
                  day.day,
                  _start!.hour,
                  _start!.minute,
                );
              }
            }),
            onMonthChanged: (month) => _month = month,
          ),
        ],
      ),
    );
  }
}

// ── Event time picker: draft, all-day, cross-day ─────────────────────────

class R9EventTimeValue {
  const R9EventTimeValue({
    required this.start,
    required this.end,
    required this.allDay,
  });

  final DateTime start;
  final DateTime end;
  final bool allDay;
}

Future<R9EventTimeValue?> showR9EventTimePicker(
  BuildContext context, {
  required DateTime start,
  required DateTime end,
  required bool allDay,
  required DateTime base,
}) {
  return showDialog<R9EventTimeValue>(
    context: context,
    barrierColor: context.r9.scrim,
    builder: (_) => _EventTimePicker(
      initialStart: start,
      initialEnd: end,
      initialAllDay: allDay,
      base: base,
    ),
  );
}

class _EventTimePicker extends StatefulWidget {
  const _EventTimePicker({
    required this.initialStart,
    required this.initialEnd,
    required this.initialAllDay,
    required this.base,
  });

  final DateTime initialStart;
  final DateTime initialEnd;
  final bool initialAllDay;
  final DateTime base;

  @override
  State<_EventTimePicker> createState() => _EventTimePickerState();
}

class _EventTimePickerState extends State<_EventTimePicker> {
  late DateTime _start = widget.initialStart;
  late DateTime _end = widget.initialEnd;
  late bool _allDay = widget.initialAllDay;
  late DateTime _month = widget.initialStart;
  String? _error;

  bool get _crossesMidnight => !_allDay && !r9SameDay(_start, _end);

  int get _durationMinutes => _end.difference(_start).inMinutes;

  /// Last day an all-day range covers. All-day ends are stored as the exclusive
  /// midnight after the final day (the shape iCalendar and the event editor
  /// use), so the final day is one minute before the end.
  DateTime get _allDayEnd => r9Day(_end.subtract(const Duration(minutes: 1)));

  int get _allDayDays =>
      _allDayEnd.difference(r9Day(_start)).inDays.clamp(0, 3650);

  void _setDay(DateTime day) {
    final length = _durationMinutes <= 0 ? 60 : _durationMinutes;
    final dayCount = _allDayDays;
    setState(() {
      _start = DateTime(
        day.year,
        day.month,
        day.day,
        _start.hour,
        _start.minute,
      );
      _end = _allDay
          ? r9Day(day).add(Duration(days: dayCount + 1))
          : _start.add(Duration(minutes: length));
      _month = day;
      _error = null;
    });
  }

  void _setAllDay(bool value) {
    if (value == _allDay) return;
    setState(() {
      _allDay = value;
      _end = value
          ? r9Day(_start).add(const Duration(days: 1))
          : _start.add(const Duration(hours: 1));
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    final length = _durationMinutes;
    return _PickerShell(
      title: r9s.eventTimeTitle,
      note: _crossesMidnight
          ? '${r9s.crossesMidnight} · ${r9Md(_end)} ${r9Clock(_end)}'
          : null,
      footer: Row(
        children: [
          const Spacer(),
          R9Button(
            label: r9s.cancel,
            variant: R9ButtonVariant.ghost,
            onPressed: () => Navigator.of(context).pop(),
          ),
          const SizedBox(width: 8),
          R9Button(
            label: r9s.apply,
            variant: R9ButtonVariant.primary,
            onPressed: () {
              if (!_allDay && !_end.isAfter(_start)) {
                setState(() => _error = r9s.endBeforeStart);
                return;
              }
              Navigator.of(context).pop(
                R9EventTimeValue(start: _start, end: _end, allDay: _allDay),
              );
            },
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: R9Segmented<bool>(
                value: _allDay,
                onChanged: _setAllDay,
                options: [
                  R9SegmentedOption(false, r9s.timedRange),
                  R9SegmentedOption(true, r9s.allDay),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                R9Chip(
                  label: '${r9Md(_start)} ${r9WeekdayShort(_start)}',
                  icon: Icons.calendar_today_outlined,
                ),
                if (_allDay) ...[
                  Text(' – ', style: R9Type.meta.copyWith(color: ds.faint)),
                  R9Chip(
                    label: '${r9Md(_allDayEnd)} ${r9WeekdayShort(_allDayEnd)}',
                    icon: R9Icons.event,
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _allDayEnd,
                        firstDate: r9Day(_start),
                        lastDate: r9Day(_start).add(const Duration(days: 730)),
                        locale: Localizations.localeOf(context),
                      );
                      if (picked == null) return;
                      setState(() {
                        _end = r9Day(picked).add(const Duration(days: 1));
                      });
                    },
                  ),
                ],
                if (!_allDay) ...[
                  const SizedBox(width: 6),
                  R9Chip(
                    label: r9Clock(_start),
                    icon: R9Icons.event,
                    onTap: () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime: TimeOfDay.fromDateTime(_start),
                      );
                      if (picked == null) return;
                      final length = _durationMinutes <= 0
                          ? 60
                          : _durationMinutes;
                      setState(() {
                        _start = DateTime(
                          _start.year,
                          _start.month,
                          _start.day,
                          picked.hour,
                          picked.minute,
                        );
                        _end = _start.add(Duration(minutes: length));
                        _error = null;
                      });
                    },
                  ),
                  Text(' – ', style: R9Type.meta.copyWith(color: ds.faint)),
                  R9Chip(
                    label: r9Clock(_end),
                    icon: Icons.timelapse,
                    onTap: () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime: TimeOfDay.fromDateTime(_end),
                      );
                      if (picked == null) return;
                      setState(() {
                        var end = DateTime(
                          _start.year,
                          _start.month,
                          _start.day,
                          picked.hour,
                          picked.minute,
                        );
                        if (!end.isAfter(_start)) {
                          end = end.add(const Duration(days: 1));
                        }
                        _end = end;
                        _error = null;
                      });
                    },
                  ),
                ],
              ],
            ),
          ),
          if (!_allDay)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Text(
                length <= 0
                    ? r9s.eventEndAfterStart
                    : r9DurationText(_start, _end),
                style: R9Type.micro.copyWith(
                  color: length <= 0 ? ds.danger : ds.muted,
                ),
              ),
            ),
          const SizedBox(height: 4),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
              child: Text(
                _error!,
                style: R9Type.micro.copyWith(color: ds.danger),
              ),
            ),
          _MonthGrid(
            month: _month,
            selected: _start,
            onSelect: _setDay,
            onMonthChanged: (month) => _month = month,
          ),
        ],
      ),
    );
  }
}
