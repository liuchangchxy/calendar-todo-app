import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/local/database/app_database.dart';
import '../../../domain/providers/search_provider.dart';
import '../../../l10n/r9_strings.dart';
import '../composer_draft.dart';
import '../data.dart';
import '../format.dart';
import '../primitives.dart';
import '../state.dart';
import '../tokens.dart';

/// R9.1 Search.
///
/// One debounce layer, relevance tiers from the database, the two kinds paged
/// independently, keyboard navigation over exactly the rows on screen, and a
/// return contract that restores the query, the selection and the scroll offset
/// after a detail or a search-created draft (search-ai.js, S33/S34/S35/H01).
///
/// Desktop renders it as the prototype's centred overlay over a dimmed
/// workspace; the phone renders the same body as a full page with a back
/// button (`m-search-page`).
class R9SearchPage extends ConsumerStatefulWidget {
  const R9SearchPage({super.key, this.overlay = false, this.initialQuery});

  /// True on desktop, where the shell floats this over the workspace.
  final bool overlay;

  /// Query carried by `/search?q=…`. A deep link must land on its results,
  /// not on an empty box.
  final String? initialQuery;

  @override
  ConsumerState<R9SearchPage> createState() => _R9SearchPageState();
}

class _R9SearchPageState extends ConsumerState<R9SearchPage> {
  static const _debounce = Duration(milliseconds: 120);

  final _controller = TextEditingController();
  final _scroll = ScrollController();
  late final FocusNode _focus = FocusNode(onKeyEvent: _onKey);

  Timer? _timer;

  /// The query whose rows are actually painted. A row may only be opened while
  /// it still belongs to this query (S33).
  String _painted = '';

  /// One key per painted row so keyboard selection can scroll it into view.
  final _rowKeys = <String, GlobalKey>{};

  @override
  void initState() {
    super.initState();
    final saved = ref.read(r9SearchProvider);
    final initial = (widget.initialQuery ?? '').trim();
    final seededFromLink = initial.isNotEmpty && saved.query.trim().isEmpty;
    if (seededFromLink) {
      _painted = initial;
      _controller.text = initial;
    } else {
      _painted = saved.query.trim();
      _controller.text = saved.query;
    }
    _scroll.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // A provider may not be modified during initState; publish the linked
      // query now that the tree is settled.
      if (seededFromLink) {
        ref.read(r9SearchProvider.notifier).setQuery(initial);
      }
      _focus.requestFocus();
      _restoreScroll();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    _scroll.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _restoreScroll() {
    final pending = ref.read(r9SearchProvider).pendingScroll;
    if (pending == null) return;
    ref.read(r9SearchProvider.notifier).consumeScroll();
    if (!_scroll.hasClients) return;
    _scroll.jumpTo(pending.clamp(0, _scroll.position.maxScrollExtent));
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final position = _scroll.position;
    if (position.pixels + position.viewportDimension <
        position.maxScrollExtent - 32) {
      return;
    }
    _loadMore();
  }

  void _loadMore() {
    final query = _painted;
    if (query.isEmpty) return;
    final session = ref.read(searchSessionProvider(query).notifier);
    session.loadMore();
  }

  void _onChanged(String value) {
    ref.read(r9SearchProvider.notifier).setQuery(value);
    _timer?.cancel();
    final mine = value;
    _timer = Timer(_debounce, () {
      if (!mounted || _controller.text != mine) return;
      setState(() {
        _painted = mine.trim();
        _rowKeys.clear();
      });
    });
  }

  /// Paint synchronously before a keyboard action: an Enter during a pending
  /// debounce must never open a row from the previous query (S34).
  void _syncPaint() {
    final value = _controller.text.trim();
    if (value == _painted) return;
    setState(() {
      _painted = value;
      _rowKeys.clear();
    });
    ref.read(r9SearchProvider.notifier).setQuery(_controller.text);
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    // U60: during an IME composition Enter/Escape belong to the candidate
    // window; acting here would close Search or open a row mid-word.
    if (_controller.value.composing.isValid) return KeyEventResult.ignored;

    switch (event.logicalKey) {
      case LogicalKeyboardKey.escape:
        _close();
        return KeyEventResult.handled;
      case LogicalKeyboardKey.arrowDown:
        _moveSelection(1);
        return KeyEventResult.handled;
      case LogicalKeyboardKey.arrowUp:
        _moveSelection(-1);
        return KeyEventResult.handled;
      case LogicalKeyboardKey.enter:
      case LogicalKeyboardKey.numpadEnter:
        _openSelected();
        return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _moveSelection(int delta) {
    _syncPaint();
    _timer?.cancel();
    final items = _items();
    final search = ref.read(r9SearchProvider);
    if (items.isEmpty) {
      ref.read(r9SearchProvider.notifier).setSelected(-1);
      return;
    }
    final next = (search.selected + delta).clamp(0, items.length - 1);
    ref.read(r9SearchProvider.notifier).setSelected(next);
    _revealSelected(next);
  }

  void _revealSelected(int index) {
    final items = _items();
    if (index < 0 || index >= items.length) return;
    final key = _rowKeys[items[index].key];
    final context = key?.currentContext;
    if (context != null) {
      Scrollable.ensureVisible(
        context,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        duration: R9Motion.fast,
      );
    }
  }

  void _openSelected() {
    _timer?.cancel();
    _syncPaint();
    final items = _items();
    final selected = ref.read(r9SearchProvider).selected;
    if (selected < 0 || selected >= items.length) return;
    _open(items[selected]);
  }

  void _close() {
    // `closeSearch()` without keepReturn: the query is forgotten.
    ref.read(r9WorkspaceProvider.notifier).closeOverlay();
  }

  void _open(_SearchItem item) {
    final search = ref.read(r9SearchProvider);
    final scroll = _scroll.hasClients ? _scroll.offset : 0.0;
    ref.read(r9SearchProvider.notifier)
      ..setSelected(item.index)
      ..remember(scroll: scroll);
    final workspace = ref.read(r9WorkspaceProvider.notifier);
    if (item.kind == _SearchKind.todo) {
      workspace.openTodo(item.id, occurrence: item.occurrence);
    } else {
      workspace.openEvent(item.id, occurrenceStart: item.occurrenceStart);
    }
    // `openTodo` clears the overlay; `returnPending` is what brings Search back
    // when the detail closes (core.js closeDetail).
    debugPrint(
      'r9 search: opened ${item.kind.name} ${item.id} '
      'sel=${search.selected}',
    );
  }

  List<_SearchItem> _items() {
    if (_painted.isEmpty) return const [];
    final results = ref.read(searchSessionProvider(_painted)).valueOrNull;
    if (results == null) return const [];
    final calendars = ref.read(r9CalendarsProvider);
    final items = <_SearchItem>[];
    for (final todo in results.todos) {
      items.add(_SearchItem.todo(todo, items.length, calendars));
    }
    for (final event in results.events) {
      items.add(_SearchItem.event(event, items.length, calendars));
    }
    return items;
  }

  Future<void> _create(R9ComposerKind kind) async {
    final query = _painted;
    final search = ref.read(r9SearchProvider);
    final origin = search.origin;
    final scroll = _scroll.hasClients ? _scroll.offset : 0.0;
    final seed = R9ComposerSeed(
      kind: kind,
      origin: r9ComposerOriginFor(origin),
      date: origin == R9View.calendar
          ? ref.read(r9WorkspaceProvider).browseDate
          : null,
      title: query.isEmpty ? null : query,
      fromSearch: true,
      fresh: true,
    );

    final draft = ref.read(r9ComposerProvider);
    var effectiveSeed = seed;
    if (draft != null && draft.hasContent && !draft.isEditing) {
      // S36: creating from Search is an explicit new object; a live draft of
      // another kind goes through the same keep/discard confirmation as every
      // other entry instead of being silently replaced.
      final choice = await _confirmDraftReplacement();
      if (choice == null || !mounted) return;
      if (choice == _DraftChoice.keep) {
        ref.read(r9ComposerOpenProvider.notifier).state = true;
        ref.read(r9SearchProvider.notifier)
          ..setQuery(query)
          ..remember(scroll: scroll);
        return;
      }
      // The user chose "放弃旧稿并新建": the old draft must actually be
      // replaced, not silently kept by `open()`'s fresh-entry guard.
      effectiveSeed = seed.confirmReplace();
    }

    openR9Composer(ref, effectiveSeed);
    // `openR9Composer` closes the overlay, which resets Search. Restore the
    // session so closing the draft (or a detail it opens) comes back here.
    ref.read(r9SearchProvider.notifier)
      ..setQuery(query)
      ..remember(scroll: scroll);
  }

  Future<_DraftChoice?> _confirmDraftReplacement() {
    return showDialog<_DraftChoice>(
      context: context,
      barrierColor: context.r9.scrim,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: dialogContext.r9.surface,
        title: Text(r9s.draftExistsTitle, style: R9Type.sheetTitle),
        content: Text(
          r9s.draftExistsBody,
          style: R9Type.body.copyWith(color: dialogContext.r9.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(r9s.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(_DraftChoice.keep),
            child: Text(r9s.keepDraft),
          ),
          TextButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(_DraftChoice.replace),
            child: Text(
              r9s.discardAndNew,
              style: TextStyle(color: dialogContext.r9.danger),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    final search = ref.watch(r9SearchProvider);
    final query = _painted;
    final async = query.isEmpty
        ? null
        : ref.watch(searchSessionProvider(query));
    final results = async?.valueOrNull;
    final loading = async != null && async.isLoading && results == null;
    final failed = async?.hasError ?? false;
    final items = query.isEmpty ? const <_SearchItem>[] : _items();

    final body = _resultsBody(
      context,
      query: query,
      results: results,
      loading: loading,
      failed: failed,
      onRetry: () => ref.invalidate(searchSessionProvider(query)),
      items: items,
      selected: search.selected,
    );

    if (widget.overlay) {
      final size = MediaQuery.sizeOf(context);
      return Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _close,
              child: ColoredBox(
                // `.search-ov` dims with pure black (`oklch(0% 0 0 / .22)`,
                // `.55` in dark). Tinting with ink instead left the workspace
                // 5 levels lighter than the prototype's.
                color: Colors.black.withValues(
                  alpha: context.r9Dark ? 0.55 : 0.22,
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: EdgeInsets.only(top: size.height * 0.12),
              child: _panel(context, body),
            ),
          ),
        ],
      );
    }

    // Phone: the same body as a page with a back affordance.
    return ColoredBox(
      color: ds.bg,
      child: Column(
        children: [
          _mobileHeader(context),
          Expanded(child: body),
        ],
      ),
    );
  }

  Widget _panel(BuildContext context, Widget body) {
    final ds = context.r9;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 660, maxHeight: 640),
      child: Container(
        decoration: BoxDecoration(
          color: ds.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: ds.line),
          boxShadow: R9Shadows.two(context),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _searchRow(context, desktop: true),
            Flexible(child: body),
            _footer(context),
          ],
        ),
      ),
    );
  }

  Widget _mobileHeader(BuildContext context) {
    final ds = context.r9;
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 6, 10, 6),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: ds.line)),
      ),
      child: Row(
        children: [
          R9IconButton(
            icon: Icons.arrow_back,
            iconSize: 19,
            tooltip: r9s.close,
            onPressed: _close,
          ),
          const SizedBox(width: 2),
          Expanded(
            child: Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: ds.surface,
                border: Border.all(color: ds.line),
                borderRadius: BorderRadius.circular(R9Size.r5),
              ),
              child: Row(
                children: [
                  Icon(Icons.search, size: 14, color: ds.muted),
                  const SizedBox(width: 8),
                  Expanded(child: _input(context, mobile: true)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _searchRow(BuildContext context, {required bool desktop}) {
    final ds = context.r9;
    return Container(
      padding: EdgeInsets.fromLTRB(16, desktop ? 13 : 8, 16, 13),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: ds.lineSoft)),
      ),
      child: Row(
        children: [
          Icon(Icons.search, size: 16, color: ds.muted),
          const SizedBox(width: 10),
          Expanded(child: _input(context, mobile: false)),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              color: ds.bg,
              border: Border.all(color: ds.line),
              borderRadius: BorderRadius.circular(3),
            ),
            child: Text(
              'Esc',
              style: R9Type.micro.copyWith(fontSize: 9.5, color: ds.faint),
            ),
          ),
        ],
      ),
    );
  }

  Widget _input(BuildContext context, {required bool mobile}) {
    final ds = context.r9;
    return TextField(
      controller: _controller,
      focusNode: _focus,
      onChanged: _onChanged,
      textInputAction: TextInputAction.search,
      style: R9Type.composerInput.copyWith(
        fontSize: mobile ? 14 : 15,
        fontWeight: FontWeight.w400,
        color: ds.ink,
      ),
      decoration: InputDecoration(
        isCollapsed: true,
        hintText: mobile ? r9s.searchPlaceholderMobile : r9s.searchPlaceholder,
        hintStyle: R9Type.composerInput.copyWith(
          fontSize: mobile ? 14 : 15,
          fontWeight: FontWeight.w400,
          color: ds.faint,
        ),
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        disabledBorder: InputBorder.none,
      ),
    );
  }

  Widget _footer(BuildContext context) {
    final ds = context.r9;
    Widget tip(IconData icon, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 10, color: ds.muted),
        const SizedBox(width: 4),
        Text(label, style: R9Type.micro.copyWith(color: ds.muted)),
      ],
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: ds.surface2,
        border: Border(top: BorderSide(color: ds.lineSoft)),
      ),
      // English tips are longer than the Chinese ones; let the trailing status
      // shrink instead of overflowing the 660px panel.
      child: Row(
        children: [
          tip(Icons.chevron_right, r9s.searchOpenTip),
          const SizedBox(width: 12),
          tip(Icons.keyboard, r9s.searchEscTip),
          const SizedBox(width: 12),
          // search-ai.js footer: `Esc 关闭 · ⌘K 全局搜索 · 输入即可搜索`.
          tip(Icons.keyboard_command_key, r9s.searchGlobalTip),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              _painted.isEmpty ? r9s.searchTypeToSearch : r9s.searchLiveFilter,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.end,
              style: R9Type.micro.copyWith(color: ds.muted),
            ),
          ),
        ],
      ),
    );
  }

  Widget _resultsBody(
    BuildContext context, {
    required String query,
    required SearchResults? results,
    required bool loading,
    required bool failed,
    required VoidCallback onRetry,
    required List<_SearchItem> items,
    required int selected,
  }) {
    final ds = context.r9;
    if (query.isEmpty) return _emptyState(context);
    if (loading) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 34),
        child: Center(
          child: Text(
            r9s.searchLoading,
            style: R9Type.meta.copyWith(color: ds.muted),
          ),
        ),
      );
    }
    // A failed query is not "nothing found": it must not invite the user to
    // create a duplicate of something that already exists.
    if (failed) {
      return ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(20, 26, 20, 22),
        children: [
          Text(
            r9s.searchFailed,
            style: R9Type.sectionTitle.copyWith(fontSize: 14, color: ds.ink),
          ),
          const SizedBox(height: 10),
          Text(
            r9s.searchFailedBody,
            style: R9Type.body.copyWith(fontSize: 12, color: ds.muted),
          ),
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerLeft,
            child: R9Button(label: r9s.retry, onPressed: onRetry),
          ),
        ],
      );
    }
    if (results == null || results.isEmpty) {
      return _noResults(context, query);
    }

    final todos = results.todos;
    final events = results.events;
    final more =
        (results.hasMoreTodos ? 1 : 0) + (results.hasMoreEvents ? 1 : 0);
    final children = <Widget>[];
    var todoHead = false;
    var eventHead = false;
    for (final item in items) {
      if (item.kind == _SearchKind.todo && !todoHead) {
        children.add(_groupHead(context, r9s.todosCount(todos.length)));
        todoHead = true;
      }
      if (item.kind == _SearchKind.event && !eventHead) {
        children.add(_groupHead(context, r9s.eventsCount(events.length)));
        eventHead = true;
      }
      final key = _rowKeys.putIfAbsent(
        item.key,
        () => GlobalKey(debugLabel: item.key),
      );
      children.add(
        _ResultRow(
          key: key,
          item: item,
          query: query,
          selected: item.index == selected,
          onTap: () => _open(item),
        ),
      );
    }
    if (more > 0) {
      final left =
          (results.hasMoreTodos ? 1 : 0) + (results.hasMoreEvents ? 1 : 0);
      final hidden = _remaining(results);
      children.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: R9Button(
            label: hidden > 0 ? r9s.searchMore(hidden) : r9s.searchMorePlain,
            onPressed: left > 0 ? _loadMore : null,
          ),
        ),
      );
    }

    return ListView(
      controller: _scroll,
      shrinkWrap: true,
      padding: const EdgeInsets.only(top: 6, bottom: 10),
      children: children,
    );
  }

  int _remaining(SearchResults results) {
    // The DAO returns at most a page at a time; `hasMore` is the honest signal.
    // The prototype names the count it knows it has not painted, so report the
    // number of pages still flagged rather than inventing a total.
    var count = 0;
    if (results.hasMoreTodos) count += kSearchPageSize;
    if (results.hasMoreEvents) count += kSearchPageSize;
    return count;
  }

  Widget _groupHead(BuildContext context, String label) {
    final ds = context.r9;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 3),
      child: Text(
        label.toUpperCase(),
        style: R9Type.micro.copyWith(
          fontSize: 10,
          letterSpacing: 1.2,
          fontWeight: FontWeight.w600,
          color: ds.muted,
        ),
      ),
    );
  }

  Widget _emptyState(BuildContext context) {
    final ds = context.r9;
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(20, 26, 20, 22),
      children: [
        Text(
          r9s.searchEmptyTitle,
          style: R9Type.sectionTitle.copyWith(fontSize: 14, color: ds.ink),
        ),
        const SizedBox(height: 10),
        Text(
          r9s.searchEmptyBody,
          style: R9Type.body.copyWith(fontSize: 12, color: ds.muted),
        ),
        const SizedBox(height: 16),
        Text(
          r9s.searchCanSearch.toUpperCase(),
          style: R9Type.micro.copyWith(
            fontSize: 10,
            letterSpacing: 1.2,
            fontWeight: FontWeight.w600,
            color: ds.muted,
          ),
        ),
        for (final hint in [
          r9s.searchHintTodo,
          r9s.searchHintEvent,
          r9s.searchHintTag,
        ])
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 5, 16, 5),
            child: Row(
              children: [
                Container(
                  width: 4,
                  height: 4,
                  decoration: BoxDecoration(
                    color: ds.faint,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    hint,
                    style: R9Type.body.copyWith(fontSize: 11.5, color: ds.ink2),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 10),
        Text(
          r9s.searchNoFakeRecent,
          style: R9Type.micro.copyWith(
            fontSize: 11,
            color: ds.muted,
            height: 1.6,
          ),
        ),
        const SizedBox(height: 14),
        _createButtons(context),
      ],
    );
  }

  Widget _noResults(BuildContext context, String query) {
    final ds = context.r9;
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(20, 26, 20, 22),
      children: [
        Text(
          r9s.noResults(query),
          style: R9Type.sectionTitle.copyWith(fontSize: 14, color: ds.ink),
        ),
        const SizedBox(height: 10),
        Text(
          r9s.searchCreateHint(query),
          style: R9Type.body.copyWith(fontSize: 12, color: ds.muted),
        ),
        const SizedBox(height: 14),
        _createButtons(context),
      ],
    );
  }

  Widget _createButtons(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: R9Button(
            label: r9s.searchCreateTodo,
            variant: R9ButtonVariant.primary,
            onPressed: () => _create(R9ComposerKind.todo),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: R9Button(
            label: r9s.searchCreateEvent,
            onPressed: () => _create(R9ComposerKind.event),
          ),
        ),
      ],
    );
  }
}

enum _DraftChoice { keep, replace }

enum _SearchKind { todo, event }

class _SearchItem {
  const _SearchItem({
    required this.kind,
    required this.id,
    required this.index,
    required this.title,
    required this.meta,
    required this.badge,
    required this.color,
    required this.occurrence,
    required this.occurrenceStart,
  });

  factory _SearchItem.todo(Todo todo, int index, Map<int, Calendar> calendars) {
    final due = todo.dueDate;
    final recurring = r9TodoRecurring(todo);
    final meta = [
      r9CalendarName(calendars, todo.calendarId),
      // search-ai.js rowMeta: `学习 · 12/7 截止` — the short date only, no
      // clock, even when the deadline carries a time.
      if (due != null) '${r9MdShort(due)} ${r9s.searchDueSuffix}',
      if (recurring) r9RepeatLabel(todo.rrule ?? todo.recurrenceRule),
    ].join(' · ');
    final badge = r9TodoDone(todo)
        ? r9s.badgeDone
        : recurring
        ? r9s.badgeRecurringTodo
        : r9s.badgeTodo;
    return _SearchItem(
      kind: _SearchKind.todo,
      id: todo.id,
      index: index,
      title: todo.summary,
      meta: meta,
      badge: badge,
      color: r9ColorFromHex(
        calendars[todo.calendarId]?.color,
        fallback: const Color(0xFF5F7183),
      ),
      occurrence: null,
      occurrenceStart: null,
    );
  }

  factory _SearchItem.event(
    Event event,
    int index,
    Map<int, Calendar> calendars,
  ) {
    final recurring = event.rrule != null && event.rrule!.isNotEmpty;
    final start = event.startDt;
    final end = event.endDt;
    final meta = [
      // search-ai.js uses `U.mdShort` for the event date too: `12/7 · 10:00–11:00`.
      r9MdShort(start),
      event.isAllDay ? r9s.allDay : '${r9Clock(start)}–${r9Clock(end)}',
      r9CalendarName(calendars, event.calendarId),
      if ((event.location ?? '').trim().isNotEmpty) event.location!.trim(),
    ].join(' · ');
    return _SearchItem(
      kind: _SearchKind.event,
      id: event.id,
      index: index,
      title: event.summary,
      meta: meta,
      badge: recurring ? r9s.badgeRecurringEvent : r9s.badgeEvent,
      color: r9ColorFromHex(
        calendars[event.calendarId]?.color,
        fallback: const Color(0xFF5F7183),
      ),
      occurrence: null,
      occurrenceStart: recurring ? null : r9Day(start),
    );
  }

  final _SearchKind kind;
  final int id;
  final int index;
  final String title;
  final String meta;
  final String badge;
  final Color color;
  final String? occurrence;
  final DateTime? occurrenceStart;

  String get key => '${kind.name}-$id';
}

class _ResultRow extends StatelessWidget {
  const _ResultRow({
    super.key,
    required this.item,
    required this.query,
    required this.selected,
    required this.onTap,
  });

  final _SearchItem item;
  final String query;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return Material(
      color: selected ? ds.surface2 : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        hoverColor: ds.surface2,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          child: Row(
            children: [
              SizedBox(
                width: 18,
                child: Icon(
                  item.kind == _SearchKind.todo
                      ? Icons.checklist_rtl
                      : Icons.calendar_today_outlined,
                  size: 13,
                  color: ds.muted,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text.rich(
                      _highlight(
                        item.title,
                        query,
                        R9Type.meta.copyWith(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: ds.ink,
                        ),
                        ds.primarySoft,
                        ds.ink,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Container(
                          width: 5,
                          height: 5,
                          decoration: BoxDecoration(
                            color: item.color,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text.rich(
                            _highlight(
                              item.meta,
                              query,
                              R9Type.micro.copyWith(
                                fontSize: 11,
                                color: ds.muted,
                              ),
                              ds.primarySoft,
                              ds.ink,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                height: 17,
                padding: const EdgeInsets.symmetric(horizontal: 5),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: ds.surface3,
                  borderRadius: BorderRadius.circular(3),
                ),
                child: Text(
                  item.badge,
                  style: R9Type.micro.copyWith(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: ds.ink2,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The prototype highlights the first case-insensitive hit of the query in
  /// both the title and the meta line (`DS.hl`).
  static TextSpan _highlight(
    String text,
    String query,
    TextStyle base,
    Color matchBackground,
    Color matchColor,
  ) {
    final needle = query.trim();
    if (needle.isEmpty) return TextSpan(text: text, style: base);
    final lower = text.toLowerCase();
    final index = lower.indexOf(needle.toLowerCase());
    if (index < 0) return TextSpan(text: text, style: base);
    return TextSpan(
      style: base,
      children: [
        TextSpan(text: text.substring(0, index)),
        TextSpan(
          text: text.substring(index, index + needle.length),
          style: base.copyWith(
            backgroundColor: matchBackground,
            color: matchColor,
          ),
        ),
        TextSpan(text: text.substring(index + needle.length)),
      ],
    );
  }
}
