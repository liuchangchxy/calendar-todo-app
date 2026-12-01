import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:dayspark/core/theme/app_spacing.dart';
import 'package:dayspark/core/theme/app_theme.dart';
import 'package:dayspark/core/theme/app_typography.dart';
import 'package:dayspark/ui/design/ds.dart';

/// §5.3 / §5.5: a full month grid with a year jump, shared by the R9 pickers.
///
/// It only reports the day the user tapped. Writing that day to a deadline, a
/// schedule or the shared browse date is the caller's decision — a picker that
/// silently changed what the rest of the app is looking at would be a hidden
/// side effect, not a date field.
class R9MonthCalendar extends StatefulWidget {
  const R9MonthCalendar({
    super.key,
    required this.selected,
    required this.onSelected,
    this.now,
  });

  final DateTime selected;
  final ValueChanged<DateTime> onSelected;
  final DateTime? now;

  @override
  State<R9MonthCalendar> createState() => _R9MonthCalendarState();
}

class _R9MonthCalendarState extends State<R9MonthCalendar> {
  late DateTime _month;
  bool _yearMode = false;

  DateTime get _today {
    final value = widget.now ?? DateTime.now();
    return DateTime(value.year, value.month, value.day);
  }

  @override
  void initState() {
    super.initState();
    _month = DateTime(widget.selected.year, widget.selected.month, 1);
  }

  @override
  void didUpdateWidget(R9MonthCalendar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_sameMonth(oldWidget.selected, widget.selected)) {
      _month = DateTime(widget.selected.year, widget.selected.month, 1);
    }
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  bool _sameMonth(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month;

  void _shift(int delta) {
    setState(() {
      _month = DateTime(
        _month.year + (_yearMode ? delta : 0),
        _month.month + (_yearMode ? 0 : delta),
        1,
      );
    });
  }

  void _pickYear(int year) {
    setState(() {
      _month = DateTime(year, _month.month, 1);
      _yearMode = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toString();
    final title = _yearMode || _month.month == 0
        ? '${_month.year}'
        : DateFormat.yMMMM(locale).format(_month);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            _navButton(
              CupertinoIcons.chevron_left,
              () => _shift(-1),
              key: const ValueKey('r9-calendar-prev'),
            ),
            Expanded(
              child: Center(
                child: TextButton(
                  key: const ValueKey('r9-calendar-title'),
                  onPressed: () => setState(() => _yearMode = !_yearMode),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, 36),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.body.copyWith(
                      color: context.ds.ink,
                      fontWeight: FontWeight.w600,
                      fontFeatures: AppTypography.tabular,
                    ),
                  ),
                ),
              ),
            ),
            _navButton(
              CupertinoIcons.chevron_right,
              () => _shift(1),
              key: const ValueKey('r9-calendar-next'),
            ),
          ],
        ),
        if (_yearMode)
          _yearGrid()
        else
          _monthGrid(locale),
        const SizedBox(height: AppSpacing.s1),
      ],
    );
  }

  Widget _navButton(IconData icon, VoidCallback onTap, {Key? key}) {
    return DsIconButton(
      key: key,
      icon: icon,
      size: 16,
      compact: true,
      tooltip: '',
      onPressed: onTap,
    );
  }

  Widget _monthGrid(String locale) {
    final ds = context.ds;
    final first = DateTime(_month.year, _month.month, 1);
    final start = first.subtract(Duration(days: first.weekday - 1));

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.s1, bottom: 2),
          child: Row(
            children: [
              for (var index = 0; index < 7; index++) ...[
                if (index > 0) const SizedBox(width: 2),
                Expanded(
                  child: Text(
                    DateFormat.E(locale).format(DateTime(2024, 1, 1 + index)),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(color: ds.ink3),
                  ),
                ),
              ],
            ],
          ),
        ),
        for (var row = 0; row < 6; row++)
          Padding(
            padding: EdgeInsets.only(top: row == 0 ? 0 : 2),
            child: Row(
              children: [
                for (var column = 0; column < 7; column++) ...[
                  if (column > 0) const SizedBox(width: 2),
                  Expanded(
                    child: _dayCell(start.add(Duration(days: row * 7 + column))),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Widget _dayCell(DateTime day) {
    final ds = context.ds;
    final otherMonth = day.month != _month.month;
    final today = _sameDay(day, _today);
    final selected = _sameDay(day, widget.selected);
    final background = selected
        ? ds.primary
        : today
        ? ds.primaryTint
        : null;
    final color = selected
        ? ds.onPrimary
        : today
        ? ds.primary
        : otherMonth
        ? ds.ink3.withValues(alpha: 0.45)
        : ds.ink;

    return Semantics(
      selected: selected,
      button: true,
      label: DateFormat.yMMMMd(Localizations.localeOf(context).toString()).format(day),
      child: GestureDetector(
        key: ValueKey('r9-day-${day.year}-${day.month}-${day.day}'),
        behavior: HitTestBehavior.opaque,
        onTap: () => widget.onSelected(DateTime(day.year, day.month, day.day)),
        child: Container(
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(7),
          ),
          child: Text(
            '${day.day}',
            style: AppTypography.small.copyWith(
              color: color,
              fontWeight: selected || today ? FontWeight.w600 : FontWeight.w500,
              fontFeatures: AppTypography.tabular,
            ),
          ),
        ),
      ),
    );
  }

  Widget _yearGrid() {
    final startYear = _month.year - 6;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s2),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var row = 0; row < 4; row++)
            Padding(
              padding: EdgeInsets.only(top: row == 0 ? 0 : 6),
              child: Row(
                children: [
                  for (var column = 0; column < 3; column++) ...[
                    if (column > 0) const SizedBox(width: 6),
                    Expanded(
                      child: _yearCell(startYear + row * 3 + column),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _yearCell(int year) {
    final ds = context.ds;
    final selected = year == widget.selected.year;
    return GestureDetector(
      key: ValueKey('r9-year-$year'),
      behavior: HitTestBehavior.opaque,
      onTap: () => _pickYear(year),
      child: Container(
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? ds.primary : ds.surface2,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Text(
          '$year',
          style: AppTypography.body.copyWith(
            color: selected ? ds.onPrimary : ds.ink,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            fontFeatures: AppTypography.tabular,
          ),
        ),
      ),
    );
  }
}
