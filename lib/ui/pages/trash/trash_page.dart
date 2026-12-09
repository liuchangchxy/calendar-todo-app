import 'package:drift/drift.dart' show Value;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:dayspark/data/local/database/app_database.dart';
import 'package:dayspark/domain/providers/database_provider.dart';
import 'package:dayspark/domain/providers/events_provider.dart';
import 'package:dayspark/domain/providers/todos_provider.dart';
import 'package:dayspark/l10n/app_localizations.dart';
import 'package:dayspark/domain/utils/default_calendar.dart';
import 'package:dayspark/ui/design/ds.dart';
import 'package:dayspark/ui/shell/workspace_page.dart';
import 'package:dayspark/ui/widgets/empty_state.dart';
import 'package:dayspark/core/utils/date_formatters.dart';
import 'package:dayspark/core/theme/app_theme.dart';
import 'package:dayspark/core/theme/app_spacing.dart';
import 'package:dayspark/core/theme/app_typography.dart';
import 'package:dayspark/domain/providers/default_tab_provider.dart';
import 'package:dayspark/ui/widgets/calendar/calendar_picker.dart';
import 'package:dayspark/ui/shell/workspace_navigation.dart';

class TrashPage extends ConsumerWidget {
  const TrashPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final deletedAsync = ref.watch(deletedTodosProvider);
    final deletedEventsAsync = ref.watch(deletedEventsProvider);
    final todos = deletedAsync.valueOrNull ?? [];
    final events = deletedEventsAsync.valueOrNull ?? [];
    final calendars = ref.watch(calendarsProvider).valueOrNull ?? const [];
    final names = <int, String>{
      for (final calendar in calendars) calendar.id: calendar.name,
    };
    final hasAny = todos.isNotEmpty || events.isNotEmpty;

    return WorkspacePage(
      title: l.trash,
      maxContentWidth: 720,
      actions: [
        if (hasAny)
          DsButton(
            label: l.emptyTrash,
            tone: DsButtonTone.danger,
            small: true,
            onPressed: () => _confirmEmptyTrash(
              context,
              ref,
              l,
              todos.length + events.length,
            ),
          ),
      ],
      child: deletedAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => _loadFailure(context, ref, l),
        data: (todoRows) => deletedEventsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => _loadFailure(context, ref, l),
          data: (eventRows) {
            if (todoRows.isEmpty && eventRows.isEmpty) {
              return EmptyState(
                icon: CupertinoIcons.trash,
                title: l.trashEmpty,
                hint: l.trashEmptyHint,
                action: DsButton(
                  // "Back to todos" has to land on Todos — the Home root
                  // defaults to whichever tab was last open.
                  label: l.trashEmptyAction,
                  onPressed: () {
                    ref
                        .read(workspaceTabProvider.notifier)
                        .setTab(AppTab.todos);
                    context.go('/?tab=2');
                  },
                ),
              );
            }
            return CustomScrollView(
              slivers: [
                if (todoRows.isNotEmpty) ...[
                  SliverToBoxAdapter(
                    child: _sectionHeader(l.todos, todoRows.length),
                  ),
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => _buildTodoTile(
                        context,
                        ref,
                        l,
                        todoRows[index],
                        names,
                      ),
                      childCount: todoRows.length,
                    ),
                  ),
                ],
                if (eventRows.isNotEmpty) ...[
                  SliverToBoxAdapter(
                    child: _sectionHeader(l.events, eventRows.length),
                  ),
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => _buildEventTile(
                        context,
                        ref,
                        l,
                        eventRows[index],
                        names,
                      ),
                      childCount: eventRows.length,
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildTodoTile(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l,
    Todo todo,
    Map<int, String> names,
  ) {
    // No swipe-to-delete: on a desktop pointer a swipe is a mistimed drag, and
    // the row already carries two explicit buttons.
    return DsRow(
      key: ValueKey('trash-todo-${todo.id}'),
      title: todo.summary,
      meta: DsMeta(
        parts: [
          if (names[todo.calendarId] != null)
            DsMetaPart(names[todo.calendarId]!),
          if (todo.deletedAt != null)
            DsMetaPart(l.deletedOn(DateFormatters.formatDate(todo.deletedAt!))),
        ],
      ),
      trailing: _restoreDeleteActions(
        l,
        onRestore: () => restoreTodoGuarded(context, ref, todo),
        onDelete: () => ref.read(permanentDeleteTodoProvider)(todo.id),
        confirmDelete: () => _confirmPermanentDelete(context, l),
      ),
    );
  }

  Widget _buildEventTile(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l,
    Event event,
    Map<int, String> names,
  ) {
    return DsRow(
      key: ValueKey('trash-event-${event.id}'),
      title: event.summary,
      meta: DsMeta(
        parts: [
          if (names[event.calendarId] != null)
            DsMetaPart(names[event.calendarId]!),
          DsMetaPart(DateFormatters.formatDateTime(event.startDt)),
          if (event.deletedAt != null)
            DsMetaPart(
              l.deletedOn(DateFormatters.formatDate(event.deletedAt!)),
            ),
        ],
      ),
      trailing: _restoreDeleteActions(
        l,
        onRestore: () => restoreEventGuarded(context, ref, event),
        onDelete: () => ref.read(hardDeleteEventWithChildrenProvider)(event.id),
        confirmDelete: () => _confirmPermanentDelete(context, l),
      ),
    );
  }

  Widget _loadFailure(BuildContext context, WidgetRef ref, AppLocalizations l) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            l.error,
            style: AppTypography.body.copyWith(color: context.ds.ink2),
          ),
          const SizedBox(height: AppSpacing.s2),
          DsButton(
            label: l.retry,
            tone: DsButtonTone.ghost,
            small: true,
            onPressed: () {
              ref.invalidate(deletedTodosProvider);
              ref.invalidate(deletedEventsProvider);
            },
          ),
        ],
      ),
    );
  }

  Widget _restoreDeleteActions(
    AppLocalizations l, {
    required Future<void> Function() onRestore,
    required Future<void> Function() onDelete,
    required Future<bool> Function() confirmDelete,
  }) {
    return _TrashActions(
      l: l,
      onRestore: onRestore,
      onDelete: onDelete,
      confirmDelete: confirmDelete,
    );
  }

  Widget _sectionHeader(String title, int count) {
    return DsGroupHead(title, count: count);
  }

  Future<bool> _confirmPermanentDelete(
    BuildContext context,
    AppLocalizations l,
  ) async {
    final result = await showDialog<bool>(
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
          style: AppTypography.body.copyWith(color: context.ds.ink2),
        ),
      ),
    );
    return result ?? false;
  }

  void _confirmEmptyTrash(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l,
    int count,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => DsDialog(
        title: l.emptyTrash,
        width: 440,
        actions: [
          const Spacer(),
          DsButton(
            label: l.cancel,
            tone: DsButtonTone.ghost,
            onPressed: () => Navigator.of(ctx).pop(),
          ),
          const SizedBox(width: AppSpacing.s2),
          DsButton(
            label: l.emptyTrash,
            tone: DsButtonTone.danger,
            onPressed: () async {
              Navigator.of(ctx).pop();
              try {
                await ref.read(emptyTrashProvider)();
                await ref.read(emptyEventTrashProvider)();
              } catch (error) {
                debugPrint('trash: empty error: $error');
                if (context.mounted) {
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text(l.error)));
                }
              }
            },
          ),
        ],
        child: Text(
          '${l.confirmEmptyTrash} ${l.dayItemCount(count)}',
          style: AppTypography.body.copyWith(color: context.ds.ink2),
        ),
      ),
    );
  }
}

/// Restore and permanent-delete are asynchronous, so the row owns a busy flag:
/// a failed call must leave both buttons usable instead of dead.
class _TrashActions extends StatefulWidget {
  const _TrashActions({
    required this.l,
    required this.onRestore,
    required this.onDelete,
    required this.confirmDelete,
  });

  final AppLocalizations l;
  final Future<void> Function() onRestore;
  final Future<void> Function() onDelete;
  final Future<bool> Function() confirmDelete;

  @override
  State<_TrashActions> createState() => _TrashActionsState();
}

class _TrashActionsState extends State<_TrashActions> {
  bool _busy = false;

  Future<void> _restore() async {
    setState(() => _busy = true);
    try {
      await widget.onRestore();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(widget.l.restoreTodo)));
      }
    } catch (error) {
      debugPrint('trash: restore error: $error');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(widget.l.error)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final confirmed = await widget.confirmDelete();
    if (!confirmed) return;
    setState(() => _busy = true);
    try {
      await widget.onDelete();
    } catch (error) {
      debugPrint('trash: delete error: $error');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(widget.l.error)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.l;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        DsButton(
          label: l.restoreTodo,
          icon: CupertinoIcons.arrow_uturn_left,
          small: true,
          tone: DsButtonTone.secondary,
          loading: _busy,
          onPressed: _busy ? null : _restore,
        ),
        const SizedBox(width: AppSpacing.s2),
        DsIconButton(
          icon: CupertinoIcons.delete,
          size: 17,
          compact: true,
          color: context.ds.danger,
          tooltip: l.permanentDelete,
          onPressed: _busy ? null : _delete,
        ),
      ],
    );
  }
}

/// R9.1 §15.7 / §26.1-12: restoring an object whose calendar was deleted must
/// ask for a valid calendar first. Restoring onto the dead id would either
/// violate the foreign key or resurrect a row that no surface can display.
Future<void> restoreTodoGuarded(
  BuildContext context,
  WidgetRef ref,
  Todo todo,
) async {
  await _restoreOntoLiveCalendar(
    context,
    ref,
    calendarId: todo.calendarId,
    restore: () => ref.read(restoreTodoProvider)(todo.id),
    reassign: (calendarId) => ref.read(updateTodoProvider)(
      todo.id,
      TodosCompanion(calendarId: Value(calendarId)),
    ),
  );
}

/// Event counterpart of [restoreTodoGuarded].
Future<void> restoreEventGuarded(
  BuildContext context,
  WidgetRef ref,
  Event event,
) async {
  await _restoreOntoLiveCalendar(
    context,
    ref,
    calendarId: event.calendarId,
    restore: () => ref.read(restoreEventProvider)(event.id),
    reassign: (calendarId) => ref.read(updateEventProvider)(
      event.id,
      EventsCompanion(calendarId: Value(calendarId)),
    ),
  );
}

/// Overridable calendar probe, so a test can make the read hang or throw
/// without a real slow database. Production uses [_checkCalendar].
final trashCalendarCheckProvider = Provider<TrashCalendarCheck>((ref) {
  return (db, calendarId) async {
    final check = await _checkCalendar(db, calendarId);
    return check.exists;
  };
});

typedef TrashCalendarCheck =
    Future<bool> Function(AppDatabase db, int calendarId);

/// One guarded restore for both object kinds.
///
/// The calendar check reads the database row directly instead of a stream
/// provider. A provider that is slow or throws used to be read as "the
/// calendar is gone" (empty list) or as "cannot tell" (timeout), and both
/// paths restored the object anyway — exactly the bypass this guard exists to
/// prevent. A failed read now propagates and the row reports the error, which
/// is the honest outcome: the restore did not happen.
Future<void> _restoreOntoLiveCalendar(
  BuildContext context,
  WidgetRef ref, {
  required int calendarId,
  required Future<void> Function() restore,
  required Future<void> Function(int calendarId) reassign,
}) async {
  final db = ref.read(databaseProvider);
  // The guard exists to protect a restore, not to delay one. A calendar read
  // that cannot complete is not a licence to skip the check: without knowing
  // whether the calendar still exists we would be restoring onto an id we
  // never verified, which is the bypass this guard exists to prevent. It is
  // also not a reason to spin forever, so the read is bounded and its failure
  // is the error the row reports.
  final bool exists;
  try {
    exists = await ref
        .read(trashCalendarCheckProvider)(db, calendarId)
        .timeout(const Duration(seconds: 2));
  } catch (error) {
    debugPrint('restore: calendar check failed: $error');
    throw StateError('restore: calendar could not be verified');
  }
  if (exists) {
    await restore();
    return;
  }
  // The target is gone; the replacement has to be a live calendar. Reading
  // them here is the same read the check already made, so it cannot disagree.
  final live = await _liveCalendars(db).timeout(const Duration(seconds: 2));
  if (!context.mounted) return;
  if (live.isEmpty) {
    // Nothing to move the object onto: restoring it would recreate the same
    // broken reference, so the caller's error message is the right answer.
    throw StateError('restore: no calendar exists to receive the object');
  }
  // A lone calendar is not a choice. Opening a picker with one option states
  // an obvious fact as a question; moving the object there directly is the
  // same result the picker would produce, with no tap added.
  final liveDefault = defaultCalendarOf(live);
  if (live.length == 1) {
    await reassign(live.single.id);
    await restore();
    return;
  }
  final picked = await pickCalendar(
    context,
    ref,
    selectedId: liveDefault?.id ?? live.first.id,
  );
  if (picked == null) return;
  await reassign(picked);
  await restore();
}

/// Whether the object's calendar still exists, plus the calendars it could
/// be moved to when it does not.
class _CalendarCheck {
  const _CalendarCheck(this.exists, this.others);

  final bool exists;
  final List<Calendar> others;
}

Future<_CalendarCheck> _checkCalendar(AppDatabase db, int calendarId) async {
  final target = await (db.select(
    db.calendars,
  )..where((row) => row.id.equals(calendarId))).getSingleOrNull();
  if (target != null) return const _CalendarCheck(true, <Calendar>[]);
  return _CalendarCheck(false, await _liveCalendars(db));
}

/// The calendars still open to receive a restored object.
Future<List<Calendar>> _liveCalendars(AppDatabase db) =>
    (db.select(db.calendars)..where((row) => row.isActive.equals(true))).get();
