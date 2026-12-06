import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/local/database/app_database.dart';
import '../../../domain/providers/action_projection_provider.dart';
import '../../../domain/providers/calendar_view_provider.dart';
import '../../../domain/providers/task_allocations_provider.dart';
import '../../../domain/providers/todos_provider.dart';
import '../../../domain/providers/todos_ui_prefs_provider.dart';
import '../../../l10n/r9_calendar_strings.dart';
import '../../../l10n/r9_strings.dart';
import '../composer_draft.dart';
import '../data.dart';
import '../format.dart';
import '../primitives.dart';
import '../recent_done.dart';
import '../state.dart';
import '../tokens.dart';
import '../widgets.dart';
import 'editors.dart';
import 'planning_panel.dart';
import 'sheets.dart';

class TodoPage extends ConsumerWidget {
  const TodoPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workspace = ref.watch(r9WorkspaceProvider);
    final today = r9Day(ref.watch(r9ClockProvider));
    final browse = workspace.browseDate;
    final pending = ref.watch(pendingTodosProvider);
    final completed = ref.watch(completedTodosProvider);
    final unplanned = ref.watch(unplannedTodosProvider);
    final calendars = ref.watch(r9CalendarsProvider);
    final tagMap = ref.watch(r9TodoTagMapProvider);
    final instanceStates =
        ref.watch(actionTaskInstanceStatesProvider).valueOrNull ??
        const <TaskInstanceState>[];
    final allocations =
        ref.watch(allActiveTaskAllocationsProvider).valueOrNull ??
        const <TaskAllocationCalendarItem>[];
    final recent = ref.watch(r9RecentDoneProvider);

    final stateMap = {
      for (final state in instanceStates)
        '${state.todoSyncId}:${state.occurrenceId}': state,
    };
    final allocationMap = <int, List<TaskAllocationCalendarItem>>{};
    for (final item in allocations) {
      allocationMap.putIfAbsent(item.todo.id, () => []).add(item);
    }

    final allPending = [
      ...pending.valueOrNull ?? const <Todo>[],
      ...unplanned.valueOrNull ?? const <Todo>[],
    ];
    final active = allPending
        .where((todo) => _passFilter(todo, workspace, tagMap))
        .toList();
    final uniqueActive = {for (final todo in active) todo.id: todo}.values
        .toList();
    final completedFiltered = (completed.valueOrNull ?? const [])
        .where((todo) => _passFilter(todo, workspace, tagMap))
        .toList();
    final todoById = <int, Todo>{
      for (final todo in allPending) todo.id: todo,
      for (final todo in completed.valueOrNull ?? const <Todo>[]) todo.id: todo,
    };
    final todoBySync = <String, Todo>{
      for (final todo in todoById.values)
        if (todo.syncId != null && todo.syncId!.isNotEmpty) todo.syncId!: todo,
    };

    final body = switch (workspace.todoMode) {
      R9TodoMode.unscheduled => _unscheduledList(
        context,
        ref,
        today: today,
        todos: (unplanned.valueOrNull ?? const [])
            .where((todo) => _passFilter(todo, workspace, tagMap))
            .toList(),
        calendars: calendars,
        allocationMap: allocationMap,
      ),
      R9TodoMode.all => _allList(
        context,
        ref,
        today: today,
        todos: uniqueActive,
        completed: completedFiltered,
        calendars: calendars,
        workspace: workspace,
        stateMap: stateMap,
        allocationMap: allocationMap,
        recent: recent,
        todoById: todoById,
      ),
      R9TodoMode.due => _dueList(
        context,
        ref,
        today: today,
        browse: browse,
        todos: uniqueActive,
        completed: completedFiltered,
        calendars: calendars,
        workspace: workspace,
        stateMap: stateMap,
        allocationMap: allocationMap,
        recent: recent,
        todoById: todoById,
        instanceStates: instanceStates,
        todoBySync: todoBySync,
      ),
    };

    // The prototype gives each mode its own measure: 820 for All and Due, 760
    // for Unscheduled, 860 on narrow desktop, and a phone keeps the full width.
    final maxWidth = !context.r9Desktop
        ? double.infinity
        : context.r9NarrowDesktop
        ? 860.0
        : (workspace.todoMode == R9TodoMode.unscheduled ? 760.0 : 820.0);

    final list = ListView(
      key: PageStorageKey('todo-${workspace.todoMode.name}'),
      padding: EdgeInsets.fromLTRB(
        context.r9Desktop ? 30 : 16,
        0,
        context.r9Desktop ? 30 : 16,
        26,
      ),
      children: [
        // Prototype order: head (tabs + count + actions) → rail → filter →
        // list. The rail owns the browse date, so it sits under the tabs.
        _head(
          context,
          ref,
          today,
          workspace,
          uniqueActive,
          unscheduledCount: (unplanned.valueOrNull ?? const [])
              .where((todo) => _passFilter(todo, workspace, tagMap))
              .length,
        ),
        // todo.js `todoDesktop` puts the rail under the head in All and Due;
        // mobile.js keeps it for the Due tab only (`.m-rail`), so a phone's
        // All list starts straight at its groups.
        if (context.r9Desktop
            ? workspace.todoMode != R9TodoMode.unscheduled
            : workspace.todoMode == R9TodoMode.due)
          _rail(context, ref, today, workspace, calendars),
        if (workspace.calendarFilterId != null || workspace.tagFilterId != null)
          _filterLine(context, ref, workspace, calendars),
        body,
      ],
    );

    return Column(
      children: [
        Expanded(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: list,
            ),
          ),
        ),
        R9ComposerSlot(origin: R9ComposerOrigin.todo, fallbackDate: browse),
      ],
    );
  }

  Widget _head(
    BuildContext context,
    WidgetRef ref,
    DateTime today,
    R9Workspace workspace,
    List<Todo> active, {
    required int unscheduledCount,
  }) {
    final ds = context.r9;
    final count = workspace.todoMode == R9TodoMode.due
        ? r9s.dueOn(r9Md(workspace.browseDate))
        : r9s.openItems(active.length);
    final tabs = R9Segmented<R9TodoMode>(
      value: workspace.todoMode,
      onChanged: (mode) {
        ref.read(r9WorkspaceProvider.notifier).setTodoMode(mode);
      },
      options: [
        R9SegmentedOption(R9TodoMode.unscheduled, r9s.unplanned),
        R9SegmentedOption(R9TodoMode.all, r9s.allTodos),
        R9SegmentedOption(R9TodoMode.due, r9s.due),
      ],
    );
    final actions = [
      R9IconButton(
        icon: Icons.filter_alt_outlined,
        size: 30,
        iconSize: 15,
        tooltip: r9s.filter,
        onPressed: () => showFilterSheet(context, ref),
      ),
      R9IconButton(
        icon: Icons.check_box_outlined,
        size: 30,
        iconSize: 15,
        tooltip: r9s.toSchedule,
        onPressed: () => _openPlanning(context, ref),
      ),
    ];
    if (!context.r9Desktop) {
      // mobile.js `top('待办', '', search)` puts a page title row above the
      // filter tabs; the desktop workspace already names the page in the nav.
      return Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 36,
              child: Row(
                children: [
                  Text(
                    r9s.todo,
                    style: R9Type.rowTitle.copyWith(
                      fontSize: 21,
                      fontWeight: FontWeight.w600,
                      color: ds.ink,
                    ),
                  ),
                  const Spacer(),
                  R9IconButton(
                    icon: Icons.search,
                    iconSize: 18,
                    tooltip: r9s.search,
                    onPressed: () {
                      ref
                          .read(r9SearchProvider.notifier)
                          .open(R9View.todo);
                      ref
                          .read(r9WorkspaceProvider.notifier)
                          .openOverlay(R9Overlay.search);
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Row(children: [tabs, const Spacer(), ...actions]),
            const SizedBox(height: 4),
            Text(count, style: R9Type.meta.copyWith(color: ds.muted)),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 4),
      child: Row(
        children: [
          tabs,
          const SizedBox(width: 14),
          Text(count, style: R9Type.meta.copyWith(color: ds.muted)),
          const Spacer(),
          R9Button(
            label: r9s.filter,
            small: true,
            icon: Icons.filter_alt_outlined,
            onPressed: () => showFilterSheet(context, ref),
          ),
          const SizedBox(width: 8),
          R9Button(
            label: '${r9s.toSchedule} $unscheduledCount',
            small: true,
            icon: Icons.check_box_outlined,
            onPressed: () => _openPlanning(context, ref),
          ),
        ],
      ),
    );
  }

  void _openPlanning(BuildContext context, WidgetRef ref) {
    // The rail is desktop furniture; a phone gets the prototype's planning
    // sheet (`mobile.js mobilePlanSheet`) instead of a Week view with no rail.
    if (!context.r9Desktop) {
      showR9PlanningSheet(
        context,
        ref,
        today: r9Day(ref.read(r9ClockProvider)),
        strings: R9CalendarStrings.of(context),
      );
      return;
    }
    ref.read(r9WorkspaceProvider.notifier)
      ..setView(R9View.calendar)
      ..setPlanOpen(true);
    ref
        .read(calendarViewModeProvider.notifier)
        .setViewMode(CalendarViewMode.week);
  }

  Widget _rail(
    BuildContext context,
    WidgetRef ref,
    DateTime today,
    R9Workspace workspace,
    Map<int, Calendar> calendars,
  ) {
    final ds = context.r9;
    final length = context.r9Desktop ? 7 : 5;
    final start = workspace.railStart ?? r9AddDays(workspace.browseDate, -1);
    final days = List.generate(length, (index) => r9AddDays(start, index));
    final pending = ref.watch(pendingTodosProvider).valueOrNull ?? const [];
    final hidden = ref.watch(r9HiddenCalendarsProvider);
    int countFor(DateTime day) {
      var count = 0;
      for (final todo in pending) {
        if (hidden.contains(todo.calendarId) || todo.parentId != null) continue;
        if (r9TodoDone(todo) || r9TodoCancelled(todo)) continue;
        if (r9TodoRecurring(todo)) {
          if (r9OccurrenceOn(todo, day) != null) count++;
        } else if (todo.dueDate != null && r9SameDay(todo.dueDate!, day)) {
          count++;
        }
      }
      return count;
    }

    final filtered =
        workspace.calendarFilterId != null || workspace.tagFilterId != null;

    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Rail top: browse date, 回今天, 筛选 — the prototype puts week
          // navigation *under* the day strip, not as chevrons above it.
          Row(
            children: [
              InkWell(
                onTap: () => _pickDate(context, ref, workspace.browseDate),
                borderRadius: BorderRadius.circular(R9Size.r3),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 4,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.calendar_today_outlined,
                        size: 12,
                        color: ds.faint,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        r9Md(workspace.browseDate),
                        style: R9Type.rowTitle.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: ds.ink,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        r9WeekdayShort(workspace.browseDate),
                        style: R9Type.meta.copyWith(color: ds.muted),
                      ),
                      const SizedBox(width: 4),
                      Icon(Icons.expand_more, size: 12, color: ds.faint),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              R9Button(
                label: r9s.backToToday,
                small: true,
                variant: R9ButtonVariant.ghost,
                onPressed: () =>
                    ref.read(r9WorkspaceProvider.notifier).resetRailToToday(),
              ),
              const SizedBox(width: 4),
              R9Button(
                label: filtered ? r9s.filtered : r9s.filter,
                small: true,
                variant: R9ButtonVariant.ghost,
                icon: Icons.filter_alt_outlined,
                onPressed: () => showFilterSheet(context, ref),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final day in days)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: _RailDay(
                      day: day,
                      today: today,
                      selected: r9SameDay(day, workspace.browseDate),
                      count: countFor(day),
                      onTap: () {
                        ref.read(r9WorkspaceProvider.notifier)
                          ..setBrowseDate(day)
                          ..setTodoMode(R9TodoMode.due);
                      },
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          // Week navigation lives below the strip (prototype `.rail-nav`):
          // 上一周 · 远跳 · 下一周, all centred. A phone strip is only five
          // days wide, so the same controls step by a week, not by five days.
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _RailNavButton(
                label: r9s.prevWeek,
                icon: Icons.chevron_left,
                onTap: () => ref
                    .read(r9WorkspaceProvider.notifier)
                    .setBrowseDate(r9AddDays(workspace.browseDate, -7)),
              ),
              const SizedBox(width: 4),
              _RailNavButton(
                label: r9s.jumpToDate,
                onTap: () => _pickDate(context, ref, workspace.browseDate),
              ),
              const SizedBox(width: 4),
              _RailNavButton(
                label: r9s.nextWeek,
                icon: Icons.chevron_right,
                iconAfter: true,
                onTap: () => ref
                    .read(r9WorkspaceProvider.notifier)
                    .setBrowseDate(r9AddDays(workspace.browseDate, 7)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _filterLine(
    BuildContext context,
    WidgetRef ref,
    R9Workspace workspace,
    Map<int, Calendar> calendars,
  ) {
    final ds = context.r9;
    final calendar = workspace.calendarFilterId == null
        ? null
        : calendars[workspace.calendarFilterId];
    final tags = ref.watch(r9TagsProvider);
    Tag? tag;
    for (final candidate in tags) {
      if (candidate.id == workspace.tagFilterId) tag = candidate;
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Text(r9s.filter, style: R9Type.meta.copyWith(color: ds.muted)),
          const SizedBox(width: 8),
          if (calendar != null)
            R9Chip(
              label: calendar.name,
              leading: R9Dot(
                color: r9CalendarColor(calendars, calendar.id, context),
                size: 6,
              ),
              onRemove: () => ref
                  .read(r9WorkspaceProvider.notifier)
                  .setFilter(tagId: workspace.tagFilterId),
            ),
          if (tag != null) ...[
            const SizedBox(width: 6),
            R9Chip(
              label: '# ${tag.name}',
              leading: R9Dot(color: r9ColorFromHex(tag.color), size: 6),
              onRemove: () => ref
                  .read(r9WorkspaceProvider.notifier)
                  .setFilter(calendarId: workspace.calendarFilterId),
            ),
          ],
          const SizedBox(width: 8),
          R9Button(
            label: r9s.clear,
            small: true,
            variant: R9ButtonVariant.ghost,
            onPressed: () =>
                ref.read(r9WorkspaceProvider.notifier).clearFilter(),
          ),
        ],
      ),
    );
  }

  Widget _unscheduledList(
    BuildContext context,
    WidgetRef ref, {
    required DateTime today,
    required List<Todo> todos,
    required Map<int, Calendar> calendars,
    required Map<int, List<TaskAllocationCalendarItem>> allocationMap,
  }) {
    final withDue = todos.where((todo) => todo.dueDate != null).toList()
      ..sort((a, b) {
        final byDate = a.dueDate!.compareTo(b.dueDate!);
        return byDate != 0 ? byDate : b.priority.compareTo(a.priority);
      });
    final noDue = todos.where((todo) => todo.dueDate == null).toList()
      ..sort((a, b) => b.priority.compareTo(a.priority));

    if (withDue.isEmpty && noDue.isEmpty) {
      return R9EmptyState(
        title: r9s.allPlannedTitle,
        body: r9s.allPlannedBody,
        action: R9Button(
          label: r9s.createTodo,
          onPressed: () => openR9Composer(
            ref,
            R9ComposerSeed(
              origin: R9ComposerOrigin.todo,
              date: today,
              fresh: true,
            ),
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (withDue.isNotEmpty) ...[
          _subHead(context, r9s.dueUnplanned, withDue.length),
          ...withDue.map(
            (todo) => _row(
              context,
              ref,
              todo,
              today,
              calendars,
              allocationMap: allocationMap,
            ),
          ),
        ],
        if (noDue.isNotEmpty) ...[
          _subHead(context, r9s.noDueUnplanned, noDue.length),
          ...noDue.map(
            (todo) => _row(
              context,
              ref,
              todo,
              today,
              calendars,
              allocationMap: allocationMap,
            ),
          ),
        ],
      ],
    );
  }

  Widget _subHead(BuildContext context, String label, int count) {
    final ds = context.r9;
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 4),
      child: Row(
        children: [
          Text(
            label,
            style: R9Type.body.copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: ds.ink,
            ),
          ),
          const SizedBox(width: 8),
          Text('$count', style: R9Type.meta.copyWith(color: ds.muted)),
        ],
      ),
    );
  }

  Widget _allList(
    BuildContext context,
    WidgetRef ref, {
    required DateTime today,
    required List<Todo> todos,
    required List<Todo> completed,
    required Map<int, Calendar> calendars,
    required R9Workspace workspace,
    required Map<String, TaskInstanceState> stateMap,
    required Map<int, List<TaskAllocationCalendarItem>> allocationMap,
    required List<R9RecentDone> recent,
    required Map<int, Todo> todoById,
  }) {
    final showDone = !(ref.watch(hideCompletedProvider).valueOrNull ?? false);
    final sixThings = ref.watch(sixThingsModeProvider);

    // §8.4: a row completed from any surface keeps its place for ~5s. A series
    // is never "done" as an object, so only its finished instance is pinned.
    final pinnedIds = {for (final record in recent) record.todoId};
    final liveActive = [
      for (final todo in todos)
        if (!(pinnedIds.contains(todo.id) && !r9TodoRecurring(todo))) todo,
    ];

    final overdue = <Todo>[];
    final dueToday = <Todo>[];
    final series = <Todo>[];
    final later = <Todo>[];
    final none = <Todo>[];
    for (final todo in liveActive) {
      final isDone = _isDoneToday(todo, today, stateMap);
      final isOverdue = _isOverdue(todo, today, stateMap);
      final isToday = _isDueToday(todo, today, stateMap);
      if (r9TodoRecurring(todo)) {
        if (isOverdue && !isToday) {
          overdue.add(todo);
        } else if (isToday && !isDone) {
          dueToday.add(todo);
        } else {
          series.add(todo);
        }
        continue;
      }
      final due = todo.dueDate;
      if (due == null) {
        none.add(todo);
      } else if (isToday) {
        dueToday.add(todo);
      } else if (isOverdue) {
        overdue.add(todo);
      } else if (r9Day(due).isAfter(today)) {
        later.add(todo);
      } else {
        none.add(todo);
      }
    }
    overdue.sort(_sortDue);
    dueToday.sort(_sortDue);
    later.sort(_sortDue);
    none.sort((a, b) => b.priority.compareTo(a.priority));
    series.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

    // Pinned records merge into the group they came from, exactly once.
    final present = <int>{
      ...overdue.map((t) => t.id),
      ...dueToday.map((t) => t.id),
      ...series.map((t) => t.id),
      ...later.map((t) => t.id),
      ...none.map((t) => t.id),
    };
    List<R9RecentDone> pinnedIn(String group) => [
      for (final record in recent)
        if (record.group == group &&
            todoById[record.todoId] != null &&
            !present.contains(record.todoId))
          record,
    ];

    final done = [
      for (final todo in completed)
        if (!pinnedIds.contains(todo.id)) todo,
    ];

    Widget pinnedRow(R9RecentDone record) {
      final todo = todoById[record.todoId]!;
      return R9TodoRow(
        todo: todo,
        today: today,
        calendars: calendars,
        occurrenceId: record.occurrence,
        done: true,
        completedAt: record.surfaceDate,
        showDue: false,
        compact: !context.r9Desktop,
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

    Widget liveRow(Todo todo, String group) {
      final occurrenceId = r9TodoRecurring(todo)
          ? r9OccurrenceOn(todo, today)?.occurrenceId
          : null;
      // U181: a series-level row has no single completion state — it stays
      // neutral and its check asks which instance instead of claiming one.
      final neutral = r9TodoRecurring(todo) && occurrenceId == null;
      final doneState = occurrenceId == null
          ? null
          : stateMap['${todo.syncId ?? ''}:$occurrenceId']?.status ==
                'completed';
      return R9TodoRow(
        todo: todo,
        today: today,
        calendars: calendars,
        occurrenceId: occurrenceId,
        done: neutral ? false : doneState,
        neutral: neutral,
        compact: !context.r9Desktop,
        plannedAt: _plannedAt(
          allocationMap[todo.id],
          occurrenceId: occurrenceId,
          recurring: r9TodoRecurring(todo),
        ),
        onToggle: neutral
            ? () => _completeSeries(context, ref, todo, group: group)
            : () => _toggle(
                context,
                ref,
                todo,
                occurrenceId,
                done: doneState ?? false,
                group: group,
              ),
        onOpen: () => ref
            .read(r9WorkspaceProvider.notifier)
            .openTodo(todo.id, occurrence: occurrenceId),
        onArrange: neutral
            ? () => _arrangeSeries(context, ref, todo, group: group)
            : () => showArrangeSheet(
                context,
                ref,
                todo: todo,
                occurrenceId: occurrenceId,
              ),
        onDelete: () => _delete(context, ref, todo),
      );
    }

    final children = <Widget>[
      ..._groupSection(
        context,
        ref,
        key: 'todo:overdue',
        label: r9s.overdue,
        pinned: pinnedIn('overdue').map(pinnedRow).toList(),
        todos: overdue,
        count: overdue.length + pinnedIn('overdue').length,
        workspace: workspace,
        render: (todo) => liveRow(todo, 'overdue'),
      ),
      ..._groupSection(
        context,
        ref,
        key: 'todo:today',
        label: r9s.dueToday,
        pinned: pinnedIn('today').map(pinnedRow).toList(),
        todos: sixThings ? _sixThingsOrder(dueToday) : dueToday,
        count: dueToday.length + pinnedIn('today').length,
        workspace: workspace,
        render: (todo) => liveRow(todo, 'today'),
        slotCap: sixThings ? 6 : null,
      ),
      ..._groupSection(
        context,
        ref,
        key: 'todo:series',
        label: r9s.recurringSeries,
        pinned: pinnedIn('series').map(pinnedRow).toList(),
        todos: series,
        count: series.length + pinnedIn('series').length,
        workspace: workspace,
        render: (todo) => liveRow(todo, 'series'),
      ),
      ..._groupSection(
        context,
        ref,
        key: 'todo:later',
        label: r9s.later,
        pinned: pinnedIn('later').map(pinnedRow).toList(),
        todos: later,
        count: later.length + pinnedIn('later').length,
        workspace: workspace,
        render: (todo) => liveRow(todo, 'later'),
      ),
      ..._groupSection(
        context,
        ref,
        key: 'todo:none',
        label: r9s.noDue,
        pinned: pinnedIn('none').map(pinnedRow).toList(),
        todos: none,
        count: none.length + pinnedIn('none').length,
        workspace: workspace,
        render: (todo) => liveRow(todo, 'none'),
      ),
      if (showDone && done.isNotEmpty)
        ..._groupSection(
          context,
          ref,
          key: 'todo:done',
          label: r9s.completed,
          pinned: const [],
          todos: done,
          count: done.length,
          workspace: workspace,
          fallbackOpen: false,
          render: (todo) => R9TodoRow(
            todo: todo,
            today: today,
            calendars: calendars,
            done: true,
            compact: !context.r9Desktop,
            completedAt: todo.completedAt,
            showDue: false,
            plannedAt: null,
            onToggle: () => _toggle(context, ref, todo, null, done: true),
            onOpen: () =>
                ref.read(r9WorkspaceProvider.notifier).openTodo(todo.id),
          ),
        ),
    ];
    if (children.isEmpty) {
      return R9EmptyState(
        title: r9s.noMatchingTodos,
        body: r9s.noMatchingBody,
        action: R9Button(
          label: r9s.createTodo,
          onPressed: () => openR9Composer(
            ref,
            R9ComposerSeed(
              origin: R9ComposerOrigin.todo,
              date: today,
              fresh: true,
            ),
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }

  Widget _dueList(
    BuildContext context,
    WidgetRef ref, {
    required DateTime today,
    required DateTime browse,
    required List<Todo> todos,
    required List<Todo> completed,
    required Map<int, Calendar> calendars,
    required R9Workspace workspace,
    required Map<String, TaskInstanceState> stateMap,
    required Map<int, List<TaskAllocationCalendarItem>> allocationMap,
    required List<R9RecentDone> recent,
    required Map<int, Todo> todoById,
    required List<TaskInstanceState> instanceStates,
    required Map<String, Todo> todoBySync,
  }) {
    final rows = <(Todo, String?, bool)>[];
    for (final todo in todos) {
      if (r9TodoRecurring(todo)) {
        final occurrence = r9OccurrenceOn(todo, browse);
        if (occurrence == null) continue;
        final state = stateMap['${todo.syncId ?? ''}:${occurrence.occurrenceId}'];
        if (state?.status == 'completed') continue;
        rows.add((todo, occurrence.occurrenceId, false));
      } else if (todo.dueDate != null && r9SameDay(todo.dueDate!, browse)) {
        rows.add((todo, null, false));
      }
    }
    rows.sort((a, b) {
      final at = _dueClock(a.$1);
      final bt = _dueClock(b.$1);
      return at == bt ? b.$1.priority.compareTo(a.$1.priority) : at.compareTo(bt);
    });

    final pinned = [
      for (final record in recent)
        if (record.surfaceDate != null &&
            r9SameDay(record.surfaceDate!, browse) &&
            todoById[record.todoId] != null)
          record,
    ];
    final pinnedIds = {for (final record in pinned) record.todoId};

    // A finished plain to-do completed on this date, plus a series instance
    // whose completion was stamped on this date.
    final done = <(Todo, String?)>[
      for (final todo in completed)
        if (todo.completedAt != null &&
            r9SameDay(todo.completedAt!, browse) &&
            !pinnedIds.contains(todo.id))
          (todo, null),
      for (final state in instanceStates)
        if (state.status == 'completed' &&
            state.completedAt != null &&
            r9SameDay(state.completedAt!, browse) &&
            todoBySync[state.todoSyncId] != null &&
            !pinnedIds.contains(todoBySync[state.todoSyncId]!.id))
          (todoBySync[state.todoSyncId]!, state.occurrenceId),
    ];

    if (rows.isEmpty && done.isEmpty && pinned.isEmpty) {
      return R9EmptyState(
        title: r9s.noDueOn(r9Md(browse)),
        body: r9s.noDueOnBody,
        action: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            R9Button(
              label: r9s.createWithDue(r9MdShort(browse)),
              onPressed: () => openR9Composer(
                ref,
                R9ComposerSeed(
                  origin: R9ComposerOrigin.todo,
                  date: browse,
                  due: browse,
                  fresh: true,
                ),
              ),
            ),
            const SizedBox(width: 8),
            R9Button(
              label: r9s.createTodo,
              variant: R9ButtonVariant.ghost,
              onPressed: () => openR9Composer(
                ref,
                R9ComposerSeed(
                  origin: R9ComposerOrigin.todo,
                  date: browse,
                  fresh: true,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final groupOpen = workspace.groupOpen('todo:due:done', fallback: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (todo, occurrenceId, _) in rows)
          R9TodoRow(
            todo: todo,
            today: today,
            calendars: calendars,
            occurrenceId: occurrenceId,
            done: false,
            compact: !context.r9Desktop,
            plannedAt: _plannedAt(
              allocationMap[todo.id],
              occurrenceId: occurrenceId,
              recurring: r9TodoRecurring(todo),
            ),
            onToggle: () => _toggle(
              context,
              ref,
              todo,
              occurrenceId,
              done: false,
              group: 'today',
              surface: browse,
            ),
            onOpen: () => ref
                .read(r9WorkspaceProvider.notifier)
                .openTodo(todo.id, occurrence: occurrenceId),
            onArrange: () => showArrangeSheet(
              context,
              ref,
              todo: todo,
              occurrenceId: occurrenceId,
              date: browse,
            ),
            onDelete: () => _delete(context, ref, todo),
          ),
        for (final record in pinned)
          R9TodoRow(
            todo: todoById[record.todoId]!,
            today: today,
            calendars: calendars,
            occurrenceId: record.occurrence,
            done: true,
            completedAt: record.surfaceDate,
            showDue: false,
            compact: !context.r9Desktop,
            onToggle: () => _toggle(
              context,
              ref,
              todoById[record.todoId]!,
              record.occurrence,
              done: true,
              group: record.group,
              surface: browse,
            ),
            onOpen: () => ref
                .read(r9WorkspaceProvider.notifier)
                .openTodo(record.todoId, occurrence: record.occurrence),
          ),
        if (done.isNotEmpty) ...[
          const SizedBox(height: 2),
          R9GroupHeader(
            label: r9s.completed,
            count: done.length,
            open: groupOpen,
            onTap: () => ref
                .read(r9WorkspaceProvider.notifier)
                .toggleGroup('todo:due:done', fallback: false),
          ),
          if (groupOpen)
            for (final (todo, occurrenceId) in done)
              R9TodoRow(
                todo: todo,
                today: today,
                calendars: calendars,
                occurrenceId: occurrenceId,
                done: true,
                showDue: false,
                compact: !context.r9Desktop,
                completedAt: todo.completedAt,
                onToggle: () => _toggle(
                  context,
                  ref,
                  todo,
                  occurrenceId,
                  done: true,
                  group: 'today',
                  surface: browse,
                ),
                onOpen: () => ref
                    .read(r9WorkspaceProvider.notifier)
                    .openTodo(todo.id, occurrence: occurrenceId),
              ),
        ],
      ],
    );
  }

  List<Widget> _groupSection(
    BuildContext context,
    WidgetRef ref, {
    required String key,
    required String label,
    required List<Widget> pinned,
    required List<Todo> todos,
    required int count,
    required R9Workspace workspace,
    required Widget Function(Todo todo) render,
    bool fallbackOpen = true,
    int? slotCap,
  }) {
    if (todos.isEmpty && pinned.isEmpty) return const [];
    final open = workspace.groupOpen(key, fallback: fallbackOpen);
    final cap = slotCap ?? 3;
    // A closed group shows only its header (the prototype renders '' for the
    // body). Six Things keeps its six-row cap while open.
    final visible = open
        ? (slotCap == null ? todos : todos.take(cap).toList())
        : const <Todo>[];
    return [
      R9GroupHeader(
        label: label,
        count: count,
        open: open,
        onTap: () => ref
            .read(r9WorkspaceProvider.notifier)
            .toggleGroup(key, fallback: fallbackOpen),
      ),
      ...pinned,
      ...visible.map(render),
    ];
  }

  Widget _row(
    BuildContext context,
    WidgetRef ref,
    Todo todo,
    DateTime today,
    Map<int, Calendar> calendars, {
    Map<int, List<TaskAllocationCalendarItem>> allocationMap = const {},
  }) {
    return R9TodoRow(
      todo: todo,
      today: today,
      calendars: calendars,
      compact: !context.r9Desktop,
      plannedAt: _plannedAt(
        allocationMap[todo.id],
        recurring: r9TodoRecurring(todo),
      ),
      onToggle: r9TodoRecurring(todo)
          ? () => _completeSeries(context, ref, todo, group: 'none')
          : () => _toggle(context, ref, todo, null, done: r9TodoDone(todo)),
      onOpen: () => ref.read(r9WorkspaceProvider.notifier).openTodo(todo.id),
      onArrange: r9TodoRecurring(todo)
          ? () => _arrangeSeries(context, ref, todo, group: 'none')
          : () => showArrangeSheet(context, ref, todo: todo),
      onDelete: () => _delete(context, ref, todo),
    );
  }

  /// Six Things (Ivy Lee) puts the day's most important work first: priority
  /// descends, then the earliest deadline. The cap itself lives in the group so
  /// the "还有 N 项" fold still reports the real remainder.
  List<Todo> _sixThingsOrder(List<Todo> todos) {
    final ordered = todos.toList()
      ..sort((a, b) {
        final byPriority = b.priority.compareTo(a.priority);
        if (byPriority != 0) return byPriority;
        return (a.dueDate ?? a.createdAt).compareTo(b.dueDate ?? b.createdAt);
      });
    return ordered;
  }

  bool _passFilter(
    Todo todo,
    R9Workspace workspace,
    Map<int, Set<int>> tagMap,
  ) {
    if (workspace.calendarFilterId != null &&
        todo.calendarId != workspace.calendarFilterId) {
      return false;
    }
    if (workspace.tagFilterId != null &&
        !(tagMap[todo.id] ?? const <int>{}).contains(workspace.tagFilterId)) {
      return false;
    }
    return true;
  }

  Future<void> _pickDate(
    BuildContext context,
    WidgetRef ref,
    DateTime initial,
  ) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      locale: Localizations.localeOf(context),
    );
    if (picked != null) {
      ref.read(r9WorkspaceProvider.notifier).setBrowseDate(picked);
    }
  }

  Future<void> _toggle(
    BuildContext context,
    WidgetRef ref,
    Todo todo,
    String? occurrenceId, {
    required bool done,
    String? group,
    DateTime? surface,
  }) async {
    final recent = ref.read(r9RecentDoneProvider.notifier);
    try {
      await ref.read(toggleTodoProvider)(
        id: todo.id,
        isCompleted: !done,
        occurrenceId: occurrenceId,
      );
      if (!done) {
        recent.mark(
          todoId: todo.id,
          occurrence: occurrenceId,
          surfaceDate: r9Day(surface ?? DateTime.now()),
          group: group ?? _groupOf(todo),
        );
      } else {
        recent.drop(todo.id, occurrenceId);
      }
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            done ? r9s.markedIncomplete(todo.summary) : r9s.completedNamed(todo.summary),
          ),
          action: SnackBarAction(
            label: r9s.undo,
            onPressed: () async {
              await ref.read(toggleTodoProvider)(
                id: todo.id,
                isCompleted: done,
                occurrenceId: occurrenceId,
              );
              // A successful Undo removes the in-place row.
              if (done) {
                recent.mark(
                  todoId: todo.id,
                  occurrence: occurrenceId,
                  surfaceDate: r9Day(surface ?? DateTime.now()),
                  group: group ?? _groupOf(todo),
                );
              } else {
                recent.drop(todo.id, occurrenceId);
              }
            },
          ),
        ),
      );
    } catch (error) {
      debugPrint('r9 todo: completion failed: $error');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(r9s.completionFailed)),
        );
      }
    }
  }

  /// A series row has no single completion state: ask which occurrence first.
  Future<void> _completeSeries(
    BuildContext context,
    WidgetRef ref,
    Todo todo, {
    required String group,
  }) async {
    final picked = await showR9OccurrencePicker(context, ref, todo: todo);
    if (picked == null || !context.mounted) return;
    await _toggle(
      context,
      ref,
      todo,
      picked.occurrenceId,
      done: false,
      group: group,
    );
  }

  Future<void> _arrangeSeries(
    BuildContext context,
    WidgetRef ref,
    Todo todo, {
    required String group,
  }) async {
    final picked = await showR9OccurrencePicker(context, ref, todo: todo);
    if (picked == null || !context.mounted) return;
    await showArrangeSheet(
      context,
      ref,
      todo: todo,
      occurrenceId: picked.occurrenceId,
    );
  }

  String _groupOf(Todo todo) {
    if (r9TodoRecurring(todo)) return 'series';
    final due = todo.dueDate;
    if (due == null) return 'none';
    final today = r9Day(DateTime.now());
    if (r9SameDay(due, today)) return 'today';
    if (r9Day(due).isBefore(today)) return 'overdue';
    return 'later';
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    Todo todo,
  ) async {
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

  /// B13: 今天截止 and 已逾期 are mutually exclusive — a same-day timed due that
  /// already passed is overdue for the rest of its day, not both.
  bool _isDueToday(
    Todo todo,
    DateTime today,
    Map<String, TaskInstanceState> stateMap,
  ) {
    if (r9TodoRecurring(todo)) {
      if (r9OccurrenceOn(todo, today) == null) return false;
      if (_isDoneToday(todo, today, stateMap)) return false;
      if (!r9TodoHasTime(todo)) return true;
      final due = todo.dueDate;
      if (due == null) return true;
      return due.hour * 60 + due.minute >= _nowMinutes;
    }
    final due = todo.dueDate;
    if (due == null || !r9SameDay(due, today)) return false;
    if (r9TodoDone(todo) || r9TodoCancelled(todo)) return false;
    if (!r9TodoHasTime(todo)) return true;
    return due.hour * 60 + due.minute >= _nowMinutes;
  }

  /// U129: a series is overdue on the day it has a real instance, judged
  /// against that instance's own clock — never the stored anchor.
  bool _isOverdue(
    Todo todo,
    DateTime today,
    Map<String, TaskInstanceState> stateMap,
  ) {
    if (r9TodoRecurring(todo)) {
      if (r9OccurrenceOn(todo, today) == null) return false;
      if (_isDoneToday(todo, today, stateMap)) return false;
      if (!r9TodoHasTime(todo)) return false;
      final due = todo.dueDate;
      if (due == null) return false;
      return due.hour * 60 + due.minute < _nowMinutes;
    }
    final due = todo.dueDate;
    if (due == null) return false;
    if (r9TodoDone(todo) || r9TodoCancelled(todo)) return false;
    final dueDay = r9Day(due);
    if (dueDay.isAfter(today)) return false;
    if (dueDay.isBefore(today)) return true;
    if (!r9TodoHasTime(todo)) return false; // date-only is due all day
    return due.hour * 60 + due.minute < _nowMinutes;
  }

  bool _isDoneToday(
    Todo todo,
    DateTime today,
    Map<String, TaskInstanceState> stateMap,
  ) {
    if (r9TodoRecurring(todo)) {
      final occurrence = r9OccurrenceOn(todo, today);
      if (occurrence == null) return false;
      return stateMap['${todo.syncId ?? ''}:${occurrence.occurrenceId}']
              ?.status ==
          'completed';
    }
    return r9TodoDone(todo);
  }

  int get _nowMinutes {
    final now = DateTime.now();
    return now.hour * 60 + now.minute;
  }

  String _dueClock(Todo todo) {
    final due = todo.dueDate;
    if (due == null || !r9TodoHasTime(todo)) return '23:59';
    return '${r9Two(due.hour)}:${r9Two(due.minute)}';
  }

  int _sortDue(Todo a, Todo b) {
    final byDate = (a.dueDate ?? a.createdAt).compareTo(b.dueDate ?? b.createdAt);
    return byDate != 0 ? byDate : b.priority.compareTo(a.priority);
  }
}

/// The plan an occurrence is actually placed at, printed as `已安排 3/4 09:00`.
/// An instance shows ITS plan, never the series' first (U82).
DateTime? _plannedAt(
  List<TaskAllocationCalendarItem>? items, {
  String? occurrenceId,
  required bool recurring,
}) {
  if (items == null || items.isEmpty) return null;
  final pool = occurrenceId == null
      ? items
      : items
            .where((item) => item.allocation.occurrenceId == occurrenceId)
            .toList();
  if (pool.isEmpty) return null;
  final ordered = pool.toList()
    ..sort((a, b) => a.allocation.startAt.compareTo(b.allocation.startAt));
  return ordered.first.allocation.startAt.toLocal();
}

/// The small ghost text button under the day strip: `‹ 上一周`, `远跳`,
/// `下一周 ›`. Mirrors the prototype's `.rail-nav button`.
class _RailNavButton extends StatelessWidget {
  const _RailNavButton({
    required this.label,
    required this.onTap,
    this.icon,
    this.iconAfter = false,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final bool iconAfter;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    final text = Text(label, style: R9Type.meta.copyWith(color: ds.muted));
    final glyph = icon == null
        ? null
        : Icon(icon, size: 12, color: ds.muted);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(R9Size.r3),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!iconAfter && glyph != null) ...[glyph, const SizedBox(width: 3)],
            text,
            if (iconAfter && glyph != null) ...[const SizedBox(width: 3), glyph],
          ],
        ),
      ),
    );
  }
}

class _RailDay extends StatelessWidget {
  const _RailDay({
    required this.day,
    required this.today,
    required this.selected,
    required this.count,
    required this.onTap,
  });

  final DateTime day;
  final DateTime today;
  final bool selected;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    final isToday = r9SameDay(day, today);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(R9Size.r4),
      child: AnimatedContainer(
        duration: R9Motion.fast,
        height: 58,
        decoration: BoxDecoration(
          color: selected ? ds.surface : Colors.transparent,
          border: Border.all(color: selected ? ds.line : Colors.transparent),
          borderRadius: BorderRadius.circular(R9Size.r4),
          boxShadow: selected ? R9Shadows.one : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              isToday ? r9s.today : r9WeekdayShort(day),
              style: R9Type.micro.copyWith(color: ds.muted),
            ),
            Text(
              '${day.day}',
              style: R9Type.rowTitle.copyWith(
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
                color: isToday ? ds.primary : ds.ink2,
              ),
            ),
            Container(
              width: 14,
              height: 3,
              margin: const EdgeInsets.only(top: 3),
              decoration: BoxDecoration(
                color: count > 0
                    ? (selected ? ds.primary : ds.ink.withValues(alpha: 0.3))
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
