import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/local/database/app_database.dart';
import '../../../domain/providers/action_projection_provider.dart';
import '../../../domain/providers/task_allocations_provider.dart';
import '../../../domain/providers/todos_provider.dart';
import '../../../domain/providers/todos_ui_prefs_provider.dart';
import '../../../domain/records/todo_occurrence.dart';
import '../../../domain/models/calendar_event_adapter.dart';
import '../../../l10n/r9_strings.dart';
import '../data.dart';
import '../format.dart';
import '../primitives.dart';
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

    return projection.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => Center(
        child: R9EmptyState(
          title: r9s.todayLoadError,
          body: r9s.localDataError(error),
          action: R9Button(
            label: r9s.retry,
            onPressed: () => ref.invalidate(actionProjectionProvider),
          ),
        ),
      ),
      data: (data) {
        final due = data.dueTodayTodos
            .where((todo) => !hidden.contains(todo.calendarId))
            .toList();
        final overdue = data.overdueTodos
            .where((todo) => !hidden.contains(todo.calendarId))
            .toList();
        final missed = data.missedTaskInstances
            .where((item) => !hidden.contains(item.todo.calendarId))
            .toList();
        final done =
            [
              ...data.completedTodayTodos,
              ...data.completedTodayTaskInstances,
            ].where((item) {
              final todo = item is Todo
                  ? item
                  : (item as ProjectedTaskInstance).todo;
              return !hidden.contains(todo.calendarId);
            }).toList();
        final events = data.events
            .where((event) => !hidden.contains(event.calendarId))
            .toList();
        final allocations = data.allocations
            .where((item) => !hidden.contains(item.todo.calendarId))
            .toList();

        final body = context.r9Desktop
            ? _desktop(
                context,
                ref,
                today: today,
                workspace: workspace,
                due: due,
                overdue: overdue,
                missed: missed,
                done: done,
                events: events,
                allocations: allocations,
                calendars: calendars,
              )
            : _mobile(
                context,
                ref,
                today: today,
                workspace: workspace,
                due: due,
                overdue: overdue,
                missed: missed,
                done: done,
                events: events,
                allocations: allocations,
                calendars: calendars,
              );
        return Column(
          children: [
            Expanded(child: body),
            _composer(context, ref),
          ],
        );
      },
    );
  }

  Widget _composer(BuildContext context, WidgetRef ref) => R9ComposerBar(
    origin: 'today',
    onTap: () => ref
        .read(r9WorkspaceProvider.notifier)
        .openComposer(R9ComposerRequest(date: r9Day(DateTime.now()))),
  );

  Widget _desktop(
    BuildContext context,
    WidgetRef ref, {
    required DateTime today,
    required R9Workspace workspace,
    required List<Todo> due,
    required List<Todo> overdue,
    required List<ProjectedTaskInstance> missed,
    required List<Object> done,
    required List<CalendaEventAdapter> events,
    required List<TaskAllocationCalendarItem> allocations,
    required Map<int, Calendar> calendars,
  }) {
    final left = Container(
      width: (MediaQuery.sizeOf(context).width * 0.29).clamp(360.0, 440.0),
      decoration: BoxDecoration(
        border: Border(right: BorderSide(color: context.r9.line)),
      ),
      child: _taskColumn(
        context,
        ref,
        today: today,
        workspace: workspace,
        due: due,
        overdue: overdue,
        missed: missed,
        done: done,
        calendars: calendars,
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
    required List<Object> done,
    required List<CalendaEventAdapter> events,
    required List<TaskAllocationCalendarItem> allocations,
    required Map<int, Calendar> calendars,
  }) {
    final ds = context.r9;
    final now = ref.watch(r9ClockProvider);
    final showDone =
        workspace.showDone &&
        !(ref.watch(hideCompletedProvider).valueOrNull ?? false);
    final projection = ref.watch(actionProjectionProvider).valueOrNull;
    final instances =
        (projection?.todayTaskInstances ?? const <ProjectedTaskInstance>[])
            .toList();
    final allDay = events.where((event) => event.isAllDay).toList();
    final items = <_AgendaEntry>[
      for (final event in events)
        if (!event.isAllDay) _AgendaEntry.event(event),
      for (final item in allocations) _AgendaEntry.allocation(item),
      for (final todo in due)
        if (r9TodoHasTime(todo)) _AgendaEntry.due(todo),
    ]..sort((a, b) => a.start.compareTo(b.start));
    final nowMin = r9Minutes(now);
    final current = items.where((entry) => entry.contains(nowMin)).firstOrNull;
    final next = items.where((entry) => entry.startMin > nowMin).firstOrNull;

    Widget section(
      String key,
      String label,
      int count,
      List<Widget> rows, {
      bool openByDefault = false,
      int closedCap = 3,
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
            onTap: () =>
                ref.read(r9WorkspaceProvider.notifier).toggleGroup('m:$key'),
          ),
          ...visible,
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 18, bottom: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                r9Md(today),
                style: R9Type.pageDate.copyWith(fontSize: 26, color: ds.ink),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Text(
                  r9WeekdayShort(today),
                  style: R9Type.pageContext.copyWith(color: ds.muted),
                ),
              ),
              const Spacer(),
              R9IconButton(
                icon: Icons.search,
                iconSize: 18,
                onPressed: () => ref
                    .read(r9WorkspaceProvider.notifier)
                    .openOverlay(R9Overlay.search),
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
          )
        else
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: ds.surface,
              border: Border.all(color: ds.line),
              borderRadius: BorderRadius.circular(R9Size.r5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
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
        section('due', r9s.dueToday, due.length + instances.length, [
          ...instances.map(
            (item) => _instanceRow(context, ref, today, item, calendars),
          ),
          ...due.map(
            (todo) => R9TodoRow(
              todo: todo,
              today: today,
              calendars: calendars,
              compact: true,
              onToggle: () => _toggle(ref, todo, null),
              onOpen: () =>
                  ref.read(r9WorkspaceProvider.notifier).openTodo(todo.id),
              onArrange: () => showArrangeSheet(context, ref, todo: todo),
            ),
          ),
        ]),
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
                    missedLabel: true,
                  ),
                )
                .toList(),
          ),
        if (overdue.isNotEmpty)
          section(
            'overdue',
            r9s.overdue,
            overdue.length,
            overdue
                .map(
                  (todo) => R9TodoRow(
                    todo: todo,
                    today: today,
                    calendars: calendars,
                    compact: true,
                    extraMeta: r9s.overdueDays(
                      r9OverdueDays(todo.dueDate!, today),
                    ),
                    onToggle: () => _toggle(ref, todo, null),
                    onOpen: () => ref
                        .read(r9WorkspaceProvider.notifier)
                        .openTodo(todo.id),
                    onArrange: () => showArrangeSheet(context, ref, todo: todo),
                  ),
                )
                .toList(),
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
        const SizedBox(height: 12),
        if (items.isEmpty && allDay.isEmpty)
          R9EmptyState(
            title: r9s.nothingPlanned,
            body: r9s.todayEmptyBody,
            compact: true,
          )
        else
          ..._timeline(context, ref, today, items, nowMin, now, calendars),
        if (showDone && done.isNotEmpty)
          section(
            'done',
            r9s.completed,
            done.length,
            done
                .map((item) => _doneRow(context, ref, today, item, calendars))
                .toList(),
            closedCap: 0,
          ),
        const SizedBox(height: 14),
        _unplannedDoor(context, ref),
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
    required List<Object> done,
    required Map<int, Calendar> calendars,
  }) {
    final now = ref.watch(r9ClockProvider);
    final showDone =
        workspace.showDone &&
        !(ref.watch(hideCompletedProvider).valueOrNull ?? false);
    final dueCount =
        due.length +
        (ref
                .watch(actionProjectionProvider)
                .valueOrNull
                ?.todayTaskInstances
                .length ??
            0);
    final dueOpen = workspace.groupOpen('today:due', fallback: false);
    final dueRows = _todayDueRows(context, ref, today, due, calendars);
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 22),
      children: [
        _pageHead(context, today, now, dueCount, overdue.length),
        const SizedBox(height: 4),
        R9GroupHeader(
          label: r9s.dueToday,
          count:
              due.length +
              (ref
                      .watch(actionProjectionProvider)
                      .valueOrNull
                      ?.todayTaskInstances
                      .length ??
                  0),
          open: dueOpen,
          onTap: () =>
              ref.read(r9WorkspaceProvider.notifier).toggleGroup('today:due'),
          hiddenCount: (dueCount - 3).clamp(0, dueCount),
        ),
        if (dueRows.isEmpty)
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
                .take(workspace.groupOpen('today:missed', fallback: false)
                    ? missed.length
                    : 3)
                .map(
                  (item) => _instanceRow(
                    context,
                    ref,
                    today,
                    item,
                    calendars,
                    missedLabel: true,
                  ),
                )
                .toList(),
          ),
        if (overdue.isNotEmpty)
          ..._group(
            context,
            ref,
            key: 'today:overdue',
            label: r9s.overdue,
            count: overdue.length,
            workspace: workspace,
            children: overdue
                .take(workspace.groupOpen('today:overdue', fallback: false)
                    ? overdue.length
                    : 3)
                .map(
                  (todo) => R9TodoRow(
                    todo: todo,
                    today: today,
                    calendars: calendars,
                    extraMeta: r9s.overdueDays(
                      r9OverdueDays(todo.dueDate!, today),
                    ),
                    onToggle: () => _toggle(ref, todo, null),
                    onOpen: () => ref
                        .read(r9WorkspaceProvider.notifier)
                        .openTodo(todo.id),
                    onArrange: () => showArrangeSheet(context, ref, todo: todo),
                    onDelete: () => _delete(context, ref, todo),
                  ),
                )
                .toList(),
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
  ) {
    final projection = ref.watch(actionProjectionProvider).valueOrNull;
    final instances =
        projection?.todayTaskInstances ?? const <ProjectedTaskInstance>[];
    final hidden = ref.watch(r9HiddenCalendarsProvider);
    return [
      ...instances
          .where((item) => !hidden.contains(item.todo.calendarId))
          .map((item) => _instanceRow(context, ref, today, item, calendars)),
      ...due.map(
        (todo) => R9TodoRow(
          todo: todo,
          today: today,
          calendars: calendars,
          onToggle: () => _toggle(ref, todo, null),
          onOpen: () =>
              ref.read(r9WorkspaceProvider.notifier).openTodo(todo.id),
          onArrange: () => showArrangeSheet(context, ref, todo: todo),
          onDelete: () => _delete(context, ref, todo),
        ),
      ),
    ];
  }

  Widget _instanceRow(
    BuildContext context,
    WidgetRef ref,
    DateTime today,
    ProjectedTaskInstance item,
    Map<int, Calendar> calendars, {
    bool missedLabel = false,
  }) {
    final occurrence = item.occurrence;
    final day = r9OccurrenceTime(occurrence);
    final missedText = missedLabel && day != null
        ? r9s.missedOn(r9RelativeDay(day, today))
        : null;
    return R9TodoRow(
      todo: item.todo,
      today: today,
      calendars: calendars,
      occurrenceId: item.occurrenceId,
      done: item.isCompleted,
      extraMeta: missedText,
      onToggle: () => _toggle(ref, item.todo, item.occurrenceId),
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
      onDelete: () => _delete(context, ref, item.todo),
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
        done: true,
        onToggle: () => _toggle(ref, item.todo, item.occurrenceId),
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
      onToggle: () => _toggle(ref, todo, null),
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
    final projection = ref.watch(actionProjectionProvider).valueOrNull;
    final count = projection?.unplannedCount ?? 0;
    return InkWell(
      onTap: () {
        ref.read(r9WorkspaceProvider.notifier)
          ..setView(R9View.todo)
          ..setTodoMode(R9TodoMode.unscheduled);
      },
      borderRadius: BorderRadius.circular(R9Size.r4),
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(horizontal: 11),
        decoration: BoxDecoration(
          border: Border.all(color: ds.line),
          borderRadius: BorderRadius.circular(R9Size.r4),
        ),
        child: Row(
          children: [
            Icon(Icons.layers_outlined, size: 13, color: ds.faint),
            const SizedBox(width: 8),
            Text(
              r9s.unplannedDoor(count),
              style: R9Type.body.copyWith(fontSize: 12, color: ds.muted),
            ),
            const Spacer(),
            Text(
              r9s.pickOneForToday,
              style: R9Type.button.copyWith(
                color: ds.ink2,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 4),
            Icon(Icons.arrow_forward, size: 12, color: ds.ink2),
          ],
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
    required List<Todo> due,
    required Map<int, Calendar> calendars,
  }) {
    final now = ref.watch(r9ClockProvider);
    final nowMin = r9Minutes(now);
    final allDay = events.where((event) => event.isAllDay).toList();
    final items = <_AgendaEntry>[
      for (final event in events)
        if (!event.isAllDay) _AgendaEntry.event(event),
      for (final item in allocations) _AgendaEntry.allocation(item),
      for (final todo in due)
        if (r9TodoHasTime(todo)) _AgendaEntry.due(todo),
    ]..sort((a, b) => a.start.compareTo(b.start));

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
          R9EmptyState(
            title: r9s.nothingPlanned,
            body: r9s.todayEmptyBodyWide,
          ),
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
              Expanded(child: entry.block(context, ref, today, calendars)),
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
    final time = '${r9MinClock(entry.startMin)}–${r9MinClock(entry.endMin)}';
    final calName = r9CalendarName(calendars, entry.calendarId);
    final kicker = running ? r9s.running : r9s.next;
    return R9NowCard(
      kicker:
          '$kicker · $time${entry.isAllocation ? r9s.planSuffix : ''}',
      title: title,
      meta: '$calName · ${r9s.nowAt(r9Clock(now))}',
      color: entry.color(context, calendars),
      onTap: () => entry.open(ref),
    );
  }

  void _toggle(WidgetRef ref, Todo todo, String? occurrenceId) {
    final done = r9TodoDone(todo);
    ref.read(toggleTodoProvider)(
      id: todo.id,
      isCompleted: !done,
      occurrenceId: occurrenceId,
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, Todo todo) async {
    await ref.read(deleteTodoProvider)(todo.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(r9s.movedToTrash(todo.summary)),
        action: SnackBarAction(
          label: r9s.undo,
          onPressed: () => ref.read(restoreTodoProvider)(todo.id),
        ),
      ),
    );
  }
}

class _AgendaEntry {
  _AgendaEntry.event(this.event) : allocation = null, dueTodo = null;

  _AgendaEntry.allocation(this.allocation) : event = null, dueTodo = null;

  _AgendaEntry.due(this.dueTodo) : event = null, allocation = null;

  final CalendaEventAdapter? event;
  final TaskAllocationCalendarItem? allocation;
  final Todo? dueTodo;

  bool get isAllocation => allocation != null;

  DateTime get start {
    if (event != null) return event!.start;
    if (allocation != null) return allocation!.allocation.startAt.toLocal();
    return dueTodo!.dueDate!;
  }

  DateTime get end {
    if (event != null) return event!.end;
    if (allocation != null) return allocation!.allocation.endAt.toLocal();
    return dueTodo!.dueDate!.add(const Duration(minutes: 30));
  }

  int get startMin => r9Minutes(start);
  int get endMin => r9Minutes(end) <= startMin ? 1440 : r9Minutes(end);

  int? get calendarId =>
      event?.calendarId ?? allocation?.todo.calendarId ?? dueTodo?.calendarId;

  bool contains(int minute) => minute >= startMin && minute < endMin;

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
      workspace.openTodo(dueTodo!.id);
    }
  }

  Widget block(
    BuildContext context,
    WidgetRef ref,
    DateTime today,
    Map<int, Calendar> calendars,
  ) {
    if (event != null) {
      return R9EventBlock(
        event: event!,
        calendars: calendars,
        onTap: () => open(ref),
      );
    }
    if (allocation != null) {
      return R9AllocationBlock(
        item: allocation!,
        calendars: calendars,
        onTap: () => open(ref),
      );
    }
    return R9DueRow(todo: dueTodo!, today: today, onTap: () => open(ref));
  }

  Widget dot(BuildContext context) {
    if (event != null) {
      return R9Dot(color: color(context, const {}), size: 7);
    }
    if (allocation != null) {
      return R9Dot(
        color: r9CalendarColor(const {}, allocation!.todo.calendarId, context),
        size: 7,
      );
    }
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(
        color: context.r9.warn,
        borderRadius: BorderRadius.circular(2),
      ),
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
