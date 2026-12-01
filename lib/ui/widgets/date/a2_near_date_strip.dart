import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:dayspark/core/theme/app_theme.dart';
import 'package:dayspark/core/theme/app_typography.dart';

/// R9.1 §5.2 — the continuous near-date window.
///
/// A row of consecutive days around the browsed date. Tapping a day only moves
/// the selection: the window does not re-centre itself on every tap (that was
/// the historical complaint the spec calls out by name), it slides only when
/// the selected day reaches the edge of the window.
///
/// Desktop shows seven days, Mobile five. The window is rebuilt from the
/// selection whenever it would otherwise fall outside, so the browsed date is
/// always visible without the row jumping under the finger.
class A2NearDateStrip extends StatelessWidget {
  const A2NearDateStrip({
    super.key,
    required this.days,
    required this.selected,
    required this.today,
    required this.onSelect,
    required this.onOpenPicker,
    required this.pickerTooltip,
  });

  /// The browsed (shared) date.
  final DateTime selected;

  /// The real today, for the dot and the label; never a browsed value.
  final DateTime today;

  /// The consecutive days to draw. The caller owns this list so that
  /// "move the selection" and "slide the window" stay two separate decisions;
  /// deriving it here from [selected] would re-centre the row on every tap.
  final List<DateTime> days;

  final ValueChanged<DateTime> onSelect;

  /// The full month/year picker — the way to reach any distant date.
  final VoidCallback onOpenPicker;

  /// Label for the picker button; the caller supplies the localized string
  /// because this widget has no `AppLocalizations` of its own.
  final String pickerTooltip;

  static const int desktopDays = 7;
  static const int mobileDays = 5;

  /// The days the window covers for [selected].
  ///
  /// Deterministic: a date always produces the same window, so a rebuild never
  /// shifts the row. The selected day sits in the middle slot (or one of the
  /// two middles on an even count); the window only has to move when the caller
  /// passes a new selection that has left it.
  static List<DateTime> windowFor(DateTime selected, int width) {
    final day = DateTime(selected.year, selected.month, selected.day);
    final lead = (width - 1) ~/ 2;
    final start = day.subtract(Duration(days: lead));
    return windowFrom(start, width);
  }

  /// The same window, named by its first day.
  ///
  /// The strip remembers where it starts, not which day is selected: feeding
  /// the remembered first day back into [windowFor] would re-centre it and
  /// slide the row twice for one tap, which is exactly the movement the spec
  /// forbids.
  static List<DateTime> windowFrom(DateTime start, int width) {
    final day = DateTime(start.year, start.month, start.day);
    return [for (var i = 0; i < width; i++) day.add(Duration(days: i))];
  }

  /// Whether [selected] has room on *both* sides of the window — the test that
  /// decides between "move the selection" and "slide the window".
  ///
  /// A one-sided test used to slide the row on every tap toward its last slot,
  /// which is the "自动重排窗口" failure §24.2 forbids. Requiring the selection
  /// to be at least one day inside each edge lets the window keep its days for
  /// most taps and only move when it genuinely runs out of room ahead.
  static bool isInside(List<DateTime> window, DateTime selected) {
    if (window.isEmpty) return false;
    final day = DateTime(selected.year, selected.month, selected.day);
    final first = window.first;
    final last = window.last;
    return day.isAfter(first) && day.isBefore(last);
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final locale = Localizations.localeOf(context).toString();
    final selectedDay = DateTime(selected.year, selected.month, selected.day);
    final todayDay = DateTime(today.year, today.month, today.day);

    return Container(
      key: const ValueKey('todos-date-strip'),
      height: 64,
      decoration: BoxDecoration(
        color: ds.bg,
        border: Border(bottom: BorderSide(color: ds.lineSoft)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                for (final day in days)
                  Expanded(
                    child: _DayCell(
                      day: day,
                      locale: locale,
                      selected: day == selectedDay,
                      isToday: day == todayDay,
                      onTap: () => onSelect(day),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          // The way to a distant date: one tap from any day to the month grid.
          Semantics(
            button: true,
            label: pickerTooltip,
            child: Tooltip(
              message: pickerTooltip,
              child: InkWell(
                key: const ValueKey('todos-date-strip-picker'),
                onTap: onOpenPicker,
                borderRadius: BorderRadius.circular(6),
                child: SizedBox(
                  width: 40,
                  height: 64,
                  child: Center(
                    child: Icon(
                      CupertinoIcons.calendar,
                      size: 17,
                      color: ds.ink3,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.locale,
    required this.selected,
    required this.isToday,
    required this.onTap,
  });

  final DateTime day;
  final String locale;
  final bool selected;
  final bool isToday;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tint = selected ? ds.primary : (isToday ? ds.ink : ds.ink2);
    return Semantics(
      button: true,
      selected: selected,
      label: DateFormat.yMMMd(locale).format(day),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? ds.primarySoft : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                DateFormat.E(locale).format(day),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  height: 1.2,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  color: selected ? ds.primary : ds.ink3,
                  fontFamilyFallback: AppTypography.fallback,
                ),
              ),
              const SizedBox(height: 2),
              // Two block-level children, not one string: the numeral is its
              // own line and keeps tabular figures.
              Text(
                DateFormat.d(locale).format(day),
                maxLines: 1,
                style: TextStyle(
                  fontSize: 15,
                  height: 1.3,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: tint,
                  fontFeatures: AppTypography.tabular,
                  fontFamilyFallback: AppTypography.fallback,
                ),
              ),
              const SizedBox(height: 2),
              Container(
                width: 4,
                height: 4,
                decoration: BoxDecoration(
                  color: isToday ? ds.primary : Colors.transparent,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
