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
/// filter draws everything.
final hiddenCalendarIdsProvider = StateProvider<Set<int>>((ref) => const {});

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

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_keyCalendarViewMode);
    if (saved != null) {
      final mode = CalendarViewMode.values.firstWhere(
        (m) => m.name == saved,
        orElse: () => CalendarViewMode.month,
      );
      if (mounted) state = mode;
    }
  }

  Future<void> setViewMode(CalendarViewMode mode) async {
    state = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyCalendarViewMode, mode.name);
  }
}
