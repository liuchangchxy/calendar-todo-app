import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'format.dart';

enum R9View { today, todo, calendar, me }

enum R9TodoMode { unscheduled, all, due }

enum R9Overlay { none, settings, account, search, ai }

class R9ComposerRequest {
  const R9ComposerRequest({
    this.isEvent = false,
    this.date,
    this.start,
    this.end,
    this.allDay = false,
    this.summary,
    this.notes,
    this.priority = 0,
    this.editTodoId,
    this.editEventId,
  });

  final bool isEvent;
  final DateTime? date;
  final DateTime? start;
  final DateTime? end;
  final bool allDay;
  final String? summary;
  final String? notes;
  final int priority;
  final int? editTodoId;
  final int? editEventId;

  bool get isEditing => editTodoId != null || editEventId != null;
}

class R9Workspace {
  const R9Workspace({
    this.view = R9View.today,
    required this.browseDate,
    this.todoMode = R9TodoMode.all,
    this.showDone = true,
    this.overlay = R9Overlay.none,
    this.todoDetailId,
    this.todoOccurrence,
    this.eventDetailId,
    this.eventOccurrenceStart,
    this.composer,
    this.calendarFilterId,
    this.tagFilterId,
    this.settingsSection,
    this.planOpen = true,
    this.collapsedGroups = const {},
  });

  final R9View view;
  final DateTime browseDate;
  final R9TodoMode todoMode;
  final bool showDone;
  final R9Overlay overlay;
  final int? todoDetailId;
  final String? todoOccurrence;
  final int? eventDetailId;
  final DateTime? eventOccurrenceStart;
  final R9ComposerRequest? composer;
  final int? calendarFilterId;
  final int? tagFilterId;

  /// Which settings section the overlay opens on. External entries (Me → About)
  /// set this; the settings page itself keeps its own live section after that.
  final String? settingsSection;

  /// Whether the Calendar's 待安排 planning rail is showing. The prototype
  /// defaults it open and remembers the toggle per session.
  final bool planOpen;
  final Set<String> collapsedGroups;

  bool get hasDetail => todoDetailId != null || eventDetailId != null;

  bool get isGroupCollapsed => false;

  bool groupOpen(String key, {bool fallback = true}) =>
      collapsedGroups.contains(key) ? false : fallback;

  R9Workspace copyWith({
    R9View? view,
    DateTime? browseDate,
    R9TodoMode? todoMode,
    bool? showDone,
    R9Overlay? overlay,
    Object? todoDetailId = _unset,
    Object? todoOccurrence = _unset,
    Object? eventDetailId = _unset,
    Object? eventOccurrenceStart = _unset,
    Object? composer = _unset,
    Object? calendarFilterId = _unset,
    Object? tagFilterId = _unset,
    Object? settingsSection = _unset,
    bool? planOpen,
    Set<String>? collapsedGroups,
  }) {
    return R9Workspace(
      view: view ?? this.view,
      browseDate: browseDate ?? this.browseDate,
      todoMode: todoMode ?? this.todoMode,
      showDone: showDone ?? this.showDone,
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
      composer: identical(composer, _unset)
          ? this.composer
          : composer as R9ComposerRequest?,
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
      collapsedGroups: collapsedGroups ?? this.collapsedGroups,
    );
  }
}

const Object _unset = Object();

class R9WorkspaceNotifier extends Notifier<R9Workspace> {
  @override
  R9Workspace build() {
    final now = DateTime.now();
    return R9Workspace(browseDate: r9Day(now));
  }

  void setView(R9View view) {
    state = state.copyWith(
      view: view,
      overlay: R9Overlay.none,
      todoDetailId: null,
      eventDetailId: null,
      composer: null,
    );
  }

  void setBrowseDate(DateTime date) {
    state = state.copyWith(browseDate: r9Day(date));
  }

  void setTodoMode(R9TodoMode mode) {
    state = state.copyWith(todoMode: mode, todoDetailId: null);
  }

  void setShowDone(bool value) => state = state.copyWith(showDone: value);

  void setPlanOpen(bool value) => state = state.copyWith(planOpen: value);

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
    state = state.copyWith(
      overlay: R9Overlay.none,
      eventDetailId: id,
      eventOccurrenceStart: occurrenceStart,
      todoDetailId: null,
      todoOccurrence: null,
    );
  }

  void closeDetail() {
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

  void closeOverlay() => state = state.copyWith(overlay: R9Overlay.none);

  void openComposer(R9ComposerRequest request) {
    state = state.copyWith(composer: request, overlay: R9Overlay.none);
  }

  void closeComposer() => state = state.copyWith(composer: null);

  void setFilter({int? calendarId, int? tagId}) {
    state = state.copyWith(calendarFilterId: calendarId, tagFilterId: tagId);
  }

  void clearFilter() {
    state = state.copyWith(calendarFilterId: null, tagFilterId: null);
  }

  void toggleGroup(String key) {
    final next = {...state.collapsedGroups};
    if (next.contains(key)) {
      next.remove(key);
    } else {
      next.add(key);
    }
    state = state.copyWith(collapsedGroups: next);
  }
}

final r9WorkspaceProvider = NotifierProvider<R9WorkspaceNotifier, R9Workspace>(
  R9WorkspaceNotifier.new,
);

/// Minute clock shared by Now cards, the top-bar clock and timeline now-lines.
final r9ClockProvider = StateProvider<DateTime>((ref) => DateTime.now());
