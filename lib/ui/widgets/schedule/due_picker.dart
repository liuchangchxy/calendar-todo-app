import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'package:dayspark/core/theme/app_spacing.dart';
import 'package:dayspark/core/theme/app_theme.dart';
import 'package:dayspark/core/theme/app_typography.dart';
import 'package:dayspark/l10n/app_localizations.dart';
import 'package:dayspark/ui/design/ds.dart';
import 'package:dayspark/ui/widgets/schedule/r9_month_calendar.dart';

/// The answer of the §5.5 Due Picker.
///
/// [date] is null only when the user chose "clear". A cancelled picker returns
/// null from [showDuePicker] instead, so "no deadline" and "leave it alone"
/// stay distinguishable — the ambiguity this picker exists to remove.
class DuePickerResult {
  const DuePickerResult({required this.date, required this.hasTime});

  const DuePickerResult.cleared() : date = null, hasTime = false;

  final DateTime? date;
  final bool hasTime;

  bool get cleared => date == null;
}

/// §5.5: one surface for the whole deadline — quick days, a full month with a
/// year jump, an explicit date-only / date+time switch, and one Apply.
///
/// The previous flow asked for a date and then asked again whether the user
/// meant a date or a moment; two dialogs for one field is exactly the kind of
/// question the frozen design removed.
Future<DuePickerResult?> showDuePicker(
  BuildContext context, {
  required DateTime initial,
  required bool initialHasTime,
  bool allowClear = false,
  String? title,
}) async {
  final l = AppLocalizations.of(context)!;
  final controller = _DuePickerController(
    initial: initial,
    hasTime: initialHasTime,
  );
  try {
    return await showDsSheet<DuePickerResult>(
      context: context,
      title: title ?? l.deadline,
      body: _DuePickerBody(controller: controller),
      // Three actions must fit a 390px sheet: "Clear deadline" is the longest
      // and only appears when a value exists, so it takes the flexible slot
      // and ellipsizes instead of pushing Cancel/Apply off the row.
      actions: [
        if (allowClear)
          Flexible(
            child: Builder(
              builder: (ctx) => DsButton(
                label: l.clearDeadline,
                tone: DsButtonTone.ghost,
                onPressed: () =>
                    Navigator.of(ctx).pop(const DuePickerResult.cleared()),
              ),
            ),
          )
        else
          const Spacer(),
        if (allowClear) const SizedBox(width: AppSpacing.s2),
        Builder(
          builder: (ctx) => DsButton(
            label: l.cancel,
            tone: DsButtonTone.ghost,
            onPressed: () => Navigator.of(ctx).pop(),
          ),
        ),
        const SizedBox(width: AppSpacing.s2),
        Builder(
          builder: (ctx) => DsButton(
            label: l.apply,
            onPressed: () => Navigator.of(ctx).pop(controller.result),
          ),
        ),
      ],
    );
  } finally {
    controller.dispose();
  }
}

class _DuePickerController extends ChangeNotifier {
  _DuePickerController({required DateTime initial, required bool hasTime})
    : _date = DateTime(initial.year, initial.month, initial.day),
      _hour = hasTime ? initial.hour : 18,
      _minute = hasTime ? initial.minute : 0,
      _hasTime = hasTime;

  DateTime _date;
  int _hour;
  int _minute;
  bool _hasTime;

  DateTime get date => _date;
  int get hour => _hour;
  int get minute => _minute;
  bool get hasTime => _hasTime;

  DuePickerResult get result => DuePickerResult(
    date: _hasTime
        ? DateTime(_date.year, _date.month, _date.day, _hour, _minute)
        : _date,
    hasTime: _hasTime,
  );

  void setDate(DateTime value) {
    _date = DateTime(value.year, value.month, value.day);
    notifyListeners();
  }

  void setHasTime(bool value) {
    if (_hasTime == value) return;
    _hasTime = value;
    notifyListeners();
  }

  void setHour(int value) {
    _hour = value;
    notifyListeners();
  }

  void setMinute(int value) {
    _minute = value;
    notifyListeners();
  }
}

class _DuePickerBody extends StatelessWidget {
  const _DuePickerBody({required this.controller});

  final _DuePickerController controller;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final ds = context.ds;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final date = controller.date;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: AppSpacing.s2,
              runSpacing: AppSpacing.s2,
              children: [
                _QuickChip(
                  key: const ValueKey('due-quick-today'),
                  label: l.today,
                  selected: _sameDay(date, today),
                  onTap: () => controller.setDate(today),
                ),
                _QuickChip(
                  key: const ValueKey('due-quick-tomorrow'),
                  label: l.tomorrow,
                  selected: _sameDay(date, today.add(const Duration(days: 1))),
                  onTap: () =>
                      controller.setDate(today.add(const Duration(days: 1))),
                ),
                _QuickChip(
                  key: const ValueKey('due-quick-weekend'),
                  label: l.thisWeekend,
                  onTap: () => controller.setDate(_weekendFrom(today)),
                ),
                _QuickChip(
                  key: const ValueKey('due-quick-next-week'),
                  label: l.nextWeek,
                  onTap: () =>
                      controller.setDate(today.add(const Duration(days: 7))),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s3),
            Container(
              decoration: BoxDecoration(
                color: ds.surface2,
                borderRadius: AppRadii.control,
                border: Border.all(color: ds.lineSoft),
              ),
              padding: const EdgeInsets.fromLTRB(6, 2, 6, 6),
              child: R9MonthCalendar(
                selected: date,
                now: now,
                onSelected: controller.setDate,
              ),
            ),
            const SizedBox(height: AppSpacing.s3),
            Row(
              children: [
                Expanded(
                  child: _KindButton(
                    key: const ValueKey('due-kind-date'),
                    label: l.dateOnly,
                    selected: !controller.hasTime,
                    onTap: () => controller.setHasTime(false),
                  ),
                ),
                const SizedBox(width: AppSpacing.s2),
                Expanded(
                  child: _KindButton(
                    key: const ValueKey('due-kind-time'),
                    label: l.dateAndTime,
                    selected: controller.hasTime,
                    onTap: () => controller.setHasTime(true),
                  ),
                ),
              ],
            ),
            if (controller.hasTime) ...[
              const SizedBox(height: AppSpacing.s3),
              Row(
                children: [
                  SizedBox(
                    width: 64,
                    child: Text(
                      l.timeLabel,
                      style: AppTypography.body.copyWith(color: ds.ink2),
                    ),
                  ),
                  _NumberDropdown(
                    key: const ValueKey('due-hour'),
                    value: controller.hour,
                    items: List<int>.generate(24, (index) => index),
                    onChanged: controller.setHour,
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.s1,
                    ),
                    child: Text(
                      ':',
                      style: AppTypography.body.copyWith(color: ds.ink2),
                    ),
                  ),
                  _NumberDropdown(
                    key: const ValueKey('due-minute'),
                    value: controller.minute,
                    items: _minuteOptions(controller.minute),
                    onChanged: controller.setMinute,
                  ),
                ],
              ),
            ],
          ],
        );
      },
    );
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// "This weekend" means the coming Saturday; on a weekend it means today,
  /// because the user is already in it.
  static DateTime _weekendFrom(DateTime day) {
    if (day.weekday == DateTime.saturday || day.weekday == DateTime.sunday) {
      return day;
    }
    return day.add(Duration(days: DateTime.saturday - day.weekday));
  }
}

List<int> _minuteOptions(int current) {
  final values = <int>{for (var minute = 0; minute < 60; minute += 5) minute}
    ..add(current);
  final sorted = values.toList()..sort();
  return sorted;
}

class _QuickChip extends StatelessWidget {
  const _QuickChip({
    super.key,
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: selected ? ds.primaryTint : ds.surface2,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: selected ? ds.primary : ds.lineSoft),
        ),
        // Wrap gives loose width; without a widthFactor the Container would
        // take the whole row and stack the four quick days vertically.
        child: Center(
          widthFactor: 1,
          child: Text(
            label,
            style: AppTypography.caption.copyWith(
              color: selected ? ds.primary : ds.ink2,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class _KindButton extends StatelessWidget {
  const _KindButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? ds.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: selected ? ds.primary : ds.lineSoft),
        ),
        child: Text(
          label,
          style: AppTypography.caption.copyWith(
            color: selected ? ds.ink : ds.ink2,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

/// A compact hour/minute selector. A wheel is a second surface; keeping the
/// value inline means Apply is still the only thing that writes.
class _NumberDropdown extends StatelessWidget {
  const _NumberDropdown({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final int value;
  final List<int> items;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final values = items.contains(value) ? items : ([...items, value]..sort());
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: ds.surface2,
        borderRadius: AppRadii.control,
        border: Border.all(color: ds.lineSoft),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          value: value,
          isDense: true,
          borderRadius: AppRadii.control,
          dropdownColor: ds.surface2,
          icon: Icon(CupertinoIcons.chevron_down, size: 12, color: ds.ink3),
          style: AppTypography.body.copyWith(
            color: ds.ink,
            fontFeatures: AppTypography.tabular,
          ),
          items: [
            for (final item in values)
              DropdownMenuItem<int>(
                value: item,
                child: Text(item.toString().padLeft(2, '0')),
              ),
          ],
          onChanged: (next) {
            if (next != null) onChanged(next);
          },
        ),
      ),
    );
  }
}
