import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:dayspark/core/theme/app_theme.dart';
import 'package:dayspark/core/theme/app_typography.dart';
import 'package:dayspark/core/utils/date_formatters.dart';
import 'package:dayspark/data/local/database/app_database.dart'
    show Calendar, Todo;
import 'package:dayspark/domain/models/calendar_event_adapter.dart';
import 'package:dayspark/domain/providers/calendar_view_provider.dart';
import 'package:dayspark/domain/providers/events_provider.dart'
    show calendarsProvider;
import 'package:dayspark/domain/providers/events_provider.dart';
import 'package:dayspark/domain/providers/task_allocations_provider.dart';
import 'package:dayspark/l10n/app_localizations.dart';
import 'package:dayspark/ui/design/a2.dart';
import 'package:dayspark/ui/design/ds.dart';
import 'package:dayspark/ui/pages/calendar/a2_calendar_views.dart';
import 'package:dayspark/ui/pages/calendar/calendar_agenda.dart';
import 'package:dayspark/ui/pages/calendar/planning_panel.dart';
import 'package:dayspark/ui/pages/todo/month_year_picker.dart';
import 'package:dayspark/ui/pages/todo/a2_composer.dart';
import 'package:dayspark/ui/shell/workspace_scaffold.dart';
import 'package:dayspark/ui/widgets/calendar/calendar_deadline_lane.dart';
import 'package:dayspark/ui/widgets/calendar/calendar_shared.dart';
import 'package:dayspark/ui/widgets/calendar/view_switcher.dart';
import 'package:dayspark/ui/widgets/todo/todo_occurrence_picker_sheet.dart';

class A2CalendarPage extends ConsumerStatefulWidget {
  const A2CalendarPage({
    super.key,
    required this.events,
    required this.allocations,
    required this.deadlines,
    this.onEventTapped,
    this.onAllocationTapped,
    this.onDeadlineTapped,
    this.onTimeSlotTapped,
    this.onCreateAtDay,
    this.onCompose,
    this.onEventChanged,
    this.onAllocationChanged,
    this.detail,
  });

  final List<CalendaEventAdapter> events;
  final List<TaskAllocationCalendarItem> allocations;
  final List<CalendarDeadline> deadlines;
  final void Function(CalendaEventAdapter event)? onEventTapped;
  final void Function(TaskAllocationCalendarItem item)? onAllocationTapped;
  final void Function(CalendarDeadline deadline)? onDeadlineTapped;
  final void Function(DateTimeRange range)? onTimeSlotTapped;

  /// The month grid has no time axis, so its "+" carries a day and nothing
  /// else: a time span invented there would become a planned slot the user
  /// never picked.
  final void Function(DateTime day)? onCreateAtDay;

  /// Opens the unified composer on the browsed day's Event draft (R9.1 §6.1).
  final VoidCallback? onCompose;
  final Future<void> Function(CalendaEventAdapter event)? onEventChanged;
  final Future<void> Function(TaskAllocationCalendarItem item)?
  onAllocationChanged;

  /// §10.3 / §5.7: at the widest breakpoint the right rail is shared by
  /// Planning and the selected object's Inspector. Passing null shows the
  /// Planning panel, exactly as before.
  final Widget? detail;

  @override
  ConsumerState<A2CalendarPage> createState() => _A2CalendarPageState();
}

class _A2CalendarPageState extends ConsumerState<A2CalendarPage> {
  /// §9.5: the filter narrows what the browse draws and nothing else. It is
  /// applied at the point the page hands data to the views, so every mode
  /// (month / week / day / agenda) sees the same set.
  ({
    List<CalendaEventAdapter> events,
    List<TaskAllocationCalendarItem> allocations,
    List<CalendarDeadline> deadlines,
  })
  _visible(Set<int> hidden) {
    if (hidden.isEmpty) {
      return (
        events: widget.events,
        allocations: widget.allocations,
        deadlines: widget.deadlines,
      );
    }
    return (
      events: [
        for (final event in widget.events)
          if (!hidden.contains(event.calendarId)) event,
      ],
      allocations: [
        for (final item in widget.allocations)
          if (!hidden.contains(item.todo.calendarId)) item,
      ],
      // A deadline is a constraint on a todo, not an object with a calendar
      // colour; hiding its calendar must hide it too or the filter lies.
      deadlines: [
        for (final deadline in widget.deadlines)
          if (!hidden.contains(_deadlineCalendar(deadline))) deadline,
      ],
    );
  }

  int? _deadlineCalendar(CalendarDeadline deadline) {
    for (final item in widget.allocations) {
      if (item.todo.id == deadline.todoId) return item.todo.calendarId;
    }
    return null;
  }

  void _setBrowse(DateTime value) {
    final day = calDayOf(value);
    if (calSameDay(day, ref.read(viewedDateProvider))) return;
    ref.read(viewedDateProvider.notifier).state = day;
  }

  void _shift(int direction) {
    final mode = ref.read(calendarViewModeProvider);
    final browse = ref.read(viewedDateProvider);
    switch (mode) {
      case CalendarViewMode.day:
        _setBrowse(browse.add(Duration(days: direction)));
      case CalendarViewMode.week:
        _setBrowse(browse.add(Duration(days: 7 * direction)));
      case CalendarViewMode.month:
        // The month arrows page the calendar, not the browsed day: the shared
        // date keeps its day-of-month (clamped) so Todo · By date still points
        // at the day the user chose.
        final lastDay = DateTime(browse.year, browse.month + direction + 1, 0);
        final day = browse.day.clamp(1, lastDay.day);
        _setBrowse(DateTime(lastDay.year, lastDay.month, day));
    }
  }

  void _goToToday() {
    _setBrowse(ref.read(calendarNowProvider)());
  }

  // ---- R9.1 §10 Planning -------------------------------------------------

  /// How wide the Planning rail is at this window width (§10.3).
  ///
  /// Below 1180 it is not a rail at all: the head offers a drawer instead, so
  /// the calendar never loses half a phone's width to a panel it cannot fit.
  static double planningRailWidth(double width) {
    if (width >= 1440) return 400;
    if (width >= 1180) return 272;
    return 0;
  }

  CalendarPlanningPanel _planningPanel() {
    return CalendarPlanningPanel(
      browseDate: ref.read(viewedDateProvider),
      onOpenTodo: _openTodoDetail,
      onSchedule: _scheduleTodo,
    );
  }

  void _openTodoDetail(Todo todo) {
    context.push('/todo/detail', extra: todo);
  }

  Future<void> _scheduleTodo(Todo todo) {
    return showA2Composer(
      context,
      contextDate: ref.read(viewedDateProvider),
      todo: todo,
    );
  }

  /// §1000–1179 / <1000: the same panel in an overlay, opened from the head.
  Future<void> _openPlanningOverlay() async {
    final l = AppLocalizations.of(context)!;
    final ds = context.ds;
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: l.planningTitle,
      barrierColor: ds.scrim,
      transitionDuration: const Duration(milliseconds: 180),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        return Align(
          alignment: Alignment.centerRight,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: SizedBox(
                width: 340,
                height: double.infinity,
                child: _planningPanel(),
              ),
            ),
          ),
        );
      },
      transitionBuilder: (context, animation, secondary, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(1, 0),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        );
      },
    );
  }

  /// R9.1 §9.4 / §10.2: a Planning row dropped on a slot writes the Allocation
  /// directly, at the range the slot already names.
  Future<void> _dropTodoAt(Todo todo, DateTimeRange range) async {
    final l = AppLocalizations.of(context)!;
    try {
      // §13.1: an allocation on a recurring series belongs to one occurrence.
      // The writer refuses a bare series id, so ask which instance this slot
      // is for instead of failing the drop with a generic error.
      String? occurrenceId;
      if (todo.rrule != null) {
        final picked = await TodoOccurrencePickerSheet.show(
          context,
          ref: ref,
          todo: todo,
          anchorDate: range.start,
        );
        if (picked == null || !mounted) return;
        occurrenceId = picked.occurrenceId;
      }
      await ref.read(createTaskAllocationProvider)(
        todoId: todo.id,
        startAt: range.start,
        endAt: range.end,
        occurrenceId: occurrenceId,
      );
    } on Object catch (error) {
      debugPrint('calendar: drop scheduling failed: $error');
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(l.actionFailedRetry)));
      }
    }
  }

  /// §9.5: a browse-visibility filter. It never edits a calendar, never
  /// changes which calendar a new object lands in, and never hides anything
  /// from Search — unchecking a calendar only stops drawing it on the grid.
  Future<void> _openCalendarFilter() async {
    final l = AppLocalizations.of(context)!;
    final calendars = ref.read(calendarsProvider).valueOrNull ?? const [];
    // Toggle visibility right here: keeping the state in a provider is what
    // makes the last sheet state stick even when the sheet is dismissed with
    // Esc, the barrier, or the × — the row already changed what is drawn.
    await showDsSheet<void>(
      context: context,
      title: l.calendarsShown,
      actions: [
        const Spacer(),
        DsButton(
          label: l.allCalendarsShown,
          tone: DsButtonTone.ghost,
          onPressed: () =>
              ref.read(hiddenCalendarIdsProvider.notifier).state = const {},
        ),
        const SizedBox(width: 8),
        DsButton(
          label: l.ok,
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ],
      body: Consumer(
        builder: (ctx, r, _) {
          final hidden = r.watch(hiddenCalendarIdsProvider);
          // A device that has never opened the filter has not subscribed to
          // the calendar stream yet; read it here so the sheet lists what
          // exists instead of an empty body.
          final live = r.watch(calendarsProvider).valueOrNull ?? calendars;
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final calendar in live)
                DsSettingRow(
                  key: ValueKey('calendar-filter-${calendar.id}'),
                  label: calendar.name,
                  selected: !hidden.contains(calendar.id),
                  trailing: !hidden.contains(calendar.id)
                      ? Icon(
                          CupertinoIcons.checkmark,
                          size: 17,
                          color: ctx.ds.primary,
                        )
                      : null,
                  onTap: () {
                    final next = {...hidden};
                    if (!next.remove(calendar.id)) next.add(calendar.id);
                    r.read(hiddenCalendarIdsProvider.notifier).state = next;
                  },
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _filterAction(AppLocalizations l, {required int hiddenCount}) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        A2IconAction(
          key: const ValueKey('calendar-filter'),
          icon: CupertinoIcons.slider_horizontal_3,
          tooltip: l.calendarsShown,
          onPressed: _openCalendarFilter,
        ),
        if (hiddenCount > 0)
          Positioned(
            right: 10,
            top: 8,
            child: Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: context.ds.primary,
                shape: BoxShape.circle,
              ),
            ),
          ),
      ],
    );
  }

  void _setMode(CalendarViewMode mode) {
    if (ref.read(calendarViewModeProvider) == mode) return;
    ref.read(calendarViewModeProvider.notifier).setViewMode(mode);
  }

  /// The three calendar views named in words, so the header does not have to
  /// teach three different icons. Month / week / day are the only options.
  Future<void> _openViewMenu() async {
    final l = AppLocalizations.of(context)!;
    final current = ref.read(calendarViewModeProvider);
    // The sheet can also open the Planning panel (R9.1 §10.3: on a phone it is
    // a sheet, not a rail). One menu names every way to change what the
    // calendar shows.
    final picked = await showDsSheet<Object>(
      context: context,
      title: l.calendar,
      body: Builder(
        builder: (sheetContext) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final entry in [
              (CalendarViewMode.month, l.month),
              (CalendarViewMode.week, l.week),
              (CalendarViewMode.day, l.day),
            ])
              DsSettingRow(
                key: ValueKey('calendar-view-${entry.$1.name}'),
                label: entry.$2,
                selected: entry.$1 == current,
                trailing: entry.$1 == current
                    ? Icon(
                        CupertinoIcons.checkmark,
                        size: 15,
                        color: context.ds.primary,
                      )
                    : null,
                onTap: () => Navigator.of(sheetContext).pop(entry.$1),
              ),
            Container(height: 1, color: context.ds.lineSoft),
            DsSettingRow(
              key: const ValueKey('calendar-view-planning'),
              label: l.planningTitle,
              trailing: const Icon(CupertinoIcons.chevron_right, size: 14),
              onTap: () => Navigator.of(sheetContext).pop(_planningMenuItem),
            ),
          ],
        ),
      ),
    );
    if (picked == null || !mounted) return;
    if (identical(picked, _planningMenuItem)) {
      await _openPlanningOverlay();
      return;
    }
    _setMode(picked as CalendarViewMode);
  }

  static const _planningMenuItem = Object();

  /// R9.1 §9.3: a single click only moves Browse Date and repaints the
  /// Agenda. Entering Day is explicit — the Agenda's 日视图 button on every
  /// platform, or a desktop double-click on the cell.
  void _selectDay(DateTime day) {
    _setBrowse(day);
  }

  void _openDay(DateTime day) {
    _setBrowse(day);
    _setMode(CalendarViewMode.day);
  }

  Widget _agenda({bool showDayView = true, Set<int> hidden = const {}}) {
    final shown = _visible(hidden);
    return CalendarAgenda(
      day: ref.watch(viewedDateProvider),
      now: ref.watch(calendarNowProvider)(),
      events: shown.events,
      allocations: shown.allocations,
      deadlines: shown.deadlines,
      calendarNames: {
        for (final calendar
            in ref.watch(calendarsProvider).valueOrNull ?? const <Calendar>[])
          calendar.id: calendar.name,
      },
      onDayView: showDayView
          ? () => _openDay(ref.read(viewedDateProvider))
          : null,
      onEvent: widget.onEventTapped,
      onAllocation: widget.onAllocationTapped,
      onDeadline: widget.onDeadlineTapped,
    );
  }

  void _createAt(DateTime day) {
    widget.onCreateAtDay?.call(calDayOf(day));
  }

  TaskAllocationCalendarItem? _allocationById(int id) {
    for (final item in widget.allocations) {
      if (item.allocation.id == id) return item;
    }
    return null;
  }

  Future<void> _reschedule(CalBlockItem item, int minutes) async {
    if (minutes == 0) return;
    final shift = Duration(minutes: minutes);
    final l = AppLocalizations.of(context)!;
    try {
      final event = item.event;
      if (event != null) {
        final handler = widget.onEventChanged;
        if (handler == null) return;
        await handler(
          event.copyWithData(
            start: event.start.add(shift),
            end: event.end.add(shift),
          ),
        );
        return;
      }
      final allocation = item.allocation;
      if (allocation == null) return;
      final handler = widget.onAllocationChanged;
      if (handler == null) return;
      final original = _allocationById(allocation.id);
      if (original == null) return;
      await handler(
        TaskAllocationCalendarItem(
          allocation: original.allocation.copyWith(
            startAt: original.allocation.startAt.add(shift),
            endAt: original.allocation.endAt.add(shift),
          ),
          todo: original.todo,
        ),
      );
    } on Object catch (error) {
      debugPrint('a2 calendar: reschedule failed: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l.actionFailedRetry)));
    }
  }

  String _yearMonth(AppLocalizations l, DateTime date) {
    return l.yearMonthTitle('${date.year}', '${date.month}');
  }

  int _isoWeek(DateTime date) {
    final day = DateTime.utc(date.year, date.month, date.day);
    final first = DateTime.utc(date.year, 1, 1);
    final dayOfYear = day.difference(first).inDays + 1;
    return ((dayOfYear - date.weekday + 10) / 7).floor();
  }

  (String, String?) _header(
    AppLocalizations l,
    String locale,
    CalendarViewMode mode,
    DateTime browse,
    DateTime now,
    DateTime weekStart,
  ) {
    switch (mode) {
      case CalendarViewMode.month:
        final subtitle =
            '${DateFormat.MMMd(locale).format(browse)} · '
            '${DateFormat.E(locale).format(browse)} · ${browse.year}';
        return (l.calendar, subtitle);
      case CalendarViewMode.week:
        final end = weekStart.add(const Duration(days: 6));
        final title =
            '${DateFormat.MMMd(locale).format(weekStart)} – '
            '${DateFormat.d(locale).format(end)}';
        final subtitle =
            '${_yearMonth(l, weekStart)} · '
            '${l.weekNumberLabel(_isoWeek(weekStart))}';
        return (title, subtitle);
      case CalendarViewMode.day:
        final title =
            '${DateFormat.MMMd(locale).format(browse)} '
            '${DateFormat.E(locale).format(browse)}';
        final subtitle = calSameDay(browse, now)
            ? '${l.today} · ${_yearMonth(l, browse)}'
            : _yearMonth(l, browse);
        return (title, subtitle);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final mode = ref.watch(calendarViewModeProvider);
    final browse = ref.watch(viewedDateProvider);
    final now = ref.watch(calendarNowProvider)();
    final calendars = ref.watch(calendarsProvider).valueOrNull ?? <Calendar>[];
    // §9.5: visibility only. The page draws the visible set; the objects and
    // their calendars are untouched, and creation still defaults to Default.
    final hidden = ref.watch(hiddenCalendarIdsProvider);
    final names = {
      for (final calendar in calendars) calendar.id: calendar.name,
    };
    final locale = Localizations.localeOf(context).toString();
    final weekStart = calWeekStart(browse);
    final days = [
      for (var index = 0; index < 7; index++)
        weekStart.add(Duration(days: index)),
    ];
    final page = isWorkspaceLayout(context)
        ? _desktop(
            l,
            locale,
            mode,
            browse,
            now,
            names,
            weekStart,
            days,
            hidden: hidden,
          )
        : _phone(
            l,
            locale,
            mode,
            browse,
            now,
            names,
            weekStart,
            days,
            hidden: hidden,
          );
    final compose = widget.onCompose;
    if (compose == null) return page;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: page),
        A2ComposerBar(
          key: const ValueKey('calendar-composer-bar'),
          placeholder: l.composerBarHint,
          onTap: compose,
        ),
      ],
    );
  }

  /// The phone week's seven-day context: one tap selects, the timeline below
  /// follows. It deliberately owns no time — a day cell here is a date, and
  /// the hour axis is the single column under it.
  Widget _weekContextRow(
    AppLocalizations l,
    DateTime weekStart,
    DateTime selected,
    DateTime now,
  ) {
    final ds = context.ds;
    final locale = Localizations.localeOf(context).toString();
    final today = calDayOf(now);
    return Container(
      key: const ValueKey('calendar-week-context'),
      height: 56,
      decoration: BoxDecoration(
        color: ds.bg,
        border: Border(bottom: BorderSide(color: ds.lineSoft)),
      ),
      child: Row(
        children: [
          for (var index = 0; index < 7; index++)
            Expanded(
              child: Builder(
                builder: (cellContext) {
                  final day = weekStart.add(Duration(days: index));
                  final isSelected = calSameDay(day, selected);
                  final isToday = calSameDay(day, today);
                  return Semantics(
                    button: true,
                    selected: isSelected,
                    label: DateFormat.yMMMd(locale).format(day),
                    child: InkWell(
                      key: ValueKey('calendar-week-day-${day.day}'),
                      onTap: () => _setBrowse(day),
                      borderRadius: BorderRadius.circular(6),
                      child: Container(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 2,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected ? ds.primarySoft : null,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              calWeekdayShort(locale, day),
                              style: _pageText(10, FontWeight.w400, ds.ink3),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${day.day}',
                              style: _pageText(
                                15,
                                isSelected || isToday
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                isSelected
                                    ? ds.primary
                                    : isToday
                                    ? ds.ink
                                    : ds.ink2,
                                tabular: true,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _phone(
    AppLocalizations l,
    String locale,
    CalendarViewMode mode,
    DateTime browse,
    DateTime now,
    Map<int, String> names,
    DateTime weekStart,
    List<DateTime> days, {
    Set<int> hidden = const {},
  }) {
    final (title, subtitle) = _header(l, locale, mode, browse, now, weekStart);
    // Two actions, not five. Five icon buttons plus the clock left the title
    // about 100px on a 360dp phone and it ellipsised to "11月9日 …"; the mode
    // trio also had to be re-learned per view. One view menu names all three
    // modes in words, and create stays as its own button.
    final actions = <Widget>[
      _filterAction(
        l,
        hiddenCount: ref.watch(hiddenCalendarIdsProvider).length,
      ),
      A2IconAction(
        key: const ValueKey('calendar-view-menu'),
        icon: switch (mode) {
          CalendarViewMode.month => CupertinoIcons.square_grid_2x2,
          CalendarViewMode.week => CupertinoIcons.calendar,
          CalendarViewMode.day => CupertinoIcons.rectangle,
        },
        tooltip: l.calendar,
        onPressed: _openViewMenu,
      ),
      // Month already has the FAB as its one create entry; adding a second
      // "+" here would put two identical buttons on one screen.
      if (mode != CalendarViewMode.month)
        A2IconAction(
          icon: CupertinoIcons.add,
          tooltip: l.newEvent,
          onPressed: () => _createAt(browse),
        ),
    ];
    final content = switch (mode) {
      CalendarViewMode.month => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          A2MonthStrip(
            label: _yearMonth(l, browse),
            onPrevious: () => _shift(-1),
            onNext: () => _shift(1),
            onTap: () => showMonthYearPicker(context, initial: browse),
          ),
          Expanded(
            flex: 3,
            child: A2PhoneMonthGrid(
              anchor: browse,
              selected: browse,
              today: calDayOf(now),
              events: _visible(hidden).events,
              allocations: _visible(hidden).allocations,
              deadlines: _visible(hidden).deadlines,
              onSelectDay: _selectDay,
            ),
          ),
          // §9.3: the click has to update something readable. The Agenda is
          // that something; Day is one explicit tap away.
          const SizedBox(height: 8),
          Expanded(flex: 2, child: _agenda(hidden: hidden)),
        ],
      ),
      // §9.1: a phone's week is not seven squeezed columns. It is a seven-day
      // context row — tapping a date only moves the selection — above the
      // selected day's full timeline, which is the same day view the Day mode
      // draws. That keeps the time axis readable at 360dp and keeps the week
      // legible as a swipe across days, not a grid under a magnifier.
      CalendarViewMode.week => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          A2MonthStrip(
            label: l.weekNumberLabel(_isoWeek(weekStart)),
            onPrevious: () => _shift(-1),
            onNext: () => _shift(1),
            onTap: () => showMonthYearPicker(context, initial: browse),
          ),
          _weekContextRow(l, weekStart, browse, now),
          Expanded(
            child: _timeGrid(
              days: [calDayOf(browse)],
              selected: browse,
              now: now,
              names: names,
              dayMode: true,
              hidden: hidden,
            ),
          ),
        ],
      ),
      CalendarViewMode.day => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          A2MonthStrip(
            label: calSameDay(browse, now) ? l.today : _yearMonth(l, browse),
            onPrevious: () => _shift(-1),
            onNext: () => _shift(1),
            onTap: () => showMonthYearPicker(context, initial: browse),
          ),
          Expanded(
            child: _timeGrid(
              days: [calDayOf(browse)],
              selected: browse,
              now: now,
              names: names,
              dayMode: true,
              hidden: hidden,
            ),
          ),
        ],
      ),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        A2DayHead(
          title: title,
          subtitle: subtitle,
          clock: DateFormatters.formatTime(now),
          actions: actions,
        ),
        Expanded(
          child: Stack(
            children: [
              Positioned.fill(child: content),
              if (mode == CalendarViewMode.month)
                A2Fab(
                  tooltip: l.newEvent,
                  onPressed: () => widget.onCreateAtDay?.call(browse),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _desktop(
    AppLocalizations l,
    String locale,
    CalendarViewMode mode,
    DateTime browse,
    DateTime now,
    Map<int, String> names,
    DateTime weekStart,
    List<DateTime> days, {
    Set<int> hidden = const {},
  }) {
    final ds = context.ds;
    final body = switch (mode) {
      CalendarViewMode.month => Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: A2DesktopMonthGrid(
              anchor: browse,
              selected: browse,
              today: calDayOf(now),
              now: now,
              events: _visible(hidden).events,
              allocations: _visible(hidden).allocations,
              deadlines: _visible(hidden).deadlines,
              calendarNames: names,
              onSelectDay: _setBrowse,
              onSlot: widget.onTimeSlotTapped,
              onOpenDay: _openDay,
              onEvent: widget.onEventTapped,
              onAllocation: widget.onAllocationTapped,
              onDeadline: widget.onDeadlineTapped,
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(width: 300, child: _agenda(hidden: hidden)),
        ],
      ),
      CalendarViewMode.week => _timeGrid(
        days: days,
        selected: browse,
        now: now,
        names: names,
        dayMode: false,
        hidden: hidden,
      ),
      CalendarViewMode.day => _timeGrid(
        days: [calDayOf(browse)],
        selected: browse,
        now: now,
        names: names,
        dayMode: true,
        hidden: hidden,
      ),
    };
    return LayoutBuilder(
      builder: (context, constraints) {
        final rail = planningRailWidth(constraints.maxWidth);
        final card = Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: ds.surface,
            border: Border.all(color: ds.line),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _desktopHead(
                l,
                locale,
                mode,
                browse,
                weekStart,
                planningButton: rail == 0,
              ),
              Expanded(child: body),
            ],
          ),
        );
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: rail == 0 ? 1240 : 1360),
              child: SizedBox.expand(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: card),
                    if (rail > 0) ...[
                      const SizedBox(width: 16),
                      SizedBox(
                        width: rail,
                        child:
                            constraints.maxWidth >= 1440 &&
                                widget.detail != null
                            ? widget.detail!
                            : _planningPanel(),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _desktopHead(
    AppLocalizations l,
    String locale,
    CalendarViewMode mode,
    DateTime browse,
    DateTime weekStart, {
    bool planningButton = false,
  }) {
    final ds = context.ds;
    final title = switch (mode) {
      CalendarViewMode.month => _yearMonth(l, browse),
      CalendarViewMode.week =>
        '${DateFormat.MMMd(locale).format(weekStart)} – '
            '${DateFormat.d(locale).format(weekStart.add(const Duration(days: 6)))}',
      CalendarViewMode.day =>
        '${DateFormat.MMMd(locale).format(browse)} '
            '${DateFormat.E(locale).format(browse)}',
    };
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: ds.lineSoft)),
      ),
      child: Row(
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _pageText(17, FontWeight.w600, ds.ink, tabular: true),
          ),
          const SizedBox(width: 12),
          _A2TodayButton(label: l.today, onPressed: _goToToday),
          const SizedBox(width: 6),
          _A2HeadIcon(
            icon: CupertinoIcons.chevron_left,
            tooltip: l.previousPeriod,
            onPressed: () => _shift(-1),
          ),
          _A2HeadIcon(
            icon: CupertinoIcons.chevron_right,
            tooltip: l.nextPeriod,
            onPressed: () => _shift(1),
          ),
          const Spacer(),
          _A2HeadIcon(
            key: const ValueKey('calendar-filter'),
            icon: CupertinoIcons.slider_horizontal_3,
            tooltip: l.calendarsShown,
            onPressed: _openCalendarFilter,
          ),
          const SizedBox(width: 6),
          if (planningButton) ...[
            _A2HeadIcon(
              key: const ValueKey('calendar-planning-open'),
              icon: CupertinoIcons.list_bullet_indent,
              tooltip: l.planningTitle,
              onPressed: _openPlanningOverlay,
            ),
            const SizedBox(width: 6),
          ],
          _A2CreateButton(
            label: l.newEventAction,
            onPressed: () => _createAt(browse),
          ),
          const SizedBox(width: 8),
          _A2ModeSegmented(mode: mode, onSelected: _setMode),
        ],
      ),
    );
  }

  Widget _timeGrid({
    required List<DateTime> days,
    required DateTime selected,
    required DateTime now,
    required Map<int, String> names,
    required bool dayMode,
    Set<int> hidden = const {},
  }) {
    final shown = _visible(hidden);
    return A2TimeGridView(
      days: days,
      selected: selected,
      now: now,
      events: shown.events,
      allocations: shown.allocations,
      deadlines: shown.deadlines,
      calendarNames: names,
      dayMode: dayMode,
      onSelectDay: _setBrowse,
      onEvent: widget.onEventTapped,
      onAllocation: widget.onAllocationTapped,
      onDeadline: widget.onDeadlineTapped,
      onSlot: widget.onTimeSlotTapped,
      onReschedule: _reschedule,
      onDropTodo: _dropTodoAt,
    );
  }
}

TextStyle _pageText(
  double size,
  FontWeight weight,
  Color color, {
  bool tabular = false,
}) {
  final style = TextStyle(
    fontSize: size,
    fontWeight: weight,
    color: color,
    fontFeatures: tabular ? AppTypography.tabular : null,
  );
  if (AppTypography.fallback.isEmpty) return style;
  return style.copyWith(fontFamilyFallback: AppTypography.fallback);
}

class _A2TodayButton extends StatelessWidget {
  const _A2TodayButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPressed,
        child: Container(
          height: 28,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: ds.surface,
            border: Border.all(color: ds.line),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            label,
            maxLines: 1,
            style: _pageText(12, FontWeight.w500, ds.ink2),
          ),
        ),
      ),
    );
  }
}

class _A2CreateButton extends StatelessWidget {
  const _A2CreateButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        label: label,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onPressed,
            child: Container(
              height: 28,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: ds.surface,
                border: Border.all(color: ds.line),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                label,
                maxLines: 1,
                style: _pageText(12, FontWeight.w500, ds.ink),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _A2HeadIcon extends StatelessWidget {
  const _A2HeadIcon({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(6),
            splashFactory: NoSplash.splashFactory,
            overlayColor: const WidgetStatePropertyAll(Colors.transparent),
            child: SizedBox(
              width: 28,
              height: 28,
              child: Center(child: Icon(icon, size: 14, color: ds.ink3)),
            ),
          ),
        ),
      ),
    );
  }
}

class _A2ModeSegmented extends StatelessWidget {
  const _A2ModeSegmented({required this.mode, required this.onSelected});

  final CalendarViewMode mode;
  final ValueChanged<CalendarViewMode> onSelected;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final ds = context.ds;
    final options = <(CalendarViewMode, String)>[
      (CalendarViewMode.month, l.month),
      (CalendarViewMode.week, l.week),
      (CalendarViewMode.day, l.daySegmentLabel),
    ];
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: ds.surface2,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final option in options)
            MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onSelected(option.$1),
                child: Container(
                  height: 26,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  alignment: Alignment.center,
                  decoration: option.$1 == mode
                      ? BoxDecoration(
                          color: ds.surface,
                          border: Border.all(color: ds.line),
                          borderRadius: BorderRadius.circular(5),
                        )
                      : null,
                  child: Text(
                    option.$2,
                    maxLines: 1,
                    style: _pageText(
                      12,
                      option.$1 == mode ? FontWeight.w600 : FontWeight.w500,
                      option.$1 == mode ? ds.ink : ds.ink2,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
