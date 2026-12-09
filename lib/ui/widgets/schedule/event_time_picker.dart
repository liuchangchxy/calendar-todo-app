import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:dayspark/core/theme/app_theme.dart';
import 'package:dayspark/core/theme/app_typography.dart';
import 'package:dayspark/core/utils/date_formatters.dart';
import 'package:dayspark/l10n/app_localizations.dart';
import 'package:dayspark/ui/design/ds.dart';
import 'package:dayspark/ui/widgets/schedule/r9_month_calendar.dart';

/// The answer of the §5.7 Event Time Picker.
///
/// `end` is the stored exclusive boundary for an all-day event (the midnight
/// after its last covered day), exactly like every other event row; the sheet
/// itself shows the last covered day.
class EventTimeResult {
  const EventTimeResult({
    required this.start,
    required this.end,
    required this.isAllDay,
  });

  final DateTime start;
  final DateTime end;
  final bool isAllDay;
}

/// §5.7: one temporary surface for start, end and All-day.
///
/// The old flow opened a date dialog, then a time dialog, then another pair
/// for the end — four surfaces for one field group, each writing nothing until
/// the outermost one closed. Here the whole range is edited in one sheet and
/// only Apply returns a value; Esc, the barrier and the back gesture all mean
/// "leave the original alone".
Future<EventTimeResult?> showEventTimePicker(
  BuildContext context, {
  required DateTime start,
  required DateTime end,
  required bool isAllDay,
}) async {
  final l = AppLocalizations.of(context)!;
  final controller = _EventTimeController(
    start: start,
    end: end,
    allDay: isAllDay,
  );
  try {
    return await showDsSheet<EventTimeResult>(
      context: context,
      title: l.executionWhen,
      body: _EventTimeBody(controller: controller),
      actions: [
        Builder(
          builder: (ctx) => DsButton(
            label: l.cancel,
            tone: DsButtonTone.ghost,
            onPressed: () => Navigator.of(ctx).pop(),
          ),
        ),
        const Spacer(),
        ListenableBuilder(
          listenable: controller,
          builder: (ctx, _) => DsButton(
            label: l.apply,
            onPressed: controller.valid
                ? () => Navigator.of(ctx).pop(controller.result)
                : null,
          ),
        ),
      ],
    );
  } finally {
    controller.dispose();
  }
}

class _EventTimeController extends ChangeNotifier {
  _EventTimeController({
    required DateTime start,
    required DateTime end,
    required bool allDay,
  }) : _start = start,
       _end = end,
       _allDay = allDay,
       _editingStart = true;

  DateTime _start;
  DateTime _end;
  bool _allDay;
  bool _editingStart;

  DateTime get start => _start;
  DateTime get end => _end;
  bool get allDay => _allDay;
  bool get editingStart => _editingStart;
  bool get valid => _end.isAfter(_start);
  DateTime get inclusiveEnd =>
      _allDay ? _end.subtract(const Duration(days: 1)) : _end;
  DateTime get selectedDay => _allDay && !_editingStart
      ? inclusiveEnd
      : (_editingStart ? _start : _end);

  EventTimeResult get result =>
      EventTimeResult(start: _start, end: _end, isAllDay: _allDay);

  void editStart() {
    if (_editingStart) return;
    _editingStart = true;
    notifyListeners();
  }

  void editEnd() {
    if (!_editingStart) return;
    _editingStart = false;
    notifyListeners();
  }

  void setAllDay(bool value) {
    if (_allDay == value) return;
    _allDay = value;
    if (value) {
      // Stored exclusive, displayed inclusive: a same-day event keeps
      // covering one whole day.
      final startDay = DateTime(_start.year, _start.month, _start.day);
      final endDay = DateTime(_end.year, _end.month, _end.day);
      _start = startDay;
      _end = endDay.isAfter(startDay)
          ? endDay
          : startDay.add(const Duration(days: 1));
    } else {
      _start = DateTime(_start.year, _start.month, _start.day, 9);
      _end = _start.add(const Duration(hours: 1));
    }
    notifyListeners();
  }

  void pickDay(DateTime day) {
    final picked = DateTime(day.year, day.month, day.day);
    if (_editingStart) {
      final time = TimeOfDay.fromDateTime(_start);
      final nextStart = _allDay
          ? picked
          : DateTime(
              picked.year,
              picked.month,
              picked.day,
              time.hour,
              time.minute,
            );
      // Moving the start carries the range's length with it. A one-surface
      // editor cannot leave the end behind the start, and silently collapsing
      // a 30-minute block to a fresh hour because the start moved would make
      // the sheet invent a duration the user never chose.
      final span = _end.difference(_start);
      _start = nextStart;
      _end = _start.add(
        span > Duration.zero
            ? span
            : (_allDay ? const Duration(days: 1) : const Duration(hours: 1)),
      );
    } else {
      if (_allDay) {
        final inclusive =
            picked.isBefore(DateTime(_start.year, _start.month, _start.day))
            ? DateTime(_start.year, _start.month, _start.day)
            : picked;
        _end = inclusive.add(const Duration(days: 1));
      } else {
        final time = TimeOfDay.fromDateTime(_end);
        final candidate = DateTime(
          picked.year,
          picked.month,
          picked.day,
          time.hour,
          time.minute,
        );
        _end = candidate.isAfter(_start)
            ? candidate
            : _start.add(const Duration(hours: 1));
      }
    }
    notifyListeners();
  }

  void setStartTime(int hour, int minute) {
    final next = DateTime(_start.year, _start.month, _start.day, hour, minute);
    final span = _end.difference(_start);
    _start = next;
    if (!_end.isAfter(_start) || span <= Duration.zero) {
      _end = _start.add(const Duration(hours: 1));
    }
    notifyListeners();
  }

  void setEndTime(int hour, int minute) {
    final candidate = DateTime(_end.year, _end.month, _end.day, hour, minute);
    _end = candidate.isAfter(_start)
        ? candidate
        : _start.add(const Duration(hours: 1));
    notifyListeners();
  }
}

class _EventTimeBody extends StatelessWidget {
  const _EventTimeBody({required this.controller});

  final _EventTimeController controller;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final ds = context.ds;
    final locale = Localizations.localeOf(context).toString();
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final startText = controller.allDay
            ? _dayLabel(context, locale, controller.start)
            : '${_dayLabel(context, locale, controller.start)} · '
                  '${DateFormatters.formatTime(controller.start)}';
        final endText = controller.allDay
            ? _dayLabel(context, locale, controller.inclusiveEnd)
            : '${_dayLabel(context, locale, controller.end)} · '
                  '${DateFormatters.formatTime(controller.end)}';
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.only(left: 12, right: 4),
              decoration: BoxDecoration(
                color: ds.surface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: ds.line),
              ),
              child: Row(
                children: [
                  Icon(CupertinoIcons.sun_max, size: 15, color: ds.ink3),
                  const SizedBox(width: 8),
                  Text(
                    l.allDay,
                    style: TextStyle(
                      fontSize: 14,
                      color: ds.ink2,
                      fontFamilyFallback: AppTypography.fallback,
                    ),
                  ),
                  const Spacer(),
                  Switch.adaptive(
                    key: const ValueKey('event-time-all-day'),
                    value: controller.allDay,
                    activeTrackColor: ds.primary,
                    onChanged: controller.setAllDay,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _BoundaryChip(
                    fieldKey: const ValueKey('event-time-start'),
                    label: l.startTime,
                    value: startText,
                    active: controller.editingStart,
                    onTap: controller.editStart,
                    icon: CupertinoIcons.time,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _BoundaryChip(
                    fieldKey: const ValueKey('event-time-end'),
                    label: l.endTime,
                    value: endText,
                    active: !controller.editingStart,
                    onTap: controller.editEnd,
                    icon: CupertinoIcons.clock,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            R9MonthCalendar(
              key: const ValueKey('event-time-calendar'),
              selected: controller.selectedDay,
              onSelected: controller.pickDay,
            ),
            if (!controller.allDay) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: _TimeWheel(
                      key: ValueKey(
                        'event-time-start-wheel-'
                        '${controller.start.year}-${controller.start.month}-'
                        '${controller.start.day}',
                      ),
                      value: controller.start,
                      onChanged: (value) =>
                          controller.setStartTime(value.hour, value.minute),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _TimeWheel(
                      key: ValueKey(
                        'event-time-end-wheel-'
                        '${controller.end.year}-${controller.end.month}-'
                        '${controller.end.day}',
                      ),
                      value: controller.end,
                      onChanged: (value) =>
                          controller.setEndTime(value.hour, value.minute),
                    ),
                  ),
                ],
              ),
            ],
            if (!controller.valid)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  l.invalidTimeRange,
                  style: TextStyle(
                    fontSize: 12,
                    color: ds.danger,
                    fontFamilyFallback: AppTypography.fallback,
                  ),
                ),
              ),
            const SizedBox(height: 8),
          ],
        );
      },
    );
  }

  String _dayLabel(BuildContext context, String locale, DateTime value) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(value.year, value.month, value.day);
    if (day == today) return AppLocalizations.of(context)!.today;
    if (day == today.add(const Duration(days: 1))) {
      return AppLocalizations.of(context)!.tomorrow;
    }
    return DateFormat.yMMMd(locale).format(day);
  }
}

class _BoundaryChip extends StatelessWidget {
  const _BoundaryChip({
    required this.fieldKey,
    required this.label,
    required this.value,
    required this.active,
    required this.onTap,
    required this.icon,
  });

  final Key fieldKey;
  final String label;
  final String value;
  final bool active;
  final VoidCallback onTap;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: fieldKey,
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: active ? ds.primarySoft : ds.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: active ? ds.primary : ds.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Icon(icon, size: 12, color: ds.ink3),
                  const SizedBox(width: 4),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 11,
                      color: ds.ink3,
                      fontFamilyFallback: AppTypography.fallback,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: active ? ds.primary : ds.ink,
                  fontFamilyFallback: AppTypography.fallback,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TimeWheel extends StatelessWidget {
  const _TimeWheel({super.key, required this.value, required this.onChanged});

  final DateTime value;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 108,
      child: CupertinoDatePicker(
        mode: CupertinoDatePickerMode.time,
        use24hFormat: true,
        minuteInterval: 5,
        initialDateTime: DateTime(2026, 1, 1, value.hour, value.minute),
        onDateTimeChanged: onChanged,
      ),
    );
  }
}
