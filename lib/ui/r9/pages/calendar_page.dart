import 'dart:math' as math;

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/local/database/app_database.dart';
import '../../../domain/models/calendar_event_adapter.dart';
import '../../../domain/providers/action_projection_provider.dart';
import '../../../domain/providers/calendar_view_provider.dart';
import '../../../domain/providers/database_provider.dart';
import '../../../domain/providers/events_provider.dart';
import '../../../domain/providers/task_allocations_provider.dart';
import '../../../domain/providers/todos_provider.dart';
import '../../../domain/records/todo_occurrence.dart';
import '../../../l10n/r9_calendar_strings.dart';
import '../composer_draft.dart';
import '../data.dart';
import '../feedback.dart';
import '../format.dart';
import '../primitives.dart';
import '../state.dart';
import '../tokens.dart';
import '../widgets.dart';
import 'editors.dart';
import 'pickers/date_pickers.dart';
import 'planning_panel.dart';

const double _hourHeight = 54;
const double _mobileGutter = 52;
const double _agendaTimeWidth = 46;

/// The rebuilt R9.1 calendar: Month / Week / Day over real events, plans and
/// deadlines. The prototype is the visual specification; the domain providers
/// are the only data source.
class CalendarPage extends ConsumerWidget {
  const CalendarPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = R9CalendarStrings.of(context);
    final workspace = ref.watch(r9WorkspaceProvider);
    final now = ref.watch(r9ClockProvider);
    final today = r9Day(now);
    final browse = workspace.browseDate;
    final mode = ref.watch(calendarViewModeProvider);
    final calendars = ref.watch(r9CalendarsProvider);
    final hidden = ref.watch(r9HiddenCalendarsProvider);

    final days = switch (mode) {
      CalendarViewMode.month => r9MonthGrid(browse),
      CalendarViewMode.week => r9WeekDays(browse),
      CalendarViewMode.day => <DateTime>[r9Day(browse)],
    };
    final rangeStart = days.first;
    final rangeEnd = r9AddDays(days.last, 1);
    final rangeKey = r9RangeKey(rangeStart, rangeEnd);

    final eventAsync = ref.watch(eventCandidatesInDateRangeProvider(rangeKey));
    final allocationAsync = ref.watch(
      taskAllocationsInDateRangeProvider(rangeKey),
    );
    final todoAsync = ref.watch(pendingTodosProvider);
    final instanceStateAsync = ref.watch(actionTaskInstanceStatesProvider);
    // A failed query is not an empty calendar. Keep the real error visible
    // with a retry instead of drawing a clean page that is quietly wrong.
    final loadError =
        eventAsync.error ??
        allocationAsync.error ??
        todoAsync.error ??
        instanceStateAsync.error;
    if (loadError != null) {
      return _CalendarLoadError(
        message: strings.loadFailed,
        retryLabel: strings.retry,
        onRetry: () {
          ref.invalidate(eventCandidatesInDateRangeProvider(rangeKey));
          ref.invalidate(taskAllocationsInDateRangeProvider(rangeKey));
          ref.invalidate(pendingTodosProvider);
          ref.invalidate(actionTaskInstanceStatesProvider);
        },
      );
    }
    if ([
      eventAsync,
      allocationAsync,
      todoAsync,
      instanceStateAsync,
    ].any((value) => value.isLoading && !value.hasValue)) {
      return const Center(child: CircularProgressIndicator());
    }
    final eventRows = eventAsync.valueOrNull ?? const <Event>[];
    final allocationRows =
        allocationAsync.valueOrNull ?? const <TaskAllocationCalendarItem>[];
    final todos = todoAsync.valueOrNull ?? const <Todo>[];
    final instanceStates =
        instanceStateAsync.valueOrNull ?? const <TaskInstanceState>[];
    final events = r9ExpandEvents(
      eventRows,
      rangeStart,
      rangeEnd,
      calendars,
      context,
    );

    final model = _CalendarModel.build(
      days: days,
      events: events,
      allocations: allocationRows,
      todos: todos,
      instanceStates: instanceStates,
      hidden: hidden,
      rangeStart: rangeStart,
      rangeEnd: rangeEnd,
    );

    void openEvent(CalendaEventAdapter event) => ref
        .read(r9WorkspaceProvider.notifier)
        .openEvent(event.drifId, occurrenceStart: event.occurrenceStart);
    void openTodo(Todo todo, String? occurrence) => ref
        .read(r9WorkspaceProvider.notifier)
        .openTodo(todo.id, occurrence: occurrence);
    void selectDay(DateTime day) =>
        ref.read(r9WorkspaceProvider.notifier).setBrowseDate(day);
    void enterDay(DateTime day) {
      ref.read(r9WorkspaceProvider.notifier).setBrowseDate(day);
      ref
          .read(calendarViewModeProvider.notifier)
          .setViewMode(CalendarViewMode.day);
    }

    void openSlot(DateTime day, DateTime start, DateTime end) =>
        _showSlotActions(context, ref, day, start, end, strings);
    Future<void> drop(Object data, DateTime day, int minute) => _handleDrop(
      context: context,
      ref: ref,
      data: data,
      day: day,
      minute: minute,
      strings: strings,
    );
    Future<void> resize(_GridSegment segment, DateTime day, int endMin) =>
        _handleResize(
          context: context,
          ref: ref,
          segment: segment,
          day: day,
          endMin: endMin,
          strings: strings,
        );

    final header = _CalendarHeader(
      mode: mode,
      browse: browse,
      strings: strings,
      hiddenCount: hidden.where(calendars.containsKey).length,
      calendarCount: calendars.length,
      onPrevious: () => _shift(ref, mode, browse, -1),
      onNext: () => _shift(ref, mode, browse, 1),
      onToday: () =>
          ref.read(r9WorkspaceProvider.notifier).setBrowseDate(today),
      onMode: (value) =>
          ref.read(calendarViewModeProvider.notifier).setViewMode(value),
      onPickDate: () => _pickDate(context, ref, browse, strings),
      onFilter: () => _showCalendarFilter(context, ref, calendars, strings),
      onAdd: () => openR9Composer(
        ref,
        R9ComposerSeed(
          kind: R9ComposerKind.event,
          origin: R9ComposerOrigin.calendar,
          date: browse,
          fresh: true,
        ),
      ),
      planOpen: workspace.planOpen,
      unscheduledCount:
          ref.watch(unplannedTodosProvider).valueOrNull?.length ?? 0,
      onTogglePlan: () => ref
          .read(r9WorkspaceProvider.notifier)
          .setPlanOpen(!workspace.planOpen),
    );
    final Widget content;
    switch (mode) {
      case CalendarViewMode.month:
        final board = _MonthBoard(
          days: days,
          browse: browse,
          today: today,
          now: now,
          model: model,
          calendars: calendars,
          strings: strings,
          fill: context.r9Desktop,
          onSelect: selectDay,
          onEnterDay: enterDay,
          onOpenEvent: openEvent,
          onOpenTodo: openTodo,
        );
        final agenda = _AgendaPanel(
          day: browse,
          today: today,
          now: now,
          digest: model.day(browse),
          calendars: calendars,
          strings: strings,
          onDayView: () => enterDay(browse),
          onOpenEvent: openEvent,
          onOpenTodo: openTodo,
        );
        content = context.r9Desktop
            ? (workspace.hasDetail
                  ? board
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: board),
                        Container(
                          width: 302,
                          decoration: BoxDecoration(
                            border: Border(
                              left: BorderSide(color: context.r9.line),
                            ),
                          ),
                          child: agenda,
                        ),
                      ],
                    ))
            : ListView(
                padding: EdgeInsets.zero,
                children: [
                  board,
                  const SizedBox(height: 10),
                  // mobile.js `mobileMonth`: the day agenda flows in the same
                  // page scroll under the grid, not in a fixed 340px pane.
                  _AgendaPanel(
                    day: browse,
                    today: today,
                    now: now,
                    digest: model.day(browse),
                    calendars: calendars,
                    strings: strings,
                    onDayView: () => enterDay(browse),
                    onOpenEvent: openEvent,
                    onOpenTodo: openTodo,
                    scrollable: false,
                  ),
                  _MobilePlanningBar(
                    strings: strings,
                    count:
                        ref.watch(unplannedTodosProvider).valueOrNull?.length ??
                        0,
                    onTap: () => showR9PlanningSheet(
                      context,
                      ref,
                      today: today,
                      strings: strings,
                    ),
                  ),
                ],
              );
      case CalendarViewMode.week:
        final grid = _TimeGrid(
          key: ValueKey('week-${days.first.millisecondsSinceEpoch}'),
          days: days,
          browse: browse,
          today: today,
          now: now,
          model: model,
          calendars: calendars,
          strings: strings,
          onSelectDay: selectDay,
          onOpenEvent: openEvent,
          onOpenTodo: openTodo,
          onSlot: openSlot,
          onDrop: drop,
          onResize: resize,
        );
        content = context.r9Desktop
            ? _withPlanning(
                context,
                ref,
                grid,
                workspace,
                today,
                strings,
                openTodo,
              )
            : Column(
                children: [
                  _WeekStrip(
                    days: days,
                    browse: browse,
                    today: today,
                    model: model,
                    strings: strings,
                    onSelect: selectDay,
                    onEnterDay: enterDay,
                  ),
                  // mobile.js `mobileWeek`: a week context strip over the
                  // selected day's agenda. A compressed 24-hour grid left the
                  // phone with empty hours and no readable items. The strip
                  // already is the day picker, so Week carries no 日视图 link
                  // (only Month's agenda pane does).
                  Expanded(
                    child: _AgendaPanel(
                      day: browse,
                      today: today,
                      now: now,
                      digest: model.day(browse),
                      calendars: calendars,
                      strings: strings,
                      onDayView: () => enterDay(browse),
                      onOpenEvent: openEvent,
                      onOpenTodo: openTodo,
                      showDayViewLink: false,
                    ),
                  ),
                ],
              );
      case CalendarViewMode.day:
        final grid = _TimeGrid(
          key: ValueKey('day-${r9Day(browse).millisecondsSinceEpoch}'),
          days: [r9Day(browse)],
          browse: browse,
          today: today,
          now: now,
          model: model,
          calendars: calendars,
          strings: strings,
          onSelectDay: selectDay,
          onOpenEvent: openEvent,
          onOpenTodo: openTodo,
          onSlot: openSlot,
          onDrop: drop,
          onResize: resize,
        );
        content = context.r9Desktop
            ? _withPlanning(
                context,
                ref,
                grid,
                workspace,
                today,
                strings,
                openTodo,
              )
            // mobile.js `mobileDay`: the day is a timeline plus every blank
            // hour as a real action, not a squeezed desktop grid.
            : _MobileDayView(
                day: browse,
                today: today,
                now: now,
                digest: model.day(browse),
                calendars: calendars,
                strings: strings,
                onOpenEvent: openEvent,
                onOpenTodo: openTodo,
                onSlot: (hour) => openSlot(
                  browse,
                  DateTime(browse.year, browse.month, browse.day, hour),
                  hour + 1 >= 24
                      ? DateTime(browse.year, browse.month, browse.day + 1)
                      : DateTime(
                          browse.year,
                          browse.month,
                          browse.day,
                          hour + 1,
                        ),
                ),
              );
    }

    final planningCount =
        ref.watch(unplannedTodosProvider).valueOrNull?.length ?? 0;
    final body = Column(
      children: [
        header,
        const R9RecurrenceErrorBanner(),
        Expanded(
          child: context.r9Desktop || mode == CalendarViewMode.month
              ? content
              : Column(
                  children: [
                    Expanded(child: content),
                    // `mobile.js mobileWeek/mobileDay` end with `.m-weak`:
                    // “打开待安排 · N 项”. Month uses the agenda instead, and
                    // Day names the pick-one intent the prototype uses there.
                    _MobilePlanningBar(
                      strings: strings,
                      count: planningCount,
                      pickOne: mode == CalendarViewMode.day,
                      onTap: () => showR9PlanningSheet(
                        context,
                        ref,
                        today: today,
                        strings: strings,
                      ),
                    ),
                  ],
                ),
        ),
        R9ComposerSlot(origin: R9ComposerOrigin.calendar, fallbackDate: browse),
      ],
    );
    if (context.r9Desktop) return body;
    // mobile.js `.m-fab`: the phone's new-event action is a floating 48px
    // circle above the composer bar, not a header icon. It rides above the
    // planning bar/composer so it never covers a row.
    return Stack(
      children: [
        Positioned.fill(child: body),
        Positioned(
          right: 14,
          bottom: 122,
          child: _CalendarFab(
            tooltip: strings.newEvent,
            onTap: () => openR9Composer(
              ref,
              R9ComposerSeed(
                kind: R9ComposerKind.event,
                origin: R9ComposerOrigin.calendar,
                date: browse,
                fresh: true,
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Week / Day on desktop: the time grid with the 待安排 rail on the right
  /// when it is open. The prototype only shows the rail at wide breakpoints
  /// (`railWide || bp === 'wide'`), which matches desktop here.
  static Widget _withPlanning(
    BuildContext context,
    WidgetRef ref,
    Widget grid,
    R9Workspace workspace,
    DateTime today,
    R9CalendarStrings strings,
    void Function(Todo todo, String? occurrence) openTodo,
  ) {
    // Prototype `showPlan = calView !== 'month' && !detail && planOpen &&
    // (railWide || bp === 'wide')`: the rail is desktop furniture, not phone.
    final showPlan =
        workspace.planOpen &&
        !workspace.hasDetail &&
        MediaQuery.sizeOf(context).width >= R9Size.narrowDesktop;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: grid),
        if (showPlan)
          R9PlanningPanel(
            today: today,
            strings: strings,
            // ≥1440: the prototype gives Planning the full ~400px rail it
            // shares with the Inspector. Narrower desktops keep the compact
            // 252–280px drawer.
            width: MediaQuery.sizeOf(context).width >= 1440 ? 400 : 272,
            onClose: () =>
                ref.read(r9WorkspaceProvider.notifier).setPlanOpen(false),
            onOpenTodo: (todo) => openTodo(todo, null),
          ),
      ],
    );
  }

  static DateTime _safeMonth(DateTime date, int delta) {
    final first = DateTime(date.year, date.month + delta);
    final lastDay = DateTime(first.year, first.month + 1, 0).day;
    return DateTime(first.year, first.month, date.day.clamp(1, lastDay));
  }

  static void _shift(
    WidgetRef ref,
    CalendarViewMode mode,
    DateTime browse,
    int direction,
  ) {
    final next = switch (mode) {
      CalendarViewMode.month => _safeMonth(browse, direction),
      CalendarViewMode.week => r9AddDays(browse, 7 * direction),
      CalendarViewMode.day => r9AddDays(browse, direction),
    };
    ref.read(r9WorkspaceProvider.notifier).setBrowseDate(next);
  }

  static Future<void> _pickDate(
    BuildContext context,
    WidgetRef ref,
    DateTime browse,
    R9CalendarStrings strings,
  ) async {
    final picked = await showR9BrowsePicker(context, initial: browse);
    if (picked == null || !context.mounted) return;
    ref.read(r9WorkspaceProvider.notifier).setBrowseDate(picked);
  }

  static Future<void> _showCalendarFilter(
    BuildContext context,
    WidgetRef ref,
    Map<int, Calendar> calendars,
    R9CalendarStrings strings,
  ) async {
    final draft = {...ref.read(hiddenCalendarIdsProvider)};
    await showR9Sheet<void>(
      context,
      desktopDialog: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setState) {
          final ds = sheetContext.r9;
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 10, 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        strings.calendarsShown,
                        style: R9Type.sheetTitle.copyWith(color: ds.ink),
                      ),
                    ),
                    R9IconButton(
                      icon: Icons.close,
                      onPressed: () => Navigator.of(sheetContext).pop(),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  children: [
                    for (final calendar in calendars.values)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          children: [
                            R9Dot(
                              color: r9CalendarColor(
                                calendars,
                                calendar.id,
                                sheetContext,
                              ),
                              size: 8,
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Text(
                                calendar.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: R9Type.body.copyWith(
                                  fontSize: 13,
                                  color: ds.ink,
                                ),
                              ),
                            ),
                            if (calendar.isDefault)
                              Padding(
                                padding: const EdgeInsets.only(
                                  left: 6,
                                  right: 8,
                                ),
                                child: R9Badge(
                                  strings.defaultCalendar,
                                  tone: R9BadgeTone.plan,
                                ),
                              ),
                            R9Switch(
                              value: !draft.contains(calendar.id),
                              onChanged: (value) {
                                setState(() {
                                  if (value) {
                                    draft.remove(calendar.id);
                                  } else {
                                    draft.add(calendar.id);
                                  }
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        strings.filterNote,
                        style: R9Type.micro.copyWith(
                          color: ds.muted,
                          height: 1.6,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
                child: Row(
                  children: [
                    R9Button(
                      label: strings.showAll,
                      small: true,
                      variant: R9ButtonVariant.ghost,
                      onPressed: () => setState(draft.clear),
                    ),
                    const Spacer(),
                    R9Button(
                      label: strings.done,
                      variant: R9ButtonVariant.primary,
                      onPressed: () {
                        ref.read(hiddenCalendarIdsProvider.notifier).replace({
                          ...draft,
                        });
                        Navigator.of(sheetContext).pop();
                      },
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  static Future<void> _showSlotActions(
    BuildContext context,
    WidgetRef ref,
    DateTime day,
    DateTime start,
    DateTime end,
    R9CalendarStrings strings,
  ) async {
    // The prototype's slot menu has three actions: new event, new to-do with
    // this plan, and pick an existing unscheduled to-do. They are distinct
    // intents, not two.
    final choice = await showR9Sheet<_SlotAction>(
      context,
      desktopDialog: true,
      builder: (sheetContext) {
        final ds = sheetContext.r9;

        Widget action({
          required IconData icon,
          required String title,
          required String subtitle,
          required _SlotAction value,
        }) {
          return InkWell(
            onTap: () => Navigator.of(sheetContext).pop(value),
            borderRadius: BorderRadius.circular(R9Size.r4),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  Icon(icon, size: 16, color: ds.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: R9Type.rowTitle.copyWith(
                            fontSize: 14,
                            color: ds.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: R9Type.micro.copyWith(
                            fontSize: 11,
                            color: ds.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, size: 14, color: ds.faint),
                ],
              ),
            ),
          );
        }

        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${strings.monthDay(day)} '
                '${strings.clock(start)}–${strings.clock(end)}',
                style: R9Type.sheetTitle.copyWith(color: ds.ink),
              ),
              const SizedBox(height: 8),
              action(
                icon: R9Icons.event,
                title: strings.newEvent,
                subtitle: strings.newEventHint,
                value: _SlotAction.event,
              ),
              Container(height: 1, color: ds.lineSoft),
              action(
                icon: R9Icons.todo,
                title: strings.newTodo,
                subtitle: strings.newTodoHint,
                value: _SlotAction.todo,
              ),
              Container(height: 1, color: ds.lineSoft),
              action(
                icon: Icons.playlist_add,
                title: strings.pickExistingTodo,
                subtitle: strings.pickExistingTodoHint,
                value: _SlotAction.pick,
              ),
              const SizedBox(height: 8),
              Text(
                strings.slotNote,
                style: R9Type.micro.copyWith(color: ds.muted, height: 1.6),
              ),
            ],
          ),
        );
      },
    );
    if (choice == null || !context.mounted) return;
    switch (choice) {
      case _SlotAction.event:
        openR9Composer(
          ref,
          R9ComposerSeed(
            kind: R9ComposerKind.event,
            origin: R9ComposerOrigin.calendar,
            date: day,
            start: start,
            end: end,
            fresh: true,
          ),
        );
      case _SlotAction.todo:
        openR9Composer(
          ref,
          R9ComposerSeed(
            kind: R9ComposerKind.todo,
            origin: R9ComposerOrigin.calendar,
            date: day,
            planStart: start,
            planEnd: end,
            fresh: true,
          ),
        );
      case _SlotAction.pick:
        await _pickExistingTodo(context, ref, start, end, strings);
    }
  }

  /// "Pick an existing to-do": write a plan for the tapped slot. A recurring
  /// to-do must bind a real occurrence before the plan exists (S49), and the
  /// list offers only genuinely unscheduled items.
  static Future<void> _pickExistingTodo(
    BuildContext context,
    WidgetRef ref,
    DateTime start,
    DateTime end,
    R9CalendarStrings strings,
  ) async {
    final todos =
        ref.read(unplannedTodosProvider).valueOrNull ?? const <Todo>[];
    final calendars = ref.read(r9CalendarsProvider);
    final hidden = ref.read(r9HiddenCalendarsProvider);
    final visible =
        todos.where((todo) => !hidden.contains(todo.calendarId)).toList()
          ..sort((a, b) => b.priority.compareTo(a.priority));
    if (visible.isEmpty) {
      ScaffoldMessenger.maybeOf(
        context,
      )?.showR9SnackBar(SnackBar(content: Text(strings.pickExistingEmpty)));
      return;
    }
    final picked = await showR9Sheet<Todo>(
      context,
      desktopDialog: true,
      builder: (sheetContext) {
        final ds = sheetContext.r9;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      strings.pickExistingTitle,
                      style: R9Type.sheetTitle.copyWith(color: ds.ink),
                    ),
                  ),
                  R9IconButton(
                    icon: Icons.close,
                    iconSize: 15,
                    onPressed: () => Navigator.of(sheetContext).pop(),
                  ),
                ],
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                children: [
                  for (final todo in visible)
                    InkWell(
                      onTap: () => Navigator.of(sheetContext).pop(todo),
                      borderRadius: BorderRadius.circular(R9Size.r4),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 46),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(color: ds.lineSoft),
                          ),
                        ),
                        child: Row(
                          children: [
                            R9Dot(
                              color: r9CalendarColor(
                                calendars,
                                todo.calendarId,
                                sheetContext,
                              ),
                              size: 6,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                todo.summary,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: R9Type.body.copyWith(
                                  fontSize: 13,
                                  color: ds.ink,
                                ),
                              ),
                            ),
                            if (todo.dueDate != null)
                              Text(
                                r9MdShort(todo.dueDate!),
                                style: R9Type.meta.copyWith(color: ds.muted),
                              ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
    if (picked == null || !context.mounted) return;
    String? occurrenceId;
    if (r9TodoRecurring(picked)) {
      final occurrence = await showR9OccurrencePicker(
        context,
        ref,
        todo: picked,
      );
      if (occurrence == null || !context.mounted) return;
      occurrenceId = occurrence.occurrenceId;
    }
    try {
      await ref.read(createTaskAllocationProvider)(
        todoId: picked.id,
        startAt: start,
        endAt: end,
        occurrenceId: occurrenceId,
      );
      if (!context.mounted) return;
      ScaffoldMessenger.maybeOf(context)?.showR9SnackBar(
        SnackBar(
          content: Text(
            strings.arranged(
              r9Md(start),
              strings.clock(start),
              strings.clock(end),
            ),
          ),
        ),
      );
    } catch (error) {
      debugPrint('r9 calendar: slot plan failed: $error');
      if (context.mounted) {
        ScaffoldMessenger.maybeOf(
          context,
        )?.showR9SnackBar(SnackBar(content: Text(strings.moveFailed)));
      }
    }
  }

  static Future<void> _handleDrop({
    required BuildContext context,
    required WidgetRef ref,
    required Object data,
    required DateTime day,
    required int minute,
    required R9CalendarStrings strings,
  }) async {
    // Undo runs after the toast survives a page switch, so it reads from the
    // container captured here instead of a widget-scoped ref.
    final container = ProviderScope.containerOf(context, listen: false);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final targetStart = DateTime(
      day.year,
      day.month,
      day.day,
      minute ~/ 60,
      minute % 60,
    );
    try {
      switch (data) {
        case _EventDragData(:final event, :final fromDay):
          // Moving one occurrence of a series would shift the whole series,
          // which the writers cannot express; refuse instead of corrupting it.
          if (event.rrule != null && event.rrule!.isNotEmpty) {
            messenger?.showR9SnackBar(
              SnackBar(content: Text(strings.dragRecurringBlocked)),
            );
            return;
          }
          if (!r9SameDay(r9Day(fromDay), r9Day(event.start))) {
            messenger?.showR9SnackBar(
              SnackBar(content: Text(strings.dragEventTailBlocked)),
            );
            return;
          }
          final duration = event.end.difference(event.start);
          final safeDuration = duration.inMinutes > 0
              ? duration
              : const Duration(minutes: 15);
          final startDt = event.occurrenceStart != null
              ? event.seriesStart.add(targetStart.difference(event.start))
              : targetStart;
          final endDt = event.occurrenceStart != null
              ? event.seriesEnd.add(targetStart.difference(event.start))
              : targetStart.add(safeDuration);
          // U142: capture exactly what this move writes; Undo only restores it
          // while nothing newer has touched the event.
          final previousStart = event.occurrenceStart ?? event.start;
          final previousEnd = event.occurrenceStart != null
              ? event.seriesEnd
              : event.end;
          await container.read(updateEventProvider)(
            event.drifId,
            EventsCompanion(
              startDt: Value(startDt),
              endDt: Value(endDt),
              updatedAt: Value(DateTime.now()),
            ),
          );
          messenger
            ?..hideCurrentSnackBar()
            ..showR9SnackBar(
              SnackBar(
                content: Text(
                  strings.movedEventTo(
                    r9MdShort(targetStart),
                    strings.clock(targetStart),
                  ),
                ),
                action: SnackBarAction(
                  label: strings.undo,
                  onPressed: () => _undoEventMove(
                    container,
                    event.drifId,
                    movedToStart: startDt,
                    movedToEnd: endDt,
                    previousStart: previousStart,
                    previousEnd: previousEnd,
                  ),
                ),
              ),
            );
        case _AllocationDragData(:final item, :final fromDay):
          final startAt = item.allocation.startAt.toLocal();
          if (!r9SameDay(r9Day(fromDay), r9Day(startAt))) {
            messenger?.showR9SnackBar(
              SnackBar(content: Text(strings.dragTailBlocked)),
            );
            return;
          }
          final duration = item.allocation.endAt.difference(
            item.allocation.startAt,
          );
          final safeDuration = duration.inMinutes > 0
              ? duration
              : const Duration(minutes: 15);
          final previousStart = item.allocation.startAt;
          final previousEnd = item.allocation.endAt;
          final nextEnd = targetStart.add(safeDuration);
          await container.read(rescheduleTaskAllocationProvider)(
            id: item.allocation.id,
            startAt: targetStart,
            endAt: nextEnd,
          );
          messenger
            ?..hideCurrentSnackBar()
            ..showR9SnackBar(
              SnackBar(
                content: Text(strings.movedUndo),
                action: SnackBarAction(
                  label: strings.undo,
                  onPressed: () => _undoAllocationMove(
                    container,
                    item.allocation.id,
                    movedToStart: targetStart,
                    movedToEnd: nextEnd,
                    previousStart: previousStart,
                    previousEnd: previousEnd,
                  ),
                ),
              ),
            );
        case final Todo todo:
          await _dropTodo(
            context: context,
            ref: ref,
            todo: todo,
            start: targetStart,
            strings: strings,
            messenger: messenger,
          );
        default:
          return;
      }
    } catch (_) {
      if (context.mounted) {
        messenger?.showR9SnackBar(SnackBar(content: Text(strings.moveFailed)));
      }
    }
  }

  /// A planning row dropped onto a real slot creates a plan there. A recurring
  /// to-do needs the occurrence named first, exactly like the slot action.
  static Future<void> _dropTodo({
    required BuildContext context,
    required WidgetRef ref,
    required Todo todo,
    required DateTime start,
    required R9CalendarStrings strings,
    required ScaffoldMessengerState? messenger,
  }) async {
    final end = start.add(const Duration(hours: 1));
    String? occurrenceId;
    if (r9TodoRecurring(todo)) {
      final occurrence = await showR9OccurrencePicker(context, ref, todo: todo);
      if (occurrence == null || !context.mounted) return;
      occurrenceId = occurrence.occurrenceId;
    }
    try {
      await ref.read(createTaskAllocationProvider)(
        todoId: todo.id,
        startAt: start,
        endAt: end,
        occurrenceId: occurrenceId,
      );
      if (!context.mounted) return;
      messenger
        ?..hideCurrentSnackBar()
        ..showR9SnackBar(
          SnackBar(
            content: Text(
              strings.arranged(
                r9Md(start),
                strings.clock(start),
                strings.clock(end),
              ),
            ),
          ),
        );
    } catch (error) {
      debugPrint('r9 calendar: dropped plan failed: $error');
      if (context.mounted) {
        messenger?.showR9SnackBar(SnackBar(content: Text(strings.moveFailed)));
      }
    }
  }

  /// The bottom-edge drag shortens or extends a block. Events write their end;
  /// plans write a new interval through the allocation writer. Both offer Undo,
  /// and both refuse a tail segment or a series that cannot be expressed.
  static Future<void> _handleResize({
    required BuildContext context,
    required WidgetRef ref,
    required _GridSegment segment,
    required DateTime day,
    required int endMin,
    required R9CalendarStrings strings,
  }) async {
    final container = ProviderScope.containerOf(context, listen: false);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final dayStart = r9Day(day);
    final newEnd = dayStart.add(Duration(minutes: endMin));
    try {
      final event = segment.event;
      if (event != null) {
        if (!r9SameDay(event.start, dayStart)) {
          messenger?.showR9SnackBar(
            SnackBar(content: Text(strings.dragEventTailBlocked)),
          );
          return;
        }
        if (!newEnd.isAfter(event.start.add(const Duration(minutes: 15)))) {
          messenger?.showR9SnackBar(
            SnackBar(content: Text(strings.resizeTooShort)),
          );
          return;
        }
        final previousEnd = event.end;
        await container.read(updateEventProvider)(
          event.drifId,
          EventsCompanion(
            endDt: Value(newEnd),
            updatedAt: Value(DateTime.now()),
          ),
        );
        messenger
          ?..hideCurrentSnackBar()
          ..showR9SnackBar(
            SnackBar(
              content: Text(strings.resizedUndo),
              action: SnackBarAction(
                label: strings.undo,
                onPressed: () => _undoEventResize(
                  container,
                  event.drifId,
                  resizedTo: newEnd,
                  previousEnd: previousEnd,
                ),
              ),
            ),
          );
        return;
      }
      final item = segment.allocation!;
      final startAt = item.allocation.startAt.toLocal();
      if (!r9SameDay(startAt, dayStart)) {
        messenger?.showR9SnackBar(
          SnackBar(content: Text(strings.dragTailBlocked)),
        );
        return;
      }
      if (!newEnd.isAfter(startAt.add(const Duration(minutes: 15)))) {
        messenger?.showR9SnackBar(
          SnackBar(content: Text(strings.resizeTooShort)),
        );
        return;
      }
      final previousEnd = item.allocation.endAt;
      await container.read(rescheduleTaskAllocationProvider)(
        id: item.allocation.id,
        startAt: item.allocation.startAt,
        endAt: newEnd,
      );
      messenger
        ?..hideCurrentSnackBar()
        ..showR9SnackBar(
          SnackBar(
            content: Text(strings.resizedUndo),
            action: SnackBarAction(
              label: strings.undo,
              onPressed: () => _undoAllocationResize(
                container,
                item.allocation.id,
                startAt: item.allocation.startAt,
                resizedTo: newEnd,
                previousEnd: previousEnd,
              ),
            ),
          ),
        );
    } catch (error) {
      debugPrint('r9 calendar: resize failed: $error');
      if (context.mounted) {
        messenger?.showR9SnackBar(SnackBar(content: Text(strings.moveFailed)));
      }
    }
  }

  static Future<void> _undoEventResize(
    ProviderContainer container,
    int eventId, {
    required DateTime resizedTo,
    required DateTime previousEnd,
  }) async {
    final db = container.read(databaseProvider);
    final row = await (db.select(
      db.events,
    )..where((e) => e.id.equals(eventId))).getSingleOrNull();
    if (row == null || !_sameInstant(row.endDt, resizedTo)) return;
    await container.read(updateEventProvider)(
      eventId,
      EventsCompanion(
        endDt: Value(previousEnd),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  static Future<void> _undoAllocationResize(
    ProviderContainer container,
    int allocationId, {
    required DateTime startAt,
    required DateTime resizedTo,
    required DateTime previousEnd,
  }) async {
    final db = container.read(databaseProvider);
    final row = await (db.select(
      db.taskAllocations,
    )..where((a) => a.id.equals(allocationId))).getSingleOrNull();
    if (row == null || !_sameInstant(row.endAt, resizedTo)) return;
    await container.read(rescheduleTaskAllocationProvider)(
      id: allocationId,
      startAt: startAt,
      endAt: previousEnd,
    );
  }

  /// Undo a drag only if the record still holds the interval this move wrote;
  /// a later move or resize is newer work and blocks it.
  static Future<void> _undoEventMove(
    ProviderContainer container,
    int eventId, {
    required DateTime movedToStart,
    required DateTime movedToEnd,
    required DateTime previousStart,
    required DateTime previousEnd,
  }) async {
    final db = container.read(databaseProvider);
    final row = await (db.select(
      db.events,
    )..where((e) => e.id.equals(eventId))).getSingleOrNull();
    if (row == null) return;
    if (!_sameInstant(row.startDt, movedToStart) ||
        !_sameInstant(row.endDt, movedToEnd)) {
      return;
    }
    await container.read(updateEventProvider)(
      eventId,
      EventsCompanion(
        startDt: Value(previousStart),
        endDt: Value(previousEnd),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  static Future<void> _undoAllocationMove(
    ProviderContainer container,
    int allocationId, {
    required DateTime movedToStart,
    required DateTime movedToEnd,
    required DateTime previousStart,
    required DateTime previousEnd,
  }) async {
    final db = container.read(databaseProvider);
    final row = await (db.select(
      db.taskAllocations,
    )..where((a) => a.id.equals(allocationId))).getSingleOrNull();
    if (row == null) return;
    if (!_sameInstant(row.startAt, movedToStart) ||
        !_sameInstant(row.endAt, movedToEnd)) {
      return;
    }
    await container.read(rescheduleTaskAllocationProvider)(
      id: allocationId,
      startAt: previousStart,
      endAt: previousEnd,
    );
  }

  static bool _sameInstant(DateTime a, DateTime b) =>
      a.toUtc().millisecondsSinceEpoch == b.toUtc().millisecondsSinceEpoch;
}

class _CalendarHeader extends StatelessWidget {
  const _CalendarHeader({
    required this.mode,
    required this.browse,
    required this.strings,
    required this.hiddenCount,
    required this.calendarCount,
    required this.onPrevious,
    required this.onNext,
    required this.onToday,
    required this.onMode,
    required this.onPickDate,
    required this.onFilter,
    required this.onAdd,
    required this.planOpen,
    required this.onTogglePlan,
    this.unscheduledCount = 0,
  });

  final CalendarViewMode mode;
  final DateTime browse;
  final R9CalendarStrings strings;
  final int hiddenCount;
  final int calendarCount;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onToday;
  final ValueChanged<CalendarViewMode> onMode;
  final VoidCallback onPickDate;
  final VoidCallback onFilter;
  final VoidCallback onAdd;

  /// The 待安排 rail is only offered in Week / Day (the prototype hides it in
  /// Month, where the right rail is the day agenda instead).
  final bool planOpen;
  final VoidCallback onTogglePlan;
  final int unscheduledCount;

  String get _title => switch (mode) {
    CalendarViewMode.month => strings.monthYear(browse),
    CalendarViewMode.week => strings.weekRange(
      r9WeekDays(browse).first,
      r9WeekDays(browse).last,
    ),
    CalendarViewMode.day => strings.dayTitle(browse),
  };

  /// mobile.js: `S.mobCalView === 'month' ? DS.monthLabel(browse)
  /// : U.md(browse) + ' 周' + U.wd(browse)`. Week and Day both name the
  /// selected day, not a range — the strip under the title already shows
  /// which seven days are on screen.
  String get _mobileTitle => mode == CalendarViewMode.month
      ? strings.monthYear(browse)
      : strings.dayTitle(browse);

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    final title = InkWell(
      onTap: onPickDate,
      borderRadius: BorderRadius.circular(R9Size.r3),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                _title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: R9Type.rowTitle.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: ds.ink,
                ),
              ),
            ),
            const SizedBox(width: 5),
            Icon(Icons.expand_more, size: 13, color: ds.faint),
          ],
        ),
      ),
    );
    final previous = R9IconButton(
      icon: Icons.chevron_left,
      tooltip: strings.previous,
      onPressed: onPrevious,
    );
    final next = R9IconButton(
      icon: Icons.chevron_right,
      tooltip: strings.next,
      onPressed: onNext,
    );
    final today = R9Button(
      label: strings.today,
      small: true,
      variant: R9ButtonVariant.ghost,
      onPressed: onToday,
    );
    final segmented = R9Segmented<CalendarViewMode>(
      value: mode,
      onChanged: onMode,
      options: [
        R9SegmentedOption(CalendarViewMode.month, strings.month),
        R9SegmentedOption(CalendarViewMode.week, strings.week),
        R9SegmentedOption(CalendarViewMode.day, strings.day),
      ],
    );
    final visibleCount = calendarCount == 0 ? 0 : calendarCount - hiddenCount;
    final filterTooltip = calendarCount == 0
        ? strings.showCalendars
        : strings.calendarCount(visibleCount, calendarCount);
    // calendar.js `.cal-head` prints the visibility as a labelled button
    // (日历 n/N) beside the view switch; the phone header keeps the icon only.
    final filter = context.r9Desktop
        ? R9Button(
            label: calendarCount == 0
                ? strings.showCalendars
                : strings.calendarCount(visibleCount, calendarCount),
            small: true,
            icon: Icons.filter_alt_outlined,
            onPressed: onFilter,
          )
        : R9IconButton(
            icon: Icons.filter_alt_outlined,
            tooltip: filterTooltip,
            onPressed: onFilter,
          );
    // Week / Day can plan onto the grid, so they offer the 待安排 rail toggle.
    final planToggle = mode == CalendarViewMode.month
        ? null
        : R9Button(
            label: '${strings.planning} $unscheduledCount',
            small: true,
            variant: planOpen
                ? R9ButtonVariant.primary
                : R9ButtonVariant.standard,
            icon: R9Icons.plan,
            onPressed: onTogglePlan,
          );
    final add = R9IconButton(
      icon: Icons.add,
      tooltip: strings.newEvent,
      onPressed: onAdd,
      iconSize: 18,
    );

    if (!context.r9Desktop) {
      // mobile.js `.m-cal-title h1`: the phone title is 19px, tabular, with
      // the chevron; the header carries a clock (回到今天) and a filter, while
      // creating an event lives in the floating + (`.m-fab`).
      final mobileTitle = InkWell(
        onTap: onPickDate,
        borderRadius: BorderRadius.circular(R9Size.r3),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  _mobileTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: R9Type.rowTitle.copyWith(
                    fontSize: 19,
                    fontWeight: FontWeight.w600,
                    color: ds.ink,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(width: 5),
              Icon(Icons.expand_more, size: 11, color: ds.faint),
            ],
          ),
        ),
      );
      // mobile.js `.m-top` (56px) + `.m-calbar` (2px 10px 8px): the title,
      // clock and filter share one band; ‹ tabs › sit on the row beneath.
      return Container(
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: ds.line)),
        ),
        child: Column(
          children: [
            SizedBox(
              height: 56,
              child: Padding(
                padding: const EdgeInsets.only(left: 12, right: 4),
                child: Row(
                  children: [
                    // `Expanded` + start alignment: the title owns the free
                    // width so a long day label never ellipsises against a
                    // competing Spacer, but the tap target stays the label.
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: mobileTitle,
                      ),
                    ),
                    R9IconButton(
                      icon: Icons.today_outlined,
                      size: 44,
                      iconSize: 17,
                      tooltip: strings.today,
                      onPressed: onToday,
                    ),
                    R9IconButton(
                      icon: Icons.filter_alt_outlined,
                      size: 44,
                      iconSize: 17,
                      tooltip: filterTooltip,
                      onPressed: onFilter,
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 0, 6, 8),
              child: Row(
                children: [
                  previous,
                  const SizedBox(width: 8),
                  Expanded(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 288),
                        child: R9Segmented<CalendarViewMode>(
                          value: mode,
                          onChanged: onMode,
                          expanded: true,
                          options: [
                            R9SegmentedOption(
                              CalendarViewMode.month,
                              strings.month,
                            ),
                            R9SegmentedOption(
                              CalendarViewMode.week,
                              strings.week,
                            ),
                            R9SegmentedOption(
                              CalendarViewMode.day,
                              strings.day,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  next,
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      height: 58,
      padding: const EdgeInsets.symmetric(horizontal: 26),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: ds.line)),
      ),
      child: Row(
        children: [
          // calendar.js `cal-nav` order: ‹ · title · › · 今天.
          previous,
          const SizedBox(width: 2),
          SizedBox(width: 220, child: title),
          const SizedBox(width: 2),
          next,
          const SizedBox(width: 4),
          today,
          const Spacer(),
          segmented,
          const SizedBox(width: 8),
          filter,
          const SizedBox(width: 8),
          Visibility(
            visible: planToggle != null,
            maintainSize: true,
            maintainAnimation: true,
            maintainState: true,
            child:
                planToggle ??
                R9Button(
                  label: '${strings.planning} $unscheduledCount',
                  small: true,
                  icon: R9Icons.plan,
                  onPressed: onTogglePlan,
                ),
          ),
          add,
        ],
      ),
    );
  }
}

/// mobile.js `.m-fab`: a 48px circle with the paper fill, hairline border and
/// the page's one soft shadow. It is the phone's only "new event" affordance.
class _CalendarFab extends StatelessWidget {
  const _CalendarFab({required this.tooltip, required this.onTap});

  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: ds.surface,
        shape: CircleBorder(side: BorderSide(color: ds.line)),
        elevation: 0,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: R9Shadows.one,
            ),
            child: Icon(Icons.add, size: 20, color: ds.ink2),
          ),
        ),
      ),
    );
  }
}

class _CalendarLoadError extends StatelessWidget {
  const _CalendarLoadError({
    required this.message,
    required this.retryLabel,
    required this.onRetry,
  });

  final String message;
  final String retryLabel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_outlined, size: 28, color: ds.muted),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: R9Type.body.copyWith(color: ds.muted),
            ),
            const SizedBox(height: 16),
            TextButton(onPressed: onRetry, child: Text(retryLabel)),
          ],
        ),
      ),
    );
  }
}

class _CalendarModel {
  const _CalendarModel._(this.byDay);

  final Map<DateTime, _DayDigest> byDay;

  _DayDigest day(DateTime day) =>
      byDay[r9Day(day)] ?? _DayDigest.empty(r9Day(day));

  factory _CalendarModel.build({
    required List<DateTime> days,
    required List<CalendaEventAdapter> events,
    required List<TaskAllocationCalendarItem> allocations,
    required List<Todo> todos,
    required List<TaskInstanceState> instanceStates,
    required Set<int> hidden,
    required DateTime rangeStart,
    required DateTime rangeEnd,
  }) {
    final dueByDay = _dueByDay(
      todos: todos,
      instanceStates: instanceStates,
      hidden: hidden,
      rangeStart: rangeStart,
      rangeEnd: rangeEnd,
    );
    final byDay = <DateTime, _DayDigest>{};
    for (final day in days) {
      final start = r9Day(day);
      final end = r9AddDays(start, 1);
      final dayEvents =
          <CalendaEventAdapter>[
            for (final event in events)
              if (!hidden.contains(event.calendarId) &&
                  event.start.isBefore(end) &&
                  event.end.isAfter(start))
                event,
          ]..sort((a, b) {
            if (a.isAllDay != b.isAllDay) return a.isAllDay ? -1 : 1;
            return a.start.compareTo(b.start);
          });
      final dayAllocations = <TaskAllocationCalendarItem>[
        for (final item in allocations)
          if (!hidden.contains(item.todo.calendarId) &&
              item.allocation.startAt.toLocal().isBefore(end) &&
              item.allocation.endAt.toLocal().isAfter(start))
            item,
      ]..sort((a, b) => a.allocation.startAt.compareTo(b.allocation.startAt));
      final dues = [...?dueByDay[start]]..sort((a, b) => a.at.compareTo(b.at));
      byDay[start] = _DayDigest(
        day: start,
        events: dayEvents,
        allocations: dayAllocations,
        dues: dues,
      );
    }
    return _CalendarModel._(byDay);
  }

  static Map<DateTime, List<_DueItem>> _dueByDay({
    required List<Todo> todos,
    required List<TaskInstanceState> instanceStates,
    required Set<int> hidden,
    required DateTime rangeStart,
    required DateTime rangeEnd,
  }) {
    final out = <DateTime, List<_DueItem>>{};
    void add(DateTime day, _DueItem item) {
      final key = r9Day(day);
      if (key.isBefore(rangeStart) || !key.isBefore(rangeEnd)) return;
      out.putIfAbsent(key, () => []).add(item);
    }

    TaskInstanceState? stateFor(Todo todo, String occurrenceId) {
      for (final state in instanceStates) {
        if (state.occurrenceId != occurrenceId) continue;
        if (todo.syncId != null && state.todoSyncId != todo.syncId) continue;
        return state;
      }
      return null;
    }

    for (final todo in todos) {
      final due = todo.dueDate;
      if (due == null) continue;
      if (hidden.contains(todo.calendarId)) continue;
      if (todo.deletedAt != null || todo.parentId != null) continue;
      if (r9TodoDone(todo) || r9TodoCancelled(todo)) continue;
      final hasTime = r9TodoHasTime(todo);
      if (!r9TodoRecurring(todo)) {
        add(
          due,
          _DueItem(todo: todo, occurrenceId: null, at: due, hasTime: hasTime),
        );
        continue;
      }
      try {
        final expansion = expandTodoOccurrences(
          todo,
          startInclusive: rangeStart,
          endExclusive: rangeEnd,
          maxOccurrences: 64,
        );
        if (expansion.status == TodoOccurrenceExpansionStatus.expanded) {
          for (final occurrence in expansion.occurrences) {
            // A completed or skipped instance is not a pending deadline; the
            // calendar must read the same sparse state Today does.
            final state = stateFor(todo, occurrence.occurrenceId);
            if (r9InstanceSettled(state)) continue;
            // The instance owns both its day and its nominal type. Rebuilding
            // either from the series (`todo.dueDate`, `dueHasTime`) loses a
            // DATE series and shifts a DATE-TIME series across zones.
            final at = r9OccurrenceDue(occurrence);
            if (at == null) continue;
            add(
              at,
              _DueItem(
                todo: todo,
                occurrenceId: occurrence.occurrenceId,
                at: at,
                hasTime: r9OccurrenceHasTime(occurrence),
              ),
            );
          }
        }
      } catch (_) {
        // A malformed rule must not take the calendar down. It also must not
        // be shown as a gap-free ordinary deadline that has no instance.
      }
    }
    return out;
  }
}

class _DayDigest {
  const _DayDigest({
    required this.day,
    required this.events,
    required this.allocations,
    required this.dues,
  });

  const _DayDigest.empty(DateTime day)
    : this(day: day, events: const [], allocations: const [], dues: const []);

  final DateTime day;
  final List<CalendaEventAdapter> events;
  final List<TaskAllocationCalendarItem> allocations;
  final List<_DueItem> dues;

  bool get isEmpty => events.isEmpty && allocations.isEmpty && dues.isEmpty;

  int get count => events.length + allocations.length + dues.length;

  List<CalendaEventAdapter> get allDayEvents =>
      events.where((event) => event.isAllDay).toList();

  List<CalendaEventAdapter> get timedEvents =>
      events.where((event) => !event.isAllDay).toList();

  List<_DueItem> get timedDues =>
      dues.where((due) => due.hasTime).toList()
        ..sort((a, b) => a.startMin.compareTo(b.startMin));
}

class _DueItem {
  const _DueItem({
    required this.todo,
    required this.occurrenceId,
    required this.at,
    required this.hasTime,
  });

  final Todo todo;
  final String? occurrenceId;
  final DateTime at;
  final bool hasTime;

  int get startMin => r9Minutes(at);

  bool isOverdue(DateTime today, DateTime now) {
    final day = r9Day(at);
    if (day.isBefore(today)) return true;
    if (day.isAfter(today)) return false;
    return hasTime && at.isBefore(now);
  }
}

enum _SlotAction { event, todo, pick }

sealed class _CalendarDragData {
  const _CalendarDragData();
}

class _EventDragData extends _CalendarDragData {
  const _EventDragData({required this.event, required this.fromDay});

  final CalendaEventAdapter event;
  final DateTime fromDay;
}

class _AllocationDragData extends _CalendarDragData {
  const _AllocationDragData({required this.item, required this.fromDay});

  final TaskAllocationCalendarItem item;
  final DateTime fromDay;
}

class _MonthBoard extends StatelessWidget {
  const _MonthBoard({
    required this.days,
    required this.browse,
    required this.today,
    required this.now,
    required this.model,
    required this.calendars,
    required this.strings,
    required this.fill,
    required this.onSelect,
    required this.onEnterDay,
    required this.onOpenEvent,
    required this.onOpenTodo,
  });

  final List<DateTime> days;
  final DateTime browse;
  final DateTime today;
  final DateTime now;
  final _CalendarModel model;
  final Map<int, Calendar> calendars;
  final R9CalendarStrings strings;
  final bool fill;
  final ValueChanged<DateTime> onSelect;
  final ValueChanged<DateTime> onEnterDay;
  final ValueChanged<CalendaEventAdapter> onOpenEvent;
  final void Function(Todo todo, String? occurrence) onOpenTodo;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    final weeks = <List<DateTime>>[
      for (var index = 0; index < days.length; index += 7)
        days.sublist(index, math.min(index + 7, days.length)),
    ];
    final header = Row(
      children: [
        for (var weekday = 1; weekday <= 7; weekday++)
          Expanded(
            child: Container(
              height: 27,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                border: Border(
                  left: weekday > 1
                      ? BorderSide(color: ds.line)
                      : BorderSide.none,
                  bottom: BorderSide(color: ds.line),
                ),
              ),
              child: Text(
                context.r9Desktop
                    ? strings.weekdayColumn(weekday)
                    : strings.weekdayNarrow(weekday),
                style: R9Type.micro.copyWith(
                  fontSize: 10.5,
                  letterSpacing: 0.6,
                  color: ds.muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
      ],
    );

    Widget weekRow(List<DateTime> week) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var index = 0; index < week.length; index++)
            Expanded(
              child: _MonthCell(
                day: week[index],
                browse: browse,
                today: today,
                now: now,
                digest: model.day(week[index]),
                calendars: calendars,
                strings: strings,
                showText: context.r9Desktop,
                borderLeft: index > 0,
                onSelect: onSelect,
                onEnterDay: onEnterDay,
                onOpenEvent: onOpenEvent,
                onOpenTodo: onOpenTodo,
              ),
            ),
        ],
      );
    }

    if (fill) {
      return LayoutBuilder(
        builder: (context, constraints) {
          return Column(
            children: [
              header,
              Expanded(
                child: Column(
                  children: [
                    for (final week in weeks) Expanded(child: weekRow(week)),
                  ],
                ),
              ),
            ],
          );
        },
      );
    }

    return Column(
      children: [
        // Mobile: `mobile.js mobileMonth()` draws a compact dot grid — centred
        // numbers, no rules, 52px rounded cells — instead of the desktop table.
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 6, 8, 2),
          child: Row(
            children: [
              for (var weekday = 1; weekday <= 7; weekday++)
                Expanded(
                  child: Center(
                    child: Text(
                      strings.weekdayNarrow(weekday),
                      style: R9Type.micro.copyWith(
                        fontSize: 10,
                        color: ds.muted,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
          child: Column(
            children: [
              for (final week in weeks)
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Row(
                    children: [
                      for (var index = 0; index < week.length; index++)
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(left: index == 0 ? 0 : 2),
                            child: _MonthCell(
                              day: week[index],
                              browse: browse,
                              today: today,
                              now: now,
                              digest: model.day(week[index]),
                              calendars: calendars,
                              strings: strings,
                              showText: false,
                              compact: true,
                              borderLeft: false,
                              onSelect: onSelect,
                              onEnterDay: onEnterDay,
                              onOpenEvent: onOpenEvent,
                              onOpenTodo: onOpenTodo,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MonthCell extends StatelessWidget {
  const _MonthCell({
    required this.day,
    required this.browse,
    required this.today,
    required this.now,
    required this.digest,
    required this.calendars,
    required this.strings,
    required this.showText,
    required this.borderLeft,
    required this.onSelect,
    required this.onEnterDay,
    required this.onOpenEvent,
    required this.onOpenTodo,
    this.compact = false,
  });

  final DateTime day;
  final DateTime browse;
  final DateTime today;
  final DateTime now;
  final _DayDigest digest;
  final Map<int, Calendar> calendars;
  final R9CalendarStrings strings;
  final bool showText;
  final bool borderLeft;

  /// Phone month grid: `mobile.js` `.mmc` — a 52px rounded tile with a centred
  /// number and up to three dots underneath, instead of the ruled table cell.
  final bool compact;
  final ValueChanged<DateTime> onSelect;
  final ValueChanged<DateTime> onEnterDay;
  final ValueChanged<CalendaEventAdapter> onOpenEvent;
  final void Function(Todo todo, String? occurrence) onOpenTodo;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    final isSelected = r9SameDay(day, browse);
    final isToday = r9SameDay(day, today);
    final outside = day.month != browse.month;
    // The prototype suppresses an outside-month cell's content: a neighbouring
    // month's blocks belong to its own page, not as faint noise here.
    final entries = outside ? const <_MonthEntry>[] : _entries(context);
    if (compact) {
      return _compactCell(context, entries, outside, isSelected, isToday);
    }
    final number = Text(
      '${day.day}',
      style: R9Type.meta.copyWith(
        fontSize: 12,
        fontWeight: isToday ? FontWeight.w600 : FontWeight.w500,
        color: outside
            ? ds.faint
            : isToday
            ? ds.primary
            : ds.ink2,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );

    final Widget content;
    if (showText) {
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          number,
          const SizedBox(height: 2),
          Expanded(
            child: ClipRect(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final entry in entries.take(3))
                    _MonthTextEntry(entry: entry),
                  if (entries.length > 3)
                    Padding(
                      padding: const EdgeInsets.only(left: 6, top: 1),
                      child: Text(
                        strings.moreCount(entries.length - 3),
                        style: R9Type.micro.copyWith(
                          fontSize: 9.5,
                          color: ds.muted,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      );
    } else {
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          number,
          const Spacer(),
          if (entries.isNotEmpty)
            Wrap(
              spacing: 3,
              children: [
                for (final entry in entries.take(3))
                  Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      color: entry.color,
                      shape: entry.kind == _MonthEntryKind.due
                          ? BoxShape.rectangle
                          : BoxShape.circle,
                    ),
                  ),
              ],
            ),
        ],
      );
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onSelect(day),
      onDoubleTap: () => onEnterDay(day),
      child: Stack(
        children: [
          // The cell is a grid track, so its surface and rules have to paint
          // edge to edge; a loose Stack child would shrink to the text width.
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: isSelected
                    ? ds.surface
                    : outside
                    ? ds.surface2
                    : Colors.transparent,
                border: Border(
                  left: borderLeft
                      ? BorderSide(color: ds.line)
                      : BorderSide.none,
                  bottom: BorderSide(color: ds.line),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(5, 3, 5, 4),
              child: content,
            ),
          ),
          if (isSelected)
            Positioned.fill(
              child: IgnorePointer(
                child: Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: ds.ink, width: 2),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// `mobile.js` `.mmc`: centred number, a dot row underneath, rounded tile
  /// with an ink border when selected and the accent number for today.
  Widget _compactCell(
    BuildContext context,
    List<_MonthEntry> entries,
    bool outside,
    bool isSelected,
    bool isToday,
  ) {
    final ds = context.r9;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onSelect(day),
      onDoubleTap: () => onEnterDay(day),
      child: Container(
        height: 52,
        decoration: BoxDecoration(
          color: isSelected ? ds.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(7),
          border: Border.all(
            color: isSelected
                ? (isToday ? ds.primary : ds.ink)
                : Colors.transparent,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '${day.day}',
              style: R9Type.meta.copyWith(
                fontSize: 13.5,
                fontWeight: isToday ? FontWeight.w600 : FontWeight.w400,
                color: outside
                    ? ds.faint
                    : isToday
                    ? ds.primary
                    : ds.ink,
                height: 1.2,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 3),
            SizedBox(
              height: 4,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // `mobile.js .mmc-dots i` is deliberately uniform — the phone
                  // grid shows how busy a day is, not which calendar owns it.
                  for (var index = 0; index < entries.take(3).length; index++)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 1),
                      child: Container(
                        width: 3.5,
                        height: 3.5,
                        decoration: BoxDecoration(
                          color: isSelected ? ds.ink2 : ds.faint,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  if (entries.isEmpty)
                    // Keep the row's height so every tile is identical.
                    const SizedBox(width: 3.5, height: 3.5),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<_MonthEntry> _entries(BuildContext context) {
    final out = <_MonthEntry>[];
    for (final event in digest.allDayEvents) {
      out.add(
        _MonthEntry(
          kind: _MonthEntryKind.allDay,
          title: event.title,
          color: _eventColor(event, calendars, context),
          startMin: 0,
          time: '',
          hasClock: false,
          overdue: false,
          onTap: () => onOpenEvent(event),
        ),
      );
    }
    for (final event in digest.timedEvents) {
      final start = event.start.isBefore(day) ? day : event.start;
      // Every timed entry on a cell — event or plan — prints the same clock,
      // so the month grid never implies that one kind of block has no time.
      out.add(
        _MonthEntry(
          kind: _MonthEntryKind.event,
          title: event.title,
          color: _eventColor(event, calendars, context),
          startMin: r9Minutes(start),
          time: strings.clock(start),
          hasClock: true,
          overdue: false,
          onTap: () => onOpenEvent(event),
        ),
      );
    }
    for (final item in digest.allocations) {
      final rawStart = item.allocation.startAt.toLocal();
      final start = rawStart.isBefore(day) ? day : rawStart;
      out.add(
        _MonthEntry(
          kind: _MonthEntryKind.allocation,
          title: item.todo.summary,
          color: r9CalendarColor(calendars, item.todo.calendarId, context),
          startMin: r9Minutes(start),
          time: strings.clock(start),
          hasClock: true,
          overdue: false,
          onTap: () => onOpenTodo(item.todo, item.allocation.occurrenceId),
        ),
      );
    }
    // E05: a deadline is a property of the to-do, not of the browsed date. The
    // month cell marks only real timed blocks; deadlines live in the agenda
    // beside it and in the Day/Week rails.
    out.sort((a, b) {
      final rank = a.rank.compareTo(b.rank);
      if (rank != 0) return rank;
      final minute = a.startMin.compareTo(b.startMin);
      if (minute != 0) return minute;
      return a.title.compareTo(b.title);
    });
    return out;
  }
}

enum _MonthEntryKind { allDay, event, allocation, due }

class _MonthEntry {
  const _MonthEntry({
    required this.kind,
    required this.title,
    required this.color,
    required this.startMin,
    required this.time,
    required this.hasClock,
    required this.overdue,
    required this.onTap,
  });

  final _MonthEntryKind kind;
  final String title;
  final Color color;
  final int startMin;
  final String time;
  final bool hasClock;
  final bool overdue;
  final VoidCallback onTap;

  int get rank {
    if (kind == _MonthEntryKind.allDay) return 0;
    if (!hasClock) return 2;
    return 1;
  }
}

class _MonthTextEntry extends StatelessWidget {
  const _MonthTextEntry({required this.entry});

  final _MonthEntry entry;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    // calendar.js `.mcel`: an event is a 2px solid bar + title; an allocation
    // is a 2px dashed bar + plan dot + "12:00 title" in one run; a due marker
    // is a filled square. The title and clock share the line, so the clock is
    // never squeezed into a fixed column (it used to clip to "12:0").
    final isDue = entry.kind == _MonthEntryKind.due;
    final isAllocation = entry.kind == _MonthEntryKind.allocation;
    final text = entry.time.isEmpty
        ? entry.title
        : '${entry.time} ${entry.title}';
    final color = entry.overdue
        ? ds.danger
        : isDue
        ? ds.warn
        : isAllocation
        ? ds.muted
        : ds.ink2;
    return InkWell(
      onTap: entry.onTap,
      child: SizedBox(
        height: 15,
        child: Row(
          children: [
            if (isDue)
              Container(
                width: 6,
                height: 6,
                margin: const EdgeInsets.only(left: 6, right: 3),
                decoration: BoxDecoration(
                  color: entry.color,
                  borderRadius: BorderRadius.circular(1),
                ),
              )
            else if (isAllocation) ...[
              // `.mcel.alloc`: a 2px dashed left edge in the calendar's colour,
              // then the hollow square, then "12:00 title".
              Container(
                width: 2,
                height: 11,
                decoration: BoxDecoration(
                  border: Border(
                    left: BorderSide(color: entry.color, width: 2),
                  ),
                ),
              ),
              const SizedBox(width: 5),
              // A plan is time set aside, not a completion control: a filled
              // dot in the calendar's colour reads as a point in the day. The
              // old hollow square was the unchecked-checkbox shape and made
              // planned work look like an unfinished to-do.
              Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(
                  color: entry.color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 4),
            ] else ...[
              const SizedBox(width: 6),
              Container(
                width: 2,
                height: 10,
                margin: const EdgeInsets.only(right: 4),
                decoration: BoxDecoration(
                  color: entry.color,
                  borderRadius: BorderRadius.circular(1),
                ),
              ),
            ],
            Expanded(
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: R9Type.micro.copyWith(
                  fontSize: isAllocation ? 10 : 10.5,
                  color: color,
                  fontWeight: isDue ? FontWeight.w500 : FontWeight.w400,
                  fontFeatures: isAllocation
                      ? const [FontFeature.tabularFigures()]
                      : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WeekStrip extends StatelessWidget {
  const _WeekStrip({
    required this.days,
    required this.browse,
    required this.today,
    required this.model,
    required this.strings,
    required this.onSelect,
    required this.onEnterDay,
  });

  final List<DateTime> days;
  final DateTime browse;
  final DateTime today;
  final _CalendarModel model;
  final R9CalendarStrings strings;
  final ValueChanged<DateTime> onSelect;
  final ValueChanged<DateTime> onEnterDay;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
      decoration: BoxDecoration(
        color: ds.bg,
        border: Border(bottom: BorderSide(color: ds.line)),
      ),
      child: Row(
        children: [
          for (final day in days)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onSelect(day),
                onDoubleTap: () => onEnterDay(day),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 1),
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  decoration: BoxDecoration(
                    color: r9SameDay(day, browse)
                        ? ds.surface
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(R9Size.r3),
                    border: Border.all(
                      color: r9SameDay(day, browse)
                          ? ds.line
                          : Colors.transparent,
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(
                        r9SameDay(day, today)
                            ? strings.today
                            : strings.weekdayShort(day),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: R9Type.micro.copyWith(
                          fontSize: 10,
                          color: ds.muted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${day.day}',
                        style: R9Type.rowTitle.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: r9SameDay(day, today) ? ds.primary : ds.ink2,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 3),
                      // mobile.js `.mwk .wmk`: a 12×3 rounded content bar
                      // (faint, accent when selected), not a 4px dot.
                      Container(
                        width: 12,
                        height: 3,
                        decoration: BoxDecoration(
                          color: model.day(day).isEmpty
                              ? Colors.transparent
                              : r9SameDay(day, browse)
                              ? ds.primary
                              : ds.faint,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TimeGrid extends StatefulWidget {
  const _TimeGrid({
    super.key,
    required this.days,
    required this.browse,
    required this.today,
    required this.now,
    required this.model,
    required this.calendars,
    required this.strings,
    required this.onSelectDay,
    required this.onOpenEvent,
    required this.onOpenTodo,
    required this.onSlot,
    required this.onDrop,
    required this.onResize,
  });

  /// Mobile Week draws a 7-day strip that already names the selected day, so
  /// the single-day grid below it drops its own header (`mobile.js` prints one
  /// `.m-day-head`, not two).
  final List<DateTime> days;
  final DateTime browse;
  final DateTime today;
  final DateTime now;
  final _CalendarModel model;
  final Map<int, Calendar> calendars;
  final R9CalendarStrings strings;
  final ValueChanged<DateTime> onSelectDay;
  final ValueChanged<CalendaEventAdapter> onOpenEvent;
  final void Function(Todo todo, String? occurrence) onOpenTodo;
  final void Function(DateTime day, DateTime start, DateTime end) onSlot;
  final Future<void> Function(Object data, DateTime day, int minute) onDrop;
  final Future<void> Function(_GridSegment segment, DateTime day, int endMin)
  onResize;

  @override
  State<_TimeGrid> createState() => _TimeGridState();
}

class _TimeGridState extends State<_TimeGrid> {
  late final ScrollController _controller;

  @override
  void initState() {
    super.initState();
    _controller = ScrollController(initialScrollOffset: _initialOffset());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double _initialOffset() {
    var hour = 8;
    final todayShown = widget.days.any((day) => r9SameDay(day, widget.today));
    if (todayShown) {
      hour = widget.now.hour - 2;
    } else {
      int? earliest;
      for (final day in widget.days) {
        final digest = widget.model.day(day);
        for (final event in digest.events) {
          if (event.isAllDay) continue;
          final start = event.start.isBefore(day) ? day : event.start;
          earliest = earliest == null
              ? start.hour
              : math.min(earliest, start.hour);
        }
        for (final item in digest.allocations) {
          final rawStart = item.allocation.startAt.toLocal();
          final start = rawStart.isBefore(day) ? day : rawStart;
          earliest = earliest == null
              ? start.hour
              : math.min(earliest, start.hour);
        }
      }
      if (earliest != null) {
        hour = math.min(8, math.max(0, earliest - 1));
      }
    }
    return math.max(0, hour) * _hourHeight;
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    final gutter = context.r9Desktop ? R9Size.timeGutter : _mobileGutter;
    final hasLane = widget.days.any((day) {
      final digest = widget.model.day(day);
      return digest.allDayEvents.isNotEmpty;
    });
    final header = Row(
      children: [
        SizedBox(width: gutter),
        for (var index = 0; index < widget.days.length; index++)
          Expanded(
            child: _GridDayHead(
              day: widget.days[index],
              browse: widget.browse,
              today: widget.today,
              strings: widget.strings,
              borderLeft: index > 0,
              onTap: () => widget.onSelectDay(widget.days[index]),
            ),
          ),
      ],
    );

    return Column(
      children: [
        Container(
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: ds.line)),
          ),
          child: header,
        ),
        if (hasLane)
          _AllDayLane(
            days: widget.days,
            today: widget.today,
            now: widget.now,
            model: widget.model,
            calendars: widget.calendars,
            strings: widget.strings,
            gutter: gutter,
            onOpenEvent: widget.onOpenEvent,
            onOpenTodo: widget.onOpenTodo,
          ),
        Expanded(
          child: SingleChildScrollView(
            controller: _controller,
            child: SizedBox(
              height: 24 * _hourHeight,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: gutter,
                    child: _HourGutter(strings: widget.strings),
                  ),
                  for (var index = 0; index < widget.days.length; index++)
                    Expanded(
                      child: _DayColumn(
                        key: ValueKey(
                          'column-${widget.days[index].millisecondsSinceEpoch}',
                        ),
                        day: widget.days[index],
                        today: widget.today,
                        now: widget.now,
                        digest: widget.model.day(widget.days[index]),
                        calendars: widget.calendars,
                        strings: widget.strings,
                        showDueTitle: widget.days.length == 1,
                        borderLeft: index > 0,
                        onOpenEvent: widget.onOpenEvent,
                        onOpenTodo: widget.onOpenTodo,
                        onSlot: widget.onSlot,
                        onDrop: widget.onDrop,
                        onResize: widget.onResize,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _GridDayHead extends StatelessWidget {
  const _GridDayHead({
    required this.day,
    required this.browse,
    required this.today,
    required this.strings,
    required this.borderLeft,
    required this.onTap,
  });

  final DateTime day;
  final DateTime browse;
  final DateTime today;
  final R9CalendarStrings strings;
  final bool borderLeft;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    final isToday = r9SameDay(day, today);
    final isSelected = r9SameDay(day, browse);
    return Container(
      height: 48,
      decoration: BoxDecoration(
        // calendar.js `.g-col`: only the *selected* column gets a surface
        // fill; today is marked by the accent number alone (`.g-col.today .d`),
        // never by a tinted header.
        color: isSelected ? ds.surface : Colors.transparent,
        border: Border(
          left: borderLeft ? BorderSide(color: ds.lineSoft) : BorderSide.none,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              // calendar.js `.g-col .n` always prints `周X`; “今天” belongs to
              // the phone strip (`mobile.js` `.mwk .n`), not the grid header.
              strings.weekdayColumn(day.weekday),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: R9Type.micro.copyWith(fontSize: 10.5, color: ds.muted),
            ),
            const SizedBox(height: 1),
            Text(
              '${day.day}',
              style: R9Type.rowTitle.copyWith(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: isToday ? ds.primary : ds.ink,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HourGutter extends StatelessWidget {
  const _HourGutter({required this.strings});

  final R9CalendarStrings strings;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        for (var hour = 0; hour < 24; hour++)
          Positioned(
            top: hour * _hourHeight - 6,
            left: 0,
            right: 8,
            child: Align(
              alignment: Alignment.centerRight,
              child: Text(
                strings.clockMinutes(hour * 60),
                maxLines: 1,
                style: R9Type.gutter.copyWith(
                  fontSize: 10.5,
                  color: ds.muted,
                  height: 1,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _AllDayLane extends StatelessWidget {
  const _AllDayLane({
    required this.days,
    required this.today,
    required this.now,
    required this.model,
    required this.calendars,
    required this.strings,
    required this.gutter,
    required this.onOpenEvent,
    required this.onOpenTodo,
  });

  final List<DateTime> days;
  final DateTime today;
  final DateTime now;
  final _CalendarModel model;
  final Map<int, Calendar> calendars;
  final R9CalendarStrings strings;
  final double gutter;
  final ValueChanged<CalendaEventAdapter> onOpenEvent;
  final void Function(Todo todo, String? occurrence) onOpenTodo;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    final hasAllDay = days.any((day) => model.day(day).allDayEvents.isNotEmpty);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: ds.line)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: gutter,
            child: Padding(
              padding: const EdgeInsets.only(right: 8, top: 2),
              child: Align(
                alignment: Alignment.topRight,
                child: Text(
                  hasAllDay ? strings.allDay : strings.deadline,
                  maxLines: 1,
                  style: R9Type.micro.copyWith(fontSize: 9.5, color: ds.muted),
                ),
              ),
            ),
          ),
          for (final day in days) Expanded(child: _dayCell(context, day)),
        ],
      ),
    );
  }

  Widget _dayCell(BuildContext context, DateTime day) {
    final ds = context.r9;
    final digest = model.day(day);
    final items = <Widget>[
      for (final event in digest.allDayEvents)
        _AllDayChip(
          event: event,
          calendars: calendars,
          strings: strings,
          expand: true,
          onTap: () => onOpenEvent(event),
        ),
    ];
    final shown = items.take(3).toList();
    final more = items.length - shown.length;
    return Padding(
      padding: const EdgeInsets.only(right: 3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final item in shown)
            Padding(padding: const EdgeInsets.only(bottom: 2), child: item),
          if (more > 0)
            Padding(
              padding: const EdgeInsets.only(left: 4),
              child: Text(
                strings.moreCount(more),
                maxLines: 1,
                style: R9Type.micro.copyWith(fontSize: 9.5, color: ds.muted),
              ),
            ),
        ],
      ),
    );
  }
}

class _DayColumn extends StatelessWidget {
  const _DayColumn({
    super.key,
    required this.day,
    required this.today,
    required this.now,
    required this.digest,
    required this.calendars,
    required this.strings,
    required this.showDueTitle,
    required this.borderLeft,
    required this.onOpenEvent,
    required this.onOpenTodo,
    required this.onSlot,
    required this.onDrop,
    required this.onResize,
  });

  final DateTime day;
  final DateTime today;
  final DateTime now;
  final _DayDigest digest;
  final Map<int, Calendar> calendars;
  final R9CalendarStrings strings;
  final bool showDueTitle;
  final bool borderLeft;
  final ValueChanged<CalendaEventAdapter> onOpenEvent;
  final void Function(Todo todo, String? occurrence) onOpenTodo;
  final void Function(DateTime day, DateTime start, DateTime end) onSlot;
  final Future<void> Function(Object data, DateTime day, int minute) onDrop;
  final Future<void> Function(_GridSegment segment, DateTime day, int endMin)
  onResize;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    final dayStart = r9Day(day);
    final segments = _segments(context, dayStart);
    _layout(segments);
    final isToday = r9SameDay(day, today);
    final nowMin = r9Minutes(now);

    final content = LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (details) {
                  final minutes = _snap(
                    details.localPosition.dy / _hourHeight * 60,
                    30,
                  ).clamp(0, 23 * 60);
                  final start = dayStart.add(Duration(minutes: minutes));
                  onSlot(dayStart, start, start.add(const Duration(hours: 1)));
                },
                child: const SizedBox.expand(),
              ),
            ),
            // Grid lines and the column border are decoration: without
            // IgnorePointer they win the hit test along their 1px band and
            // swallow slot taps, leaving a dead stripe every hour.
            for (var hour = 0; hour < 24; hour++)
              Positioned(
                top: hour * _hourHeight,
                left: 0,
                right: 0,
                child: IgnorePointer(
                  child: Container(height: 1, color: ds.lineSoft),
                ),
              ),
            if (borderLeft)
              Positioned(
                top: 0,
                bottom: 0,
                left: 0,
                width: 1,
                child: IgnorePointer(child: ColoredBox(color: ds.line)),
              ),
            for (final segment in segments)
              Positioned(
                top: segment.startMin / 60 * _hourHeight,
                left: segment.lane * (width / segment.lanes) + 2,
                width: math.max(8, width / segment.lanes - 4),
                height: math.max(
                  18,
                  (segment.endMin - segment.startMin) / 60 * _hourHeight - 2,
                ),
                child: _buildBlock(
                  context: context,
                  segment: segment,
                  width: math.max(8, width / segment.lanes - 4),
                ),
              ),
            for (final due in digest.timedDues)
              Positioned(
                top: due.startMin / 60 * _hourHeight,
                left: 0,
                right: 0,
                child: _DueLine(
                  label: showDueTitle
                      ? '${strings.clock(due.at)} ${due.todo.summary}'
                      : strings.clock(due.at),
                  tone: due.isOverdue(today, now) ? ds.danger : ds.warn,
                ),
              ),
            if (isToday)
              Positioned(
                top: nowMin / 60 * _hourHeight,
                left: 0,
                right: 0,
                child: _NowLine(now: now, strings: strings),
              ),
          ],
        );
      },
    );

    return DragTarget<Object>(
      onWillAcceptWithDetails: (details) => true,
      onAcceptWithDetails: (details) {
        final box = context.findRenderObject() as RenderBox?;
        if (box == null) return;
        final local = box.globalToLocal(details.offset);
        final minutes = _snap(
          local.dy / _hourHeight * 60,
          15,
        ).clamp(0, 23 * 60 + 45);
        onDrop(details.data, dayStart, minutes);
      },
      builder: (context, candidate, rejected) {
        final hot = candidate.isNotEmpty;
        return DecoratedBox(
          decoration: BoxDecoration(
            color: hot ? ds.primary.withValues(alpha: 0.05) : null,
          ),
          child: content,
        );
      },
    );
  }

  List<_GridSegment> _segments(BuildContext context, DateTime dayStart) {
    final dayEnd = r9AddDays(dayStart, 1);
    final out = <_GridSegment>[];
    for (final event in digest.events) {
      if (event.isAllDay) continue;
      final start = event.start.isBefore(dayStart) ? dayStart : event.start;
      final end = event.end.isAfter(dayEnd) ? dayEnd : event.end;
      if (!end.isAfter(start)) continue;
      out.add(
        _GridSegment(
          event: event,
          allocation: null,
          startMin: start.difference(dayStart).inMinutes,
          endMin: end.difference(dayStart).inMinutes,
          color: _eventColor(event, calendars, context),
          title: event.title,
          canDrag:
              r9SameDay(event.start, dayStart) &&
              (event.rrule == null || event.rrule!.isEmpty),
        ),
      );
    }
    for (final item in digest.allocations) {
      final rawStart = item.allocation.startAt.toLocal();
      final rawEnd = item.allocation.endAt.toLocal();
      final start = rawStart.isBefore(dayStart) ? dayStart : rawStart;
      final end = rawEnd.isAfter(dayEnd) ? dayEnd : rawEnd;
      if (!end.isAfter(start)) continue;
      out.add(
        _GridSegment(
          event: null,
          allocation: item,
          startMin: start.difference(dayStart).inMinutes,
          endMin: end.difference(dayStart).inMinutes,
          color: r9CalendarColor(calendars, item.todo.calendarId, context),
          title: item.todo.summary,
          canDrag: r9SameDay(rawStart, dayStart),
        ),
      );
    }
    out.sort((a, b) => a.startMin.compareTo(b.startMin));
    return out;
  }

  Widget _buildBlock({
    required BuildContext context,
    required _GridSegment segment,
    required double width,
  }) {
    final height = math.max(
      18.0,
      (segment.endMin - segment.startMin) / 60 * _hourHeight - 2,
    );
    final block = _TimeBlock(
      segment: segment,
      width: width,
      height: height,
      strings: strings,
      calendarName: _calendarName(calendars, _calendarIdOf(segment), strings),
      onTap: () {
        final event = segment.event;
        if (event != null) {
          onOpenEvent(event);
          return;
        }
        final allocation = segment.allocation;
        if (allocation != null) {
          onOpenTodo(allocation.todo, allocation.allocation.occurrenceId);
        }
      },
    );
    final resizable =
        segment.event == null ||
        (segment.event!.rrule == null || segment.event!.rrule!.isEmpty);
    final withHandle = resizable
        ? Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(child: block),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 12,
                child: _ResizeHandle(
                  startMin: segment.startMin,
                  endMin: segment.endMin,
                  strings: strings,
                  onCommit: (endMin) => onResize(segment, day, endMin),
                ),
              ),
            ],
          )
        : block;
    if (!segment.canDrag) return withHandle;
    final data = segment.event != null
        ? _EventDragData(event: segment.event!, fromDay: day)
        : _AllocationDragData(item: segment.allocation!, fromDay: day);
    return _DragSource(
      data: data,
      feedback: _DragFeedback(
        title: segment.title,
        color: segment.color,
        plan: segment.allocation != null,
      ),
      child: withHandle,
    );
  }

  int? _calendarIdOf(_GridSegment segment) {
    final event = segment.event;
    if (event != null) return event.calendarId;
    return segment.allocation?.todo.calendarId;
  }
}

class _GridSegment {
  _GridSegment({
    required this.event,
    required this.allocation,
    required this.startMin,
    required this.endMin,
    required this.color,
    required this.title,
    required this.canDrag,
  });

  final CalendaEventAdapter? event;
  final TaskAllocationCalendarItem? allocation;
  final int startMin;
  final int endMin;
  final Color color;
  final String title;
  final bool canDrag;
  int lane = 0;
  int lanes = 1;
}

/// The prototype's overlap-lane packing: a cluster of overlapping blocks is
/// assigned the smallest free lane, then every member of the cluster reports
/// the cluster's lane count so widths stay equal.
void _layout(List<_GridSegment> blocks) {
  final items = [...blocks]
    ..sort((a, b) {
      final start = a.startMin.compareTo(b.startMin);
      if (start != 0) return start;
      return b.endMin.compareTo(a.endMin);
    });
  var cluster = <_GridSegment>[];
  var clusterEnd = -1;

  void flush() {
    if (cluster.isEmpty) return;
    final laneEnds = <int>[];
    for (final item in cluster) {
      var lane = laneEnds.indexWhere((end) => end <= item.startMin);
      if (lane < 0) {
        lane = laneEnds.length;
        laneEnds.add(item.endMin);
      } else {
        laneEnds[lane] = item.endMin;
      }
      item.lane = lane;
    }
    final lanes = laneEnds.length;
    for (final item in cluster) {
      item.lanes = lanes;
    }
    cluster = [];
    clusterEnd = -1;
  }

  for (final item in items) {
    if (cluster.isNotEmpty && item.startMin >= clusterEnd) flush();
    cluster.add(item);
    clusterEnd = math.max(clusterEnd, item.endMin);
  }
  flush();
}

class _TimeBlock extends StatelessWidget {
  const _TimeBlock({
    required this.segment,
    required this.width,
    required this.height,
    required this.strings,
    required this.calendarName,
    required this.onTap,
  });

  final _GridSegment segment;
  final double width;
  final double height;
  final R9CalendarStrings strings;
  final String calendarName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    final isPlan = segment.allocation != null;
    final compact = width < 64;
    final showMeta = height >= 32;
    final showCalendar = width >= 140 && !compact;
    final time = strings.timeRangeMinutes(segment.startMin, segment.endMin);
    final meta = isPlan
        ? '${strings.plan} · ${showCalendar ? '$calendarName · ' : ''}$time'
        : '${showCalendar ? '$calendarName · ' : ''}$time';
    final titleStyle = R9Type.micro.copyWith(
      fontSize: compact ? 9.5 : 10.5,
      fontWeight: FontWeight.w600,
      height: 1.25,
      color: ds.ink,
    );
    final metaStyle = R9Type.micro.copyWith(
      fontSize: 9.5,
      height: 1.25,
      color: ds.muted,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final title = Text(
      segment.title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: titleStyle,
    );
    final content = Padding(
      padding: EdgeInsets.fromLTRB(isPlan ? 4 : 6, 3, 4, 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isPlan)
            Row(
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    border: Border.all(color: segment.color, width: 1.2),
                    borderRadius: BorderRadius.circular(1),
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(child: title),
              ],
            )
          else
            title,
          if (showMeta) ...[
            const SizedBox(height: 1),
            Text(
              meta,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: metaStyle,
            ),
          ],
        ],
      ),
    );
    final Widget body;
    if (isPlan) {
      body = R9DashedBorder(
        color: segment.color.withValues(alpha: 0.55),
        radius: R9Size.r5,
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: ds.surface,
            borderRadius: BorderRadius.circular(R9Size.r5),
            border: Border(left: BorderSide(color: segment.color, width: 2)),
          ),
          child: content,
        ),
      );
    } else {
      body = Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: segment.color.withValues(alpha: context.r9Dark ? 0.24 : 0.10),
          borderRadius: BorderRadius.circular(R9Size.r5),
          border: Border(left: BorderSide(color: segment.color, width: 3)),
        ),
        child: content,
      );
    }
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(R9Size.r5),
      child: body,
    );
  }
}

/// Bottom-edge resize grip. It previews the new end time in place, then hands
/// the committed minute to the writer; the block's real height follows the
/// record, not a local copy.
class _ResizeHandle extends StatefulWidget {
  const _ResizeHandle({
    required this.startMin,
    required this.endMin,
    required this.strings,
    required this.onCommit,
  });

  final int startMin;
  final int endMin;
  final R9CalendarStrings strings;
  final ValueChanged<int> onCommit;

  @override
  State<_ResizeHandle> createState() => _ResizeHandleState();
}

class _ResizeHandleState extends State<_ResizeHandle> {
  int? _preview;
  double _dy = 0;

  void _update(double dy) {
    _dy += dy;
    final delta = (_dy / _hourHeight * 60).round();
    final next = _snap(
      widget.endMin + delta,
      15,
    ).clamp(widget.startMin + 15, 24 * 60);
    setState(() => _preview = next);
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    final preview = _preview;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: MouseRegion(
            cursor: SystemMouseCursors.resizeUpDown,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onVerticalDragStart: (_) {
                _dy = 0;
                setState(() => _preview = widget.endMin);
              },
              onVerticalDragUpdate: (details) => _update(details.delta.dy),
              onVerticalDragEnd: (_) {
                final value = _preview;
                setState(() => _preview = null);
                if (value != null && value != widget.endMin) {
                  widget.onCommit(value);
                }
              },
              onVerticalDragCancel: () => setState(() => _preview = null),
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  height: 3,
                  decoration: BoxDecoration(
                    color: ds.line,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (preview != null)
          Positioned(
            left: 0,
            right: 0,
            bottom: 14,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: ds.surface,
                  border: Border.all(color: ds.line),
                  borderRadius: BorderRadius.circular(R9Size.r3),
                ),
                child: Text(
                  widget.strings.timeRangeMinutes(widget.startMin, preview),
                  style: R9Type.micro.copyWith(fontSize: 9.5, color: ds.ink2),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _DragSource extends StatelessWidget {
  const _DragSource({
    required this.data,
    required this.feedback,
    required this.child,
  });

  final _CalendarDragData data;
  final Widget feedback;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final feedbackWidget = Material(
      type: MaterialType.transparency,
      child: Transform.translate(
        offset: const Offset(-72, -18),
        child: feedback,
      ),
    );
    if (context.r9Desktop) {
      return Draggable<_CalendarDragData>(
        data: data,
        dragAnchorStrategy: pointerDragAnchorStrategy,
        feedback: feedbackWidget,
        childWhenDragging: Opacity(opacity: 0.35, child: child),
        child: child,
      );
    }
    return LongPressDraggable<_CalendarDragData>(
      data: data,
      dragAnchorStrategy: pointerDragAnchorStrategy,
      feedback: feedbackWidget,
      childWhenDragging: Opacity(opacity: 0.35, child: child),
      child: child,
    );
  }
}

class _DragFeedback extends StatelessWidget {
  const _DragFeedback({
    required this.title,
    required this.color,
    required this.plan,
  });

  final String title;
  final Color color;
  final bool plan;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return Container(
      width: 144,
      height: 34,
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 0),
      decoration: BoxDecoration(
        color: ds.surface,
        borderRadius: BorderRadius.circular(R9Size.r4),
        border: Border.all(color: ds.line),
        boxShadow: R9Shadows.one,
      ),
      child: Row(
        children: [
          Container(
            width: 3,
            height: 18,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(1),
            ),
          ),
          const SizedBox(width: 6),
          if (plan) ...[
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                border: Border.all(color: color, width: 1.2),
                borderRadius: BorderRadius.circular(1),
              ),
            ),
            const SizedBox(width: 4),
          ],
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: R9Type.micro.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: ds.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NowLine extends StatelessWidget {
  const _NowLine({required this.now, required this.strings});

  final DateTime now;
  final R9CalendarStrings strings;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return IgnorePointer(
      child: SizedBox(
        height: 2,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: Container(height: 2, color: ds.primary),
            ),
            Positioned(
              left: 0,
              top: -2,
              child: Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: ds.primary,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Positioned(
              right: 3,
              top: -15,
              child: Container(
                color: ds.bg,
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: Text(
                  strings.clock(now),
                  style: R9Type.micro.copyWith(
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    color: ds.primary,
                    height: 1,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DueLine extends StatelessWidget {
  const _DueLine({required this.label, required this.tone});

  final String label;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return IgnorePointer(
      child: SizedBox(
        height: 14,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: Container(height: 1, color: tone),
            ),
            Positioned(
              right: 2,
              top: -10,
              child: Container(
                color: ds.bg,
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: R9Type.micro.copyWith(
                    fontSize: 9,
                    color: tone,
                    height: 1,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AllDayChip extends StatelessWidget {
  const _AllDayChip({
    required this.event,
    required this.calendars,
    required this.strings,
    required this.onTap,
    this.expand = false,
  });

  final CalendaEventAdapter event;
  final Map<int, Calendar> calendars;
  final R9CalendarStrings strings;
  final VoidCallback onTap;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    final color = _eventColor(event, calendars, context);
    final text = Text(
      event.title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: R9Type.micro.copyWith(fontSize: 10.5, color: ds.ink2),
    );
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(R9Size.r2),
      child: Container(
        height: 20,
        padding: const EdgeInsets.only(left: 5, right: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: context.r9Dark ? 0.20 : 0.10),
          borderRadius: BorderRadius.circular(R9Size.r2),
          border: Border(left: BorderSide(color: color, width: 2)),
        ),
        child: Row(
          mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
          children: [
            if (expand) Expanded(child: text) else Flexible(child: text),
          ],
        ),
      ),
    );
  }
}

class _AgendaPanel extends StatelessWidget {
  const _AgendaPanel({
    required this.day,
    required this.today,
    required this.now,
    required this.digest,
    required this.calendars,
    required this.strings,
    required this.onDayView,
    required this.onOpenEvent,
    required this.onOpenTodo,
    this.showDayViewLink = true,
    this.scrollable = true,
  });

  final DateTime day;
  final DateTime today;
  final DateTime now;
  final _DayDigest digest;
  final Map<int, Calendar> calendars;
  final R9CalendarStrings strings;
  final VoidCallback onDayView;
  final ValueChanged<CalendaEventAdapter> onOpenEvent;
  final void Function(Todo todo, String? occurrence) onOpenTodo;

  /// Month's right rail offers “日视图 ›”; the phone Day view already is the
  /// day, so it hides the link.
  final bool showDayViewLink;

  /// The phone Day view hosts the agenda inside its own single page scroll, so
  /// the panel renders its body unwrapped instead of owning a second ListView.
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    final entries = _entries(context);
    final chips = <Widget>[
      for (final event in digest.allDayEvents)
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 210),
          child: _AllDayChip(
            event: event,
            calendars: calendars,
            strings: strings,
            onTap: () => onOpenEvent(event),
          ),
        ),
    ];

    final body = digest.isEmpty
        ? R9EmptyState(
            title: strings.agendaEmptyTitle,
            body: strings.agendaEmptyBody,
            compact: true,
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: _timeline(entries),
          );

    return Container(
      color: ds.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 10, 8),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: ds.lineSoft)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // calendar.js `.ag-h` / mobile.js `.m-day-head`: date and
                // weekday sit on one baseline row, never stacked.
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Flexible(
                        child: Text(
                          strings.monthDay(day),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: R9Type.sectionTitle.copyWith(
                            fontSize: 16,
                            color: ds.ink,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      const SizedBox(width: 7),
                      Text(
                        strings.weekdayShort(day),
                        style: R9Type.meta.copyWith(
                          fontSize: 11,
                          color: ds.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                if (showDayViewLink)
                  InkWell(
                    onTap: onDayView,
                    borderRadius: BorderRadius.circular(R9Size.r3),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 5,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            strings.dayView,
                            style: R9Type.button.copyWith(color: ds.primary),
                          ),
                          const SizedBox(width: 2),
                          Icon(
                            Icons.chevron_right,
                            size: 12,
                            color: ds.primary,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (chips.isNotEmpty)
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 108),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Wrap(spacing: 6, runSpacing: 4, children: chips),
              ),
            ),
          if (scrollable)
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 2, 16, 16),
                children: [body],
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
              child: body,
            ),
        ],
      ),
    );
  }

  List<_AgendaEntry> _entries(BuildContext context) {
    final ds = context.r9;
    final out = <_AgendaEntry>[];
    for (final event in digest.timedEvents) {
      final start = event.start.isBefore(day) ? day : event.start;
      final rawEnd = event.end.isAfter(r9AddDays(day, 1))
          ? r9AddDays(day, 1)
          : event.end;
      final startMin = start.difference(day).inMinutes;
      final endMin = rawEnd.difference(day).inMinutes;
      out.add(
        _AgendaEntry(
          kind: _AgendaKind.event,
          title: event.title,
          startMin: startMin,
          time: strings.clockMinutes(startMin),
          meta:
              '${strings.timeRangeMinutes(startMin, endMin)} · '
              '${_calendarName(calendars, event.calendarId, strings)}',
          color: _eventColor(event, calendars, context),
          overdue: false,
          onTap: () => onOpenEvent(event),
        ),
      );
    }
    for (final item in digest.allocations) {
      final rawStart = item.allocation.startAt.toLocal();
      final rawEnd = item.allocation.endAt.toLocal();
      final start = rawStart.isBefore(day) ? day : rawStart;
      final end = rawEnd.isAfter(r9AddDays(day, 1))
          ? r9AddDays(day, 1)
          : rawEnd;
      final startMin = start.difference(day).inMinutes;
      final endMin = end.difference(day).inMinutes;
      out.add(
        _AgendaEntry(
          kind: _AgendaKind.allocation,
          title: item.todo.summary,
          startMin: startMin,
          time: strings.clockMinutes(startMin),
          meta:
              '${strings.timeRangeMinutes(startMin, endMin)} · '
              '${strings.plannedExecution}',
          color: r9CalendarColor(calendars, item.todo.calendarId, context),
          overdue: false,
          onTap: () => onOpenTodo(item.todo, item.allocation.occurrenceId),
        ),
      );
    }
    for (final due in digest.timedDues) {
      final overdue = due.isOverdue(today, now);
      out.add(
        _AgendaEntry(
          kind: _AgendaKind.due,
          title: due.todo.summary,
          startMin: due.startMin,
          time: strings.clock(due.at),
          meta: overdue ? strings.overdueOffTimeline : strings.dueOffTimeline,
          color: overdue ? ds.danger : ds.warn,
          overdue: overdue,
          onTap: () => onOpenTodo(due.todo, due.occurrenceId),
        ),
      );
    }
    out.sort((a, b) {
      final minute = a.startMin.compareTo(b.startMin);
      if (minute != 0) return minute;
      final kind = _agendaRank(a.kind).compareTo(_agendaRank(b.kind));
      if (kind != 0) return kind;
      return a.title.compareTo(b.title);
    });
    return out;
  }

  List<Widget> _timeline(List<_AgendaEntry> entries) {
    final out = <Widget>[];
    final isToday = r9SameDay(day, today);
    final nowMin = r9Minutes(now);
    var inserted = false;
    for (final entry in entries) {
      if (isToday && !inserted && entry.startMin > nowMin) {
        out.add(_AgendaNowRow(now: now, strings: strings));
        inserted = true;
      }
      out.add(_AgendaRow(entry: entry));
    }
    if (isToday && !inserted) {
      out.add(_AgendaNowRow(now: now, strings: strings));
    }
    return out;
  }
}

enum _AgendaKind { event, allocation, due }

int _agendaRank(_AgendaKind kind) => switch (kind) {
  _AgendaKind.event => 0,
  _AgendaKind.allocation => 1,
  _AgendaKind.due => 2,
};

class _AgendaEntry {
  const _AgendaEntry({
    required this.kind,
    required this.title,
    required this.startMin,
    required this.time,
    required this.meta,
    required this.color,
    required this.overdue,
    required this.onTap,
  });

  final _AgendaKind kind;
  final String title;
  final int startMin;
  final String time;
  final String meta;
  final Color color;
  final bool overdue;
  final VoidCallback onTap;
}

class _AgendaRow extends StatelessWidget {
  const _AgendaRow({required this.entry});

  final _AgendaEntry entry;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return InkWell(
      onTap: entry.onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: ds.lineSoft)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: _agendaTimeWidth,
              child: Text(
                entry.time,
                maxLines: 1,
                style: R9Type.gutter.copyWith(
                  fontSize: 11,
                  color: entry.overdue ? ds.danger : ds.muted,
                ),
              ),
            ),
            Container(
              width: 7,
              height: 7,
              margin: const EdgeInsets.only(top: 5, right: 7),
              decoration: _agendaDot(entry.kind, entry.color),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: R9Type.rowTitle.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: entry.overdue ? ds.danger : ds.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    entry.meta,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: R9Type.micro.copyWith(fontSize: 11, color: ds.muted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  BoxDecoration _agendaDot(_AgendaKind kind, Color color) {
    return switch (kind) {
      _AgendaKind.event => BoxDecoration(color: color, shape: BoxShape.circle),
      _AgendaKind.allocation => BoxDecoration(
        border: Border.all(color: color, width: 1.4),
        borderRadius: BorderRadius.circular(1),
      ),
      _AgendaKind.due => BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(1),
      ),
    };
  }
}

class _AgendaNowRow extends StatelessWidget {
  const _AgendaNowRow({required this.now, required this.strings});

  final DateTime now;
  final R9CalendarStrings strings;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          SizedBox(
            width: _agendaTimeWidth,
            child: Text(
              strings.clock(now),
              maxLines: 1,
              style: R9Type.gutter.copyWith(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: ds.primary,
              ),
            ),
          ),
          Expanded(
            child: Container(
              height: 2,
              decoration: BoxDecoration(
                color: ds.primary.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(1),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Color _eventColor(
  CalendaEventAdapter event,
  Map<int, Calendar> calendars,
  BuildContext context,
) => event.color ?? r9CalendarColor(calendars, event.calendarId, context);

String _calendarName(
  Map<int, Calendar> calendars,
  int? id,
  R9CalendarStrings strings,
) => (id == null ? null : calendars[id])?.name ?? strings.calendar;

int _snap(num minutes, int step) => (minutes / step).round() * step;

/// `mobile.js mobileDay`: one day head, the real timeline, then 24 blank-hour
/// rows that each open the slot editor (E09). The phone never draws the
/// desktop time grid — its hours would be too short to tap.
class _MobileDayView extends StatelessWidget {
  const _MobileDayView({
    required this.day,
    required this.today,
    required this.now,
    required this.digest,
    required this.calendars,
    required this.strings,
    required this.onOpenEvent,
    required this.onOpenTodo,
    required this.onSlot,
  });

  final DateTime day;
  final DateTime today;
  final DateTime now;
  final _DayDigest digest;
  final Map<int, Calendar> calendars;
  final R9CalendarStrings strings;
  final ValueChanged<CalendaEventAdapter> onOpenEvent;
  final void Function(Todo todo, String? occurrence) onOpenTodo;
  final ValueChanged<int> onSlot;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    final agenda = _AgendaPanel(
      day: day,
      today: today,
      now: now,
      digest: digest,
      calendars: calendars,
      strings: strings,
      onDayView: () {},
      onOpenEvent: onOpenEvent,
      onOpenTodo: onOpenTodo,
      showDayViewLink: false,
      scrollable: false,
    );
    return Container(
      color: ds.surface,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 12),
        children: [
          agenda,
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // mobile.js `.m-sec-h`: “空白时段 · 点一小时新建”.
                Padding(
                  padding: const EdgeInsets.only(top: 10, bottom: 4),
                  child: Row(
                    children: [
                      Text(
                        strings.blankSlots,
                        style: R9Type.meta.copyWith(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: ds.ink,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        strings.blankSlotsHint,
                        style: R9Type.micro.copyWith(color: ds.muted),
                      ),
                    ],
                  ),
                ),
                for (var hour = 0; hour < 24; hour++)
                  _BlankHourRow(
                    label:
                        '${r9Two(hour)}:00–${hour + 1 >= 24 ? '24:00' : '${r9Two(hour + 1)}:00'}',
                    onTap: () => onSlot(hour),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// mobile.js `.m-slot`: a 48px tappable hour with a faint plus on the right.
class _BlankHourRow extends StatelessWidget {
  const _BlankHourRow({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: ds.lineSoft)),
        ),
        child: Row(
          children: [
            Text(
              label,
              style: R9Type.meta.copyWith(
                fontSize: 12.5,
                color: ds.ink2,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const Spacer(),
            Icon(Icons.add, size: 13, color: ds.faint),
          ],
        ),
      ),
    );
  }
}

/// `mobile.js` `.m-weak`: a dashed footer row that opens the planning sheet.
class _MobilePlanningBar extends StatelessWidget {
  const _MobilePlanningBar({
    required this.strings,
    required this.count,
    required this.onTap,
    this.pickOne = false,
  });

  final R9CalendarStrings strings;
  final int count;
  final VoidCallback onTap;

  /// mobile.js `mobileDay` names the pick-one intent and links “打开 Planning”;
  /// month/week use the plain “打开待安排 · N 项” form.
  final bool pickOne;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(R9Size.r4),
        child: R9DashedBorder(
          radius: R9Size.r4,
          child: Container(
            constraints: const BoxConstraints(minHeight: 46),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Icon(R9Icons.plan, size: 13, color: ds.muted),
                const SizedBox(width: 8),
                Text(
                  pickOne ? strings.planningPickOne : strings.planningOpenBar,
                  style: R9Type.meta.copyWith(fontSize: 12, color: ds.muted),
                ),
                const Spacer(),
                Text(
                  pickOne
                      ? strings.planningOpenLink
                      : strings.planningOpenCount(count),
                  style: R9Type.meta.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: ds.ink2,
                  ),
                ),
                Icon(Icons.arrow_forward, size: 11, color: ds.ink2),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
