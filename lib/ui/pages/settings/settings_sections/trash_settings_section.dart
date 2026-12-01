import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dayspark/core/theme/app_spacing.dart';
import 'package:dayspark/core/theme/app_theme.dart';
import 'package:dayspark/core/utils/date_formatters.dart';
import 'package:dayspark/domain/providers/events_provider.dart'
    show
        calendarsProvider,
        deletedEventsProvider,
        emptyEventTrashProvider,
        hardDeleteEventWithChildrenProvider;
import 'package:dayspark/domain/providers/todos_provider.dart'
    show deletedTodosProvider, emptyTrashProvider, permanentDeleteTodoProvider;
import 'package:dayspark/l10n/app_localizations.dart';
import 'package:dayspark/ui/design/ds.dart';
import 'package:dayspark/ui/pages/trash/trash_page.dart'
    show restoreTodoGuarded, restoreEventGuarded;

/// Settings · 回收站 (R9.1 §15.7).
///
/// A row prints its type, the calendar it belonged to, the original event time
/// (if any) and when it was deleted. Restore is one tap; permanent delete and
/// "empty trash" ask first. The full Trash page remains available for a wider
/// view, but nothing here is only a link to it.
class TrashSettingsSection extends ConsumerWidget {
  const TrashSettingsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final todosAsync = ref.watch(deletedTodosProvider);
    final eventsAsync = ref.watch(deletedEventsProvider);
    final calendars = ref.watch(calendarsProvider).valueOrNull ?? const [];
    final names = <int, String>{
      for (final calendar in calendars) calendar.id: calendar.name,
    };

    if (todosAsync.hasError || eventsAsync.hasError) {
      return DsGroup(
        children: [
          DsSettingRow(
            key: const ValueKey('trash-settings-error'),
            label: l.trash,
            value: l.error,
            trailing: DsIconButton(
              icon: CupertinoIcons.refresh,
              size: 16,
              compact: true,
              tooltip: l.retry,
              onPressed: () {
                ref.invalidate(deletedTodosProvider);
                ref.invalidate(deletedEventsProvider);
              },
            ),
          ),
        ],
      );
    }
    if ((todosAsync.isLoading && !todosAsync.hasValue) ||
        (eventsAsync.isLoading && !eventsAsync.hasValue)) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: AppSpacing.s4),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    final todos = todosAsync.valueOrNull ?? const [];
    final events = eventsAsync.valueOrNull ?? const [];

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

    String meta(
      String type,
      int calendarId,
      String? extra,
      DateTime? deletedAt,
    ) {
      return [
        type,
        if (names[calendarId] != null) names[calendarId]!,
        if (extra != null) extra,
        if (deletedAt != null)
          l.deletedOn(DateFormatters.formatDate(deletedAt)),
      ].join(' · ');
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
                value: meta(l.todos, todo.calendarId, null, todo.deletedAt),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _action(
                      icon: CupertinoIcons.arrow_uturn_left,
                      tooltip: l.restore,
                      onPressed: () => restoreTodoGuarded(context, ref, todo),
                    ),
                    _action(
                      icon: CupertinoIcons.delete,
                      tooltip: l.permanentDelete,
                      onPressed: () => _permanentDelete(
                        context,
                        ref,
                        l,
                        () => ref.read(permanentDeleteTodoProvider)(todo.id),
                      ),
                    ),
                  ],
                ),
              ),
            for (final event in events)
              DsSettingRow(
                key: ValueKey('trash-settings-event-${event.id}'),
                label: event.summary,
                value: meta(
                  l.events,
                  event.calendarId,
                  DateFormatters.formatDateTime(event.startDt),
                  event.deletedAt,
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _action(
                      icon: CupertinoIcons.arrow_uturn_left,
                      tooltip: l.restore,
                      onPressed: () => restoreEventGuarded(context, ref, event),
                    ),
                    _action(
                      icon: CupertinoIcons.delete,
                      tooltip: l.permanentDelete,
                      onPressed: () => _permanentDelete(
                        context,
                        ref,
                        l,
                        () => ref.read(hardDeleteEventWithChildrenProvider)(
                          event.id,
                        ),
                      ),
                    ),
                  ],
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
            key: const ValueKey('trash-settings-empty-trash'),
            label: l.emptyTrash,
            icon: CupertinoIcons.trash,
            tone: DsButtonTone.danger,
            expand: true,
            onPressed: () =>
                _emptyTrash(context, ref, l, todos.length + events.length),
          ),
        ),
      ],
    );
  }

  Widget _action({
    required IconData icon,
    required String tooltip,
    required Future<void> Function() onPressed,
  }) {
    return DsIconButton(
      icon: icon,
      size: 16,
      compact: true,
      tooltip: tooltip,
      onPressed: onPressed,
    );
  }

  Future<void> _permanentDelete(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l,
    Future<void> Function() delete,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => DsDialog(
        title: l.permanentDelete,
        width: 440,
        actions: [
          const Spacer(),
          DsButton(
            label: l.cancel,
            tone: DsButtonTone.ghost,
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          const SizedBox(width: AppSpacing.s2),
          DsButton(
            label: l.permanentDelete,
            tone: DsButtonTone.danger,
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
        child: Text(
          l.confirmPermanentDelete,
          style: TextStyle(fontSize: 13, color: context.ds.ink2),
        ),
      ),
    );
    if (confirmed != true) return;
    try {
      await delete();
    } catch (error) {
      debugPrint('trash settings: permanent delete failed: $error');
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l.error)));
      }
    }
  }

  Future<void> _emptyTrash(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l,
    int count,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => DsDialog(
        title: l.emptyTrash,
        width: 440,
        actions: [
          const Spacer(),
          DsButton(
            label: l.cancel,
            tone: DsButtonTone.ghost,
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          const SizedBox(width: AppSpacing.s2),
          DsButton(
            label: l.emptyTrash,
            tone: DsButtonTone.danger,
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
        child: Text(
          '${l.confirmEmptyTrash} ${l.dayItemCount(count)}',
          style: TextStyle(fontSize: 13, color: context.ds.ink2),
        ),
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(emptyTrashProvider)();
      await ref.read(emptyEventTrashProvider)();
    } catch (error) {
      debugPrint('trash settings: empty failed: $error');
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l.error)));
      }
    }
  }
}
