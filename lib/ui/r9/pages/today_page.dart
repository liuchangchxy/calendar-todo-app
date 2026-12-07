import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/local/database/app_database.dart';
import '../../../domain/providers/action_projection_provider.dart';
import '../../../domain/providers/calendar_view_provider.dart';
import '../../../domain/providers/task_allocations_provider.dart';
import '../../../domain/providers/todos_provider.dart';
import '../../../domain/providers/todos_ui_prefs_provider.dart';
import '../../../domain/records/todo_occurrence.dart';
import '../../../domain/models/calendar_event_adapter.dart';
import '../../../l10n/r9_strings.dart';
import '../composer_draft.dart';
import '../data.dart';
import '../feedback.dart';
import '../format.dart';
import '../primitives.dart';
import '../recent_done.dart';
import '../state.dart';
import '../tokens.dart';
import '../widgets.dart';
import 'sheets.dart';

class TodayPage extends ConsumerWidget {
  const TodayPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = r9Day(ref.watch(r9ClockProvider));
    final projection = ref.watch(actionProjectionProvider);
    final calendars = ref.watch(r9CalendarsProvider);
    final hidden = ref.watch(r9HiddenCalendarsProvider);
    final workspace = ref.watch(r9WorkspaceProvider);
    // §8.4: a row completed here keeps its place for ~5s, drawn done, with
    // Undo. The record names the group it came from so it lands back there.
    final recent = ref.watch(r9RecentDoneProvider);
    // A pinned row can be an ordinary to-do or one occurrence of a series.
    // Looking only at completed series rows dropped every instance pin, so the
    // completed occurrence vanished instead of staying in place for five
    // seconds. All live rows are enough to render either.
    final allTodos = ref.watch(allTodosProvider).valueOrNull ?? const <Todo>[];
    final pinnedTodo = {for (final todo in allTodos) todo.id: todo};

    // A refresh failure over an already-rendered day is not the same as an
    // empty day: keep the last good projection and say the refresh failed.
    final cached = projection.valueOrNull;
    if (cached == null) {
      if (projection.isLoading) {
        return const Center(child: CircularProgressIndicator());
      }
      return Center(
        child: R9EmptyState(
          title: r9s.todayLoadError,
          body: r9s.localDataError(projection.error ?? StateError('unknown')),
          action: R9Button(
            label: r9s.retry,
            onPressed: () => ref.invalidate(actionProjectionProvider),
          ),
        ),
      );
    }
    final data = cached;
    final dueCandidates = data.dueTodayTodos
        .where((todo) => !hidden.contains(todo.calendarId))
        .toList();
    final due = <Todo>[];
    final overdue = data.overdueTodos
        .where((todo) => !hidden.contains(todo.calendarId))
        .toList();
    // The projection only partitions by civil date. A timed deadline that
    // has already passed today belongs to 逾期, exactly as the Todo
    // surface judges it; leaving it in 今天截止 until midnight made the
    // two surfaces disagree about the same record.
    final passedToday = <Todo>[];
    for (final todo in dueCandidates) {
      if (r9TodoOverdue(todo, today)) {
        passedToday.add(todo);
      } else {
        due.add(todo);
      }
    }
    passedToday.sort((a, b) => a.dueDate!.compareTo(b.dueDate!));
    overdue.addAll(passedToday);
    final missed = data.missedTaskInstances
        .where((item) => !hidden.contains(item.todo.calendarId))
        .toList();
    // today.js prints "已遗漏 N" — the series' total missed occurrences,
    // not just the one row shown — so the count is per todo.
    final missedTotals = <int, int>{};
    for (final item in data.missedTaskInstances) {
      missedTotals.update(item.todoId, (value) => value + 1, ifAbsent: () => 1);
    }
    // A pin is one todo + one occurrence. Keying only by todo id hid a
    // sibling instance from Done whenever another occurrence was pinned.
    final pinnedKeys = {
      for (final record in recent)
        '${record.todoId}|${record.occurrence ?? ''}',
    };
    final done =
        [
          ...data.completedTodayTodos,
          ...data.completedTodayTaskInstances,
        ].where((item) {
          final todo = item is Todo
              ? item
              : (item as ProjectedTaskInstance).todo;
          if (hidden.contains(todo.calendarId)) return false;
          final key = item is Todo
              ? '${item.id}|'
              : '${(item as ProjectedTaskInstance).todoId}|'
                    '${item.occurrenceId}';
          // A row still pinned in its old group must not appear twice.
          return !pinnedKeys.contains(key);
        }).toList();
    final events = data.events
        .where((event) => !hidden.contains(event.calendarId))
        .toList();
    final allocations = data.allocations
        .where((item) => !hidden.contains(item.todo.calendarId))
        .toList();
    // A row's plan can sit on any date, not only today (a to-do due today
    // may have been planned for tomorrow), so the meta line reads from the
    // whole active plan set — exactly like the prototype's `t.allocs`.
    final allAllocations =
        ref.watch(allActiveTaskAllocationsProvider).valueOrNull ??
        const <TaskAllocationCalendarItem>[];
    final allocationMap = <int, List<TaskAllocationCalendarItem>>{};
    for (final item in allAllocations) {
      if (hidden.contains(item.todo.calendarId)) continue;
      allocationMap.putIfAbsent(item.todo.id, () => []).add(item);
    }

    final body = context.r9Desktop
        ? _desktop(
            context,
            ref,
            today: today,
            workspace: workspace,
            due: due,
            overdue: overdue,
            missed: missed,
            missedTotals: missedTotals,
            done: done,
            events: events,
            allocations: allocations,
            allocationMap: allocationMap,
            instances: data.todayTaskInstances
                .where((item) => !hidden.contains(item.todo.calendarId))
                .toList(),
            calendars: calendars,
            recent: recent,
            pinnedTodo: pinnedTodo,
          )
        : _mobile(
            context,
            ref,
            today: today,
            workspace: workspace,
            due: due,
            overdue: overdue,
            missed: missed,
            missedTotals: missedTotals,
            done: done,
            events: events,
            allocations: allocations,
            allocationMap: allocationMap,
            calendars: calendars,
            recent: recent,
            pinnedTodo: pinnedTodo,
          );
    return Column(
      children: [
        if (projection.hasError)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: context.r9.warnSoft,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    r9s.localDataError(
                      projection.error ?? StateError('unknown'),
                    ),
                    style: R9Type.micro.copyWith(
                      fontSize: 11.5,
                      color: context.r9.warn,
                    ),
                  ),
                ),
                R9Button(
                  label: r9s.retry,
                  small: true,
                  variant: R9ButtonVariant.ghost,
                  onPressed: () => ref.invalidate(actionProjectionProvider),
                ),
              ],
            ),
          ),
        const R9RecurrenceErrorBanner(),
        Expanded(child: body),
        _composer(context, ref),
      ],
    );
  }

  Widget _composer(BuildContext context, WidgetRef ref) => R9ComposerSlot(
    origin: R9ComposerOrigin.today,
    fallbackDate: r9Day(DateTime.now()),
  );

  Widget _desktop(
    BuildContext context,
    WidgetRef ref, {
    required DateTime today,
    required R9Workspace workspace,
    required List<Todo> due,
    required List<Todo> overdue,
    required List<ProjectedTaskInstance> missed,
    required Map<int, int> missedTotals,
    required List<Object> done,
    required List<CalendaEventAdapter> events,
    required List<TaskAllocationCalendarItem> allocations,
    required Map<int, List<TaskAllocationCalendarItem>> allocationMap,
    required List<ProjectedTaskInstance> instances,
    required Map<int, Calendar> calendars,
    required List<R9RecentDone> recent,
    required Map<int, Todo> pinnedTodo,
  }) {
    final left = Container(
      width: (MediaQuery.sizeOf(context).width * 0.29).clamp(360.0, 440.0),
      decoration: BoxDecoration(
        border: Border(right: BorderSide(color: context.r9.line)),
      ),
      child: _taskColumn(
        context,
        ref,
        missedTotals: missedTotals,
        today: today,
        workspace: workspace,
        due: due,
        overdue: overdue,
        missed: missed,
        done: done,
        allocations: allocations,
        allocationMap: allocationMap,
        calendars: calendars,
        recent: recent,
        pinnedTodo: pinnedTodo,
      ),
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        left,
        Expanded(
          child: _timelineColumn(
            context,
            ref,
            today: today,
            events: events,
            allocations: allocations,
            instances: instances,
            due: due,
            calendars: calendars,
          ),
        ),
      ],
    );
  }

  Widget _mobile(
    BuildContext context,
    WidgetRef ref, {
    required DateTime today,
    required R9Workspace workspace,
    required List<Todo> due,
    required List<Todo> overdue,
    required List<ProjectedTaskInstance> missed,
    required Map<int, int> missedTotals,
    required List<Object> done,
    required List<CalendaEventAdapter> events,
    required List<TaskAllocationCalendarItem> allocations,
    required Map<int, List<TaskAllocationCalendarItem>> allocationMap,
    required Map<int, Calendar> calendars,
    required List<R9RecentDone> recent,
    required Map<int, Todo> pinnedTodo,
  }) {
    final ds = context.r9;
    final now = ref.watch(r9ClockProvider);
    final showDone = !(ref.watch(hideCompletedProvider).valueOrNull ?? false);
    final projection = ref.watch(actionProjectionProvider).valueOrNull;
    final hidden = ref.watch(r9HiddenCalendarsProvider);
    final instances =
        (projection?.todayTaskInstances ?? const <ProjectedTaskInstance>[])
            .where((item) => !hidden.contains(item.todo.calendarId))
            .toList();
    final overdueInstances = instances
        .where((item) => r9OccurrenceOverdue(item.occurrence, today))
        .toList();
    final allDay = events.where((event) => event.isAllDay).toList();
    final items = <_AgendaEntry>[
      for (final event in events)
        if (!event.isAllDay) _AgendaEntry.event(event, today),
      for (final item in allocations) _AgendaEntry.allocation(item, today),
      // A deadline is an instant: it is drawn on the timeline as a point row,
      // never as a thirty-minute block and never as "running now".
      for (final todo in due)
        if (r9TodoHasTime(todo)) _AgendaEntry.due(todo, today),
      // A repeating instance's deadline is that instance's own instant, not
      // the series' historical anchor.
      for (final item in instances)
        if (item.isPending &&
            r9OccurrenceHasTime(item.occurrence) &&
            r9OccurrenceDue(item.occurrence) != null)
          _AgendaEntry.due(
            item.todo,
            today,
            at: r9OccurrenceDue(item.occurrence),
            occurrenceId: item.occurrenceId,
          ),
    ];
    _AgendaEntry.sortAgenda(items);
    final nowMin = r9Minutes(now);
    final current = items.where((entry) => entry.contains(nowMin)).firstOrNull;
    final next = items.where((entry) => entry.startMin > nowMin).firstOrNull;

    // S14: rows just completed here stay in their old group for the window.
    List<R9RecentDone> pinned(String group) => [
      for (final record in recent)
        if (record.group == group && pinnedTodo[record.todoId] != null) record,
    ];
    Widget pinnedRow(R9RecentDone record) {
      final todo = pinnedTodo[record.todoId]!;
      return R9TodoRow(
        todo: todo,
        today: today,
        calendars: calendars,
        occurrenceId: record.occurrence,
        done: true,
        compact: !context.r9Desktop,
        completedAt: record.surfaceDate,
        showDue: false,
        onToggle: () => _toggle(
          context,
          ref,
          todo,
          record.occurrence,
          done: true,
          group: record.group,
        ),
        onOpen: () => ref
            .read(r9WorkspaceProvider.notifier)
            .openTodo(todo.id, occurrence: record.occurrence),
      );
    }

    Widget section(
      String key,
      String label,
      int count,
      List<Widget> rows, {
      bool openByDefault = false,
      int closedCap = 3,
      Widget? trailing,
    }) {
      final open = workspace.groupOpen('m:$key', fallback: openByDefault);
      final visible = open ? rows : rows.take(closedCap).toList();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 10),
          R9GroupHeader(
            label: label,
            count: count,
            open: open,
            hiddenCount: (count - closedCap).clamp(0, count),
            trailing: trailing,
            // mobile.js `.m-h`: Today's phone groups are a plain 38px row —
            // no chevron, count beside the label, “还有 N 项” on the right.
            chevron: false,
            onTap: () => ref
                .read(r9WorkspaceProvider.notifier)
                .toggleGroup('m:$key', fallback: openByDefault),
          ),
          ...visible,
        ],
      );
    }

    // mobile.js `.m-top`: the phone pins a 56px header (date · weekday ·
    // search) above the scroll; the rows travel underneath it.
    return Column(
      children: [
        R9MobilePageHeader(
          title: r9Md(today),
          contextLabel: r9WeekdayShort(today),
          actions: [
            R9IconButton(
              icon: Icons.search,
              size: 44,
              iconSize: 18,
              tooltip: r9s.search,
              onPressed: () {
                ref.read(r9SearchProvider.notifier).open(R9View.today);
                ref
                    .read(r9WorkspaceProvider.notifier)
                    .openOverlay(R9Overlay.search);
              },
            ),
          ],
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
            children: [
              if (current != null || next != null)
                _nowCard(
                  context,
                  ref,
                  current ?? next!,
                  current != null,
                  now,
                  calendars,
                )
              else
                Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: ds.surface,
                    border: Border.all(color: ds.line),
                    borderRadius: BorderRadius.circular(R9Size.r5),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    children: [
                      // The phone's empty Now card keeps the same accent edge the
                      // prototype gives the running one.
                      Positioned(
                        left: 0,
                        top: 0,
                        bottom: 0,
                        child: Container(width: 3, color: ds.primary),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(17, 14, 14, 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              r9s.nowAt(r9Clock(now)),
                              style: R9Type.micro.copyWith(
                                color: ds.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              r9s.nothingRunning,
                              style: R9Type.sectionTitle.copyWith(
                                fontSize: 15,
                                color: ds.ink,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              r9s.blankPartOfToday,
                              style: R9Type.meta.copyWith(color: ds.muted),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              section(
                'due',
                r9s.dueToday,
                due.length +
                    instances.length -
                    overdueInstances.length +
                    pinned('today').length,
                [
                  ...pinned('today').map(pinnedRow),
                  ..._todayDueMobileRows(
                    context,
                    ref,
                    today,
                    due,
                    calendars,
                    allocationMap,
                  ),
                ],
              ),
              if (missed.isNotEmpty)
                section(
                  'missed',
                  r9s.missedRecurring,
                  missed.length,
                  missed
                      .map(
                        (item) => _instanceRow(
                          context,
                          ref,
                          today,
                          item,
                          calendars,
                          allocationMap: allocationMap,
                          missedLabel: true,
                          missedCount: missedTotals[item.todoId] ?? 1,
                        ),
                      )
                      .toList(),
                ),
              if (overdue.isNotEmpty ||
                  overdueInstances.isNotEmpty ||
                  pinned('overdue').isNotEmpty)
                section(
                  'overdue',
                  r9s.overduePast,
                  overdue.length +
                      overdueInstances.length +
                      pinned('overdue').length,
                  [
                    ...pinned('overdue').map(pinnedRow),
                    ...overdueInstances.map(
                      (item) => _instanceRow(
                        context,
                        ref,
                        today,
                        item,
                        calendars,
                        allocationMap: allocationMap,
                        group: 'overdue',
                      ),
                    ),
                    ...overdue.map(
                      (todo) => R9TodoRow(
                        todo: todo,
                        today: today,
                        calendars: calendars,
                        compact: true,
                        // today.js `todoRowHTML`: the row's meta is the calendar and
                        // its plan; the deadline sits in the side slot. An age count
                        // ("逾期 8 天") is not part of the prototype's row.
                        onToggle: () => _toggle(
                          context,
                          ref,
                          todo,
                          null,
                          done: r9TodoDone(todo),
                          group: 'overdue',
                        ),
                        onOpen: () => ref
                            .read(r9WorkspaceProvider.notifier)
                            .openTodo(todo.id),
                        onArrange: () =>
                            showArrangeSheet(context, ref, todo: todo),
                      ),
                    ),
                  ],
                ),
              if (allDay.isNotEmpty) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final event in allDay)
                      _AllDayChip(
                        event: event,
                        calendars: calendars,
                        onTap: () => ref
                            .read(r9WorkspaceProvider.notifier)
                            .openEvent(
                              event.drifId,
                              occurrenceStart: event.occurrenceStart,
                            ),
                      ),
                  ],
                ),
              ],
              // mobile.js: the timeline is its own section with a count and an
              // "打开日历" action that lands on Calendar · Day for today.
              section(
                'time',
                r9s.todayTimeline,
                items.length,
                [
                  if (items.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(
                        r9s.noTimelineToday,
                        style: R9Type.body.copyWith(
                          fontSize: 12,
                          color: ds.muted,
                        ),
                      ),
                    )
                  else
                    ..._timeline(
                      context,
                      ref,
                      today,
                      items,
                      nowMin,
                      now,
                      calendars,
                    ),
                ],
                openByDefault: true,
                trailing: TextButton(
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, 34),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: () {
                    // mobile.js `data-mgo-cal`: Calendar · Day, browsed on today.
                    ref.read(r9WorkspaceProvider.notifier)
                      ..setBrowseDate(today)
                      ..setView(R9View.calendar);
                    ref
                        .read(calendarViewModeProvider.notifier)
                        .setViewMode(CalendarViewMode.day);
                  },
                  child: Text(
                    r9s.openCalendar,
                    style: R9Type.meta.copyWith(
                      color: ds.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              if (showDone && done.isNotEmpty)
                section(
                  'done',
                  r9s.completed,
                  done.length,
                  done
                      .map(
                        (item) =>
                            _doneRow(context, ref, today, item, calendars),
                      )
                      .toList(),
                  closedCap: 0,
                ),
              const SizedBox(height: 14),
              _unplannedDoor(context, ref),
            ],
          ),
        ),
      ],
    );
  }

  Widget _taskColumn(
    BuildContext context,
    WidgetRef ref, {
    required DateTime today,
    required R9Workspace workspace,
    required List<Todo> due,
    required List<Todo> overdue,
    required List<ProjectedTaskInstance> missed,
    required Map<int, int> missedTotals,
    required List<Object> done,
    required List<TaskAllocationCalendarItem> allocations,
    required Map<int, List<TaskAllocationCalendarItem>> allocationMap,
    required Map<int, Calendar> calendars,
    required List<R9RecentDone> recent,
    required Map<int, Todo> pinnedTodo,
  }) {
    final now = ref.watch(r9ClockProvider);
    final showDone = !(ref.watch(hideCompletedProvider).valueOrNull ?? false);
    final hidden = ref.watch(r9HiddenCalendarsProvider);
    final visibleInstances =
        (ref.watch(actionProjectionProvider).valueOrNull?.todayTaskInstances ??
                const <ProjectedTaskInstance>[])
            .where((item) => !hidden.contains(item.todo.calendarId))
            .toList();
    final overdueInstances = visibleInstances
        .where((item) => r9OccurrenceOverdue(item.occurrence, today))
        .toList();
    final dueCount =
        due.length + visibleInstances.length - overdueInstances.length;
    final dueOpen = workspace.groupOpen('today:due', fallback: false);
    final dueRows = _todayDueRows(
      context,
      ref,
      today,
      due,
      calendars,
      allocationMap,
    );
    List<R9RecentDone> pinned(String group) => [
      for (final record in recent)
        if (record.group == group && pinnedTodo[record.todoId] != null) record,
    ];
    Widget pinnedRow(R9RecentDone record) {
      final todo = pinnedTodo[record.todoId]!;
      return R9TodoRow(
        todo: todo,
        today: today,
        calendars: calendars,
        occurrenceId: record.occurrence,
        done: true,
        completedAt: record.surfaceDate,
        showDue: false,
        onToggle: () => _toggle(
          context,
          ref,
          todo,
          record.occurrence,
          done: true,
          group: record.group,
        ),
        onOpen: () => ref
            .read(r9WorkspaceProvider.notifier)
            .openTodo(todo.id, occurrence: record.occurrence),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 22),
      children: [
        _pageHead(
          context,
          today,
          now,
          dueCount,
          overdue.length + overdueInstances.length,
        ),
        const SizedBox(height: 4),
        // today.js `.zone`: the left column's own eyebrow above 今天截止.
        Padding(
          padding: const EdgeInsets.only(top: 2, bottom: 2),
          child: Text(
            r9s.attentionZone,
            style: R9Type.groupLabel.copyWith(
              fontSize: 10.5,
              letterSpacing: 1.3,
              color: context.r9.muted,
            ),
          ),
        ),
        R9GroupHeader(
          label: r9s.dueToday,
          count: dueCount + pinned('today').length,
          open: dueOpen,
          onTap: () => ref
              .read(r9WorkspaceProvider.notifier)
              .toggleGroup('today:due', fallback: false),
          hiddenCount: (dueCount - 3).clamp(0, dueCount),
        ),
        ...pinned('today').map(pinnedRow),
        if (dueRows.isEmpty && pinned('today').isEmpty)
          _none(context, r9s.noDueToday)
        else
          ...(dueOpen ? dueRows : dueRows.take(3)),
        if (missed.isNotEmpty)
          ..._group(
            context,
            ref,
            key: 'today:missed',
            label: r9s.missedRecurring,
            count: missed.length,
            workspace: workspace,
            children: missed
                .take(
                  workspace.groupOpen('today:missed', fallback: false)
                      ? missed.length
                      : 3,
                )
                .map(
                  (item) => _instanceRow(
                    context,
                    ref,
                    today,
                    item,
                    calendars,
                    allocationMap: allocationMap,
                    missedLabel: true,
                    missedCount: missedTotals[item.todoId] ?? 1,
                  ),
                )
                .toList(),
          ),
        if (overdue.isNotEmpty || overdueInstances.isNotEmpty)
          ..._group(
            context,
            ref,
            key: 'today:overdue',
            label: r9s.overduePast,
            count: overdue.length + overdueInstances.length,
            workspace: workspace,
            children: [
              ...overdueInstances.map(
                (item) => _instanceRow(
                  context,
                  ref,
                  today,
                  item,
                  calendars,
                  allocationMap: allocationMap,
                  group: 'overdue',
                ),
              ),
              ...overdue
                  .take(
                    workspace.groupOpen('today:overdue', fallback: false)
                        ? overdue.length
                        : 3,
                  )
                  .map(
                    (todo) => R9TodoRow(
                      todo: todo,
                      today: today,
                      calendars: calendars,
                      onToggle: () => _toggle(
                        context,
                        ref,
                        todo,
                        null,
                        done: r9TodoDone(todo),
                      ),
                      onOpen: () => ref
                          .read(r9WorkspaceProvider.notifier)
                          .openTodo(todo.id),
                      onArrange: () =>
                          showArrangeSheet(context, ref, todo: todo),
                      onDelete: () => _delete(context, ref, todo),
                    ),
                  ),
            ],
          ),
        if (showDone && done.isNotEmpty)
          ..._group(
            context,
            ref,
            key: 'today:done',
            label: r9s.completed,
            count: done.length,
            workspace: workspace,
            fallbackOpen: false,
            closedCap: 0,
            children: done
                .take(
                  workspace.groupOpen('today:done', fallback: false)
                      ? done.length
                      : 0,
                )
                .map((item) => _doneRow(context, ref, today, item, calendars))
                .toList(),
          ),
        const SizedBox(height: 14),
        _unplannedDoor(context, ref),
      ],
    );
  }

  List<Widget> _todayDueRows(
    BuildContext context,
    WidgetRef ref,
    DateTime today,
    List<Todo> due,
    Map<int, Calendar> calendars,
    Map<int, List<TaskAllocationCalendarItem>> allocationMap,
  ) {
    final projection = ref.watch(actionProjectionProvider).valueOrNull;
    final instances =
        projection?.todayTaskInstances ?? const <ProjectedTaskInstance>[];
    final hidden = ref.watch(r9HiddenCalendarsProvider);
    // today.js sorts the merged group by due clock, with date-only deadlines at
    // 23:59 — never at midnight — then by priority. Sorting instances and plain
    // due rows separately put every recurring row above a 17:00 deadline.
    final rows =
        <({int minutes, int priority, Widget row})>[
          for (final item in instances)
            if (!hidden.contains(item.todo.calendarId) &&
                !r9OccurrenceOverdue(item.occurrence, today))
              (
                minutes: r9OccurrenceHasTime(item.occurrence)
                    ? switch (r9OccurrenceDue(item.occurrence)) {
                        final due? => r9Minutes(due),
                        null => 0,
                      }
                    : 23 * 60 + 59,
                priority: item.todo.priority,
                row: _instanceRow(
                  context,
                  ref,
                  today,
                  item,
                  calendars,
                  allocationMap: allocationMap,
                ),
              ),
          for (final todo in due)
            (
              minutes: r9TodoHasTime(todo) && todo.dueDate != null
                  ? r9Minutes(todo.dueDate!)
                  : 23 * 60 + 59,
              priority: todo.priority,
              row: R9TodoRow(
                todo: todo,
                today: today,
                calendars: calendars,
                plannedAt: r9PlannedAtFromMap(todo, allocationMap),
                onToggle: () =>
                    _toggle(context, ref, todo, null, done: r9TodoDone(todo)),
                onOpen: () =>
                    ref.read(r9WorkspaceProvider.notifier).openTodo(todo.id),
                onArrange: () => showArrangeSheet(context, ref, todo: todo),
                onDelete: () => _delete(context, ref, todo),
              ),
            ),
        ]..sort((a, b) {
          final byClock = a.minutes.compareTo(b.minutes);
          return byClock != 0 ? byClock : b.priority.compareTo(a.priority);
        });
    return [for (final entry in rows) entry.row];
  }

  List<Widget> _todayDueMobileRows(
    BuildContext context,
    WidgetRef ref,
    DateTime today,
    List<Todo> due,
    Map<int, Calendar> calendars,
    Map<int, List<TaskAllocationCalendarItem>> allocationMap,
  ) {
    final projection = ref.watch(actionProjectionProvider).valueOrNull;
    final instances =
        projection?.todayTaskInstances ?? const <ProjectedTaskInstance>[];
    final hidden = ref.watch(r9HiddenCalendarsProvider);
    final rows =
        <({int minutes, int priority, Widget row})>[
          for (final item in instances)
            if (!hidden.contains(item.todo.calendarId) &&
                !r9OccurrenceOverdue(item.occurrence, today))
              (
                minutes: r9OccurrenceHasTime(item.occurrence)
                    ? switch (r9OccurrenceDue(item.occurrence)) {
                        final due? => r9Minutes(due),
                        null => 0,
                      }
                    : 23 * 60 + 59,
                priority: item.todo.priority,
                row: _instanceRow(
                  context,
                  ref,
                  today,
                  item,
                  calendars,
                  allocationMap: allocationMap,
                ),
              ),
          for (final todo in due)
            (
              minutes: r9TodoHasTime(todo) && todo.dueDate != null
                  ? r9Minutes(todo.dueDate!)
                  : 23 * 60 + 59,
              priority: todo.priority,
              row: R9TodoRow(
                todo: todo,
                today: today,
                calendars: calendars,
                compact: true,
                // A phone row keeps its deadline chip: the prototype's mobile
                // row prints the due text next to the arrange square.
                showDue: true,
                plannedAt: r9PlannedAtFromMap(todo, allocationMap),
                onToggle: () => _toggle(
                  context,
                  ref,
                  todo,
                  null,
                  done: r9TodoDone(todo),
                  group: 'today',
                ),
                onOpen: () =>
                    ref.read(r9WorkspaceProvider.notifier).openTodo(todo.id),
                onArrange: () => showArrangeSheet(context, ref, todo: todo),
              ),
            ),
        ]..sort((a, b) {
          final byClock = a.minutes.compareTo(b.minutes);
          return byClock != 0 ? byClock : b.priority.compareTo(a.priority);
        });
    return [for (final entry in rows) entry.row];
  }

  Widget _instanceRow(
    BuildContext context,
    WidgetRef ref,
    DateTime today,
    ProjectedTaskInstance item,
    Map<int, Calendar> calendars, {
    Map<int, List<TaskAllocationCalendarItem>> allocationMap = const {},
    bool missedLabel = false,
    int? missedCount,
    String group = 'today',
  }) {
    final occurrence = item.occurrence;
    final day = r9OccurrenceDue(occurrence);
    return R9TodoRow(
      todo: item.todo,
      today: today,
      calendars: calendars,
      occurrenceId: item.occurrenceId,
      occurrenceDue: day,
      occurrenceHasTime: r9OccurrenceHasTime(occurrence),
      done: item.isCompleted,
      compact: !context.r9Desktop,
      plannedAt: r9PlannedAtFromMap(
        item.todo,
        allocationMap,
        occurrenceId: item.occurrenceId,
      ),
      missedCount: missedLabel ? missedCount : null,
      onToggle: () => _toggle(
        context,
        ref,
        item.todo,
        item.occurrenceId,
        done: item.isCompleted,
        group: group,
      ),
      onOpen: () => ref
          .read(r9WorkspaceProvider.notifier)
          .openTodo(item.todo.id, occurrence: item.occurrenceId),
      onArrange: () => showArrangeSheet(
        context,
        ref,
        todo: item.todo,
        occurrenceId: item.occurrenceId,
        date: day,
      ),
      onDelete: () => _skipInstance(context, ref, item, skipped: true),
    );
  }

  Widget _doneRow(
    BuildContext context,
    WidgetRef ref,
    DateTime today,
    Object item,
    Map<int, Calendar> calendars,
  ) {
    if (item is ProjectedTaskInstance) {
      return R9TodoRow(
        todo: item.todo,
        today: today,
        calendars: calendars,
        occurrenceId: item.occurrenceId,
        occurrenceDue: r9OccurrenceDue(item.occurrence),
        occurrenceHasTime: r9OccurrenceHasTime(item.occurrence),
        done: true,
        compact: !context.r9Desktop,
        onToggle: () => _toggle(
          context,
          ref,
          item.todo,
          item.occurrenceId,
          done: item.isCompleted,
        ),
        onOpen: () => ref
            .read(r9WorkspaceProvider.notifier)
            .openTodo(item.todo.id, occurrence: item.occurrenceId),
      );
    }
    final todo = item as Todo;
    return R9TodoRow(
      todo: todo,
      today: today,
      calendars: calendars,
      done: true,
      onToggle: () => _toggle(context, ref, todo, null, done: r9TodoDone(todo)),
      onOpen: () => ref.read(r9WorkspaceProvider.notifier).openTodo(todo.id),
    );
  }

  List<Widget> _group(
    BuildContext context,
    WidgetRef ref, {
    required String key,
    required String label,
    required int count,
    required R9Workspace workspace,
    required List<Widget> children,
    bool fallbackOpen = false,
    int closedCap = 3,
  }) {
    return [
      const SizedBox(height: 2),
      R9GroupHeader(
        label: label,
        count: count,
        open: workspace.groupOpen(key, fallback: fallbackOpen),
        onTap: () => ref.read(r9WorkspaceProvider.notifier).toggleGroup(key),
        hiddenCount: (count - closedCap).clamp(0, count),
      ),
      ...children,
    ];
  }

  Widget _pageHead(
    BuildContext context,
    DateTime today,
    DateTime now,
    int dueCount,
    int overdueCount,
  ) {
    final ds = context.r9;
    // The prototype's rule: "keep the date, move the counts under it. Nothing
    // truncates, nothing overlaps." A Wrap reproduces that flex-wrap directly —
    // the counts stay on the date's baseline when they fit and fall to a second
    // line (flush left) when they don't.
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 22, 0, 12),
      child: Wrap(
        spacing: 12,
        runSpacing: 2,
        crossAxisAlignment: WrapCrossAlignment.end,
        children: [
          Text(
            r9Md(today),
            style: R9Type.pageDate.copyWith(
              color: ds.ink,
              // Below 1180 the prototype steps the date down to 26px so the
              // wrapped line has room.
              fontSize: context.r9NarrowDesktop ? 26 : 31,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              r9WeekdayShort(today),
              style: R9Type.pageContext.copyWith(color: ds.muted),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 3),
            child: Text(
              r9s.headMeta(r9Clock(now), dueCount, overdueCount),
              style: R9Type.headMeta.copyWith(
                color: ds.muted,
                fontSize: context.r9NarrowDesktop ? 11 : null,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _none(BuildContext context, String text) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Text(
      text,
      style: R9Type.body.copyWith(fontSize: 12.5, color: context.r9.muted),
    ),
  );

  Widget _unplannedDoor(BuildContext context, WidgetRef ref) {
    final ds = context.r9;
    final hidden = ref.watch(r9HiddenCalendarsProvider);
    // Count what this view can actually open: a hidden calendar is not a
    // doorway the user can walk through from Today.
    final count = (ref.watch(unplannedTodosProvider).valueOrNull ?? const [])
        .where((todo) => !hidden.contains(todo.calendarId))
        .length;
    final mobile = !context.r9Desktop;
    return InkWell(
      onTap: () {
        ref.read(r9WorkspaceProvider.notifier)
          ..setView(R9View.todo)
          ..setTodoMode(R9TodoMode.unscheduled);
      },
      borderRadius: BorderRadius.circular(R9Size.r4),
      // today.js `.weak` / mobile.js `.m-weak`: a *dashed* doorway — the broken
      // edge marks it as an invitation, not a card.
      child: R9DashedBorder(
        color: ds.line,
        radius: R9Size.r4,
        child: Container(
          constraints: BoxConstraints(minHeight: mobile ? 46 : 44),
          padding: const EdgeInsets.symmetric(horizontal: 11),
          // The prototype's `.weak` is a flex row whose two text spans shrink
          // and wrap; a fixed-width Row overflows the narrow desktop column.
          child: Row(
            children: [
              Icon(Icons.layers_outlined, size: 13, color: ds.faint),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  r9s.unplannedDoor(count),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: R9Type.body.copyWith(fontSize: 12, color: ds.muted),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  mobile ? r9s.goArrange : r9s.pickOneForToday,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: R9Type.button.copyWith(
                    color: ds.ink2,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Icon(Icons.arrow_forward, size: 12, color: ds.ink2),
            ],
          ),
        ),
      ),
    );
  }

  Widget _timelineColumn(
    BuildContext context,
    WidgetRef ref, {
    required DateTime today,
    required List<CalendaEventAdapter> events,
    required List<TaskAllocationCalendarItem> allocations,
    required List<ProjectedTaskInstance> instances,
    required List<Todo> due,
    required Map<int, Calendar> calendars,
  }) {
    final now = ref.watch(r9ClockProvider);
    final nowMin = r9Minutes(now);
    final allDay = events.where((event) => event.isAllDay).toList();
    final items = <_AgendaEntry>[
      for (final event in events)
        if (!event.isAllDay) _AgendaEntry.event(event, today),
      for (final item in allocations) _AgendaEntry.allocation(item, today),
      // A deadline is an instant: it is drawn on the timeline as a point row,
      // never as a thirty-minute block and never as "running now".
      for (final todo in due)
        if (r9TodoHasTime(todo)) _AgendaEntry.due(todo, today),
      // A repeating instance's deadline is that instance's own instant, not
      // the series' historical anchor.
      for (final item in instances)
        if (item.isPending &&
            r9OccurrenceHasTime(item.occurrence) &&
            r9OccurrenceDue(item.occurrence) != null)
          _AgendaEntry.due(
            item.todo,
            today,
            at: r9OccurrenceDue(item.occurrence),
            occurrenceId: item.occurrenceId,
          ),
    ];
    _AgendaEntry.sortAgenda(items);

    final current = items.where((entry) => entry.contains(nowMin)).firstOrNull;
    final next = items.where((entry) => entry.startMin > nowMin).firstOrNull;

    return ListView(
      padding: const EdgeInsets.fromLTRB(32, 18, 32, 24),
      children: [
        if (allDay.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: R9Size.timeGutter,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      r9s.allDay,
                      style: R9Type.micro.copyWith(
                        letterSpacing: 1.2,
                        color: context.r9.muted,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final event in allDay)
                        _AllDayChip(
                          event: event,
                          calendars: calendars,
                          onTap: () => ref
                              .read(r9WorkspaceProvider.notifier)
                              .openEvent(
                                event.drifId,
                                occurrenceStart: event.occurrenceStart,
                              ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        if (current != null || next != null)
          _nowCard(
            context,
            ref,
            current ?? next!,
            current != null,
            now,
            calendars,
          ),
        if (items.isEmpty && allDay.isEmpty)
          R9EmptyState(title: r9s.nothingPlanned, body: r9s.todayEmptyBodyWide),
        if (items.isEmpty && allDay.isEmpty) R9NowLine(now: now),
        if (items.isNotEmpty)
          ..._timeline(context, ref, today, items, nowMin, now, calendars),
      ],
    );
  }

  List<Widget> _timeline(
    BuildContext context,
    WidgetRef ref,
    DateTime today,
    List<_AgendaEntry> items,
    int nowMin,
    DateTime now,
    Map<int, Calendar> calendars,
  ) {
    final out = <Widget>[];
    var inserted = false;
    for (final entry in items) {
      if (!inserted && entry.startMin > nowMin) {
        out.add(R9NowLine(now: now));
        inserted = true;
      }
      // The prototype's `.tl-due` is its own grid: a point marker on the rail
      // and a label, not a timed block. R9DueRow already draws that shape.
      if (entry.isDue) {
        out.add(
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: R9DueRow(
              todo: entry.dueTodo!,
              today: today,
              at: entry.dueAt,
              onTap: () => entry.open(ref),
            ),
          ),
        );
        continue;
      }
      out.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: R9Size.timeGutter,
                child: Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    r9MinClock(entry.startMin),
                    style: R9Type.gutter.copyWith(color: context.r9.muted),
                  ),
                ),
              ),
              SizedBox(
                width: 16,
                child: Padding(
                  padding: const EdgeInsets.only(top: 15),
                  child: Center(child: entry.dot(context)),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: entry.block(
                  context,
                  ref,
                  today,
                  calendars,
                  onComplete: entry.isAllocation
                      ? () => _toggle(
                          context,
                          ref,
                          entry.allocation!.todo,
                          entry.allocation!.allocation.occurrenceId,
                          done: r9TodoDone(entry.allocation!.todo),
                        )
                      : null,
                ),
              ),
            ],
          ),
        ),
      );
    }
    if (!inserted) out.add(R9NowLine(now: now));
    return out;
  }

  Widget _nowCard(
    BuildContext context,
    WidgetRef ref,
    _AgendaEntry entry,
    bool running,
    DateTime now,
    Map<int, Calendar> calendars,
  ) {
    final title = entry.title;
    final range = '${r9MinClock(entry.startMin)}–${r9MinClock(entry.endMin)}';
    final calName = r9CalendarName(calendars, entry.calendarId);
    final icon = entry.isDue
        ? R9Icons.deadline
        : entry.event != null
        ? R9Icons.event
        : R9Icons.plan;
    // mobile.js `.m-nowcard`: the phone names the clock in the kicker and puts
    // the item's real span under the title; desktop keeps the span in the
    // kicker and the current clock in the meta line.
    if (!context.r9Desktop) {
      final when = entry.isDue
          ? '${r9s.due} ${r9MinClock(entry.startMin)}'
          : entry.event?.isAllDay == true
          ? r9s.allDay
          : '$range${entry.isAllocation ? r9s.planSuffix : ''}';
      return R9NowCard(
        kicker: running
            ? '${r9s.running} · ${r9s.nowAt(r9Clock(now))}'
            : '${r9s.next} ${r9MinClock(entry.startMin)}',
        title: title,
        meta: '$when · $calName',
        icon: icon,
        onTap: () => entry.open(ref),
      );
    }
    final time = entry.isDue
        ? '${r9s.due} ${r9MinClock(entry.startMin)}'
        : range;
    final kicker = running ? r9s.running : r9s.next;
    return R9NowCard(
      kicker: '$kicker · $time${entry.isAllocation ? r9s.planSuffix : ''}',
      title: title,
      meta: '$calName · ${r9s.nowAt(r9Clock(now))}',
      icon: icon,
      onTap: () => entry.open(ref),
    );
  }

  /// Completes one row. [done] is the row's own completion state — for a
  /// series instance that is the instance's state, never the series row's,
  /// otherwise re-checking a finished occurrence would mark it done again.
  Future<void> _toggle(
    BuildContext context,
    WidgetRef ref,
    Todo todo,
    String? occurrenceId, {
    required bool done,
    String group = 'today',
  }) async {
    // The toast outlives this page. A tab switch while it is visible must not
    // leave Undo pointing at a disposed widget ref, so both the provider
    // container and the messenger are captured before the first await.
    final container = ProviderScope.containerOf(context, listen: false);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final recent = container.read(r9RecentDoneProvider.notifier);
    void pin() {
      if (done) {
        recent.drop(todo.id, occurrenceId);
      } else {
        recent.mark(
          todoId: todo.id,
          occurrence: occurrenceId,
          surfaceDate: r9Day(DateTime.now()),
          group: group,
        );
      }
    }

    void unpin() {
      if (done) {
        recent.mark(
          todoId: todo.id,
          occurrence: occurrenceId,
          surfaceDate: r9Day(DateTime.now()),
          group: group,
        );
      } else {
        recent.drop(todo.id, occurrenceId);
      }
    }

    try {
      await container.read(toggleTodoProvider)(
        id: todo.id,
        isCompleted: !done,
        occurrenceId: occurrenceId,
      );
      // A completion pins the row where it was; a reopen drops the pin.
      pin();
      messenger?.showR9SnackBar(
        SnackBar(
          content: Text(
            done
                ? r9s.markedIncomplete(todo.summary)
                : r9s.completedNamed(todo.summary),
          ),
          action: SnackBarAction(
            label: r9s.undo,
            onPressed: () async {
              await container.read(toggleTodoProvider)(
                id: todo.id,
                isCompleted: done,
                occurrenceId: occurrenceId,
                undo: true,
              );
              unpin();
            },
          ),
        ),
      );
    } catch (error) {
      debugPrint('r9 today: completion failed: $error');
      messenger?.showR9SnackBar(SnackBar(content: Text(r9s.completionFailed)));
    }
  }

  /// Deleting one row of a repeating series skips that occurrence only. The
  /// series row, its rule and every other date stay as they were.
  Future<void> _skipInstance(
    BuildContext context,
    WidgetRef ref,
    ProjectedTaskInstance item, {
    required bool skipped,
  }) async {
    final container = ProviderScope.containerOf(context, listen: false);
    final messenger = ScaffoldMessenger.maybeOf(context);
    Future<void> run(bool skip) async {
      try {
        await container.read(skipTodoInstanceProvider)(
          todoId: item.todo.id,
          occurrenceId: item.occurrenceId,
          skipped: skip,
        );
        messenger?.showR9SnackBar(
          SnackBar(
            content: Text(
              skip
                  ? r9s.skippedInstance(item.todo.summary)
                  : r9s.markedIncomplete(item.todo.summary),
            ),
            action: skip
                ? SnackBarAction(label: r9s.undo, onPressed: () => run(false))
                : null,
          ),
        );
      } catch (error) {
        debugPrint('r9 today: skip instance failed: $error');
        messenger?.showR9SnackBar(
          SnackBar(content: Text(r9s.completionFailed)),
        );
      }
    }

    await run(skipped);
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, Todo todo) async {
    final container = ProviderScope.containerOf(context, listen: false);
    final messenger = ScaffoldMessenger.maybeOf(context);
    await container.read(deleteTodoProvider)(todo.id);
    messenger?.showR9SnackBar(
      SnackBar(
        content: Text(r9s.movedToTrash(todo.summary)),
        action: SnackBarAction(
          label: r9s.undo,
          onPressed: () => container.read(restoreTodoProvider)(todo.id),
        ),
      ),
    );
  }
}

class _AgendaEntry {
  /// today.js builds the day's agenda from all-day events, then timed events,
  /// then plans, then deadlines, and sorts by `at` with a kind rank as the
  /// tiebreak (`{event:0, alloc:1, due:2}`). JavaScript's sort is stable, so
  /// two rows at the same minute keep that insertion order. Dart's `List.sort`
  /// is unstable, so sort decorated entries and fall back to the original index
  /// to reproduce it. Deadline rows at the same minute are priority-ordered,
  /// like today.js's own due group (`b.priority - a.priority`): the DAO hands
  /// them over by priority ascending, which would put 提交报告 above the p3
  /// 写论文第三章 at 17:00.
  static void sortAgenda(List<_AgendaEntry> items) {
    final decorated =
        [for (var i = 0; i < items.length; i++) (index: i, entry: items[i])]
          ..sort((a, b) {
            final byStart = a.entry.start.compareTo(b.entry.start);
            if (byStart != 0) return byStart;
            final byKind = a.entry.kindRank.compareTo(b.entry.kindRank);
            if (byKind != 0) return byKind;
            final byPriority = b.entry.priority.compareTo(a.entry.priority);
            return byPriority != 0 ? byPriority : a.index.compareTo(b.index);
          });
    for (var i = 0; i < decorated.length; i++) {
      items[i] = decorated[i].entry;
    }
  }

  int get kindRank => event != null ? 0 : (allocation != null ? 1 : 2);

  /// Only deadline rows carry a priority the prototype sorts by; events and
  /// plans keep insertion order at the same minute.
  int get priority => dueTodo?.priority ?? 0;

  _AgendaEntry.event(this.event, this.today)
    : allocation = null,
      dueTodo = null,
      dueAt = null,
      occurrenceId = null;

  _AgendaEntry.allocation(this.allocation, this.today)
    : event = null,
      dueTodo = null,
      dueAt = null,
      occurrenceId = null;

  _AgendaEntry.due(this.dueTodo, this.today, {DateTime? at, this.occurrenceId})
    : event = null,
      allocation = null,
      dueAt = at;

  final CalendaEventAdapter? event;
  final TaskAllocationCalendarItem? allocation;
  final Todo? dueTodo;
  final DateTime today;
  final DateTime? dueAt;
  final String? occurrenceId;

  bool get isAllocation => allocation != null;
  bool get isDue => dueTodo != null;

  DateTime get start {
    if (event != null) return event!.start;
    if (allocation != null) return allocation!.allocation.startAt.toLocal();
    return dueAt ?? dueTodo!.dueDate!;
  }

  DateTime get end {
    if (event != null) return event!.end;
    if (allocation != null) return allocation!.allocation.endAt.toLocal();
    // A deadline has no duration; its "end" is its own instant.
    return start;
  }

  /// A block that began before today is clipped to 00:00; one that runs past
  /// midnight is clipped to 24:00. Today's timeline draws today, not the
  /// record's whole span.
  int get startMin =>
      r9Day(start).isBefore(r9Day(today)) ? 0 : r9Minutes(start);

  int get endMin {
    if (r9Day(end).isAfter(r9Day(today))) return 1440;
    final minutes = r9Minutes(end);
    return minutes <= startMin ? 1440 : minutes;
  }

  int? get calendarId =>
      event?.calendarId ?? allocation?.todo.calendarId ?? dueTodo?.calendarId;

  /// A due row is never "currently running": it names one minute, not a span.
  bool contains(int minute) => !isDue && minute >= startMin && minute < endMin;

  String get title =>
      event?.title ?? allocation?.todo.summary ?? dueTodo!.summary;

  Color color(BuildContext context, Map<int, Calendar> calendars) =>
      event?.color ?? r9CalendarColor(calendars, calendarId, context);

  void open(WidgetRef ref) {
    final workspace = ref.read(r9WorkspaceProvider.notifier);
    if (event != null) {
      workspace.openEvent(
        event!.drifId,
        occurrenceStart: event!.occurrenceStart,
      );
    } else if (allocation != null) {
      workspace.openTodo(
        allocation!.todo.id,
        occurrence: allocation!.allocation.occurrenceId,
      );
    } else {
      workspace.openTodo(dueTodo!.id, occurrence: occurrenceId);
    }
  }

  Widget block(
    BuildContext context,
    WidgetRef ref,
    DateTime today,
    Map<int, Calendar> calendars, {
    VoidCallback? onComplete,
  }) {
    if (event != null) {
      return R9EventBlock(
        event: event!,
        calendars: calendars,
        onTap: () => open(ref),
      );
    }
    return R9AllocationBlock(
      item: allocation!,
      calendars: calendars,
      onTap: () => open(ref),
      onComplete: onComplete,
    );
  }

  Widget dot(BuildContext context) {
    if (event != null) {
      return R9Dot(color: color(context, const {}), size: 7);
    }
    return R9Dot(
      color: r9CalendarColor(const {}, allocation!.todo.calendarId, context),
      size: 7,
    );
  }
}

class _AllDayChip extends StatelessWidget {
  const _AllDayChip({required this.event, required this.calendars, this.onTap});

  final CalendaEventAdapter event;
  final Map<int, Calendar> calendars;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color =
        event.color ?? r9CalendarColor(calendars, event.calendarId, context);
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 27,
        padding: const EdgeInsets.symmetric(horizontal: 9),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(R9Size.r2),
          border: Border(left: BorderSide(color: color, width: 3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            R9Dot(color: color, size: 6),
            const SizedBox(width: 6),
            Text(
              event.title,
              style: R9Type.meta.copyWith(
                fontSize: 11.5,
                color: context.r9.ink2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
