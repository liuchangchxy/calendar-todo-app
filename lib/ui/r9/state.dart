import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'format.dart';

enum R9View { today, todo, calendar, me }

enum R9TodoMode { unscheduled, all, due }

enum R9Overlay { none, settings, account, search, ai }

class R9Workspace {
  const R9Workspace({
    this.view = R9View.today,
    required this.browseDate,
    this.todoMode = R9TodoMode.all,
    this.overlay = R9Overlay.none,
    this.todoDetailId,
    this.todoOccurrence,
    this.eventDetailId,
    this.eventOccurrenceStart,
    this.lastEventOccurrence = const {},
    this.calendarFilterId,
    this.tagFilterId,
    this.settingsSection,
    this.planOpen = true,
    this.expandedGroups = const {},
    this.railStart,
  });

  final R9View view;
  final DateTime browseDate;
  final R9TodoMode todoMode;
  final R9Overlay overlay;
  final int? todoDetailId;
  final String? todoOccurrence;
  final int? eventDetailId;
  final DateTime? eventOccurrenceStart;

  /// `detail.js S.lastOcc`: the instance each event was last viewed at, so
  /// 回到本次 returns to the same date rather than today's occurrence.
  final Map<int, DateTime> lastEventOccurrence;
  final int? calendarFilterId;
  final int? tagFilterId;

  /// Which settings section the overlay opens on. External entries (Me → About)
  /// set this; the settings page itself keeps its own live section after that.
  final String? settingsSection;

  /// Whether the Calendar's 待安排 planning rail is showing. The prototype
  /// defaults it open and remembers the toggle per session.
  final bool planOpen;

  /// Per-group open state, exactly like the prototype's `S.exp` map: a key
  /// present here overrides the group's default, an absent key follows it.
  /// A Set of "collapsed" keys could not express a default-closed group being
  /// opened, which is how Done and Today's due group start.
  final Map<String, bool> expandedGroups;

  /// The first day of the Todo week strip. The prototype remembers it and only
  /// reshuffles when the browse date leaves the window (`core.js` railStart).
  final DateTime? railStart;

  bool get hasDetail => todoDetailId != null || eventDetailId != null;

  bool groupOpen(String key, {bool fallback = true}) =>
      expandedGroups[key] ?? fallback;

  R9Workspace copyWith({
    R9View? view,
    DateTime? browseDate,
    R9TodoMode? todoMode,
    R9Overlay? overlay,
    Object? todoDetailId = _unset,
    Object? todoOccurrence = _unset,
    Object? eventDetailId = _unset,
    Object? eventOccurrenceStart = _unset,
    Map<int, DateTime>? lastEventOccurrence,
    Object? calendarFilterId = _unset,
    Object? tagFilterId = _unset,
    Object? settingsSection = _unset,
    bool? planOpen,
    Map<String, bool>? expandedGroups,
    Object? railStart = _unset,
  }) {
    return R9Workspace(
      view: view ?? this.view,
      browseDate: browseDate ?? this.browseDate,
      todoMode: todoMode ?? this.todoMode,
      overlay: overlay ?? this.overlay,
      todoDetailId: identical(todoDetailId, _unset)
          ? this.todoDetailId
          : todoDetailId as int?,
      todoOccurrence: identical(todoOccurrence, _unset)
          ? this.todoOccurrence
          : todoOccurrence as String?,
      eventDetailId: identical(eventDetailId, _unset)
          ? this.eventDetailId
          : eventDetailId as int?,
      eventOccurrenceStart: identical(eventOccurrenceStart, _unset)
          ? this.eventOccurrenceStart
          : eventOccurrenceStart as DateTime?,
      lastEventOccurrence: lastEventOccurrence ?? this.lastEventOccurrence,
      calendarFilterId: identical(calendarFilterId, _unset)
          ? this.calendarFilterId
          : calendarFilterId as int?,
      tagFilterId: identical(tagFilterId, _unset)
          ? this.tagFilterId
          : tagFilterId as int?,
      settingsSection: identical(settingsSection, _unset)
          ? this.settingsSection
          : settingsSection as String?,
      planOpen: planOpen ?? this.planOpen,
      expandedGroups: expandedGroups ?? this.expandedGroups,
      railStart: identical(railStart, _unset)
          ? this.railStart
          : railStart as DateTime?,
    );
  }
}

const Object _unset = Object();

class R9WorkspaceNotifier extends Notifier<R9Workspace> {
  // View preferences the prototype persists across launches (`DS.persist()`):
  // the browse date, its week strip, the to-do mode, the active filters and the
  // planning rail's open state.
  static const _prefsBrowse = 'r9_workspace_browse';
  static const _prefsRail = 'r9_workspace_rail';
  static const _prefsMode = 'r9_workspace_todo_mode';
  static const _prefsCalendar = 'r9_workspace_calendar_filter';
  static const _prefsTag = 'r9_workspace_tag_filter';
  static const _prefsPlanOpen = 'r9_workspace_plan_open';

  @override
  R9Workspace build() {
    final now = DateTime.now();
    _restore();
    return R9Workspace(browseDate: r9Day(now));
  }

  Future<void> _restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final browse = prefs.getInt(_prefsBrowse);
      final rail = prefs.getInt(_prefsRail);
      final mode = prefs.getInt(_prefsMode);
      final calendarId = prefs.getInt(_prefsCalendar);
      final tagId = prefs.getInt(_prefsTag);
      final planOpen = prefs.getBool(_prefsPlanOpen);
      var next = state;
      if (browse != null) {
        next = next.copyWith(
          browseDate: r9Day(DateTime.fromMillisecondsSinceEpoch(browse)),
        );
      }
      if (rail != null) {
        next = next.copyWith(
          railStart: r9Day(DateTime.fromMillisecondsSinceEpoch(rail)),
        );
      }
      if (mode != null && mode >= 0 && mode < R9TodoMode.values.length) {
        next = next.copyWith(todoMode: R9TodoMode.values[mode]);
      }
      if (calendarId != null || tagId != null) {
        next = next.copyWith(
          calendarFilterId: calendarId,
          tagFilterId: tagId,
        );
      }
      if (planOpen != null) next = next.copyWith(planOpen: planOpen);
      state = next;
    } catch (error) {
      debugPrint('workspace: restore failed: $error');
    }
  }

  void _persist() {
    final snapshot = state;
    unawaited(() async {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt(
          _prefsBrowse,
          snapshot.browseDate.millisecondsSinceEpoch,
        );
        final rail = snapshot.railStart;
        if (rail != null) {
          await prefs.setInt(_prefsRail, rail.millisecondsSinceEpoch);
        }
        await prefs.setInt(_prefsMode, snapshot.todoMode.index);
        final calendarId = snapshot.calendarFilterId;
        final tagId = snapshot.tagFilterId;
        if (calendarId == null) {
          await prefs.remove(_prefsCalendar);
        } else {
          await prefs.setInt(_prefsCalendar, calendarId);
        }
        if (tagId == null) {
          await prefs.remove(_prefsTag);
        } else {
          await prefs.setInt(_prefsTag, tagId);
        }
        await prefs.setBool(_prefsPlanOpen, snapshot.planOpen);
      } catch (error) {
        debugPrint('workspace: save failed: $error');
      }
    }());
  }

  void setView(R9View view) {
    state = state.copyWith(
      view: view,
      overlay: R9Overlay.none,
      todoDetailId: null,
      eventDetailId: null,
    );
  }

  void setBrowseDate(DateTime date) {
    final day = r9Day(date);
    final start = state.railStart;
    // Keep the remembered week when the new day is still inside it; only
    // reshuffle when the browse date leaves the strip.
    final keep = start != null &&
        !day.isBefore(start) &&
        day.isBefore(r9AddDays(start, 7));
    state = state.copyWith(
      browseDate: day,
      railStart: keep ? start : r9AddDays(day, -1),
    );
    _persist();
  }

  void resetRailToToday() {
    state = state.copyWith(
      browseDate: r9Day(DateTime.now()),
      railStart: r9AddDays(r9Day(DateTime.now()), -1),
    );
    _persist();
  }

  void setTodoMode(R9TodoMode mode) {
    state = state.copyWith(todoMode: mode, todoDetailId: null);
    _persist();
  }

  void setPlanOpen(bool value) {
    state = state.copyWith(planOpen: value);
    _persist();
  }

  void openTodo(int id, {String? occurrence}) {
    state = state.copyWith(
      overlay: R9Overlay.none,
      todoDetailId: id,
      todoOccurrence: occurrence,
      eventDetailId: null,
      eventOccurrenceStart: null,
    );
  }

  void openEvent(int id, {DateTime? occurrenceStart}) {
    // `detail.js S.lastOcc`: remember the instance this event was viewed at so
    // the note's 回到本次 can restore it after a detour through the series.
    final seen = {...state.lastEventOccurrence};
    if (occurrenceStart != null) {
      seen[id] = occurrenceStart;
    } else {
      seen.remove(id);
    }
    state = state.copyWith(
      overlay: R9Overlay.none,
      eventDetailId: id,
      eventOccurrenceStart: occurrenceStart,
      lastEventOccurrence: seen,
      todoDetailId: null,
      todoOccurrence: null,
    );
  }

  /// `detail.js data-series` on an event: toggles between the series entry and
  /// the instance last viewed (or today's first occurrence when none is known).
  void toggleEventSeries(int id, {DateTime? fallbackOccurrence}) {
    final current = state.eventOccurrenceStart;
    final remembered = state.lastEventOccurrence[id] ?? fallbackOccurrence;
    if (current != null) {
      // Leaving the occurrence keeps it in lastEventOccurrence (set by
      // openEvent), so 回到本次 returns to exactly this date.
      state = state.copyWith(
        eventDetailId: id,
        eventOccurrenceStart: null,
        todoDetailId: null,
        todoOccurrence: null,
      );
      return;
    }
    if (remembered == null) return;
    state = state.copyWith(
      eventDetailId: id,
      eventOccurrenceStart: remembered,
      todoDetailId: null,
      todoOccurrence: null,
    );
  }

  void closeDetail() {
    // S35/H01: a detail opened from Search returns to the same Search — query,
    // selection and scroll — instead of dropping the user into the workspace.
    final search = ref.read(r9SearchProvider);
    if (search.returnPending) {
      ref.read(r9SearchProvider.notifier).consumeReturn();
      state = state.copyWith(
        overlay: R9Overlay.search,
        todoDetailId: null,
        todoOccurrence: null,
        eventDetailId: null,
        eventOccurrenceStart: null,
      );
      return;
    }
    state = state.copyWith(
      todoDetailId: null,
      todoOccurrence: null,
      eventDetailId: null,
      eventOccurrenceStart: null,
    );
  }

  void openOverlay(R9Overlay overlay, {String? settingsSection}) {
    state = state.copyWith(
      overlay: overlay,
      settingsSection: settingsSection,
      todoDetailId: null,
      eventDetailId: null,
    );
  }

  void closeOverlay() {
    if (state.overlay == R9Overlay.search) {
      // Esc closes Search and forgets the query, exactly like `closeSearch`
      // without `keepReturn`. A return from Detail is the exception and is
      // consumed by `closeDetail`, not here.
      ref.read(r9SearchProvider.notifier).reset();
    }
    state = state.copyWith(overlay: R9Overlay.none);
  }

  /// Re-opens Search from a surface that came out of it (a search-created
  /// draft being closed, or a detail being closed). The query survives.
  void reopenSearch() {
    ref.read(r9SearchProvider.notifier).consumeReturn();
    state = state.copyWith(
      overlay: R9Overlay.search,
      todoDetailId: null,
      eventDetailId: null,
    );
  }

  void setFilter({int? calendarId, int? tagId}) {
    state = state.copyWith(calendarFilterId: calendarId, tagFilterId: tagId);
    _persist();
  }

  void clearFilter() {
    state = state.copyWith(calendarFilterId: null, tagFilterId: null);
    _persist();
  }

  void toggleGroup(String key, {bool fallback = true}) {
    final current = state.groupOpen(key, fallback: fallback);
    state = state.copyWith(
      expandedGroups: {...state.expandedGroups, key: !current},
    );
  }
}

final r9WorkspaceProvider = NotifierProvider<R9WorkspaceNotifier, R9Workspace>(
  R9WorkspaceNotifier.new,
);

/// Search's live session state.
///
/// The page itself is unmounted whenever Search closes, so the query, the
/// keyboard selection and the pending scroll offset must outlive it: that is
/// what makes "open a result, go back, land where you were" work (S33/S34/H01).
/// [returnPending] marks that a detail or a search-created draft is in front of
/// Search and closing it must come back here.
class R9SearchState {
  const R9SearchState({
    this.query = '',
    this.selected = -1,
    this.pendingScroll,
    this.returnPending = false,
    this.origin = R9View.today,
  });

  final String query;
  final int selected;
  final double? pendingScroll;
  final bool returnPending;

  /// The workspace Search was opened from. A created object lands there, not in
  /// whichever tab happens to be visible when the composer closes (C06/R16).
  final R9View origin;

  R9SearchState copyWith({
    String? query,
    int? selected,
    Object? pendingScroll = _unsetSearch,
    bool? returnPending,
    R9View? origin,
  }) => R9SearchState(
    query: query ?? this.query,
    selected: selected ?? this.selected,
    pendingScroll: identical(pendingScroll, _unsetSearch)
        ? this.pendingScroll
        : pendingScroll as double?,
    returnPending: returnPending ?? this.returnPending,
    origin: origin ?? this.origin,
  );
}

const Object _unsetSearch = Object();

class R9SearchNotifier extends Notifier<R9SearchState> {
  @override
  R9SearchState build() => const R9SearchState();

  /// Opening Search starts clean: no stale query, no stale selection.
  void open(R9View origin) => state = R9SearchState(origin: origin);

  void reset() => state = R9SearchState(origin: state.origin);

  void setQuery(String query) => state = state.copyWith(
    query: query,
    selected: -1,
    pendingScroll: null,
  );

  void setSelected(int selected) => state = state.copyWith(selected: selected);

  void remember({required double scroll}) => state = state.copyWith(
    returnPending: true,
    pendingScroll: scroll,
  );

  void consumeReturn() => state = state.copyWith(returnPending: false);

  void consumeScroll() =>
      state = state.copyWith(pendingScroll: null);
}

final r9SearchProvider = NotifierProvider<R9SearchNotifier, R9SearchState>(
  R9SearchNotifier.new,
);

/// Minute clock shared by Now cards, the top-bar clock and timeline now-lines.
final r9ClockProvider = StateProvider<DateTime>((ref) => DateTime.now());
