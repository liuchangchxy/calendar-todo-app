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
  Timer? _sweep;

  @override
  List<R9RecentDone> build() {
    ref.onDispose(() => _sweep?.cancel());
    return const [];
  }

  static const window = Duration(seconds: 5);

  /// Records a completion, replacing any earlier record for the same
  /// todo + occurrence so two occurrences can both keep their in-place row.
  void mark({
    required int todoId,
    String? occurrence,
    DateTime? surfaceDate,
    String? group,
  }) {
    final now = DateTime.now();
    state = [
      for (final record in state)
        if (!(record.todoId == todoId && record.occurrence == occurrence))
          record,
      R9RecentDone(
        todoId: todoId,
        occurrence: occurrence,
        surfaceDate: surfaceDate,
        group: group ?? 'none',
        at: now,
      ),
    ];
    _sweep?.cancel();
    _sweep = Timer(window + const Duration(milliseconds: 60), () {
      _sweep = null;
      // Every mark reschedules this timer, so whatever is still in `state` when
      // it fires has outlived its own window. (Wall-clock comparison would
      // disagree with a test's fake clock, and adds nothing here.)
      state = const [];
    });
  }

  /// Drops a record — completing then undoing must never leave a stale pin.
  void drop(int todoId, String? occurrence) {
    state = [
      for (final record in state)
        if (!(record.todoId == todoId && record.occurrence == occurrence))
          record,
    ];
  }

  /// Is this exact todo + occurrence still pinned? The Done group must not
  /// repeat a row another group is already showing.
  bool has(int todoId, String? occurrence) => state.any(
    (record) =>
        record.todoId == todoId && record.occurrence == occurrence,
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
