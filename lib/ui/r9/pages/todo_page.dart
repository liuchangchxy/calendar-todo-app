import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/local/database/app_database.dart';
import '../../../domain/providers/action_projection_provider.dart';
import '../../../domain/providers/todos_provider.dart';
import '../../../domain/providers/todos_ui_prefs_provider.dart';
import '../../../l10n/r9_strings.dart';
import '../data.dart';
import '../format.dart';
import '../primitives.dart';
import '../state.dart';
import '../tokens.dart';
import '../widgets.dart';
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
    final stateMap = {
      for (final state in instanceStates)
        '${state.todoSyncId}:${state.occurrenceId}': state,
    };

    final active =
        [
          ...pending.valueOrNull ?? const <Todo>[],
          ...unplanned.valueOrNull ?? const <Todo>[],
        ].where((todo) {
          if (!_passFilter(todo, workspace, tagMap)) return false;
          return true;
        }).toList();
    final uniqueActive = {
      for (final todo in active) todo.id: todo,
    }.values.toList();

    final body = switch (workspace.todoMode) {
      R9TodoMode.unscheduled => _unscheduledList(
        context,
        ref,
        today: today,
        todos: (unplanned.valueOrNull ?? const [])
            .where((todo) => _passFilter(todo, workspace, tagMap))
            .toList(),
        calendars: calendars,
      ),
      R9TodoMode.all => _allList(
        context,
        ref,
        today: today,
        todos: uniqueActive,
        completed: (completed.valueOrNull ?? const [])
            .where((todo) => _passFilter(todo, workspace, tagMap))
            .toList(),
        calendars: calendars,
        workspace: workspace,
        stateMap: stateMap,
      ),
      R9TodoMode.due => _dueList(
        context,
        ref,
        today: today,
        browse: browse,
        todos: uniqueActive,
        completed: (completed.valueOrNull ?? const [])
            .where((todo) => _passFilter(todo, workspace, tagMap))
            .toList(),
        calendars: calendars,
        workspace: workspace,
        stateMap: stateMap,
      ),
    };

    final list = ListView(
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
        if (workspace.todoMode != R9TodoMode.unscheduled)
          _rail(context, ref, today, workspace, calendars),
        if (workspace.todoMode == R9TodoMode.due &&
            workspace.calendarFilterId != null)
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
              constraints: const BoxConstraints(maxWidth: 1020),
              child: list,
            ),
          ),
        ),
        R9ComposerBar(
          origin: 'todo',
          onTap: () => ref
              .read(r9WorkspaceProvider.notifier)
              .openComposer(R9ComposerRequest(date: browse)),
        ),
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
        onPressed: () {
          ref.read(r9WorkspaceProvider.notifier)
            ..setView(R9View.todo)
            ..setTodoMode(R9TodoMode.unscheduled);
        },
      ),
    ];
    if (!context.r9Desktop) {
      return Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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
            onPressed: () {
              ref.read(r9WorkspaceProvider.notifier)
                ..setView(R9View.todo)
                ..setTodoMode(R9TodoMode.unscheduled);
            },
          ),
        ],
      ),
    );
  }

  Widget _rail(
    BuildContext context,
    WidgetRef ref,
    DateTime today,
    R9Workspace workspace,
    Map<int, Calendar> calendars,
  ) {
    final ds = context.r9;
    final days = r9RailWindow(workspace.browseDate);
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

    final filtered = workspace.calendarFilterId != null;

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
                onPressed: () {
                  ref.read(r9WorkspaceProvider.notifier).setBrowseDate(today);
                },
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
          // 上一周 · 远跳 · 下一周, all centred.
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
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Text(r9s.filter, style: R9Type.meta.copyWith(color: ds.muted)),
          const SizedBox(width: 8),
          if (calendar != null)
            R9Chip(
              label: calendar.name,
              onRemove: () =>
                  ref.read(r9WorkspaceProvider.notifier).setFilter(),
            ),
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
  }) {
    final withDue = todos.where((todo) => todo.dueDate != null).toList()
      ..sort((a, b) => a.dueDate!.compareTo(b.dueDate!));
    final noDue = todos.where((todo) => todo.dueDate == null).toList()
      ..sort((a, b) => b.priority.compareTo(a.priority));

    if (withDue.isEmpty && noDue.isEmpty) {
      return R9EmptyState(
        title: r9s.allPlannedTitle,
        body: r9s.allPlannedBody,
        action: R9Button(
          label: r9s.createTodo,
          onPressed: () => ref
              .read(r9WorkspaceProvider.notifier)
              .openComposer(R9ComposerRequest(date: today)),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (withDue.isNotEmpty) ...[
          _subHead(context, r9s.dueUnplanned, withDue.length),
          ...withDue.map((todo) => _row(context, ref, todo, today, calendars)),
        ],
        if (noDue.isNotEmpty) ...[
          _subHead(context, r9s.noDueUnplanned, noDue.length),
          ...noDue.map((todo) => _row(context, ref, todo, today, calendars)),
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
  }) {
    final overdue = <Todo>[];
    final dueToday = <Todo>[];
    final series = <Todo>[];
    final later = <Todo>[];
    final none = <Todo>[];
    final showDone =
        workspace.showDone &&
        !(ref.watch(hideCompletedProvider).valueOrNull ?? false);
    final sixThings = ref.watch(sixThingsModeProvider);

    for (final todo in todos) {
      if (r9TodoRecurring(todo)) {
        final occurrence = r9OccurrenceOn(todo, today);
        final state = occurrence == null
            ? null
            : stateMap['${todo.syncId ?? ''}:${occurrence.occurrenceId}'];
        final doneToday = state?.status == 'completed';
        if (occurrence != null && !doneToday) {
          dueToday.add(todo);
        } else {
          series.add(todo);
        }
        continue;
      }
      final due = todo.dueDate;
      if (due == null) {
        none.add(todo);
      } else if (r9SameDay(due, today)) {
        dueToday.add(todo);
      } else if (r9Day(due).isBefore(r9Day(today))) {
        overdue.add(todo);
      } else {
        later.add(todo);
      }
    }
    overdue.sort((a, b) => a.dueDate!.compareTo(b.dueDate!));
    dueToday.sort(
      (a, b) => (a.dueDate ?? a.createdAt).compareTo(b.dueDate ?? b.createdAt),
    );
    later.sort((a, b) => a.dueDate!.compareTo(b.dueDate!));
    none.sort((a, b) => b.priority.compareTo(a.priority));
    series.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

    final children = <Widget>[
      ..._groupSection(
        context,
        ref,
        key: 'todo:overdue',
        label: r9s.overdue,
        todos: overdue,
        count: overdue.length,
        workspace: workspace,
        today: today,
        calendars: calendars,
        stateMap: stateMap,
      ),
      ..._groupSection(
        context,
        ref,
        key: 'todo:today',
        label: r9s.dueToday,
        todos: sixThings ? _sixThingsOrder(dueToday) : dueToday,
        count: dueToday.length,
        workspace: workspace,
        today: today,
        calendars: calendars,
        stateMap: stateMap,
        slotCap: sixThings ? 6 : null,
      ),
      ..._groupSection(
        context,
        ref,
        key: 'todo:series',
        label: r9s.recurringSeries,
        todos: series,
        count: series.length,
        workspace: workspace,
        today: today,
        calendars: calendars,
        stateMap: stateMap,
        neutral: true,
      ),
      ..._groupSection(
        context,
        ref,
        key: 'todo:later',
        label: r9s.later,
        todos: later,
        count: later.length,
        workspace: workspace,
        today: today,
        calendars: calendars,
        stateMap: stateMap,
      ),
      ..._groupSection(
        context,
        ref,
        key: 'todo:none',
        label: r9s.noDue,
        todos: none,
        count: none.length,
        workspace: workspace,
        today: today,
        calendars: calendars,
        stateMap: stateMap,
      ),
      if (showDone && completed.isNotEmpty)
        ..._groupSection(
          context,
          ref,
          key: 'todo:done',
          label: r9s.completed,
          todos: completed,
          count: completed.length,
          workspace: workspace,
          today: today,
          calendars: calendars,
          stateMap: stateMap,
          fallbackOpen: false,
          forceDone: true,
        ),
    ];
    if (children.isEmpty) {
      return R9EmptyState(
        title: r9s.noMatchingTodos,
        body: r9s.noMatchingBody,
        action: R9Button(
          label: r9s.createTodo,
          onPressed: () => ref
              .read(r9WorkspaceProvider.notifier)
              .openComposer(R9ComposerRequest(date: today)),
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
  }) {
    final rows = <Widget>[];
    for (final todo in todos) {
      if (r9TodoRecurring(todo)) {
        final occurrence = r9OccurrenceOn(todo, browse);
        if (occurrence == null) continue;
        final state =
            stateMap['${todo.syncId ?? ''}:${occurrence.occurrenceId}'];
        rows.add(
          R9TodoRow(
            todo: todo,
            today: today,
            calendars: calendars,
            occurrenceId: occurrence.occurrenceId,
            done: state?.status == 'completed',
            onToggle: () => _toggle(ref, todo, occurrence.occurrenceId),
            onOpen: () => ref
                .read(r9WorkspaceProvider.notifier)
                .openTodo(todo.id, occurrence: occurrence.occurrenceId),
            onArrange: () => showArrangeSheet(
              context,
              ref,
              todo: todo,
              occurrenceId: occurrence.occurrenceId,
              date: browse,
            ),
            onDelete: () => _delete(context, ref, todo),
          ),
        );
      } else if (todo.dueDate != null && r9SameDay(todo.dueDate!, browse)) {
        rows.add(_row(context, ref, todo, today, calendars));
      }
    }
    final done = completed
        .where(
          (todo) =>
              todo.completedAt != null && r9SameDay(todo.completedAt!, browse),
        )
        .toList();
    if (rows.isEmpty && done.isEmpty) {
      return R9EmptyState(
        title: r9s.noDueOn(r9Md(browse)),
        body: r9s.noDueOnBody,
        action: R9Button(
          label: r9s.createWithDue(r9MdShort(browse)),
          onPressed: () => ref
              .read(r9WorkspaceProvider.notifier)
              .openComposer(R9ComposerRequest(date: browse)),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ...rows,
        if (done.isNotEmpty) ...[
          const SizedBox(height: 2),
          R9GroupHeader(
            label: r9s.completed,
            count: done.length,
            open: workspace.groupOpen('todo:due:done', fallback: false),
            onTap: () => ref
                .read(r9WorkspaceProvider.notifier)
                .toggleGroup('todo:due:done'),
          ),
          if (workspace.groupOpen('todo:due:done', fallback: false))
            ...done.map(
              (todo) => R9TodoRow(
                todo: todo,
                today: today,
                calendars: calendars,
                done: true,
                onToggle: () => _toggle(ref, todo, null),
                onOpen: () =>
                    ref.read(r9WorkspaceProvider.notifier).openTodo(todo.id),
              ),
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
    required List<Todo> todos,
    required int count,
    required R9Workspace workspace,
    required DateTime today,
    required Map<int, Calendar> calendars,
    required Map<String, TaskInstanceState> stateMap,
    bool fallbackOpen = true,
    bool forceDone = false,
    bool neutral = false,
    int? slotCap,
  }) {
    if (todos.isEmpty) return const [];
    final open = workspace.groupOpen(key, fallback: fallbackOpen);
    final cap = slotCap ?? 3;
    final visible = open ? todos : todos.take(cap).toList();
    return [
      R9GroupHeader(
        label: label,
        count: count,
        open: open,
        hiddenCount: count - cap,
        onTap: () => ref.read(r9WorkspaceProvider.notifier).toggleGroup(key),
      ),
      ...visible.map((todo) {
        if (forceDone) {
          return R9TodoRow(
            todo: todo,
            today: today,
            calendars: calendars,
            done: true,
            onToggle: () => _toggle(ref, todo, null),
            onOpen: () =>
                ref.read(r9WorkspaceProvider.notifier).openTodo(todo.id),
          );
        }
        if (neutral) {
          return R9TodoRow(
            todo: todo,
            today: today,
            calendars: calendars,
            neutral: true,
            extraMeta: r9s.series,
            onOpen: () =>
                ref.read(r9WorkspaceProvider.notifier).openTodo(todo.id),
          );
        }
        String? occurrenceId;
        var done = false;
        if (r9TodoRecurring(todo)) {
          final occurrence = r9OccurrenceOn(
            todo,
            key == 'todo:today' ? today : today,
          );
          occurrenceId = occurrence?.occurrenceId;
          final state = occurrence == null
              ? null
              : stateMap['${todo.syncId ?? ''}:${occurrence.occurrenceId}'];
          done = state?.status == 'completed';
        }
        return R9TodoRow(
          todo: todo,
          today: today,
          calendars: calendars,
          occurrenceId: occurrenceId,
          done: done,
          neutral: occurrenceId == null && r9TodoRecurring(todo),
          onToggle: occurrenceId == null && r9TodoRecurring(todo)
              ? null
              : () => _toggle(ref, todo, occurrenceId),
          onOpen: () => ref
              .read(r9WorkspaceProvider.notifier)
              .openTodo(todo.id, occurrence: occurrenceId),
          onArrange: () => showArrangeSheet(
            context,
            ref,
            todo: todo,
            occurrenceId: occurrenceId,
          ),
          onDelete: () => _delete(context, ref, todo),
        );
      }),
    ];
  }

  Widget _row(
    BuildContext context,
    WidgetRef ref,
    Todo todo,
    DateTime today,
    Map<int, Calendar> calendars,
  ) {
    return R9TodoRow(
      todo: todo,
      today: today,
      calendars: calendars,
      onToggle: () => _toggle(ref, todo, null),
      onOpen: () => ref.read(r9WorkspaceProvider.notifier).openTodo(todo.id),
      onArrange: () => showArrangeSheet(context, ref, todo: todo),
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

  void _toggle(WidgetRef ref, Todo todo, String? occurrenceId) {
    ref.read(toggleTodoProvider)(
      id: todo.id,
      isCompleted: !r9TodoDone(todo),
      occurrenceId: occurrenceId,
    );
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

class _RailDay extends StatelessWidget {  const _RailDay({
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
