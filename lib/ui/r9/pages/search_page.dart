import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/providers/search_provider.dart';
import '../../../l10n/r9_strings.dart';
import '../data.dart';
import '../format.dart';
import '../primitives.dart';
import '../state.dart';
import '../tokens.dart';

class R9SearchPage extends ConsumerStatefulWidget {
  const R9SearchPage({super.key});

  @override
  ConsumerState<R9SearchPage> createState() => _R9SearchPageState();
}

class _R9SearchPageState extends ConsumerState<R9SearchPage> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  Timer? _debounce;
  String _query = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _focus.requestFocus());
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(kSearchDebounce, () {
      if (mounted) setState(() => _query = value.trim());
    });
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    final calendars = ref.watch(r9CalendarsProvider);
    final today = r9Day(ref.watch(r9ClockProvider));
    final results = _query.isEmpty
        ? null
        : ref.watch(searchResultsProvider(_query)).valueOrNull;

    final body = ListView(
      padding: EdgeInsets.fromLTRB(
        context.r9Desktop ? 26 : 16,
        10,
        context.r9Desktop ? 26 : 16,
        24,
      ),
      children: [
        if (_query.isEmpty)
          R9EmptyState(
            title: r9s.searchTitle,
            body: r9s.searchBody,
            compact: true,
          )
        else if (results == null)
          const Padding(
            padding: EdgeInsets.only(top: 24),
            child: Center(child: CircularProgressIndicator()),
          )
        else ...[
          if (results.todos.isNotEmpty) ...[
            R9SectionHead(label: r9s.todosCount(results.todos.length)),
            for (final todo in results.todos)
              _ResultRow(
                color: r9CalendarColor(calendars, todo.calendarId, context),
                title: todo.summary,
                meta: [
                  r9CalendarName(calendars, todo.calendarId),
                  r9DeadlineLabel(todo, today),
                ].join(' · '),
                onTap: () {
                  ref.read(r9WorkspaceProvider.notifier).openTodo(todo.id);
                  ref.read(r9WorkspaceProvider.notifier).closeOverlay();
                },
              ),
          ],
          if (results.events.isNotEmpty) ...[
            R9SectionHead(label: r9s.eventsCount(results.events.length)),
            for (final event in results.events)
              _ResultRow(
                color: r9CalendarColor(calendars, event.calendarId, context),
                title: event.summary,
                meta: [
                  '${r9Md(event.startDt)} ${r9WeekdayShort(event.startDt)}',
                  if (!event.isAllDay) r9Clock(event.startDt),
                  r9CalendarName(calendars, event.calendarId),
                ].join(' · '),
                onTap: () {
                  ref.read(r9WorkspaceProvider.notifier).openEvent(event.id);
                  ref.read(r9WorkspaceProvider.notifier).closeOverlay();
                },
              ),
          ],
          if (results.isEmpty)
            R9EmptyState(
              title: r9s.noResults(_query),
              body: r9s.noResultsBody,
              compact: true,
            ),
        ],
      ],
    );

    return Container(
      color: ds.bg,
      child: Column(
        children: [
          Container(
            height: 60,
            padding: EdgeInsets.symmetric(
              horizontal: context.r9Desktop ? 22 : 10,
            ),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: ds.line)),
            ),
            child: Row(
              children: [
                Icon(Icons.search, size: 16, color: ds.muted),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _controller,
                    focusNode: _focus,
                    onChanged: _onChanged,
                    style: R9Type.composerInput.copyWith(
                      fontSize: 16,
                      color: ds.ink,
                    ),
                    decoration: InputDecoration.collapsed(
                      hintText: r9s.search,
                      hintStyle: R9Type.composerInput.copyWith(
                        fontSize: 16,
                        color: ds.faint,
                      ),
                      border: InputBorder.none,
                    ),
                    onSubmitted: (value) {
                      _debounce?.cancel();
                      setState(() => _query = value.trim());
                    },
                  ),
                ),
                if (_controller.text.isNotEmpty)
                  R9IconButton(
                    icon: Icons.close,
                    iconSize: 14,
                    onPressed: () {
                      _controller.clear();
                      setState(() => _query = '');
                      _focus.requestFocus();
                    },
                  ),
                R9IconButton(
                  icon: Icons.close,
                  iconSize: 16,
                  onPressed: () =>
                      ref.read(r9WorkspaceProvider.notifier).closeOverlay(),
                ),
              ],
            ),
          ),
          Expanded(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: body,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultRow extends StatelessWidget {
  const _ResultRow({
    required this.color,
    required this.title,
    required this.meta,
    required this.onTap,
  });

  final Color color;
  final String title;
  final String meta;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 54),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: ds.lineSoft)),
        ),
        child: Row(
          children: [
            R9Dot(color: color, size: 7),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(height: 8),
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: R9Type.rowTitle.copyWith(
                      fontSize: 14,
                      color: ds.ink,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    meta,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: R9Type.meta.copyWith(color: ds.muted),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
            Icon(Icons.chevron_right, size: 14, color: ds.faint),
          ],
        ),
      ),
    );
  }
}
