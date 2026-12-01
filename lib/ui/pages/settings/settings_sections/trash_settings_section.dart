import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:dayspark/core/theme/app_spacing.dart';
import 'package:dayspark/core/utils/date_formatters.dart';
import 'package:dayspark/domain/providers/events_provider.dart'
    show deletedEventsProvider;
import 'package:dayspark/domain/providers/todos_provider.dart'
    show deletedTodosProvider;
import 'package:dayspark/l10n/app_localizations.dart';
import 'package:dayspark/ui/design/ds.dart';
import 'package:dayspark/ui/pages/trash/trash_page.dart'
    show restoreTodoGuarded, restoreEventGuarded;

/// Settings · 回收站 (R9.1 §15.7).
///
/// Restore lives here; the full Trash page keeps permanent delete and
/// "empty trash" behind their confirmations. A row prints its type, the
/// calendar it belonged to and when it was deleted.
class TrashSettingsSection extends ConsumerWidget {
  const TrashSettingsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final todos = ref.watch(deletedTodosProvider).valueOrNull ?? const [];
    final events = ref.watch(deletedEventsProvider).valueOrNull ?? const [];

    if (todos.isEmpty && events.isEmpty) {
      return DsGroup(
        children: [
          DsSettingRow(
            key: const ValueKey('trash-settings-empty'),
            label: l.trash,
            value: l.trashEmpty,
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DsGroup(
          children: [
            for (final todo in todos)
              DsSettingRow(
                key: ValueKey('trash-settings-todo-${todo.id}'),
                label: todo.summary,
                value: todo.deletedAt == null
                    ? l.todos
                    : l.deletedOn(
                        DateFormatters.formatDate(todo.deletedAt!),
                      ),
                trailing: DsIconButton(
                  icon: CupertinoIcons.arrow_uturn_left,
                  size: 16,
                  compact: true,
                  tooltip: l.restore,
                  onPressed: () => restoreTodoGuarded(context, ref, todo),
                ),
              ),
            for (final event in events)
              DsSettingRow(
                key: ValueKey('trash-settings-event-${event.id}'),
                label: event.summary,
                value: event.deletedAt == null
                    ? l.events
                    : l.deletedOn(
                        DateFormatters.formatDate(event.deletedAt!),
                      ),
                trailing: DsIconButton(
                  icon: CupertinoIcons.arrow_uturn_left,
                  size: 16,
                  compact: true,
                  tooltip: l.restore,
                  onPressed: () => restoreEventGuarded(context, ref, event),
                ),
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.s4,
            AppSpacing.s3,
            AppSpacing.s4,
            0,
          ),
          child: DsButton(
            key: const ValueKey('trash-settings-open'),
            label: l.trash,
            icon: CupertinoIcons.trash,
            tone: DsButtonTone.secondary,
            expand: true,
            onPressed: () => context.push('/trash'),
          ),
        ),
      ],
    );
  }
}
