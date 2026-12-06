import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/local/database/app_database.dart';
import '../../../domain/providers/todos_provider.dart';
import '../../../l10n/r9_calendar_strings.dart';
import '../data.dart';
import '../format.dart';
import '../primitives.dart';
import '../tokens.dart';
import 'sheets.dart';

/// The Calendar's 待安排 rail: every to-do without planned time, grouped the
/// way the prototype groups it, searchable, and each row can be dragged onto
/// the time grid or scheduled with the ＋ button.
///
/// Membership comes from [unplannedTodosProvider] — "no effective planned
/// execution", not "no due date" — so a canceled allocation releases its to-do
/// back here.
class R9PlanningPanel extends ConsumerStatefulWidget {
  const R9PlanningPanel({
    super.key,
    required this.today,
    required this.strings,
    required this.onClose,
    required this.onOpenTodo,
    this.width = 263,
  });

  final DateTime today;
  final R9CalendarStrings strings;
  final VoidCallback onClose;
  final void Function(Todo todo) onOpenTodo;
  final double width;

  @override
  ConsumerState<R9PlanningPanel> createState() => _R9PlanningPanelState();
}

class _R9PlanningPanelState extends ConsumerState<R9PlanningPanel> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    final s = widget.strings;
    final calendars = ref.watch(r9CalendarsProvider);
    final all = ref.watch(unplannedTodosProvider).valueOrNull ?? const <Todo>[];
    final hidden = ref.watch(r9HiddenCalendarsProvider);

    final visible = all
        .where((todo) => !hidden.contains(todo.calendarId))
        .where((todo) {
          final q = _query.text.trim().toLowerCase();
          return q.isEmpty || todo.summary.toLowerCase().contains(q);
        })
        .toList();

    final groups = <String, List<Todo>>{
      s.planningGroupOverdue: [],
      s.planningGroupToday: [],
      s.planningGroupSeries: [],
      s.planningGroupLater: [],
      s.planningGroupNone: [],
    };
    for (final todo in visible) {
      groups[_groupOf(todo, s)]!.add(todo);
    }
    for (final list in groups.values) {
      list.sort((a, b) => b.priority.compareTo(a.priority));
    }

    return Container(
      width: widget.width,
      decoration: BoxDecoration(
        color: ds.surface,
        border: Border(left: BorderSide(color: ds.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 15, 8, 9),
            child: Row(
              children: [
                Text(
                  s.planning,
                  style: R9Type.rowTitle.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: ds.ink,
                  ),
                ),
                const Spacer(),
                Text(
                  '${visible.length}',
                  style: R9Type.meta.copyWith(
                    fontSize: 11,
                    color: ds.muted,
                  ),
                ),
                const SizedBox(width: 4),
                R9IconButton(
                  icon: Icons.close,
                  iconSize: 12,
                  tooltip: s.planningClose,
                  onPressed: widget.onClose,
                ),
              ],
            ),
          ),
          Container(height: 1, color: ds.lineSoft),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            child: Container(
              height: 34,
              padding: const EdgeInsets.symmetric(horizontal: 9),
              decoration: BoxDecoration(
                color: ds.surface,
                border: Border.all(color: ds.line),
                borderRadius: BorderRadius.circular(R9Size.r4),
              ),
              child: Row(
                children: [
                  Icon(Icons.search, size: 12, color: ds.faint),
                  const SizedBox(width: 7),
                  Expanded(
                    child: TextField(
                      controller: _query,
                      onChanged: (_) => setState(() {}),
                      style: R9Type.body.copyWith(fontSize: 12, color: ds.ink),
                      decoration: InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        hintText: s.planningSearchHint,
                        hintStyle: R9Type.body.copyWith(
                          fontSize: 12,
                          color: ds.faint,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: visible.isEmpty
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(14, 18, 14, 0),
                    child: Text(
                      _query.text.trim().isEmpty
                          ? s.planningEmptyAll
                          : s.planningEmptyQuery(_query.text.trim()),
                      style: R9Type.meta.copyWith(
                        fontSize: 11.5,
                        height: 1.6,
                        color: ds.muted,
                      ),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(10, 0, 10, 16),
                    children: [
                      for (final entry in groups.entries)
                        if (entry.value.isNotEmpty) ...[
                          Padding(
                            padding: const EdgeInsets.fromLTRB(8, 12, 8, 5),
                            child: Text(
                              entry.key,
                              style: R9Type.micro.copyWith(
                                fontSize: 10,
                                letterSpacing: 1.2,
                                fontWeight: FontWeight.w600,
                                color: ds.muted,
                              ),
                            ),
                          ),
                          for (final todo in entry.value)
                            _PlanRow(
                              key: ValueKey('plan-${todo.id}'),
                              todo: todo,
                              today: widget.today,
                              calendars: calendars,
                              strings: s,
                              onOpen: () => widget.onOpenTodo(todo),
                              onArrange: () => showArrangeSheet(
                                context,
                                ref,
                                todo: todo,
                                date: widget.today,
                              ),
                            ),
                        ],
                      Padding(
                        padding: const EdgeInsets.fromLTRB(8, 14, 8, 0),
                        child: Text(
                          s.planningNote,
                          style: R9Type.micro.copyWith(
                            fontSize: 11,
                            height: 1.6,
                            color: ds.muted,
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  /// Prototype `DS.planGroup` (U193), in this exact order: an overdue row is
  /// overdue whether or not it repeats, a series that is due today is due
  /// today, and only then does a series become 重复系列. Every unscheduled
  /// object lands in exactly one group, and the header count equals the rows.
  String _groupOf(Todo todo, R9CalendarStrings s) {
    if (r9TodoOverdue(todo, widget.today)) return s.planningGroupOverdue;
    final due = todo.dueDate;
    if (due != null && r9SameDay(due, widget.today) && !r9TodoDone(todo)) {
      return s.planningGroupToday;
    }
    if (r9TodoRecurring(todo)) return s.planningGroupSeries;
    if (due == null) return s.planningGroupNone;
    if (r9Day(due).isAfter(widget.today)) return s.planningGroupLater;
    return s.planningGroupNone;
  }
}

class _PlanRow extends StatelessWidget {
  const _PlanRow({
    super.key,
    required this.todo,
    required this.today,
    required this.calendars,
    required this.strings,
    required this.onOpen,
    required this.onArrange,
  });

  final Todo todo;
  final DateTime today;
  final Map<int, Calendar> calendars;
  final R9CalendarStrings strings;
  final VoidCallback onOpen;
  final VoidCallback onArrange;

  @override
  Widget build(BuildContext context) {
    final color = r9CalendarColor(calendars, todo.calendarId, context);
    return Draggable<Todo>(
      data: todo,
      dragAnchorStrategy: pointerDragAnchorStrategy,
      feedback: _PlanDragFeedback(todo: todo, color: color),
      childWhenDragging: Opacity(opacity: 0.35, child: _row(context, color)),
      child: _row(context, color),
    );
  }

  Widget _row(BuildContext context, Color color) {
    final ds = context.r9;
    final due = todo.dueDate;
    final overdue = r9TodoOverdue(todo, today);
    final meta = [
      r9CalendarName(calendars, todo.calendarId),
      if (r9TodoRecurring(todo))
        r9RepeatLabel(todo.rrule ?? todo.recurrenceRule)
      else if (due != null)
        overdue
            ? strings.overdueDays(r9OverdueDays(due, today))
            : r9MdShort(due),
    ].join(' · ');

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(R9Size.r3),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(7, 8, 4, 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(Icons.drag_indicator, size: 11, color: ds.faint),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${todo.priority == 3 ? '! ' : ''}${todo.summary}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: R9Type.meta.copyWith(
                        fontSize: 12.5,
                        height: 1.35,
                        fontWeight: FontWeight.w500,
                        color: ds.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Container(
                          width: 5,
                          height: 5,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            meta,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: R9Type.micro.copyWith(
                              fontSize: 10.5,
                              color: overdue ? ds.danger : ds.muted,
                              fontWeight: overdue
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              R9IconButton(
                icon: Icons.add,
                iconSize: 13,
                tooltip: strings.planningArrange(todo.summary),
                onPressed: onArrange,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The card that follows the pointer while a planning row is dragged onto a
/// calendar slot. It names the to-do only — the drop still resolves the date,
/// duration and occurrence.
class _PlanDragFeedback extends StatelessWidget {
  const _PlanDragFeedback({required this.todo, required this.color});

  final Todo todo;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return Material(
      color: Colors.transparent,
      child: Container(
        width: 240,
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
        decoration: BoxDecoration(
          color: ds.surface,
          border: Border.all(color: ds.line),
          borderRadius: BorderRadius.circular(R9Size.r4),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.14),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                todo.summary,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: R9Type.meta.copyWith(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: ds.ink,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Phone counterpart of the rail: `mobile.js mobilePlanSheet()` opens the same
/// unscheduled list in a sheet, searchable and grouped, and each row schedules
/// through the real arrange sheet. The rail itself is desktop furniture, so the
/// phone entry must not switch to Week and hope the rail appears.
Future<void> showR9PlanningSheet(
  BuildContext context,
  WidgetRef ref, {
  required DateTime today,
  required R9CalendarStrings strings,
}) {
  return showR9Sheet<void>(
    context,
    desktopDialog: true,
    builder: (sheetContext) => _PlanningSheetBody(today: today, strings: strings),
  );
}

class _PlanningSheetBody extends ConsumerStatefulWidget {
  const _PlanningSheetBody({required this.today, required this.strings});

  final DateTime today;
  final R9CalendarStrings strings;

  @override
  ConsumerState<_PlanningSheetBody> createState() => _PlanningSheetBodyState();
}

class _PlanningSheetBodyState extends ConsumerState<_PlanningSheetBody> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    final s = widget.strings;
    final calendars = ref.watch(r9CalendarsProvider);
    final hidden = ref.watch(r9HiddenCalendarsProvider);
    final all = (ref.watch(unplannedTodosProvider).valueOrNull ?? const <Todo>[])
        .where((todo) => !hidden.contains(todo.calendarId))
        .where((todo) {
          final q = _query.text.trim().toLowerCase();
          return q.isEmpty || todo.summary.toLowerCase().contains(q);
        })
        .toList()
      ..sort((a, b) => b.priority.compareTo(a.priority));

    final groups = <String, List<Todo>>{
      s.planningGroupOverdue: [],
      s.planningGroupToday: [],
      s.planningGroupSeries: [],
      s.planningGroupLater: [],
      s.planningGroupNone: [],
    };
    for (final todo in all) {
      groups[_groupOf(todo, s)]!.add(todo);
    }

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 12, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    s.planning,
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
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Container(
              height: 38,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                border: Border.all(color: ds.line),
                borderRadius: BorderRadius.circular(R9Size.r4),
              ),
              child: Row(
                children: [
                  Icon(Icons.search, size: 13, color: ds.faint),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _query,
                      onChanged: (_) => setState(() {}),
                      style: R9Type.body.copyWith(fontSize: 13, color: ds.ink),
                      decoration: InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        hintText: s.planningSearchHint,
                        hintStyle: R9Type.body.copyWith(
                          fontSize: 13,
                          color: ds.faint,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Flexible(
            child: all.isEmpty
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                    child: Text(
                      _query.text.trim().isEmpty
                          ? s.planningEmptyAll
                          : s.planningEmptyQuery(_query.text.trim()),
                      style: R9Type.meta.copyWith(
                        height: 1.6,
                        color: ds.muted,
                      ),
                    ),
                  )
                : ListView(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
                    children: [
                      for (final entry in groups.entries)
                        if (entry.value.isNotEmpty) ...[
                          Padding(
                            padding: const EdgeInsets.fromLTRB(8, 12, 8, 4),
                            child: Text(
                              entry.key,
                              style: R9Type.micro.copyWith(
                                fontSize: 10,
                                letterSpacing: 1.2,
                                fontWeight: FontWeight.w600,
                                color: ds.muted,
                              ),
                            ),
                          ),
                          for (final todo in entry.value)
                            InkWell(
                              onTap: () => showArrangeSheet(
                                context,
                                ref,
                                todo: todo,
                                date: widget.today,
                              ),
                              borderRadius: BorderRadius.circular(R9Size.r3),
                              child: Container(
                                constraints: const BoxConstraints(
                                  minHeight: 46,
                                ),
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
                                        context,
                                      ),
                                      size: 6,
                                    ),
                                    const SizedBox(width: 9),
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
                                    const SizedBox(width: 8),
                                    Text(
                                      r9CalendarName(calendars, todo.calendarId),
                                      style: R9Type.meta.copyWith(
                                        fontSize: 11,
                                        color: ds.muted,
                                      ),
                                    ),
                                    const SizedBox(width: 2),
                                    Icon(
                                      Icons.chevron_right,
                                      size: 14,
                                      color: ds.faint,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  String _groupOf(Todo todo, R9CalendarStrings s) {
    if (r9TodoOverdue(todo, widget.today)) return s.planningGroupOverdue;
    final due = todo.dueDate;
    if (due != null && r9SameDay(due, widget.today) && !r9TodoDone(todo)) {
      return s.planningGroupToday;
    }
    if (r9TodoRecurring(todo)) return s.planningGroupSeries;
    if (due == null) return s.planningGroupNone;
    if (r9Day(due).isAfter(widget.today)) return s.planningGroupLater;
    return s.planningGroupNone;
  }
}
