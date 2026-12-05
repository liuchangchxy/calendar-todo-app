import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:dayspark/core/theme/app_theme.dart';
import 'package:dayspark/core/theme/app_typography.dart';
import 'package:dayspark/core/utils/color_utils.dart';
import 'package:dayspark/core/utils/date_formatters.dart';
import 'package:dayspark/data/local/database/app_database.dart';
import 'package:dayspark/domain/models/calendar_event_adapter.dart';
import 'package:dayspark/domain/providers/action_projection_provider.dart';
import 'package:dayspark/domain/utils/due_semantics.dart';
import 'package:dayspark/domain/providers/events_provider.dart';
import 'package:dayspark/domain/providers/task_allocations_provider.dart';
import 'package:dayspark/domain/providers/todos_provider.dart';
import 'package:dayspark/domain/records/todo_occurrence.dart';
import 'package:dayspark/l10n/app_localizations.dart';
import 'package:dayspark/ui/design/a2.dart';
import 'package:dayspark/ui/design/r9.dart';
import 'package:dayspark/ui/pages/home/day_agenda.dart';
import 'package:dayspark/ui/shell/workspace_scaffold.dart';
import 'package:dayspark/ui/widgets/todo/todo_completion.dart';

/// 今天: the real today, drawn as four time sections and an unplanned shelf.
///
/// It never reads a browsed date — the header is a read-only clock, and the
/// only creation entry is the capture row, which writes a bare Todo.
class A2TodayPage extends ConsumerStatefulWidget {
  const A2TodayPage({
    super.key,
    required this.now,
    required this.onOpenTodo,
    required this.onOpenEvent,
    required this.onToggleTodo,
    required this.onOpenUnplanned,
    required this.onScheduleTodo,
    this.onCompose,
  });

  final DateTime now;
  final void Function(Todo todo, String? occurrenceId) onOpenTodo;
  final ValueChanged<CalendaEventAdapter> onOpenEvent;

  /// Returns whether the write actually happened: dismissing the occurrence
  /// picker is not a completion, and the row must not claim one.
  final Future<bool> Function(Todo todo, String? occurrenceId, bool completed)
  onToggleTodo;
  final VoidCallback onOpenUnplanned;
  final ValueChanged<Todo> onScheduleTodo;

  /// Opens the unified composer (R9.1 §6.1). Today's only creation entry.
  final VoidCallback? onCompose;

  @override
  ConsumerState<A2TodayPage> createState() => _A2TodayPageState();
}

class _A2TodayPageState extends ConsumerState<A2TodayPage> {
  final ScrollController _scroll = ScrollController();
  Timer? _recentTimer;
  bool _upcomingExpanded = false;
  bool _dueExpanded = false;
  bool _overdueExpanded = false;
  bool _completedExpanded = false;
  bool _missedExpanded = false;
  bool _earlierMissedExpanded = false;

  /// The one row that was just completed and can still be undone. It is kept
  /// rendered in its own section for five seconds even after the projection
  /// drops it, so a tick never makes the row jump away from under the finger.
  _RecentCompletion? _recent;
  Timer? _undoTimer;
  final GlobalKey _undoButtonKey = GlobalKey();

  /// The plan that belongs to a deadline row, so the attention list can print
  /// "12/5 15:00 已安排" without turning the deadline into a block.
  final Map<int, DayItem> _planByTodo = {};

  DateTime get _today =>
      DateTime(widget.now.year, widget.now.month, widget.now.day);

  String get _locale => Localizations.localeOf(context).toString();

  /// The phone row is its own type role (15/500, 58 floor), not the desktop
  /// row squeezed into 390px.
  bool get _phone => !isWorkspaceLayout(context);

  /// The prototype prints the Chinese date with air around 月 and 日
  /// ("12 月 2 日"); intl's zh pattern glues them together.
  String get _pageDate {
    if (!_locale.startsWith('zh')) {
      return DateFormat.MMMMd(_locale).format(widget.now);
    }
    return AppLocalizations.of(
      context,
    )!.pageDateSpaced('${widget.now.month}', '${widget.now.day}');
  }

  @override
  void dispose() {
    _recentTimer?.cancel();
    _undoTimer?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  String _keyOf(int todoId, String? occurrenceId) =>
      '$todoId:${occurrenceId ?? ''}';

  bool _recentMatches(int todoId, String? occurrenceId) {
    final recent = _recent;
    if (recent == null) return false;
    return _keyOf(recent.todo.id, recent.occurrenceId) ==
        _keyOf(todoId, occurrenceId);
  }

  /// An occurrence id is `v2:DATE:2026-10-06` / `v2:LOCAL:2026-10-06T12:00:00`;
  /// the undo key reads out the nominal anchor, the same text the row's meta
  /// prints, so "Undo · 2026-10-06" says which occurrence is being rolled back.
  String? _occurrenceLabel(String? occurrenceId) {
    if (occurrenceId == null) return null;
    final match = RegExp(r'^v2:[A-Z]+:(.+)$').firstMatch(occurrenceId);
    final value = match?.group(1);
    if (value == null || value.isEmpty) return null;
    return value.replaceFirst('T', '  ');
  }

  String _undoLabel(
    AppLocalizations l,
    String? occurrenceId, {
    String? displayLabel,
  }) {
    if (occurrenceId == null) return l.undo;
    final label = displayLabel ?? _occurrenceLabel(occurrenceId);
    if (label == null || label.isEmpty) return l.undo;
    return l.undoOccurrence(label);
  }

  Future<void> _toggleItem(DayItem item, _RecentSection section, int index) {
    final todo = item.todo!;
    if (_recentMatches(todo.id, item.occurrenceId)) {
      return _setCompleted(todo, item.occurrenceId, false);
    }
    return _setCompleted(
      todo,
      item.occurrenceId,
      todo.status != 'COMPLETED',
      item: item,
      section: section,
      index: index,
    );
  }

  Future<void> _toggleMissed(ProjectedTaskInstance instance, int index) {
    if (_recentMatches(instance.todo.id, instance.occurrenceId)) {
      return _setCompleted(instance.todo, instance.occurrenceId, false);
    }
    return _setCompleted(
      instance.todo,
      instance.occurrenceId,
      true,
      instance: instance,
      section: _RecentSection.missed,
      index: index,
    );
  }

  /// Every completion goes through the one callback the page was handed, so
  /// the undo action is the same write path (and keeps the occurrence id).
  Future<void> _setCompleted(
    Todo todo,
    String? occurrenceId,
    bool completed, {
    DayItem? item,
    ProjectedTaskInstance? instance,
    _RecentSection? section,
    int index = 0,
  }) async {
    try {
      final changed = await widget.onToggleTodo(todo, occurrenceId, completed);
      if (!changed) return;
    } on Object catch (error) {
      if (mounted) showCompletionError(context, error);
      return;
    }
    if (!mounted) return;
    final l = AppLocalizations.of(context);
    if (l == null) return;
    // R5: completion is one fact every surface shares. Re-read the projection
    // in place instead of waiting for the user to leave and come back.
    _retryProjection();
    if (completed) {
      _startUndo(
        l,
        todo,
        occurrenceId,
        item: item,
        instance: instance,
        section: section ?? _RecentSection.unplanned,
        index: index,
      );
    } else {
      _clearUndo();
    }
    final messenger = ScaffoldMessenger.maybeOf(context);
    // The inline key beside the row is the undo affordance; the message only
    // reports what happened.
    messenger
      ?..clearSnackBars()
      ..showSnackBar(
        SnackBar(content: Text(completed ? l.completed : l.openTask)),
      );
  }

  void _startUndo(
    AppLocalizations l,
    Todo todo,
    String? occurrenceId, {
    DayItem? item,
    ProjectedTaskInstance? instance,
    required _RecentSection section,
    required int index,
  }) {
    _undoTimer?.cancel();
    setState(() {
      _recent = _RecentCompletion(
        todo: todo,
        occurrenceId: occurrenceId,
        label: _undoLabel(
          l,
          occurrenceId,
          displayLabel: instance?.occurrence.displayLabel,
        ),
        section: section,
        index: index,
        completedAt: DateTime.now(),
        item: item,
        instance: instance,
      );
    });
    _undoTimer = Timer(const Duration(seconds: 5), () {
      if (!mounted) return;
      setState(() => _recent = null);
    });
  }

  void _clearUndo() {
    if (_recent == null) return;
    _undoTimer?.cancel();
    setState(() => _recent = null);
  }

  void _openTodo(Todo todo, [String? occurrenceId]) {
    _clearUndo();
    widget.onOpenTodo(todo, occurrenceId);
  }

  void _openEvent(CalendaEventAdapter event) {
    _clearUndo();
    widget.onOpenEvent(event);
  }

  void _scheduleTodo(Todo todo) {
    _clearUndo();
    widget.onScheduleTodo(todo);
  }

  /// Any press outside the undo key closes the window: the key is a one-shot
  /// offer, not a persistent state. The key itself is excluded by hit test,
  /// otherwise the press that should undo would dismiss the button first.
  void _onListPointerDown(PointerDownEvent event) {
    if (_recent == null) return;
    final ctx = _undoButtonKey.currentContext;
    if (ctx != null) {
      final box = ctx.findRenderObject();
      if (box is RenderBox && box.hasSize) {
        final local = box.globalToLocal(event.position);
        if ((Offset.zero & box.size).contains(local)) return;
      }
    }
    _clearUndo();
  }

  Widget _undoAction(_RecentCompletion recent) {
    final ds = context.ds;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        key: _undoButtonKey,
        behavior: HitTestBehavior.opaque,
        onTap: () => _setCompleted(recent.todo, recent.occurrenceId, false),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 44, minHeight: 40),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 132),
              child: Text(
                recent.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: ds.primary,
                  fontFamilyFallback: AppTypography.fallback,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _retryProjection() {
    ref.invalidate(actionProjectionProvider);
    ref.invalidate(pendingTodosProvider);
    ref.invalidate(unplannedTodosProvider);
    ref.invalidate(allActiveTaskAllocationsProvider);
    ref.invalidate(actionDueTodayTodosProvider);
    ref.invalidate(actionOverdueTodosProvider);
    ref.invalidate(actionCompletedTodayTodosProvider);
    ref.invalidate(actionActiveRecurringTodosProvider);
    ref.invalidate(actionAllNotDeletedTodosProvider);
    ref.invalidate(actionTaskInstanceStatesProvider);
    ref.invalidate(eventCandidatesInDateRangeProvider);
    ref.invalidate(taskAllocationsInDateRangeProvider);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final desktop = isWorkspaceLayout(context);
    final data = ref.watch(actionProjectionProvider);
    final unplannedAsync = ref.watch(unplannedTodosProvider);
    final calendars = ref.watch(calendarsProvider).valueOrNull ?? const [];
    final names = {for (final c in calendars) c.id: c.name};
    final colors = {
      for (final c in calendars) c.id: ColorUtils.parseHex(c.color),
    };

    // The head, the clock and the capture row are the page, not the data:
    // they stay put while the projection loads or after it fails.
    final projection = data.valueOrNull;
    final agenda = DayAgenda.build(
      day: _today,
      events: projection?.events ?? const [],
      allocations: projection?.allocations ?? const [],
      dueTodos: projection?.dueTodayTodos ?? const [],
      overdueTodos: projection?.overdueTodos ?? const [],
      instances: projection?.todayTaskInstances ?? const [],
      calendarNames: names,
      calendarColors: colors,
      now: widget.now,
    );
    _planByTodo
      ..clear()
      ..addEntries([
        for (final item in agenda.allocations) MapEntry(item.todoId, item),
      ]);
    final unplanned = unplannedAsync.valueOrNull ?? const <Todo>[];
    final count = projection?.unplannedCount ?? 0;
    if (!desktop) return _mobile(l, data, agenda, unplanned, count);
    // R9.1 §6.1: the composer sits at the bottom of the page on both
    // platforms, not only in the phone chrome. On a window it is the
    // prototype's centred 680px bar; the page body is the two-column
    // decision view under the date head.
    final body = _desktop(l, data, agenda, unplanned, count);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: body),
        A2ComposerBar(
          key: const ValueKey('today-composer-bar-desktop'),
          placeholder: l.composerBarHint,
          onTap: widget.onCompose ?? () {},
          desktop: true,
        ),
      ],
    );
  }

  /// The list slot: a spinner while the first value is on its way, the typed
  /// failure if it never arrives, the list itself once there is data.
  Widget _listSlot(
    AppLocalizations l,
    AsyncValue<ActionProjectionData> data,
    Widget list,
  ) {
    if (data.hasError && !data.hasValue) {
      debugPrint('today: projection error: ${data.error}');
      return _errorState(l);
    }
    if (data.isLoading && !data.hasValue) {
      return const Center(child: CircularProgressIndicator());
    }
    if (data.hasError) {
      // A previous value is still holdable, so the page degrades to the stale
      // list plus a retry strip instead of wiping the day to an error box.
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _retryStrip(l),
          Expanded(child: list),
        ],
      );
    }
    return list;
  }

  Widget _errorState(AppLocalizations l) {
    final ds = context.ds;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              CupertinoIcons.exclamationmark_circle,
              size: 24,
              color: ds.ink3,
            ),
            const SizedBox(height: 8),
            Text(
              l.actionFailedRetry,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: ds.ink2,
                fontFamilyFallback: AppTypography.fallback,
              ),
            ),
            const SizedBox(height: 4),
            TextButton(onPressed: _retryProjection, child: Text(l.retry)),
          ],
        ),
      ),
    );
  }

  Widget _retryStrip(AppLocalizations l) {
    final ds = context.ds;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
      decoration: BoxDecoration(
        color: ds.warnSoft,
        border: Border(bottom: BorderSide(color: ds.lineSoft)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              l.actionFailedRetry,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: ds.ink2,
                fontFamilyFallback: AppTypography.fallback,
              ),
            ),
          ),
          TextButton(onPressed: _retryProjection, child: Text(l.retry)),
        ],
      ),
    );
  }

  // --------------------------------------------------------------- mobile

  Widget _mobile(
    AppLocalizations l,
    AsyncValue<ActionProjectionData> data,
    DayAgenda agenda,
    List<Todo> unplanned,
    int unplannedCount,
  ) {
    final projection = data.valueOrNull;
    // §7.5: Now first, then due today, missed recurring work, overdue and the
    // completed count. The old phone page put a large Unplanned shelf after
    // the time sections, which pushed today's real work below the fold.
    final children = <Widget>[
      _nowCard(l, agenda),
      const SizedBox(height: 8),
      // §7.5: after Now, the phone answers "today's due / missed / overdue"
      // before the full day. A long timeline must not push a deadline below
      // the fold — the same reason the desktop keeps two scroll regions.
      ..._sections(
        l,
        agenda,
        timeColumn: 0,
        projection: projection,
        attentionOnly: true,
        mobile: true,
        includeCompleted: false,
      ),
      if ((_recent?.item?.isTimed == true &&
              _recent?.section == _RecentSection.upcoming) ||
          agenda.timed.isNotEmpty ||
          agenda.instances.isNotEmpty ||
          agenda.dueTodos.any((item) => item.start != null)) ...[
        const SizedBox(height: 8),
        A2GroupHead(label: l.todaySchedule, topBorder: false, mobile: true),
        ..._timelineRows(l, agenda, withNow: false, includeAllDay: true),
      ],
      ..._completedWidgets(l, projection, mobile: true),
      if (unplannedCount > 0) _unplannedWeakEntry(l, unplannedCount),
      const SizedBox(height: 12),
    ];

    return Listener(
      onPointerDown: _onListPointerDown,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _MobileDateHead(
            date: _pageDate,
            weekday: DateFormat.E(_locale).format(widget.now),
            actions: [
              // A phone has no top bar, so search and settings stay here. The
              // clock the head could print would repeat the Now card's clock a
              // few pixels below it, so it is left off. The date is 21px on
              // this line: at 26 the shared row ellipsized "12 月 6 日".
              A2IconAction(
                icon: CupertinoIcons.search,
                tooltip: l.search,
                onPressed: () => context.push('/search'),
              ),
              A2IconAction(
                icon: CupertinoIcons.settings,
                tooltip: l.settings,
                onPressed: () => context.push('/settings'),
              ),
            ],
          ),
          Expanded(
            child: _listSlot(
              l,
              data,
              ListView(
                key: const ValueKey('a2-today-list'),
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                children: children,
              ),
            ),
          ),
          A2ComposerBar(
            key: const ValueKey('today-composer-bar'),
            placeholder: l.composerBarHint,
            onTap: widget.onCompose ?? () {},
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------- desktop

  /// §7.1 as the prototype draws it: one date head across the page, then a
  /// fixed-width attention column and the day's own timeline, each scrolling
  /// on its own. The head is the page's, not the column's: "需要处理" is a zone
  /// label inside the left column, not a replacement for the date.
  Widget _desktop(
    AppLocalizations l,
    AsyncValue<ActionProjectionData> data,
    DayAgenda agenda,
    List<Todo> unplanned,
    int unplannedCount,
  ) {
    final ds = context.ds;
    final projection = data.valueOrNull;
    final dueCount = agenda.attentionDue.length;
    final lateCount = agenda.attentionOverdue.length;

    final attention = <Widget>[
      Padding(
        padding: const EdgeInsets.fromLTRB(2, 0, 2, 0),
        // `.zone`: a 34px line, so the first group head keeps its prototype
        // distance from the date rather than sitting under the label's ink.
        child: SizedBox(
          height: 34,
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              l.todayNeedsAttention,
              style: R9Type.micro.copyWith(color: ds.ink3, letterSpacing: 1.2),
            ),
          ),
        ),
      ),
      ..._sections(
        l,
        agenda,
        timeColumn: 0,
        projection: projection,
        attentionOnly: true,
        mobile: false,
      ),
      if (unplannedCount > 0) _unplannedWeakEntry(l, unplannedCount),
      const SizedBox(height: 12),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final pageWidth = constraints.maxWidth;
        // R9.1 `.today`: clamp(360px, 29vw, 440px). The attention column is
        // proportional on a wide window, not a fixed 388 that only matches one
        // screenshot. The date head lives inside this column, as the prototype
        // draws it, so the counts sit under the date rather than across the page.
        final leftWidth = (pageWidth * 0.29).clamp(360.0, 440.0);
        final compactHead = pageWidth < R9Size.narrowDesktop;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: leftWidth,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _desktopHead(
                    l,
                    dueCount: dueCount,
                    lateCount: lateCount,
                    compact: compactHead,
                  ),
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        border: Border(right: BorderSide(color: ds.line)),
                      ),
                      child: ListView(
                        key: const ValueKey('today-attention-list'),
                        controller: _scroll,
                        padding: const EdgeInsets.fromLTRB(24, 1, 24, 22),
                        children: attention,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _listSlot(l, data, _timelineColumn(l, agenda, projection)),
            ),
          ],
        );
      },
    );
  }

  /// The desktop date head, in the attention column.
  ///
  /// Wide: 24/30/14 padding, 31px date, one baseline row with the clock and
  /// counts right-aligned beside it. 1000–1179: 18/22/10, 26px date, counts on
  /// their own line — the prototype's own breakpoint, so nothing ellipsizes.
  Widget _desktopHead(
    AppLocalizations l, {
    required int dueCount,
    required int lateCount,
    required bool compact,
  }) {
    final ds = context.ds;
    final dateStyle = R9Type.pageDate.copyWith(
      fontSize: compact ? 26 : 31,
      color: ds.ink,
    );
    final sideSize = compact ? 11.0 : 11.5;
    final side = <Widget>[
      Text(
        DateFormatters.formatTime(widget.now),
        style: R9Type.pageContext.copyWith(
          fontSize: sideSize,
          color: ds.ink2,
          fontFeatures: AppTypography.tabular,
        ),
      ),
      if (dueCount > 0) ...[
        const _HeadSep(),
        Text(
          l.todayDueCount(dueCount),
          style: R9Type.pageContext.copyWith(
            fontSize: sideSize,
            color: ds.ink2,
          ),
        ),
      ],
      if (lateCount > 0) ...[
        const _HeadSep(),
        Text(
          l.todayOverdueCount(lateCount),
          style: R9Type.pageContext.copyWith(
            fontSize: sideSize,
            color: ds.danger,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    ];
    final dateGroup = Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(_pageDate, style: dateStyle),
        const SizedBox(width: 12),
        Text(
          DateFormat.E(_locale).format(widget.now),
          style: R9Type.pageContext.copyWith(color: ds.ink3),
        ),
      ],
    );
    if (compact) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            dateGroup,
            const SizedBox(height: 2),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 0,
              runSpacing: 2,
              children: side,
            ),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(30, 24, 30, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // The frozen prototype is Chinese; "December 5 · Friday" at 31px is
          // wider than the 440px column allows. Scale the date group down so
          // English never overflows the head, and keep the counts right-aligned.
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: dateGroup,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: Wrap(
                alignment: WrapAlignment.end,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 0,
                runSpacing: 2,
                children: side,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// §7.5: the phone's first block. The prototype's Now card is a paper card
  /// with a 3px accent edge, a small caps 「现在」 line with the clock, the
  /// title at 16/600, and the range plus calendar at 11.5 muted. When nothing
  /// is running it says so in the same card instead of collapsing, because an
  /// empty day is still a day and the card is the page's anchor.
  Widget _nowCard(AppLocalizations l, DayAgenda agenda) {
    final ds = context.ds;
    final now = widget.now;
    DayItem? running;
    for (final item in agenda.timed) {
      if (item.allDay) continue;
      final start = item.start;
      final end = item.end;
      if (start == null || end == null) continue;
      if (!start.isAfter(now) && end.isAfter(now)) {
        running = item;
        break;
      }
    }
    DayItem? next;
    for (final item in agenda.timed) {
      if (item.allDay) continue;
      final start = item.start;
      if (start == null) continue;
      if (start.isAfter(now)) {
        next = item;
        break;
      }
    }
    final shown = running ?? next;
    // The Now card speaks in the one brand accent, not a calendar's colour:
    // it is the page's "where am I" anchor, not a category marker.
    final accent = ds.primary;
    final String kicker;
    final String title;
    final String range;
    if (shown != null) {
      final end = shown.end;
      final start = shown.start;
      kicker = running != null
          ? '${l.sectionNow} ${DateFormatters.formatTime(now)}'
          : '${l.startingNext} ${DateFormatters.formatTime(start!)}';
      title = shown.title;
      final endText = end == null ? '' : DateFormatters.formatTime(end);
      range = start == null || end == null
          ? (shown.calendarName ?? '')
          : '${DateFormatters.formatTime(start)}–$endText'
                '${shown.calendarName == null ? '' : ' · ${shown.calendarName}'}';
    } else {
      kicker = '${l.sectionNow} ${DateFormatters.formatTime(now)}';
      title = l.nowNothingRunning;
      // A phone has no Enter key; the prototype's blank-day line is the right
      // thing to say there. The desktop hint keeps its capture shortcut.
      range = _phone ? l.nowEmptyHint : l.emptyTodayHint;
    }
    // The accent is a 3px strip inside the card, not a border: Flutter refuses
    // a rounded border whose sides have different colours. Clipping the whole
    // card keeps the strip's outer edge on the same radius as the paper.
    final card = ClipRRect(
      borderRadius: const BorderRadius.horizontal(right: Radius.circular(9)),
      child: Container(
        decoration: BoxDecoration(
          color: ds.surface,
          border: Border.all(color: ds.line),
        ),
        child: Stack(
          children: [
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              child: Container(width: 3, color: accent),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(15, 13, 15, 13),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // R9.1's kicker is the word "现在" plus the time, not a clock
                  // glyph beside them: the glyph repeated what the line said.
                  Text(
                    kicker,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: R9Type.micro.copyWith(
                      color: shown == null ? ds.ink3 : ds.primary,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.2,
                      fontFeatures: AppTypography.tabular,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: R9Type.blockTitle.copyWith(
                      fontSize: 16,
                      color: ds.ink,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    range,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: R9Type.meta.copyWith(color: ds.ink3),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    if (shown == null) return card;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => shown.kind == DayItemKind.event
            ? _openEvent(shown.event!)
            : _openTodo(shown.todo!, shown.occurrenceId),
        child: card,
      ),
    );
  }

  /// §7.3: the unplanned bucket gets a weak entry, never a shelf. R9.1 draws
  /// it as one quiet line — the count in muted ink, the invitation and its
  /// chevron at the end — so the attention column keeps its hierarchy and the
  /// dashed drop-zone card (which read as a second section) is gone.
  Widget _unplannedWeakEntry(AppLocalizations l, int count) {
    final ds = context.ds;
    final row = Padding(
      padding: EdgeInsets.symmetric(horizontal: _phone ? 2 : 3),
      child: Row(
        children: [
          Expanded(
            child: Text(
              l.unplannedWeakCount(count),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: ds.ink3,
                fontFeatures: AppTypography.tabular,
                fontFamilyFallback: AppTypography.fallback,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            _phone ? l.unplannedWeakGo : l.unplannedWeakGoToday,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: ds.ink2,
              fontFamilyFallback: AppTypography.fallback,
            ),
          ),
          const SizedBox(width: 3),
          Icon(CupertinoIcons.chevron_right, size: 10, color: ds.faint),
        ],
      ),
    );
    return Padding(
      padding: EdgeInsets.fromLTRB(0, _phone ? 10 : 14, 0, _phone ? 2 : 0),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: const ValueKey('today-unplanned-entry'),
          onTap: widget.onOpenUnplanned,
          borderRadius: BorderRadius.circular(6),
          hoverColor: ds.surface2,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: _phone ? 44 : 40),
            child: row,
          ),
        ),
      ),
    );
  }

  Widget _groupMoreLabel(String label, {required VoidCallback onTap}) {
    final ds = context.ds;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: ds.primary,
            fontFamilyFallback: AppTypography.fallback,
          ),
        ),
      ),
    );
  }

  /// §7.4: Event, Allocation, timed Due marker, a pending recurring
  /// occurrence and Now in clock order. The desktop column scrolls on its
  /// own and is never capped; on the phone the same rows follow the Now card
  /// so an upcoming item does not disappear from Today.
  Widget _timelineColumn(
    AppLocalizations l,
    DayAgenda agenda,
    ActionProjectionData? projection,
  ) {
    return ListView(
      key: const ValueKey('today-timeline'),
      // R9.1 `.timecol`: 18px top, 32px sides, 24px bottom.
      padding: const EdgeInsets.fromLTRB(32, 18, 32, 24),
      children: [
        // All-day chips lead the column, then the pinned "what now" card,
        // then the clock timeline. That is the prototype's `.allday` → `.tl`
        // order, not a card floating above the band.
        if (_allDayRows(agenda).isNotEmpty) ...[_allDayBand(l, agenda)],
        if (_nowPinned(agenda) != null) ...[
          _pinnedNowCard(l, agenda),
          const SizedBox(height: 14),
        ],
        ..._timelineRows(l, agenda),
      ],
    );
  }

  DayItem? _nowPinned(DayAgenda agenda) {
    final now = widget.now;
    for (final item in agenda.timed) {
      if (item.allDay) continue;
      final start = item.start;
      final end = item.end;
      if (start == null || end == null) continue;
      if (!start.isAfter(now) && end.isAfter(now)) return item;
    }
    for (final item in agenda.timed) {
      if (item.allDay) continue;
      final start = item.start;
      if (start != null && start.isAfter(now)) return item;
    }
    return null;
  }

  /// The prototype's `.now-card.slim`: 3px calendar edge, a caps kicker that
  /// names the segment, the title at 15/600, and one muted line carrying the
  /// calendar plus the clock. 11/13 padding, 8 radius on the right only.
  Widget _pinnedNowCard(AppLocalizations l, DayAgenda agenda) {
    final ds = context.ds;
    final now = widget.now;
    final item = _nowPinned(agenda);
    if (item == null) return const SizedBox.shrink();
    final running = !item.start!.isAfter(now) && item.end!.isAfter(now);
    final accent = ds.primary;
    final start = DateFormatters.formatTime(item.start!);
    final end = DateFormatters.formatTime(item.end!);
    final kicker = running
        ? '${l.activeNow} · $start–$end'
        : '${l.startingNext} · $start–$end';
    final meta = [
      if (item.calendarName != null) item.calendarName!,
      l.nowClock(DateFormatters.formatTime(now)),
    ].join(' · ');
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => item.kind == DayItemKind.event
            ? _openEvent(item.event!)
            : _openTodo(item.todo!, item.occurrenceId),
        child: ClipRRect(
          borderRadius: const BorderRadius.horizontal(
            right: Radius.circular(R9Size.blockRadius),
          ),
          child: Container(
            decoration: BoxDecoration(
              color: ds.surface,
              border: Border.all(color: ds.line),
            ),
            child: Stack(
              children: [
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  child: Container(width: 3, color: accent),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(13, 11, 13, 11),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        kicker,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: R9Type.micro.copyWith(
                          color: ds.primary,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.2,
                          fontFeatures: AppTypography.tabular,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: R9Type.blockTitle.copyWith(
                          fontSize: 15,
                          color: ds.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        meta,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: R9Type.meta.copyWith(color: ds.ink3),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// All-day events are a band above the clock, not 00:00 blocks: the
  /// prototype prints them as chips on one line (§5.7).
  List<DayItem> _allDayRows(DayAgenda agenda) => [
    for (final item in agenda.events)
      if (item.allDay) item,
  ];

  Widget _allDayBand(AppLocalizations l, DayAgenda agenda) {
    final ds = context.ds;
    final items = _allDayRows(agenda);
    return Padding(
      // `.allday`: 2px above, 12px below the 27px chips.
      padding: const EdgeInsets.only(top: 2, bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: kA2TimeColumn,
            child: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                l.allDayLabel,
                textAlign: TextAlign.right,
                style: R9Type.micro.copyWith(
                  color: ds.ink3,
                  letterSpacing: 1.2,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [for (final item in items) _allDayChip(item)],
            ),
          ),
        ],
      ),
    );
  }

  Widget _allDayChip(DayItem item) {
    final ds = context.ds;
    final tint = item.calendarColor ?? ds.ink3;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _openEvent(item.event!),
        // Same rule as the timeline blocks: a 3px edge strip inside a clipped
        // pill, because a mixed-colour rounded border is refused.
        child: ClipRRect(
          borderRadius: BorderRadius.circular(R9Size.r2),
          child: Container(
            height: 27,
            decoration: BoxDecoration(
              color: Color.alphaBlend(tint.withValues(alpha: 0.11), ds.surface),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(width: 3, color: tint),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 9),
                  child: Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: R9Type.meta.copyWith(
                      color: ds.ink2,
                      fontWeight: FontWeight.w500,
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

  List<Widget> _timelineRows(
    AppLocalizations l,
    DayAgenda agenda, {
    bool withNow = true,
    // The phone prints all-day rows inside its one timeline; the desktop lifts
    // them into the band above the clock, so it must not draw them again.
    bool includeAllDay = false,
  }) {
    final entries = <({DateTime at, DayItem item})>[
      // All-day items belong to the band above the clock; the prototype
      // prints them once as chips and never repeats them as 00:00 blocks.
      for (final event in agenda.events)
        if ((includeAllDay || !event.allDay) && event.start != null)
          (at: event.start!, item: event),
      for (final allocation in agenda.allocations)
        if (allocation.start != null) (at: allocation.start!, item: allocation),
      for (final deadline in agenda.dueTodos)
        if (deadline.start != null) (at: deadline.start!, item: deadline),
      for (final instance in agenda.instances)
        (at: instance.start ?? _today, item: instance),
    ]..sort((a, b) => a.at.compareTo(b.at));

    final now = widget.now;
    final rows = <Widget>[];
    final recent = _recent;
    final heldItem = recent?.item;
    // The row may still be in the projection for a frame after the write; the
    // held copy exists to keep it visible once it is gone, not to draw it
    // twice (two undo actions would also share one GlobalKey).
    // Only a completion made on the timeline itself is held here. An
    // attention-column completion is already held by _sections; drawing both
    // copies would duplicate the undo key.
    if (recent != null &&
        heldItem != null &&
        recent.section == _RecentSection.upcoming &&
        heldItem.isTimed &&
        !entries.any((entry) => identical(entry.item, heldItem))) {
      rows.add(
        KeyedSubtree(
          key: _timelineKey(heldItem),
          child: _timelineItem(
            heldItem,
            kA2TimeColumn,
            section: recent.section,
            index: recent.index,
          ),
        ),
      );
    }
    // While the attention column holds a just-completed row, the schedule
    // must not print the same object again with the same label: two identical
    // semantic nodes and two undo keys are not a richer screen.
    final heldTodoId =
        recent != null && recent.section != _RecentSection.upcoming
        ? recent.todo.id
        : null;
    var nowShown = false;
    for (var i = 0; i < entries.length; i++) {
      final item = entries[i].item;
      if (heldTodoId != null && item.todo?.id == heldTodoId) continue;
      if (withNow && !nowShown && entries[i].at.isAfter(now)) {
        rows.add(_nowLine(l, now));
        nowShown = true;
      }
      rows.add(
        KeyedSubtree(
          key: _timelineKey(item),
          child: _timelineItem(
            item,
            kA2TimeColumn,
            section: _RecentSection.upcoming,
            index: i,
          ),
        ),
      );
    }
    if (withNow && !nowShown) rows.add(_nowLine(l, now));
    // A day with nothing on it is still a page of time. The old box drew a
    // 56px clock tile and a filled panel across the whole column, which read
    // as a failed load; the note now sits where the first block would start.
    // On the phone the Now card already says the same thing, so it is not
    // printed twice in one viewport.
    if (entries.isEmpty && !_phone) {
      rows.insert(0, _emptyScheduleNote(l));
    }
    return rows;
  }

  Widget _emptyScheduleNote(AppLocalizations l) {
    final ds = context.ds;
    return Padding(
      padding: const EdgeInsets.fromLTRB(kA2TimeColumn + 9 + 16, 18, 0, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l.actionEmptyDay,
            style: R9Type.blockTitle.copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: ds.ink2,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            l.emptyTodayHint,
            style: R9Type.meta.copyWith(color: ds.ink3, height: 1.5),
          ),
        ],
      ),
    );
  }

  /// A stable identity for a timeline row, so the five-second undo copy
  /// replaces the row it stood in rather than inserting a second element in
  /// the same frame (which also keeps keyed semantics consistent).
  Key _timelineKey(DayItem item) =>
      ValueKey('today-timeline-${item.kind.name}-${item.title}-${item.start}');

  Widget _nowLine(AppLocalizations l, DateTime now) {
    final ds = context.ds;
    // `.now-row`: 2px padding inside a 9px vertical margin, 62/16/16 grid.
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            SizedBox(
              width: kA2TimeColumn,
              child: Text(
                '${l.sectionNow} ${DateFormatters.formatTime(now)}',
                textAlign: TextAlign.right,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: ds.primary,
                  fontFeatures: AppTypography.tabular,
                  fontFamilyFallback: AppTypography.fallback,
                ),
              ),
            ),
            const SizedBox(width: 9),
            const SizedBox(width: 16),
            const SizedBox(width: 9),
            Expanded(child: Container(height: 1.5, color: ds.primary)),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------- sections

  /// The three-row preview shared by the upcoming and overdue sections, the
  /// same bound the unplanned shelf uses.
  static const int _sectionLimit = 3;

  /// Each time section renders only when it has something. A lone overdue item
  /// must not be read through an "empty day" box, and a section whose last row
  /// was just completed keeps that row for the undo window.
  List<Widget> _sections(
    AppLocalizations l,
    DayAgenda agenda, {
    required double timeColumn,
    ActionProjectionData? projection,
    bool attentionOnly = false,
    bool mobile = false,
    bool includeCompleted = true,
  }) {
    final ds = context.ds;
    final missed =
        projection?.missedTaskInstances ?? const <ProjectedTaskInstance>[];
    final missedCounts = <int, int>{};
    for (final instance in missed) {
      missedCounts.update(
        instance.todo.id,
        (value) => value + 1,
        ifAbsent: () => 1,
      );
    }
    final earlierMissed = projection?.earlierMissedSeries ?? const <Todo>[];
    final hasEarlierMissed = projection?.hasEarlierMissed ?? false;
    final timed = agenda.timed;
    bool isRunning(DayItem item) {
      final start = item.start;
      final end = item.end;
      if (start == null || end == null || item.allDay) return false;
      return !start.isAfter(widget.now) && end.isAfter(widget.now);
    }

    final running = timed.where(isRunning).toList();
    final rest = timed
        .where((item) => !isRunning(item) && !_hasEnded(item))
        .toList();
    // What already ended belongs to the day, not to "upcoming": a 09:00
    // meeting at 15:00 shown ahead of a 16:00 one reads as a lie about time.
    final ended = timed.where(_hasEnded).toList();
    // "Earlier today" is its own section: ticking a row here must keep it here
    // for the undo window, not clone it into Upcoming.
    final endedItems = _injectRecentDayItems(ended, _RecentSection.ended);
    final widgets = <Widget>[];

    // "Now" is the page's only anchor: it is never folded.
    final runningItems = _injectRecentDayItems(running, _RecentSection.now);
    if (!attentionOnly && runningItems.isNotEmpty) {
      widgets.add(
        A2GroupHead(
          mobile: mobile,
          label: l.sectionNow,
          tone: ds.primary,
          topBorder: false,
          trailing: Text(
            DateFormatters.formatTime(widget.now),
            style: TextStyle(
              fontSize: 11,
              color: ds.faint,
              fontFeatures: AppTypography.tabular,
              fontFamilyFallback: AppTypography.fallback,
            ),
          ),
        ),
      );
      for (var i = 0; i < runningItems.length; i++) {
        widgets.add(
          _timelineItem(
            runningItems[i],
            timeColumn,
            section: _RecentSection.now,
            index: i,
          ),
        );
      }
    }

    // Upcoming: timed rows then pending recurring instances, capped at three
    // with "还有 M 项 · 展开" (T2). The head's chevron mirrors the shelf.
    final upcoming = <({DayItem item, bool instance})>[
      for (final item in rest) (item: item, instance: false),
      for (final instance in agenda.instances) (item: instance, instance: true),
    ];
    final upcomingItems = _injectRecentUpcoming(upcoming);
    if (!attentionOnly && upcomingItems.isNotEmpty) {
      final expanded = _upcomingExpanded;
      final collapsible = upcomingItems.length > _sectionLimit;
      final shown = expanded
          ? upcomingItems
          : upcomingItems.take(_sectionLimit).toList();
      final hidden = upcomingItems.length - shown.length;
      void toggle() => setState(() => _upcomingExpanded = !_upcomingExpanded);
      widgets.add(
        A2GroupHead(
          mobile: mobile,
          label: l.sectionUpcoming,
          topBorder: false,
          trailing: collapsible
              ? _groupMoreLabel(
                  expanded ? l.collapseLabel : l.expandRemaining(hidden),
                  onTap: toggle,
                )
              : null,
          onTap: collapsible ? toggle : null,
          expanded: expanded,
        ),
      );
      for (var i = 0; i < shown.length; i++) {
        final entry = shown[i];
        if (entry.instance) {
          final instance = entry.item;
          widgets.add(
            A2TimelineItem(
              timeLabel: instance.start == null || instance.allDay
                  ? l.allDayLabel
                  : DateFormatters.formatTime(instance.start!),
              timeColumn: timeColumn,
              child: _block(
                l,
                instance,
                kind: A2BlockKind.due,
                accent: ds.work,
                section: _RecentSection.upcoming,
                index: i,
              ),
            ),
          );
        } else {
          widgets.add(
            _timelineItem(
              entry.item,
              timeColumn,
              section: _RecentSection.upcoming,
              index: i,
            ),
          );
        }
      }
      // The group head's trailing text is the expand control; a second
      // "还有 N 项" row under it would be the same action twice.
    }

    final dueItems = _injectRecentDayItems(
      agenda.attentionDue,
      _RecentSection.dueToday,
    );
    if (dueItems.isNotEmpty) {
      // §7.2: the first screen carries at most three deadlines per group;
      // forty overdue rows must not push today's real work out of view.
      final expanded = _dueExpanded;
      final collapsible = dueItems.length > _sectionLimit;
      final shown = expanded ? dueItems : dueItems.take(_sectionLimit).toList();
      final hidden = dueItems.length - shown.length;
      void toggle() => setState(() => _dueExpanded = !_dueExpanded);
      widgets.add(
        A2GroupHead(
          mobile: mobile,
          // The first phone head sits under the Now card, whose bottom margin
          // already contributes: 7 here plus that margin is the prototype's 12.
          topGap: mobile && attentionOnly ? 7 : null,
          label: l.sectionDueToday,
          count: dueItems.length,
          topBorder: false,
          trailing: collapsible
              ? _groupMoreLabel(
                  expanded ? l.collapseLabel : l.expandRemaining(hidden),
                  onTap: toggle,
                )
              : null,
          onTap: collapsible ? toggle : null,
        ),
      );
      for (var i = 0; i < shown.length; i++) {
        widgets.add(
          _timelineItem(
            shown[i],
            timeColumn,
            section: _RecentSection.dueToday,
            index: i,
          ),
        );
      }
    }

    final missedItems = _injectRecentInstances(missed, _RecentSection.missed);
    if (missedItems.isNotEmpty || hasEarlierMissed) {
      final collapsible = missedItems.length > _sectionLimit;
      final hiddenMissed = (missedItems.length - _sectionLimit).clamp(
        0,
        missedItems.length,
      );
      void toggleMissed() => setState(() => _missedExpanded = !_missedExpanded);
      widgets.add(
        A2GroupHead(
          mobile: mobile,
          label: l.missed,
          count: missedItems.isEmpty ? null : missedItems.length,
          topBorder: false,
          trailing: collapsible
              ? _groupMoreLabel(
                  _missedExpanded
                      ? l.collapseLabel
                      : l.expandRemaining(hiddenMissed),
                  onTap: toggleMissed,
                )
              : null,
          onTap: collapsible ? toggleMissed : null,
        ),
      );
      final shownMissed = _missedExpanded
          ? missedItems
          : missedItems.take(_sectionLimit).toList();
      for (var i = 0; i < shownMissed.length; i++) {
        widgets.add(
          _missedInstanceRow(
            shownMissed[i],
            section: _RecentSection.missed,
            index: i,
            missedCount: missedCounts[shownMissed[i].todo.id] ?? 1,
          ),
        );
      }
      // The head's trailing control is the only expand entry, as on the
      // due/overdue heads; a second "还有 N 项" row would be the same action.
      if (hasEarlierMissed) {
        widgets.add(
          _entryRow(
            _earlierMissedExpanded ? l.collapseLabel : l.earlierMissed,
            onTap: () => setState(
              () => _earlierMissedExpanded = !_earlierMissedExpanded,
            ),
          ),
        );
        if (_earlierMissedExpanded) {
          for (final todo in earlierMissed) {
            widgets.add(_seriesRow(todo));
          }
        }
      }
    }

    // Overdue is capped exactly like Upcoming (T2); it is the other section
    // that can grow without bound.
    final overdueItems = _injectRecentDayItems(
      agenda.attentionOverdue,
      _RecentSection.overdue,
    );
    if (overdueItems.isNotEmpty) {
      final expanded = _overdueExpanded;
      final collapsible = overdueItems.length > _sectionLimit;
      final shown = expanded
          ? overdueItems
          : overdueItems.take(_sectionLimit).toList();
      final hidden = overdueItems.length - shown.length;
      void toggle() => setState(() => _overdueExpanded = !_overdueExpanded);
      widgets.add(
        A2GroupHead(
          mobile: mobile,
          label: l.sectionOverdueLabel,
          count: overdueItems.length,
          topBorder: false,
          trailing: collapsible
              ? _groupMoreLabel(
                  expanded ? l.collapseLabel : l.expandRemaining(hidden),
                  onTap: toggle,
                )
              : null,
          onTap: collapsible ? toggle : null,
          expanded: expanded,
        ),
      );
      for (var i = 0; i < shown.length; i++) {
        widgets.add(
          _timelineItem(
            shown[i],
            timeColumn,
            section: _RecentSection.overdue,
            index: i,
          ),
        );
      }
      // Expand lives on the head, not on a second row below it.
    }

    if (!attentionOnly && endedItems.isNotEmpty) {
      widgets.add(
        A2GroupHead(
          mobile: mobile,
          label: l.actionEarlierToday,
          count: endedItems.length,
          topBorder: false,
        ),
      );
      for (var i = 0; i < endedItems.length; i++) {
        widgets.add(
          _timelineItem(
            endedItems[i],
            timeColumn,
            section: _RecentSection.ended,
            index: i,
          ),
        );
      }
    }

    if (includeCompleted) {
      widgets.addAll(_completedWidgets(l, projection, mobile: mobile));
    }

    return widgets;
  }

  /// Completed work stays folded (CORE_UX_SPEC §2.6 / SPEC rule 18): one head
  /// with its count is the whole default. Desktop keeps it in the attention
  /// column; the phone draws it after the timeline, as R9.1's `.m-sec` order.
  List<Widget> _completedWidgets(
    AppLocalizations l,
    ActionProjectionData? projection, {
    required bool mobile,
  }) {
    final allCompletedTodos = projection?.completedTodayTodos ?? const <Todo>[];
    final allCompletedInstances =
        projection?.completedTodayTaskInstances ??
        const <ProjectedTaskInstance>[];
    // The freshly completed row already sits in its own section for the undo
    // window; counting it here too would show it twice once the fold opens.
    final recent = _recent;
    final recentKey = recent == null
        ? null
        : _keyOf(recent.todo.id, recent.occurrenceId);
    final completedTodos = recentKey == null
        ? allCompletedTodos
        : [
            for (final todo in allCompletedTodos)
              if (_keyOf(todo.id, null) != recentKey) todo,
          ];
    final completedInstances = recentKey == null
        ? allCompletedInstances
        : [
            for (final instance in allCompletedInstances)
              if (_keyOf(instance.todo.id, instance.occurrenceId) != recentKey)
                instance,
          ];
    final completedCount = completedTodos.length + completedInstances.length;
    if (completedCount == 0) return const <Widget>[];
    return <Widget>[
      A2GroupHead(
        label: l.completedTodaySection,
        count: completedCount,
        topBorder: false,
        trailing: null,
        mobile: mobile,
        onTap: () => setState(() => _completedExpanded = !_completedExpanded),
        expanded: _completedExpanded,
      ),
      if (_completedExpanded) ...[
        for (final todo in completedTodos) _completedTodoRow(todo),
        for (final instance in completedInstances)
          _completedInstanceRow(instance),
      ],
    ];
  }

  /// Re-insert a just-completed timeline row where it stood while the
  /// projection no longer carries it.
  List<DayItem> _injectRecentDayItems(
    List<DayItem> items,
    _RecentSection section,
  ) {
    final recent = _recent;
    final snapshot = recent?.item;
    if (recent == null || snapshot == null || recent.section != section) {
      return items;
    }
    final key = _keyOf(recent.todo.id, recent.occurrenceId);
    if (items.any(
      (item) =>
          item.todo != null && _keyOf(item.todo!.id, item.occurrenceId) == key,
    )) {
      return items;
    }
    final index = recent.index.clamp(0, items.length);
    return [
      ...items.take(index),
      _completedCopy(snapshot),
      ...items.skip(index),
    ];
  }

  List<({DayItem item, bool instance})> _injectRecentUpcoming(
    List<({DayItem item, bool instance})> items,
  ) {
    final recent = _recent;
    final snapshot = recent?.item;
    if (recent == null ||
        snapshot == null ||
        recent.section != _RecentSection.upcoming) {
      return items;
    }
    final key = _keyOf(recent.todo.id, recent.occurrenceId);
    if (items.any(
      (entry) =>
          entry.item.todo != null &&
          _keyOf(entry.item.todo!.id, entry.item.occurrenceId) == key,
    )) {
      return items;
    }
    final index = recent.index.clamp(0, items.length);
    return [
      ...items.take(index),
      (
        item: _completedCopy(snapshot),
        instance: snapshot.kind == DayItemKind.instance,
      ),
      ...items.skip(index),
    ];
  }

  List<ProjectedTaskInstance> _injectRecentInstances(
    List<ProjectedTaskInstance> items,
    _RecentSection section,
  ) {
    final recent = _recent;
    final snapshot = recent?.instance;
    if (recent == null || snapshot == null || recent.section != section) {
      return items;
    }
    final key = _keyOf(recent.todo.id, recent.occurrenceId);
    if (items.any((item) => _keyOf(item.todo.id, item.occurrenceId) == key)) {
      return items;
    }
    final index = recent.index.clamp(0, items.length);
    return [...items.take(index), snapshot, ...items.skip(index)];
  }

  DayItem _completedCopy(DayItem item) {
    if (item.completed) return item;
    return DayItem(
      kind: item.kind,
      title: item.title,
      start: item.start,
      end: item.end,
      todo: item.todo,
      event: item.event,
      allocation: item.allocation,
      occurrenceId: item.occurrenceId,
      calendarName: item.calendarName,
      calendarColor: item.calendarColor,
      completed: true,
      allDay: item.allDay,
    );
  }

  /// Ended: the item has a span and that span closed before the clock.
  bool _hasEnded(DayItem item) {
    final end = item.end;
    if (end == null || item.allDay) return false;
    return !end.isAfter(widget.now);
  }

  /// §5.7: an all-day event has a date range, never a 00:00–00:00 clock. The
  /// stored end is exclusive, so a one-day event reads "All day" and a
  /// multi-day one names the last day it actually covers.
  String? _eventTimeMeta(AppLocalizations l, DayItem item) {
    final start = item.start;
    final end = item.end;
    if (start == null) return null;
    if (!item.allDay) {
      if (end == null) return null;
      return '${DateFormatters.formatTime(start)}–'
          '${DateFormatters.formatTime(end)}';
    }
    if (end == null) return l.allDayLabel;
    final last = end.subtract(const Duration(days: 1));
    final sameDay =
        last.year == start.year &&
        last.month == start.month &&
        last.day == start.day;
    if (sameDay) return l.allDayLabel;
    return '${DateFormat.MMMd(_locale).format(start)}–'
        '${DateFormat.MMMd(_locale).format(last)}';
  }

  Widget _timelineItem(
    DayItem item,
    double timeColumn, {
    _RecentSection section = _RecentSection.upcoming,
    int index = 0,
  }) {
    final l = AppLocalizations.of(context)!;
    final ds = context.ds;
    final isOverdue = item.kind == DayItemKind.deadline && _isOverdue(item);
    final timeLabel = switch (item.kind) {
      DayItemKind.event || DayItemKind.allocation =>
        item.allDay ? l.allDayLabel : DateFormatters.formatTime(item.start!),
      DayItemKind.deadline =>
        isOverdue
            ? DateFormat.Md(_locale).format(item.todo!.dueDate!.toLocal())
            : item.start == null
            ? l.today
            : DateFormatters.formatTime(item.start!),
      DayItemKind.instance =>
        item.start == null || item.allDay
            ? l.allDayLabel
            : DateFormatters.formatTime(item.start!),
    };
    // R9.1's time column carries the start only: the block's meta already
    // states the range, so a second duration would be the same fact twice.
    const duration = null;
    final kind = switch (item.kind) {
      DayItemKind.event => A2BlockKind.event,
      DayItemKind.allocation => A2BlockKind.allocation,
      DayItemKind.deadline => A2BlockKind.due,
      DayItemKind.instance => A2BlockKind.due,
    };
    // Both a plan and an event borrow the colour of the calendar they belong
    // to; the dark theme lifts the hue so it stays legible, and the event fill
    // uses the token mix (10% light / 16% dark) instead of a fixed wash.
    final categoryColor = item.calendarColor;
    final accent = item.kind == DayItemKind.event
        ? (categoryColor == null ? ds.ink3 : ds.eventAccent(categoryColor))
        : item.kind == DayItemKind.allocation
        ? (categoryColor == null ? ds.work : ds.eventAccent(categoryColor))
        : isOverdue
        ? ds.danger
        : ds.warn;
    final fill = item.kind == DayItemKind.event && categoryColor != null
        ? ds.tint(categoryColor)
        : null;
    // The "needs attention" column is a list, not a timeline: its rows carry
    // the deadline in their meta and must not reserve a time gutter (§7.1).
    if (timeColumn <= 0) {
      return KeyedSubtree(
        key: _timelineKey(item),
        child: _block(
          l,
          item,
          kind: kind,
          accent: accent,
          fill: fill,
          section: section,
          index: index,
          // Without this the default restores the 62px timeline gutter and
          // the attention column draws blocks instead of list rows.
          timeColumn: timeColumn,
        ),
      );
    }
    // A deadline is a marker, not a span: the prototype draws a hairline
    // through the rail and never gives it a block, nor a tick (§3.1 rule 3).
    // The row opens the task; completion lives in the attention list.
    if (item.kind == DayItemKind.deadline ||
        item.kind == DayItemKind.instance) {
      final undo =
          (_recent != null &&
              _recent!.section == section &&
              item.todo != null &&
              _recentMatches(item.todo!.id, item.occurrenceId))
          ? _undoAction(_recent!)
          : null;
      return A2DueRow(
        key: _timelineKey(item),
        timeLabel: timeLabel,
        title: item.title,
        scopeLabel: l.dueMarkerMeta,
        accent: isOverdue ? ds.danger : ds.warn,
        timeColumn: timeColumn,
        onTap: () => _openTodo(item.todo!, item.occurrenceId),
        // R9.1's `.tl-due` has no tick: the row itself opens the task, and
        // the large completion target belongs to the attention list.
        trailing: undo,
      );
    }
    return A2TimelineItem(
      timeLabel: timeLabel,
      durationLabel: duration,
      timeColor: isOverdue
          ? ds.danger
          : item.kind == DayItemKind.deadline && !isOverdue
          ? ds.warn
          : null,
      timeColumn: timeColumn,
      railColor:
          item.calendarColor ??
          (item.kind == DayItemKind.allocation ? ds.work : ds.faint),
      child: _block(
        l,
        item,
        kind: kind,
        accent: accent,
        fill: fill,
        section: section,
        index: index,
        timeColumn: timeColumn,
      ),
    );
  }

  Widget _block(
    AppLocalizations l,
    DayItem item, {
    required A2BlockKind kind,
    required Color accent,
    Color? fill,
    _RecentSection section = _RecentSection.upcoming,
    int index = 0,
    double timeColumn = kA2TimeColumn,
  }) {
    final ds = context.ds;
    final isOverdue = item.kind == DayItemKind.deadline && _isOverdue(item);
    final recent =
        item.todo != null && _recentMatches(item.todo!.id, item.occurrenceId);
    final done = item.completed || recent;
    final meta = <Widget>[];
    switch (item.kind) {
      case DayItemKind.event:
        final eventTime = _eventTimeMeta(l, item);
        if (eventTime != null) meta.add(A2MetaText(eventTime));
        if (item.calendarName != null) {
          if (meta.isNotEmpty) meta.add(const A2Sep());
          meta.add(A2MetaText(item.calendarName!));
        }
        final location = item.event?.location?.trim();
        if (!_phone && location != null && location.isNotEmpty) {
          meta.add(const A2Sep());
          meta.add(A2MetaText(location));
        }
      case DayItemKind.allocation:
        if (item.start != null && item.end != null) {
          meta.add(
            A2MetaText(
              '${DateFormatters.formatTime(item.start!)}–'
              '${DateFormatters.formatTime(item.end!)}',
            ),
          );
        }
        if (_phone) {
          meta.add(const A2Sep());
          meta.add(A2MetaText(l.plannedExecution));
        } else {
          meta.add(const A2Sep());
          meta.add(_planBadge(l));
          if (item.calendarName != null) {
            meta.add(const A2Sep());
            meta.add(A2MetaText(item.calendarName!));
          }
        }
        if (done) {
          final completedAt = recent
              ? _recent?.completedAt
              : item.todo?.completedAt;
          meta.add(const A2Sep());
          meta.add(A2MetaText(_completedText(l, completedAt), color: ds.ink3));
        }
      case DayItemKind.deadline:
        meta.add(
          A2MetaText(
            _dueText(
              l,
              item.todo!.dueDate!.toLocal(),
              prefixToday: true,
              hasClock: dueHasClock(
                item.todo!.dueDate,
                explicit: item.todo!.dueHasTime,
              ),
            ),
            color: isOverdue ? ds.danger : ds.warn,
            weight: FontWeight.w500,
          ),
        );
        if (done) {
          meta.add(const A2Sep());
          meta.add(A2MetaText(l.completed, color: ds.ink3));
        }
      case DayItemKind.instance:
        if (done) {
          meta.add(A2MetaText(l.completed, color: ds.ink3));
        }
    }
    if (item.kind == DayItemKind.deadline && isOverdue) {
      final days = _today
          .difference(
            DateTime(
              item.todo!.dueDate!.year,
              item.todo!.dueDate!.month,
              item.todo!.dueDate!.day,
            ),
          )
          .inDays;
      final due = item.todo!.dueDate!.toLocal();
      final hasTime = dueHasClock(
        item.todo!.dueDate,
        explicit: item.todo!.dueHasTime,
      );
      // The time column already prints the date of an overdue row, so the meta
      // carries only what the column lacks. Repeating the date there pushed
      // the lateness past the ellipsis ("Due 11/11 10...").
      meta
        ..clear()
        ..add(
          A2MetaText(
            l.dueValueLabel(
              hasTime
                  ? DateFormatters.formatTime(due)
                  : DateFormat.Md(_locale).format(due),
            ),
            color: ds.danger,
            weight: FontWeight.w500,
          ),
        )
        ..add(const A2Sep())
        ..add(A2MetaText(l.overdueDays(days), color: ds.danger));
      if (done) {
        meta.add(const A2Sep());
        meta.add(A2MetaText(l.completed, color: ds.ink3));
      }
    }
    // The action chip ends the meta line, as in the design. It is a fixed mark
    // and the prose beside it gives way first, so the two cannot starve each
    // other; making it a row trailing would cut the two-line title instead.
    final scheduleChip =
        (item.kind == DayItemKind.deadline ||
                item.kind == DayItemKind.instance) &&
            !done
        ? A2InlineChip(
            label: l.scheduleAction,
            color: ds.warn,
            background: ds.warnSoft,
            onTap: () => _scheduleTodo(item.todo!),
          )
        : null;
    if (scheduleChip != null) {
      meta.add(const SizedBox(width: 6));
      meta.add(scheduleChip);
    }
    final recentState = _recent;
    final undo = recent && recentState != null
        ? _undoAction(recentState)
        : null;
    final checkable = item.kind != DayItemKind.event;
    // §7.1: the attention column is a list, not a timeline. Its rows keep the
    // deadline in the right-hand column and never reserve a time gutter.
    if (timeColumn <= 0) return _attentionRow(l, item, done, isOverdue, undo);
    return A2Block(
      kind: kind,
      title: item.title,
      accent: accent,
      fill: fill,
      done: done,
      checked: done,
      meta: meta,
      trailing: undo,
      onToggle: checkable ? (_) => _toggleItem(item, section, index) : null,
      onTap: item.kind == DayItemKind.event
          ? () => _openEvent(item.event!)
          : () => _openTodo(item.todo!, item.occurrenceId),
    );
  }

  Widget _planBadge(AppLocalizations l) {
    final ds = context.ds;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
      decoration: BoxDecoration(
        color: ds.surface3,
        borderRadius: BorderRadius.circular(R9Size.r1),
      ),
      child: Text(
        l.planLabel,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w400,
          height: 1.3,
          letterSpacing: 0.4,
          color: ds.ink2,
          fontFeatures: AppTypography.tabular,
          fontFamilyFallback: AppTypography.fallback,
        ),
      ),
    );
  }

  /// One row of "需要处理": the prototype's list row — an ink ring, a
  /// two-line title, a single meta line, and the due state right-aligned in
  /// warn or danger. It carries no block fill: in the accepted design a
  /// deadline in this column is a row, and the timeline is where spans live.
  Widget _attentionRow(
    AppLocalizations l,
    DayItem item,
    bool done,
    bool isOverdue,
    Widget? undo,
  ) {
    final ds = context.ds;
    final isInstance = item.kind == DayItemKind.instance;
    final due = isInstance ? item.start : item.todo?.dueDate?.toLocal();
    final hasClock = isInstance
        ? due != null
        : due != null && dueHasClock(due, explicit: item.todo?.dueHasTime);
    final dueText = due == null ? null : _dueText(l, due, hasClock: hasClock);
    final meta = <Widget>[];
    final calendarName = item.calendarName ?? _calendarName(item.todo!);
    if (calendarName != null) {
      final calendarColor = item.calendarColor;
      if (calendarColor != null) meta.add(A2CalendarDot(color: calendarColor));
      meta.add(A2MetaText(calendarName));
    }
    if (isInstance) {
      final repeat = _repeatLabel(l, item.todo?.rrule);
      if (repeat != null) {
        if (meta.isNotEmpty) meta.add(const A2Sep());
        meta.add(A2MetaText(repeat));
      }
    }
    if (item.kind == DayItemKind.allocation &&
        item.start != null &&
        item.end != null) {
      meta.add(
        A2MetaText(
          l.plannedRangeLabel(
            '${DateFormatters.formatTime(item.start!)}–'
            '${DateFormatters.formatTime(item.end!)}',
          ),
          color: ds.ink3,
        ),
      );
    }
    // A deadline that already has a plan keeps both facts: the row still
    // shows when it is due, and its meta says when the user intends to do it.
    final planStart = item.kind == DayItemKind.deadline
        ? _planByTodo[item.todoId]?.start
        : null;
    if (planStart != null) {
      if (meta.isNotEmpty) meta.add(const A2Sep());
      meta.add(
        A2MetaText(
          l.scheduledAtLabel(
            '${DateFormat.Md(_locale).format(planStart)} '
            '${DateFormatters.formatTime(planStart)}',
          ),
          color: ds.ink3,
        ),
      );
    }
    if (done) {
      if (meta.isNotEmpty) meta.add(const A2Sep());
      meta.add(
        A2MetaText(_completedText(l, _recent?.completedAt), color: ds.ink3),
      );
    }
    final dueState = dueText == null
        ? null
        : A2MetaText(
            dueText,
            color: isOverdue ? ds.danger : ds.warn,
            weight: FontWeight.w500,
          );
    // R9.1's `.m-row`: the deadline is a second line under the meta, not a
    // right-hand gutter, and the gutter belongs to a 44px arrange target. The
    // desktop `.row` keeps the deadline in its own column and has no action.
    final phoneNote = !_phone || done || due == null
        ? null
        : Text(
            dueText!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5,
              height: 1.4,
              color: isOverdue ? ds.danger : ds.warn,
              fontFeatures: AppTypography.tabular,
              fontFamilyFallback: AppTypography.fallback,
            ),
          );
    final arrangeAction = !_phone || done || item.kind == DayItemKind.event
        ? null
        : IconButton(
            tooltip: l.scheduleTodoDesc,
            onPressed: () => _scheduleTodo(item.todo!),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            icon: Icon(
              CupertinoIcons.checkmark_square,
              size: 14,
              color: ds.faint,
            ),
          );
    final row = A2Row(
      title: item.title,
      checked: done,
      mobile: _phone,
      priority: item.todo?.priority == 3,
      meta: meta,
      note: phoneNote,
      trailing: undo ?? (arrangeAction ?? dueState),
      onToggle: item.kind == DayItemKind.event
          ? null
          : (_) => _toggleItem(item, _RecentSection.dueToday, 0),
      onTap: item.kind == DayItemKind.event
          ? () => _openEvent(item.event!)
          : () => _openTodo(item.todo!, item.occurrenceId),
    );
    return row;
  }

  /// T3's other half: when the row knows when it was completed, the meta says
  /// so, because finishing before the deadline is the fact worth keeping.
  String _completedText(AppLocalizations l, DateTime? completedAt) {
    final at = completedAt?.toLocal();
    if (at == null) return l.completed;
    return '${l.completed} ${DateFormatters.formatTime(at)}';
  }

  String _dueText(
    AppLocalizations l,
    DateTime due, {
    bool prefixToday = false,
    required bool hasClock,
  }) {
    final isToday =
        due.year == _today.year &&
        due.month == _today.month &&
        due.day == _today.day;
    final hasTime = hasClock;
    if (isToday && hasTime) {
      return prefixToday
          ? l.dueTodayTimeLabel(DateFormatters.formatTime(due))
          : l.dueValueSuffix(DateFormatters.formatTime(due));
    }
    final date = DateFormat.Md(_locale).format(due);
    return l.dueValueSuffix(
      hasTime ? '$date ${DateFormatters.formatTime(due)}' : date,
    );
  }

  bool _isOverdue(DayItem item) {
    final raw = item.todo?.dueDate;
    final due = raw?.toLocal();
    if (raw == null || due == null) return false;
    final day = DateTime(due.year, due.month, due.day);
    if (day.isBefore(_today)) return true;
    if (day.isAfter(_today)) return false;
    // A date-only deadline is due for the whole day; one with a clock turns
    // overdue the moment that clock passes (R9.1 B13).
    final hasClock = dueHasClock(raw, explicit: item.todo?.dueHasTime);
    return hasClock && due.isBefore(widget.now);
  }

  String? _repeatLabel(AppLocalizations l, String? rule) {
    if (rule == null || rule.isEmpty) return null;
    if (rule.contains('FREQ=DAILY')) return l.repeatDaily;
    if (rule.contains('FREQ=WEEKLY')) {
      final byDay = RegExp(r'BYDAY=([A-Z,]+)').firstMatch(rule)?.group(1);
      final days = _weekdays(byDay);
      return days.isEmpty ? l.repeatWeekly : '${l.repeatWeekly} · $days';
    }
    if (rule.contains('FREQ=MONTHLY')) return l.repeatMonthly;
    if (rule.contains('FREQ=YEARLY')) return l.repeatYearly;
    return null;
  }

  String _weekdays(String? byDay) {
    if (byDay == null || byDay.isEmpty) return '';
    const codes = ['MO', 'TU', 'WE', 'TH', 'FR', 'SA', 'SU'];
    final names = <String>[];
    for (final entry in byDay.split(',')) {
      final code = entry.trim().toUpperCase();
      final index = codes.indexWhere(code.endsWith);
      if (index < 0) continue;
      final day = DateTime(2024, 1, 1 + index);
      names.add(DateFormat.E(_locale).format(day));
    }
    return names.join('、');
  }

  String? _calendarName(Todo todo) {
    final calendars = ref.read(calendarsProvider).valueOrNull ?? const [];
    for (final calendar in calendars) {
      if (calendar.id == todo.calendarId) return calendar.name;
    }
    return null;
  }

  Widget _missedInstanceRow(
    ProjectedTaskInstance instance, {
    _RecentSection section = _RecentSection.missed,
    int index = 0,
    int missedCount = 1,
  }) {
    final ds = context.ds;
    final l = AppLocalizations.of(context)!;
    final calendar = _calendarName(instance.todo);
    final repeat = _repeatLabel(l, instance.todo.rrule);
    final due =
        instance.occurrence.resolvedStartInstant?.toLocal() ??
        DateTime.tryParse(instance.occurrence.displayLabel);
    final dueLabel = due == null
        ? null
        : _dueText(
            l,
            due,
            hasClock: instance.occurrence.resolvedStartInstant != null,
          );
    final undo =
        _recent != null &&
            _recent!.section == section &&
            _recentMatches(instance.todo.id, instance.occurrenceId)
        ? _recent
        : null;
    return _maybeHover(
      builder: (background) => A2Row(
        title: instance.todo.summary,
        checked: undo != null,
        mobile: _phone,
        background: background,
        meta: [
          if (calendar != null) A2MetaText(calendar),
          if (repeat != null) ...[
            if (calendar != null) const A2Sep(),
            A2MetaText(repeat),
          ],
          const A2Sep(),
          A2MetaText(
            _phone
                ? l.missedTimes(missedCount)
                : l.missedOccurrences(missedCount),
            color: ds.danger,
            weight: FontWeight.w600,
          ),
        ],
        note: !_phone || dueLabel == null
            ? null
            : Text(
                dueLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  height: 1.4,
                  color: ds.danger,
                  fontFeatures: AppTypography.tabular,
                  fontFamilyFallback: AppTypography.fallback,
                ),
              ),
        onToggle: (_) => _toggleMissed(instance, index),
        onTap: () => _openTodo(instance.todo, instance.occurrenceId),
        trailing: undo != null
            ? _undoAction(undo)
            : !_phone && dueLabel != null
            ? Text(
                dueLabel,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: ds.danger,
                  fontFeatures: AppTypography.tabular,
                  fontFamilyFallback: AppTypography.fallback,
                ),
              )
            : null,
      ),
    );
  }

  Widget _completedTodoRow(Todo todo) {
    final calendar = _calendarName(todo);
    return _maybeHover(
      builder: (background) => A2Row(
        title: todo.summary,
        checked: true,
        mobile: _phone,
        background: background,
        meta: [if (calendar != null) A2MetaText(calendar)],
        // A completed row cannot be completed again; tapping its check undoes
        // the completion through the same writer, occurrence id and all.
        onToggle: (_) => _setCompleted(todo, null, false),
        onTap: () => _openTodo(todo),
      ),
    );
  }

  Widget _completedInstanceRow(ProjectedTaskInstance instance) {
    final calendar = _calendarName(instance.todo);
    return _maybeHover(
      builder: (background) => A2Row(
        title: instance.todo.summary,
        checked: true,
        mobile: _phone,
        background: background,
        meta: [
          A2MetaText(instance.occurrence.displayLabel),
          if (calendar != null) ...[const A2Sep(), A2MetaText(calendar)],
        ],
        onToggle: (_) =>
            _setCompleted(instance.todo, instance.occurrenceId, false),
        onTap: () => _openTodo(instance.todo, instance.occurrenceId),
      ),
    );
  }

  Widget _seriesRow(Todo todo) {
    final calendar = _calendarName(todo);
    return _maybeHover(
      builder: (background) => A2Row(
        title: todo.summary,
        showCheck: false,
        mobile: _phone,
        background: background,
        meta: [if (calendar != null) A2MetaText(calendar)],
        onTap: () => _openTodo(todo),
      ),
    );
  }

  /// A disclosure that is a row, not a section head: 13/400 tertiary text in
  /// the title column, exactly as the design prints "还有 N 项 · 展开全部".
  Widget _entryRow(
    String label, {
    required VoidCallback onTap,
    double paddingLeft = 12,
  }) {
    final ds = context.ds;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: EdgeInsets.fromLTRB(paddingLeft, 8, 16, 8),
          child: Row(
            children: [
              const SizedBox(width: kA2CheckSlot),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    color: ds.ink3,
                    fontFamilyFallback: AppTypography.fallback,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Desktop rows highlight on hover, matching the todo list. On touch there
  /// is no hover, so the extra state is not installed at all.
  Widget _maybeHover({required Widget Function(Color? background) builder}) {
    if (!isWorkspaceLayout(context)) return builder(null);
    return _HoverWrap(
      builder: (hovered) => builder(hovered ? context.ds.surface2 : null),
    );
  }
}

/// Which section a just-completed row belongs to, so it can be re-inserted
/// where it stood instead of appearing somewhere it never lived.
enum _RecentSection {
  now,
  upcoming,
  ended,
  dueToday,
  overdue,
  missed,
  unplanned,
}

class _RecentCompletion {
  const _RecentCompletion({
    required this.todo,
    required this.occurrenceId,
    required this.label,
    required this.section,
    required this.index,
    required this.completedAt,
    this.item,
    this.instance,
  });

  final Todo todo;
  final String? occurrenceId;
  final String label;
  final _RecentSection section;
  final int index;
  final DateTime completedAt;
  final DayItem? item;
  final ProjectedTaskInstance? instance;
}

class _HoverWrap extends StatefulWidget {
  const _HoverWrap({required this.builder});

  final Widget Function(bool hovered) builder;

  @override
  State<_HoverWrap> createState() => _HoverWrapState();
}

class _HoverWrapState extends State<_HoverWrap> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: widget.builder(_hovered),
    );
  }
}

/// The date head's separator. It is its own widget so the dot sits on the
/// text's optical centre rather than inheriting the 31px line box.
class _HeadSep extends StatelessWidget {
  const _HeadSep();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      child: Text(
        '·',
        style: R9Type.pageContext.copyWith(color: context.ds.faint),
      ),
    );
  }
}

/// The phone's `.m-top`: a 21/600 date on the left, the weekday at the far
/// right of the text column, then the 44px actions. It is one line and 56
/// high; the desktop's 31/600 head is a page head, not this bar.
class _MobileDateHead extends StatelessWidget {
  const _MobileDateHead({
    required this.date,
    required this.weekday,
    required this.actions,
  });

  final String date;
  final String weekday;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Container(
      height: 56,
      padding: const EdgeInsets.only(left: 18, right: 4),
      decoration: BoxDecoration(
        color: ds.bg,
        border: Border(bottom: BorderSide(color: ds.line)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Flexible(
            child: Text(
              date,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              // `.m-top` prints the date at 21, not the desktop page's 31: the
              // head is one line shared with the weekday and the search tap,
              // and a 26px date ellipsized "12 月 6 日" on a 390 window.
              style: R9Type.pageContext.copyWith(
                fontSize: 21,
                fontWeight: FontWeight.w600,
                color: ds.ink,
                height: 1.25,
              ),
            ),
          ),
          const Spacer(),
          Text(
            weekday,
            style: R9Type.pageContext.copyWith(
              fontSize: 13,
              color: ds.ink3,
              height: 1.3,
            ),
          ),
          const SizedBox(width: 6),
          ...actions,
        ],
      ),
    );
  }
}
