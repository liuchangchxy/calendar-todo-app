import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dayspark/core/theme/app_spacing.dart';
import 'package:dayspark/core/theme/app_theme.dart';
import 'package:dayspark/core/theme/app_typography.dart';
import 'package:dayspark/core/utils/date_formatters.dart';
import 'package:dayspark/domain/providers/task_allocations_provider.dart';
import 'package:dayspark/l10n/app_localizations.dart';
import 'package:dayspark/ui/design/ds.dart';
import 'package:dayspark/ui/widgets/schedule/r9_month_calendar.dart';
import 'package:dayspark/ui/widgets/schedule/schedule_pickers.dart';

/// The answer of the §5.6 Schedule Picker. [end] may be on the following day:
/// a plan is allowed to cross midnight, and the picker says so instead of
/// silently wrapping.
class ScheduleSelection {
  const ScheduleSelection({required this.start, required this.end});

  final DateTime start;
  final DateTime end;

  bool get crossesMidnight =>
      start.year != end.year ||
      start.month != end.month ||
      start.day != end.day;
}

/// §5.6: one surface for a TaskAllocation — date, start, end, length quick
/// choices and what else already sits on that day.
///
/// It never touches the Todo's Due. A plan and a deadline are different facts;
/// moving one must not move the other.
Future<ScheduleSelection?> showSchedulePicker(
  BuildContext context, {
  required DateTime initialStart,
  DateTime? initialEnd,
}) async {
  final l = AppLocalizations.of(context)!;
  final controller = _ScheduleController(
    start: initialStart,
    end: initialEnd ?? initialStart.add(kExecutionLengths[1]),
  );
  try {
    return await showDsSheet<ScheduleSelection>(
      context: context,
      title: l.executionSchedule,
      body: _SchedulePickerBody(controller: controller),
      actions: [
        const Spacer(),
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
            onPressed: () => Navigator.of(
              ctx,
            ).pop(ScheduleSelection(start: controller.start, end: controller.end)),
          ),
        ),
      ],
    );
  } finally {
    controller.dispose();
  }
}

class _ScheduleController extends ChangeNotifier {
  _ScheduleController({required DateTime start, required DateTime end})
    : _start = start,
      _end = end.isAfter(start) ? end : start.add(const Duration(hours: 1));

  DateTime _start;
  DateTime _end;

  DateTime get start => _start;
  DateTime get end => _end;

  Duration get length => _end.difference(_start);

  void setDate(DateTime day) {
    final length = this.length;
    _start = DateTime(
      day.year,
      day.month,
      day.day,
      _start.hour,
      _start.minute,
    );
    _end = _start.add(length);
    notifyListeners();
  }

  void setStartTime(int hour, int minute) {
    final length = this.length;
    _start = DateTime(
      _start.year,
      _start.month,
      _start.day,
      hour,
      minute,
    );
    _end = _start.add(length);
    notifyListeners();
  }

  void setEndTime(int hour, int minute) {
    var end = DateTime(
      _start.year,
      _start.month,
      _start.day,
      hour,
      minute,
    );
    // §5.6 allows crossing midnight. Choosing an earlier clock than the start
    // means "the next day", not an invalid range.
    if (!end.isAfter(_start)) {
      end = end.add(const Duration(days: 1));
    }
    _end = end;
    notifyListeners();
  }

  void setLength(Duration value) {
    _end = _start.add(value);
    notifyListeners();
  }
}

class _SchedulePickerBody extends ConsumerWidget {
  const _SchedulePickerBody({required this.controller});

  final _ScheduleController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final ds = context.ds;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final day = controller.start;
        final dayStart = DateTime(day.year, day.month, day.day);
        final dayEnd = dayStart.add(const Duration(days: 1));
        final key =
            '${dayStart.millisecondsSinceEpoch}-${dayEnd.millisecondsSinceEpoch}';
        final existing = ref.watch(taskAllocationsInDateRangeProvider(key));
        final rows = existing.valueOrNull ?? const [];

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: AppSpacing.s2,
              runSpacing: AppSpacing.s2,
              children: [
                _QuickChip(
                  key: const ValueKey('schedule-quick-today'),
                  label: l.today,
                  selected: _sameDay(day, today),
                  onTap: () => controller.setDate(today),
                ),
                _QuickChip(
                  key: const ValueKey('schedule-quick-tomorrow'),
                  label: l.tomorrow,
                  selected: _sameDay(
                    day,
                    today.add(const Duration(days: 1)),
                  ),
                  onTap: () => controller.setDate(
                    today.add(const Duration(days: 1)),
                  ),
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
                selected: day,
                now: now,
                onSelected: controller.setDate,
              ),
            ),
            const SizedBox(height: AppSpacing.s3),
            _TimeRow(
              label: l.startTime,
              hour: controller.start.hour,
              minute: controller.start.minute,
              hourKey: const ValueKey('schedule-start-hour'),
              minuteKey: const ValueKey('schedule-start-minute'),
              onHour: (hour) =>
                  controller.setStartTime(hour, controller.start.minute),
              onMinute: (minute) =>
                  controller.setStartTime(controller.start.hour, minute),
            ),
            const SizedBox(height: AppSpacing.s2),
            _TimeRow(
              label: l.endTime,
              hour: controller.end.hour,
              minute: controller.end.minute,
              hourKey: const ValueKey('schedule-end-hour'),
              minuteKey: const ValueKey('schedule-end-minute'),
              trailing: _sameDay(controller.start, controller.end)
                  ? null
                  : l.nextDaySuffix,
              onHour: (hour) =>
                  controller.setEndTime(hour, controller.end.minute),
              onMinute: (minute) =>
                  controller.setEndTime(controller.end.hour, minute),
            ),
            const SizedBox(height: AppSpacing.s3),
            Wrap(
              spacing: AppSpacing.s2,
              runSpacing: AppSpacing.s2,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  l.lengthLabel,
                  style: AppTypography.caption.copyWith(color: ds.ink3),
                ),
                for (final option in kExecutionLengths)
                  _LengthChip(
                    key: ValueKey('schedule-length-${option.inMinutes}'),
                    label: formatExecutionLength(context, option),
                    selected: controller.length == option,
                    onTap: () => controller.setLength(option),
                  ),
              ],
            ),
            if (rows.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.s4),
              Text(
                l.existingThatDay,
                style: AppTypography.caption.copyWith(color: ds.ink3),
              ),
              const SizedBox(height: AppSpacing.s1),
              for (final item in rows.take(3)) _ExistingRow(item: item),
              if (rows.length > 3)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.s1),
                  child: Text(
                    l.moreItems(rows.length - 3),
                    style: AppTypography.caption.copyWith(color: ds.ink3),
                  ),
                ),
            ],
          ],
        );
      },
    );
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

class _ExistingRow extends StatelessWidget {
  const _ExistingRow({required this.item});

  final TaskAllocationCalendarItem item;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final start = item.allocation.startAt.toLocal();
    final end = item.allocation.endAt.toLocal();
    final clock =
        '${DateFormatters.formatTime(start)}–${DateFormatters.formatTime(end)}';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(
            width: 96,
            child: Text(
              clock,
              style: AppTypography.caption.copyWith(
                color: ds.ink3,
                fontFeatures: AppTypography.tabular,
              ),
            ),
          ),
          Expanded(
            child: Text(
              item.todo.summary,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.caption.copyWith(color: ds.ink2),
            ),
          ),
        ],
      ),
    );
  }
}

class _TimeRow extends StatelessWidget {
  const _TimeRow({
    required this.label,
    required this.hour,
    required this.minute,
    required this.hourKey,
    required this.minuteKey,
    required this.onHour,
    required this.onMinute,
    this.trailing,
  });

  final String label;
  final int hour;
  final int minute;
  final Key hourKey;
  final Key minuteKey;
  final ValueChanged<int> onHour;
  final ValueChanged<int> onMinute;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Row(
      children: [
        SizedBox(
          width: 64,
          child: Text(
            label,
            style: AppTypography.body.copyWith(color: ds.ink2),
          ),
        ),
        _NumberDropdown(
          key: hourKey,
          value: hour,
          items: List<int>.generate(24, (index) => index),
          onChanged: onHour,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s1),
          child: Text(':', style: AppTypography.body.copyWith(color: ds.ink2)),
        ),
        _NumberDropdown(
          key: minuteKey,
          value: minute,
          items: _minuteOptions(minute),
          onChanged: onMinute,
        ),
        if (trailing != null) ...[
          const SizedBox(width: AppSpacing.s2),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: ds.primaryTint,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              trailing!,
              style: AppTypography.caption.copyWith(color: ds.primary),
            ),
          ),
        ],
      ],
    );
  }
}

List<int> _minuteOptions(int current) {
  final values = <int>{for (var minute = 0; minute < 60; minute += 5) minute}
    ..add(current);
  final sorted = values.toList()..sort();
  return sorted;
}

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

class _LengthChip extends StatelessWidget {
  const _LengthChip({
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
      child: Container(
        height: 32,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: selected ? ds.primaryTint : ds.surface2,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: selected ? ds.primary : ds.lineSoft),
        ),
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
