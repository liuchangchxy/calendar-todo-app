import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/local/database/app_database.dart';
import '../../../domain/providers/task_allocations_provider.dart';
import '../../../l10n/r9_strings.dart';
import '../data.dart';
import '../feedback.dart';
import '../format.dart';
import '../primitives.dart';
import '../state.dart';
import '../tokens.dart';
import 'editors.dart';
import 'pickers/date_pickers.dart';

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
  TaskAllocation? editing,
}) async {
  // A recurring to-do cannot take a plan without naming the occurrence; the
  // writer rejects it, so ask here instead of failing on a hidden exception.
  var targetOccurrence = occurrenceId ?? editing?.occurrenceId;
  if (editing == null && targetOccurrence == null && r9TodoRecurring(todo)) {
    final selected = await showR9OccurrencePicker(context, ref, todo: todo);
    if (selected == null || !context.mounted) return;
    targetOccurrence = selected.occurrenceId;
  }
  final existingStart = editing?.startAt.toLocal();
  final existingEnd = editing?.endAt.toLocal();
  final value = await showR9SchedulePicker(
    context,
    ref,
    date: existingStart ?? date ?? DateTime.now(),
    // Propose a time so Apply is one tap away; the picker still lets the user
    // move it. On another day, 09:00 is the honest default (SPEC §6.1).
    start: existingStart ?? _defaultPlanStart(date ?? DateTime.now()),
    end: existingEnd,
    excludeAllocationId: editing?.id,
  );
  if (value == null || !context.mounted) return;
  try {
    if (editing != null) {
      await ref.read(rescheduleTaskAllocationProvider)(
        id: editing.id,
        startAt: value.start,
        endAt: value.end,
      );
    } else {
      await ref.read(createTaskAllocationProvider)(
        todoId: todo.id,
        startAt: value.start,
        endAt: value.end,
        occurrenceId: targetOccurrence,
      );
    }
  } catch (error) {
    debugPrint('r9 arrange: write failed: $error');
    if (context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showR9SnackBar(SnackBar(content: Text(r9s.arrangeFailed)));
    }
    return;
  }
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showR9SnackBar(
      SnackBar(
        content: Text(
          r9s.arranged(
            r9Md(value.start),
            r9Clock(value.start),
            r9Clock(value.end),
          ),
        ),
      ),
    );
}

DateTime _defaultPlanStart(DateTime date) {
  final day = r9Day(date);
  final now = DateTime.now();
  if (!r9SameDay(day, now)) {
    return DateTime(day.year, day.month, day.day, 9);
  }
  final minutes =
      ((now.hour * 60 + now.minute + 29) ~/ 30) * 30 % (24 * 60);
  return DateTime(day.year, day.month, day.day, minutes ~/ 60, minutes % 60);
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
