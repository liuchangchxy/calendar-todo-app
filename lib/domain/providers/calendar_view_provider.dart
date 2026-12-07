import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Calendar browse density. This lived in the old presentation layer's
/// view-switcher; the domain provider owns it now so the rebuilt UI can read
/// the persisted preference without importing a widget file.
enum CalendarViewMode { day, week, month }

const _keyCalendarViewMode = 'calendar_view_mode';

/// The instant the calendar draws its now-line at. Widget tests pin it so a
/// capture never depends on the machine's clock.
final calendarNowProvider = Provider<DateTime Function()>((ref) => DateTime.now);

// Date the calendar is currently showing (day view day / week-view week start
// / displayed month anchor). Task 4's FAB must create events on this date
// instead of DateTime.now().
final viewedDateProvider = StateProvider<DateTime>((ref) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
});

/// §9.5 — which calendars the Calendar *browse* draws.
///
/// Visibility only: the set changes nothing about ownership, about what a new
/// object defaults to, or about what Search finds. An empty set means every
/// calendar is visible (the default), so a device that has never opened the
/// filter draws everything. The choice is a view preference, so it survives a
/// restart exactly like the prototype's `S.hidden`.
const _keyHiddenCalendars = 'hidden_calendar_ids';

final hiddenCalendarIdsProvider =
    NotifierProvider<HiddenCalendarsNotifier, Set<int>>(
      HiddenCalendarsNotifier.new,
    );

class HiddenCalendarsNotifier extends Notifier<Set<int>> {
  @override
  Set<int> build() {
    _load();
    return const {};
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getStringList(_keyHiddenCalendars);
      if (raw == null) return;
      final ids = raw.map(int.tryParse).whereType<int>().toSet();
      if (ids.isNotEmpty) state = ids;
    } catch (error) {
      debugPrint('calendar visibility: restore failed: $error');
    }
  }

  Future<void> replace(Set<int> ids) async {
    state = {...ids};
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_keyHiddenCalendars, [
        for (final id in ids) '$id',
      ]);
    } catch (error) {
      debugPrint('calendar visibility: save failed: $error');
    }
  }
}

final calendarViewModeProvider =
    StateNotifierProvider<CalendarViewModeNotifier, CalendarViewMode>(
  (ref) => CalendarViewModeNotifier(),
);

class CalendarViewModeNotifier extends StateNotifier<CalendarViewMode> {
  // The prototype opens on Month (`S.calView: 'month'`): the month is the map,
  // and Week/Day are the zoom-in.
  CalendarViewModeNotifier() : super(CalendarViewMode.month) {
    _load();
  }

  /// A caller that has already chosen a density (a deep link, the acceptance
  /// harness) must not be overwritten when the saved preference arrives late.
  bool _chosen = false;

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_keyCalendarViewMode);
    if (saved != null && !_chosen) {
      final mode = CalendarViewMode.values.firstWhere(
        (m) => m.name == saved,
        orElse: () => CalendarViewMode.month,
      );
      if (mounted) state = mode;
    }
  }

  Future<void> setViewMode(CalendarViewMode mode) async {
    _chosen = true;
    state = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyCalendarViewMode, mode.name);
  }
}
