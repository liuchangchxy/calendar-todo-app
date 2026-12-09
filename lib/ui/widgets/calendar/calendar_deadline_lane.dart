import 'package:dayspark/core/theme/app_theme.dart';
import 'package:dayspark/domain/utils/due_semantics.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:dayspark/l10n/app_localizations.dart';

class CalendarDeadline {
  const CalendarDeadline({
    required this.todoId,
    required this.title,
    required this.due,
    this.hasClock,
  });
  final int todoId;
  final String title;
  final DateTime due;

  /// The row's explicit date-only/date-time kind (§5.5). Null falls back to
  /// the legacy midnight rule, as every pre-v17 row does.
  final bool? hasClock;
}

/// A due instant at exactly midnight carries no clock: the form stores a
/// date-only deadline that way, and printing `00:00` invents a time the user
/// never set.
/// Legacy helper for callers that only hold a bare DateTime. Prefer
/// [dueHasClock] with the row's `dueHasTime`, which does not guess.
bool calDeadlineHasTime(DateTime due, {bool? explicit}) =>
    dueHasClock(due, explicit: explicit);

class CalendarDeadlineLane extends StatelessWidget {
  const CalendarDeadlineLane({
    super.key,
    required this.dates,
    required this.deadlines,
    this.onTapped,
  });
  final List<DateTime> dates;
  final List<CalendarDeadline> deadlines;
  final ValueChanged<CalendarDeadline>? onTapped;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = AppLocalizations.of(context)!;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 96),
      child: SingleChildScrollView(
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: theme.dividerColor)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 64,
                height: 48,
                child: Center(
                  child: Text(
                    l.calendarDeadlineLane,
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ),
              ...dates.map((date) {
                final items = deadlines.where(
                  (item) =>
                      item.due.year == date.year &&
                      item.due.month == date.month &&
                      item.due.day == date.day,
                );
                return Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (items.isEmpty) const SizedBox(height: 48),
                      ...items.map(
                        (item) => Semantics(
                          button: onTapped != null,
                          label: '${l.deadline}: ${item.title}',
                          child: Tooltip(
                            message: item.title,
                            child: InkWell(
                              onTap: onTapped == null
                                  ? null
                                  : () => onTapped!(item),
                              mouseCursor: SystemMouseCursors.click,
                              child: Container(
                                constraints: const BoxConstraints(
                                  minHeight: 48,
                                ),
                                alignment: Alignment.centerLeft,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 5,
                                  vertical: 4,
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      CupertinoIcons.flag,
                                      size: 12,
                                      color: context.semantic.warning,
                                    ),
                                    const SizedBox(width: 3),
                                    Expanded(
                                      child: Text(
                                        calDeadlineHasTime(
                                          item.due,
                                          explicit: item.hasClock,
                                        )
                                            ? '${DateFormat.Hm().format(item.due)} ${item.title}'
                                            : item.title,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              color: context.semantic.warning,
                                            ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}
