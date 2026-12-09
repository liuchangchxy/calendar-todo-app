import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'format.dart';

/// A row the user just completed, kept in place for a short window.
///
/// The prototype (§8.4 / S14) does not let a finished row vanish: it stays
/// where it was, drawn completed, for ~5 seconds, then rejoins its real group.
/// The record carries the surface the user acted on — a plain to-do completed
/// while browsing a due date stays on that date, not on today — and the group
/// it came from, because "where it was" depends on both.
class R9RecentDone {
  const R9RecentDone({
    required this.todoId,
    required this.occurrence,
    required this.surfaceDate,
    required this.group,
    required this.at,
  });

  final int todoId;
  final String? occurrence;
  final DateTime? surfaceDate;
  final String group;
  final DateTime at;
}

class R9RecentDoneNotifier extends Notifier<List<R9RecentDone>> {
  /// One timer per completed row: a second completion must not restart the
  /// first row's clock, or an older row would outlive the five-second window
  /// every time the user finishes something else.
  final Map<String, Timer> _sweeps = <String, Timer>{};

  @override
  List<R9RecentDone> build() {
    ref.onDispose(() {
      for (final timer in _sweeps.values) {
        timer.cancel();
      }
      _sweeps.clear();
    });
    return const [];
  }

  static const window = Duration(seconds: 5);

  static String _key(int todoId, String? occurrence) =>
      '$todoId|${occurrence ?? ''}';

  /// Records a completion, replacing any earlier record for the same
  /// todo + occurrence so two occurrences can both keep their in-place row.
  void mark({
    required int todoId,
    String? occurrence,
    DateTime? surfaceDate,
    String? group,
  }) {
    final now = DateTime.now();
    final key = _key(todoId, occurrence);
    state = [
      for (final record in state)
        if (_key(record.todoId, record.occurrence) != key) record,
      R9RecentDone(
        todoId: todoId,
        occurrence: occurrence,
        surfaceDate: surfaceDate,
        group: group ?? 'none',
        at: now,
      ),
    ];
    _sweeps.remove(key)?.cancel();
    _sweeps[key] = Timer(window + const Duration(milliseconds: 60), () {
      _sweeps.remove(key);
      // This row's own five seconds are up; other rows keep their own pin.
      // (Wall-clock comparison would disagree with a test's fake clock, and
      // adds nothing here.)
      state = [
        for (final record in state)
          if (_key(record.todoId, record.occurrence) != key) record,
      ];
    });
  }

  /// Drops a record — completing then undoing must never leave a stale pin.
  void drop(int todoId, String? occurrence) {
    final key = _key(todoId, occurrence);
    _sweeps.remove(key)?.cancel();
    state = [
      for (final record in state)
        if (_key(record.todoId, record.occurrence) != key) record,
    ];
  }

  /// Is this exact todo + occurrence still pinned? The Done group must not
  /// repeat a row another group is already showing.
  bool has(int todoId, String? occurrence) => state.any(
    (record) => record.todoId == todoId && record.occurrence == occurrence,
  );

  /// Records pinned on [date] (by surface or occurrence). A null date means
  /// "every live record", which is what the all-mode grouping needs.
  List<R9RecentDone> on(DateTime? date) {
    if (date == null) return state;
    final day = r9Day(date);
    return [
      for (final record in state)
        if (r9SameDay(record.surfaceDate ?? r9Day(record.at), day)) record,
    ];
  }

  List<R9RecentDone> inGroup(String group, {DateTime? date}) => [
    for (final record in on(date))
      if (record.group == group) record,
  ];
}

final r9RecentDoneProvider =
    NotifierProvider<R9RecentDoneNotifier, List<R9RecentDone>>(
      R9RecentDoneNotifier.new,
    );
