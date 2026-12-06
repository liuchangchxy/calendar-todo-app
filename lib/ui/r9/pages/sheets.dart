import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/local/database/app_database.dart';
import '../../../domain/providers/task_allocations_provider.dart';
import '../../../l10n/r9_strings.dart';
import '../data.dart';
import '../format.dart';
import '../primitives.dart';
import '../state.dart';
import '../tokens.dart';

Future<void> showFilterSheet(BuildContext context, WidgetRef ref) async {
  final workspace = ref.read(r9WorkspaceProvider);
  final calendars = ref.read(r9CalendarsProvider);
  final tags = ref.read(r9TagsProvider);
  var calendarId = workspace.calendarFilterId;
  var tagId = workspace.tagFilterId;

  await showR9Sheet<void>(
    context,
    desktopDialog: true,
    builder: (sheetContext) => StatefulBuilder(
      builder: (sheetContext, setState) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _sheetHead(sheetContext, r9s.filterTodos),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    R9SectionHead(label: r9s.calendars),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        R9Chip(
                          label: r9s.all,
                          selected: calendarId == null,
                          onTap: () => setState(() => calendarId = null),
                        ),
                        for (final calendar in calendars.values)
                          R9Chip(
                            label: calendar.name,
                            selected: calendarId == calendar.id,
                            leading: R9Dot(
                              color: r9CalendarColor(
                                calendars,
                                calendar.id,
                                sheetContext,
                              ),
                              size: 6,
                            ),
                            onTap: () =>
                                setState(() => calendarId = calendar.id),
                          ),
                      ],
                    ),
                    R9SectionHead(label: r9s.tags),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        R9Chip(
                          label: r9s.all,
                          selected: tagId == null,
                          onTap: () => setState(() => tagId = null),
                        ),
                        for (final tag in tags)
                          R9Chip(
                            label: tag.name,
                            selected: tagId == tag.id,
                            leading: R9Dot(
                              color: r9ColorFromHex(tag.color),
                              size: 6,
                            ),
                            onTap: () => setState(() => tagId = tag.id),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      r9s.filterNote,
                      style: R9Type.meta.copyWith(color: sheetContext.r9.muted),
                    ),
                  ],
                ),
              ),
            ),
            _sheetFoot(
              sheetContext,
              actions: [
                R9Button(
                  label: r9s.clearFilters,
                  variant: R9ButtonVariant.ghost,
                  onPressed: () {
                    ref.read(r9WorkspaceProvider.notifier).clearFilter();
                    Navigator.of(sheetContext).pop();
                  },
                ),
                R9Button(
                  label: r9s.apply,
                  variant: R9ButtonVariant.primary,
                  onPressed: () {
                    ref
                        .read(r9WorkspaceProvider.notifier)
                        .setFilter(calendarId: calendarId, tagId: tagId);
                    Navigator.of(sheetContext).pop();
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

Future<void> showArrangeSheet(
  BuildContext context,
  WidgetRef ref, {
  required Todo todo,
  String? occurrenceId,
  DateTime? date,
}) async {
  var day = r9Day(date ?? DateTime.now());
  final now = DateTime.now();
  var start = DateTime(
    day.year,
    day.month,
    day.day,
    (now.minute % 30 == 0 ? now.hour : now.hour + 1).clamp(0, 23),
    now.minute % 30 == 0 ? now.minute : 30,
  );
  var duration = 60;

  await showR9Sheet<void>(
    context,
    desktopDialog: true,
    builder: (sheetContext) => StatefulBuilder(
      builder: (sheetContext, setState) {
        final end = start.add(Duration(minutes: duration));
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _sheetHead(sheetContext, r9s.arrangeTitle(todo.summary)),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Column(
                  children: [
                    R9Field(
                      label: r9s.date,
                      value: '${r9Md(day)} ${r9WeekdayShort(day)}',
                      icon: Icons.calendar_today_outlined,
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: sheetContext,
                          initialDate: day,
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2100),
                          locale: Localizations.localeOf(sheetContext),
                        );
                        if (picked != null) {
                          setState(() {
                            day = r9Day(picked);
                            start = DateTime(
                              day.year,
                              day.month,
                              day.day,
                              start.hour,
                              start.minute,
                            );
                          });
                        }
                      },
                    ),
                    R9Field(
                      label: r9s.start,
                      value: r9Clock(start),
                      icon: Icons.schedule,
                      onTap: () async {
                        final picked = await showTimePicker(
                          context: sheetContext,
                          initialTime: TimeOfDay.fromDateTime(start),
                        );
                        if (picked != null) {
                          setState(() {
                            start = DateTime(
                              day.year,
                              day.month,
                              day.day,
                              picked.hour,
                              picked.minute,
                            );
                          });
                        }
                      },
                    ),
                    R9Field(
                      label: r9s.end,
                      value: r9Clock(end),
                      icon: Icons.schedule,
                      mutedValue: true,
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Text(
                          r9s.duration,
                          style: R9Type.fieldLabel.copyWith(
                            color: sheetContext.r9.muted,
                          ),
                        ),
                        const Spacer(),
                        R9Segmented<int>(
                          value: duration,
                          onChanged: (value) =>
                              setState(() => duration = value),
                          options: [
                            R9SegmentedOption(30, r9s.min30),
                            R9SegmentedOption(60, r9s.hour1),
                            R9SegmentedOption(90, r9s.hour15),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      r9s.arrangeNote,
                      style: R9Type.meta.copyWith(color: sheetContext.r9.muted),
                    ),
                  ],
                ),
              ),
              _sheetFoot(
                sheetContext,
                actions: [
                  R9Button(
                    label: r9s.cancel,
                    variant: R9ButtonVariant.ghost,
                    onPressed: () => Navigator.of(sheetContext).pop(),
                  ),
                  R9Button(
                    label: r9s.arrange,
                    variant: R9ButtonVariant.primary,
                    onPressed: () async {
                      final endTime = start.add(Duration(minutes: duration));
                      await ref.read(createTaskAllocationProvider)(
                        todoId: todo.id,
                        startAt: start,
                        endAt: endTime,
                        occurrenceId: occurrenceId,
                      );
                      if (sheetContext.mounted) {
                        Navigator.of(sheetContext).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              r9s.arranged(
                                r9Md(day),
                                r9Clock(start),
                                r9Clock(endTime),
                              ),
                            ),
                          ),
                        );
                      }
                    },
                  ),
                ],
              ),
            ],
          ),
        );
      },
    ),
  );
}

Widget _sheetHead(BuildContext context, String title) {
  final ds = context.r9;
  return Padding(
    padding: const EdgeInsets.fromLTRB(20, 18, 12, 8),
    child: Row(
      children: [
        Expanded(
          child: Text(title, style: R9Type.sheetTitle.copyWith(color: ds.ink)),
        ),
        R9IconButton(
          icon: Icons.close,
          iconSize: 15,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    ),
  );
}

Widget _sheetFoot(BuildContext context, {required List<Widget> actions}) {
  final ds = context.r9;
  return Container(
    padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
    decoration: BoxDecoration(
      border: Border(top: BorderSide(color: ds.lineSoft)),
    ),
    child: Row(
      children: [
        const Spacer(),
        for (var i = 0; i < actions.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          actions[i],
        ],
      ],
    ),
  );
}
