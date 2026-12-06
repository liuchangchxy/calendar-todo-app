import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/local/database/app_database.dart';
import '../../../../domain/providers/calendar_view_provider.dart';
import '../../../../domain/providers/database_provider.dart';
import '../../../../domain/providers/events_provider.dart';
import '../../primitives.dart';
import '../../tokens.dart';
import 'settings_common.dart';
import 'settings_undo.dart';

/// Settings · 日历. The list *is* the management surface: create, rename,
/// recolour, set default, show/hide and delete all happen here.
class R9CalendarSettings extends ConsumerWidget {
  const R9CalendarSettings({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.r9s;
    final calendarsAsync = ref.watch(calendarsProvider);
    final todos =
        ref.watch(r9SettingsLiveTodosProvider).valueOrNull ?? const [];
    final events =
        ref.watch(r9SettingsLiveEventsProvider).valueOrNull ?? const [];
    final hidden = ref.watch(hiddenCalendarIdsProvider);

    return R9SettingsScroll(
      children: [
        R9SettingsHeader(title: s.calendarTitle, intro: s.calendarIntro),
        R9SectionHead(label: s.myCalendars),
        R9SettingsAsyncBody<List<Calendar>>(
          value: calendarsAsync,
          onRetry: () => ref.invalidate(calendarsProvider),
          builder: (calendars) {
            final counts = r9CalendarContentCounts(
              todos: todos,
              events: events,
            );
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                R9SettingsCard(
                  children: [
                    for (var i = 0; i < calendars.length; i++)
                      _CalendarRow(
                        calendar: calendars[i],
                        count: counts[calendars[i].id] ?? 0,
                        visible:
                            hidden.isEmpty || !hidden.contains(calendars[i].id),
                        canHide: calendars.length > 1,
                        divider: i < calendars.length - 1,
                        onTap: () =>
                            _openEditor(context, calendarId: calendars[i].id),
                        onToggleVisibility: () => _toggleVisibility(
                          context,
                          ref,
                          calendars,
                          calendars[i].id,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerLeft,
                  child: R9Button(
                    label: s.newCalendar,
                    icon: Icons.add,
                    onPressed: () => _openEditor(context),
                  ),
                ),
                R9SettingsNote(s.calendarDeleteNote),
                R9SettingsNote(s.calendarVisibilityNote),
              ],
            );
          },
        ),
      ],
    );
  }

  void _toggleVisibility(
    BuildContext context,
    WidgetRef ref,
    List<Calendar> calendars,
    int id,
  ) {
    if (calendars.length <= 1) return;
    final allIds = {for (final calendar in calendars) calendar.id};
    final hidden = ref.read(hiddenCalendarIdsProvider);
    final visible = hidden.isEmpty || !hidden.contains(id);
    final visibleCount = hidden.isEmpty
        ? allIds.length
        : allIds.length - hidden.length;
    if (visible && visibleCount <= 1) {
      r9Toast(context, context.r9s.cannotHideLastCalendar);
      return;
    }
    final Set<int> next;
    if (visible) {
      next = {...hidden, id};
    } else {
      next = {...hidden}..remove(id);
    }
    ref.read(hiddenCalendarIdsProvider.notifier).replace(next);
  }

  void _openEditor(BuildContext context, {int? calendarId}) {
    showR9SettingsSheet<void>(
      context,
      title: calendarId == null
          ? context.r9s.newCalendar
          : context.r9s.editCalendar,
      children: [_CalendarEditor(calendarId: calendarId)],
    );
  }
}

class _CalendarRow extends StatelessWidget {
  const _CalendarRow({
    required this.calendar,
    required this.count,
    required this.visible,
    required this.canHide,
    required this.divider,
    required this.onTap,
    required this.onToggleVisibility,
  });

  final Calendar calendar;
  final int count;
  final bool visible;
  final bool canHide;
  final bool divider;
  final VoidCallback onTap;
  final VoidCallback onToggleVisibility;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    final s = context.r9s;
    return Container(
      decoration: BoxDecoration(
        border: divider ? Border(bottom: BorderSide(color: ds.lineSoft)) : null,
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
          child: Row(
            children: [
              R9Dot(color: r9SettingsColor(calendar.color), size: 12),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            calendar.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: R9Type.fieldValue.copyWith(
                              fontSize: 13.5,
                              color: ds.ink,
                            ),
                          ),
                        ),
                        if (calendar.isDefault)
                          Padding(
                            padding: const EdgeInsets.only(left: 6),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: ds.primarySoft,
                                borderRadius: BorderRadius.circular(3),
                              ),
                              child: Text(
                                s.defaultBadge,
                                style: R9Type.micro.copyWith(
                                  fontSize: 9.5,
                                  color: ds.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      visible
                          ? s.itemsCount(count)
                          : '${s.itemsCount(count)} · ${s.hiddenInCalendar}',
                      style: R9Type.micro.copyWith(color: ds.muted),
                    ),
                  ],
                ),
              ),
              if (canHide)
                R9IconButton(
                  icon: visible
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  iconSize: 16,
                  tooltip: visible ? s.visibleInCalendar : s.hiddenInCalendar,
                  onPressed: onToggleVisibility,
                ),
              Icon(Icons.chevron_right, size: 15, color: ds.faint),
            ],
          ),
        ),
      ),
    );
  }
}

class _CalendarEditor extends ConsumerStatefulWidget {
  const _CalendarEditor({this.calendarId});

  final int? calendarId;

  @override
  ConsumerState<_CalendarEditor> createState() => _CalendarEditorState();
}

class _CalendarEditorState extends ConsumerState<_CalendarEditor> {
  late final TextEditingController _name;
  late String _color;
  String? _error;
  bool _busy = false;
  bool _seeded = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController();
    _color = r9SettingsColors.first;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Calendar? _current(List<Calendar> calendars) {
    final id = widget.calendarId;
    if (id == null) return null;
    for (final calendar in calendars) {
      if (calendar.id == id) return calendar;
    }
    return null;
  }

  Future<void> _save(List<Calendar> calendars) async {
    final s = context.r9s;
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = s.calendarNameRequired);
      return;
    }
    final clash = calendars.any(
      (calendar) => calendar.id != widget.calendarId && calendar.name == name,
    );
    if (clash) {
      setState(() => _error = s.duplicateCalendar);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final previous = widget.calendarId == null
        ? null
        : _current(calendars);
    try {
      int? createdId;
      if (widget.calendarId == null) {
        createdId = await ref.read(createCalendarProvider)(
          name: name,
          color: _color,
        );
      } else {
        await ref.read(updateCalendarProvider)(
          id: widget.calendarId!,
          name: name,
          color: _color,
        );
      }
      if (!mounted) return;
      final messenger = ScaffoldMessenger.maybeOf(context);
      final ds = context.r9;
      final calRef = r9CapturedContainer(context);
      Navigator.of(context).pop();
      if (createdId != null) {
        if (messenger == null) return;
        r9UndoToastOn(
          messenger,
          ds,
          s,
          s.createdCalendar(name),
          success: s.undoDone,
          undo: () async {
            final calendars =
                calRef.read(calendarsProvider).valueOrNull ?? const [];
            final row = calendars.where((c) => c.id == createdId).firstOrNull;
            if (row == null) return s.undoRestoreAgainDeleted(name);
            if (row.isDefault) return s.undoCannotDefaultCalendar(name);
            if (calendars.length <= 1) return s.undoCannotLastCalendar;
            final db = calRef.read(databaseProvider);
            final todos = await (db.select(db.todos)
                  ..where((t) => t.calendarId.equals(createdId!)))
                .get();
            final events = await (db.select(db.events)
                  ..where((e) => e.calendarId.equals(createdId!)))
                .get();
            if (todos.isNotEmpty || events.isNotEmpty) {
              return s.undoCannotUsedCalendar(name);
            }
            try {
              await calRef.read(deleteCalendarProvider)(createdId!);
              return null;
            } catch (error) {
              return s.undoFailed('$error');
            }
          },
        );
        return;
      }
      final before = previous;
      if (before == null || messenger == null) return;
      r9UndoToastOn(
        messenger,
        ds,
        s,
        s.renamedCalendar(name),
        success: s.undoDone,
        undo: () async {
          try {
            await calRef.read(updateCalendarProvider)(
              id: before.id,
              name: before.name,
              color: before.color,
            );
            return null;
          } catch (error) {
            return s.undoFailed('$error');
          }
        },
      );
    } catch (error) {
      debugPrint('settings: calendar save failed: $error');
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = s.error;
      });
    }
  }

  Future<void> _setDefault(Calendar calendar) async {
    final s = context.r9s;
    try {
      await ref.read(setDefaultCalendarProvider)(calendar.id);
      if (!mounted) return;
      r9Toast(context, s.defaultChanged(calendar.name));
      Navigator.of(context).pop();
    } catch (error) {
      debugPrint('settings: set default calendar failed: $error');
      if (!mounted) return;
      r9Toast(context, s.error);
    }
  }

  Future<void> _delete(Calendar calendar, List<Calendar> calendars) async {
    final s = context.r9s;
    if (calendars.length <= 1) {
      r9Toast(context, s.cannotDeleteOnlyCalendar);
      return;
    }
    // The provider's guard counts every row that still references the
    // calendar, including soft-deleted ones. Count the same way here, or a
    // calendar holding only trashed rows would look empty and then fail.
    final db = ref.read(databaseProvider);
    final todoRows = await (db.select(
      db.todos,
    )..where((row) => row.calendarId.equals(calendar.id))).get();
    final eventRows = await (db.select(
      db.events,
    )..where((row) => row.calendarId.equals(calendar.id))).get();
    final count = todoRows.length + eventRows.length;
    if (!mounted) return;

    if (count == 0) {
      final confirmed = await r9Confirm(
        context,
        title: s.deleteCalendar,
        body: s.calendarDeleteNote,
        confirmLabel: s.delete,
        danger: true,
      );
      if (!confirmed) return;
      await _commitDelete(calendar, calendars);
      return;
    }

    final choice = await showR9SettingsSheet<String>(
      context,
      title: s.calendarHasContents(count),
      children: [
        R9SettingsTaskCard(
          icon: Icons.drive_file_move_outline,
          title: s.moveContents,
          description: s.calendarHasContents(count),
          onTap: () => Navigator.of(context).pop('move'),
        ),
        const SizedBox(height: 8),
        R9SettingsTaskCard(
          icon: Icons.delete_outline,
          title: s.deleteCalendarAndContents,
          description: s.calendarDeleteNote,
          onTap: () => Navigator.of(context).pop('trash'),
        ),
      ],
      footer: [
        R9Button(
          label: s.cancel,
          variant: R9ButtonVariant.ghost,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
    if (!mounted || choice == null) return;

    if (choice == 'move') {
      final target = await r9PickCalendar(
        context,
        title: s.moveContentsTo,
        calendars: calendars.where((row) => row.id != calendar.id).toList(),
      );
      if (!mounted || target == null) return;
      await _commitDelete(calendar, calendars, moveTo: target);
      return;
    }

    final confirmed = await r9Confirm(
      context,
      title: s.deleteCalendar,
      body: s.calendarDeleteNote,
      confirmLabel: s.deleteCalendarAndContents,
      danger: true,
    );
    if (!confirmed || !mounted) return;
    await _commitDelete(calendar, calendars, trash: true);
  }

  Future<void> _commitDelete(
    Calendar calendar,
    List<Calendar> calendars, {
    int? moveTo,
    bool trash = false,
  }) async {
    final s = context.r9s;
    final ds = context.r9;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final calRef = r9CapturedContainer(context);
    // Snapshot what this calendar looked like, so an Undo can prove the
    // deletion is still the last thing that happened to it (U89).
    final before = calendar;
    setState(() => _busy = true);
    try {
      await ref.read(deleteCalendarProvider)(
        calendar.id,
        moveContentsTo: moveTo,
        deleteContents: trash,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      if (messenger != null) {
        r9UndoToastOn(
          messenger,
          ds,
          s,
          s.deletedCalendar(calendar.name),
          success: s.undoDone,
          undo: () async {
            final live =
                calRef.read(calendarsProvider).valueOrNull ?? const [];
            if (live.any((row) => row.id == before.id)) {
              return s.undoRestoreAgainDeleted(before.name);
            }
            final db = calRef.read(databaseProvider);
            final todos = await (db.select(db.todos)
                  ..where((t) => t.calendarId.equals(before.id)))
                .get();
            final events = await (db.select(db.events)
                  ..where((e) => e.calendarId.equals(before.id)))
                .get();
            // Restoring the calendar as a fresh row would not bring back the
            // records that went to the trash with it. Say so rather than
            // restore an empty look-alike (U89).
            if (todos.isNotEmpty || events.isNotEmpty) {
              return s.undoCannotDeleteWithContents(before.name);
            }
            try {
              final id = await calRef.read(createCalendarProvider)(
                name: before.name,
                color: before.color,
              );
              if (before.isDefault) {
                await calRef.read(setDefaultCalendarProvider)(id);
              }
              return null;
            } catch (error) {
              return s.undoFailed('$error');
            }
          },
        );
      }
    } catch (error) {
      debugPrint('settings: delete calendar failed: $error');
      if (!mounted) return;
      setState(() => _busy = false);
      final onlyCalendar =
          error is StateError &&
          error.message.toString().contains('only remaining calendar');
      r9Toast(context, onlyCalendar ? s.cannotDeleteOnlyCalendar : s.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.r9s;
    final ds = context.r9;
    final calendars = ref.watch(calendarsProvider).valueOrNull ?? const [];
    final calendar = _current(calendars);
    if (!_seeded && calendar != null) {
      _name.text = calendar.name;
      _color = calendar.color.toUpperCase();
      _seeded = true;
    }
    final isDefault = calendar?.isDefault ?? false;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        R9SettingsTextField(
          label: s.calendarName,
          controller: _name,
          hint: s.calendarNameHint,
          autofocus: true,
          onSubmitted: (_) => _save(calendars),
        ),
        R9SectionHead(label: s.colorLabel),
        R9SettingsSwatches(
          selected: _color,
          onSelected: (hex) => setState(() => _color = hex),
        ),
        if (_error != null) ...[
          const SizedBox(height: 10),
          Text(_error!, style: R9Type.meta.copyWith(color: ds.danger)),
        ],
        if (calendar != null) ...[
          R9SectionHead(label: s.setDefaultCalendar),
          R9SettingsCard(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        s.setDefaultCalendar,
                        style: R9Type.fieldLabel.copyWith(
                          fontSize: 13,
                          color: ds.ink,
                        ),
                      ),
                    ),
                    if (isDefault)
                      Text(
                        s.alreadyDefault,
                        style: R9Type.meta.copyWith(color: ds.primary),
                      )
                    else
                      R9Button(
                        label: s.setDefaultCalendar,
                        small: true,
                        onPressed: _busy ? null : () => _setDefault(calendar),
                      ),
                  ],
                ),
              ),
            ],
          ),
          R9SectionHead(label: s.deleteCalendar),
          R9SettingsNote(
            calendars.length <= 1 ? s.onlyCalendarNote : s.calendarDeleteNote,
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: R9Button(
              label: s.deleteCalendar,
              variant: R9ButtonVariant.danger,
              onPressed: _busy ? null : () => _delete(calendar, calendars),
            ),
          ),
        ],
        const SizedBox(height: 18),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            R9Button(
              label: s.cancel,
              variant: R9ButtonVariant.ghost,
              onPressed: () => Navigator.of(context).pop(),
            ),
            const SizedBox(width: 8),
            R9Button(
              label: widget.calendarId == null ? s.create : s.save,
              variant: R9ButtonVariant.primary,
              onPressed: _busy ? null : () => _save(calendars),
            ),
          ],
        ),
      ],
    );
  }
}
