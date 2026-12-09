import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/local/database/app_database.dart';
import '../../../../domain/providers/tags_provider.dart';
import '../../primitives.dart';
import '../../tokens.dart';
import 'settings_common.dart';
import 'settings_undo.dart';

/// Settings · 标签. The list is the CRUD surface; the editor is the one shared
/// by every surface that creates or edits a tag.
class R9TagSettings extends ConsumerWidget {
  const R9TagSettings({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.r9s;
    final tagsAsync = ref.watch(tagsProvider);
    final todoTagMap = ref.watch(todoTagIdsMapProvider).valueOrNull ?? const {};
    final eventTags =
        ref.watch(r9SettingsEventTagsProvider).valueOrNull ?? const [];
    final liveTodoIds = {
      for (final todo
          in ref.watch(r9SettingsLiveTodosProvider).valueOrNull ??
              const <Todo>[])
        todo.id,
    };
    final liveEventIds = {
      for (final event
          in ref.watch(r9SettingsLiveEventsProvider).valueOrNull ??
              const <Event>[])
        event.id,
    };

    return R9SettingsScroll(
      children: [
        R9SettingsHeader(title: s.tagsTitle, intro: s.tagsIntro),
        R9SectionHead(label: s.allTags),
        R9SettingsAsyncBody<List<Tag>>(
          value: tagsAsync,
          onRetry: () => ref.invalidate(tagsProvider),
          builder: (tags) {
            if (tags.isEmpty) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  R9EmptyState(
                    title: s.noTags,
                    body: s.tagEmptyHint,
                    compact: true,
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: R9Button(
                      label: s.newTag,
                      icon: Icons.add,
                      onPressed: () => _openEditor(context),
                    ),
                  ),
                ],
              );
            }
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                R9SettingsCard(
                  children: [
                    for (var i = 0; i < tags.length; i++)
                      _TagRow(
                        tag: tags[i],
                        usage:
                            _todoUsage(todoTagMap, liveTodoIds, tags[i].id) +
                            _eventUsage(eventTags, liveEventIds, tags[i].id),
                        divider: i < tags.length - 1,
                        onTap: () => _openEditor(context, tagId: tags[i].id),
                        onDelete: () => _confirmDelete(context, ref, tags[i]),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerLeft,
                  child: R9Button(
                    label: s.newTag,
                    icon: Icons.add,
                    onPressed: () => _openEditor(context),
                  ),
                ),
                R9SettingsNote(s.tagEmptyHint),
              ],
            );
          },
        ),
      ],
    );
  }

  int _todoUsage(Map<int, Set<int>> map, Set<int> liveIds, int tagId) {
    var count = 0;
    for (final entry in map.entries) {
      if (liveIds.contains(entry.key) && entry.value.contains(tagId)) {
        count++;
      }
    }
    return count;
  }

  int _eventUsage(List<EventTag> rows, Set<int> liveIds, int tagId) {
    var count = 0;
    for (final row in rows) {
      if (row.tagId == tagId && liveIds.contains(row.eventId)) count++;
    }
    return count;
  }

  void _openEditor(BuildContext context, {int? tagId}) {
    showR9SettingsSheet<void>(
      context,
      title: tagId == null ? context.r9s.newTag : context.r9s.editTag,
      children: [_TagEditor(tagId: tagId)],
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    Tag tag,
  ) async {
    final s = context.r9s;
    final confirmed = await r9Confirm(
      context,
      title: s.deleteTag,
      body: s.tagDeleteBody(tag.name),
      confirmLabel: s.delete,
      danger: true,
    );
    if (!confirmed || !context.mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final ds = context.r9;
    final tagRef = r9CapturedContainer(context);
    final before = tag;
    try {
      await ref.read(deleteTagProvider)(tag.id);
      if (!context.mounted) return;
      if (messenger == null) return;
      r9UndoToastOn(
        messenger,
        ds,
        s,
        s.deletedTag(tag.name),
        success: s.undoDone,
        undo: () async {
          final live = tagRef.read(tagsProvider).valueOrNull ?? const [];
          if (live.any((row) => row.id == before.id)) {
            return s.undoRestoreAgainDeleted(before.name);
          }
          try {
            await tagRef.read(createTagProvider)(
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
      debugPrint('settings: delete tag failed: $error');
      if (context.mounted) r9Toast(context, s.error);
    }
  }
}

class _TagRow extends StatelessWidget {
  const _TagRow({
    required this.tag,
    required this.usage,
    required this.divider,
    required this.onTap,
    required this.onDelete,
  });

  final Tag tag;
  final int usage;
  final bool divider;
  final VoidCallback onTap;
  final VoidCallback onDelete;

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
        child: Container(
          constraints: const BoxConstraints(minHeight: 50),
          padding: const EdgeInsets.fromLTRB(12, 6, 8, 6),
          child: Row(
            children: [
              // settings.js `.set-row`: ringed swatch · name · count · chevron.
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: ds.line),
                ),
                alignment: Alignment.center,
                child: R9Dot(color: r9SettingsColor(tag.color), size: 10),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  tag.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: R9Type.fieldValue.copyWith(
                    fontSize: 13.5,
                    color: ds.ink,
                  ),
                ),
              ),
              Text(
                s.itemsCount(usage),
                style: R9Type.micro.copyWith(fontSize: 10.5, color: ds.muted),
              ),
              R9IconButton(
                icon: Icons.delete_outline,
                iconSize: 16,
                tooltip: s.deleteTag,
                onPressed: onDelete,
              ),
              Icon(Icons.chevron_right, size: 12, color: ds.faint),
            ],
          ),
        ),
      ),
    );
  }
}

class _TagEditor extends ConsumerStatefulWidget {
  const _TagEditor({this.tagId});

  final int? tagId;

  @override
  ConsumerState<_TagEditor> createState() => _TagEditorState();
}

class _TagEditorState extends ConsumerState<_TagEditor> {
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

  Tag? _current(List<Tag> tags) {
    final id = widget.tagId;
    if (id == null) return null;
    for (final tag in tags) {
      if (tag.id == id) return tag;
    }
    return null;
  }

  Future<void> _save(List<Tag> tags) async {
    final s = context.r9s;
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = s.tagNameRequired);
      return;
    }
    if (name.length > 50) {
      setState(() => _error = s.tagNameTooLong);
      return;
    }
    final lower = name.toLowerCase();
    final clash = tags.any(
      (tag) => tag.id != widget.tagId && tag.name.toLowerCase() == lower,
    );
    if (clash) {
      setState(() => _error = s.duplicateTag);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final previous = widget.tagId == null ? null : _current(tags);
    final ds = context.r9;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final tagRef = r9CapturedContainer(context);
    try {
      int? createdId;
      if (widget.tagId == null) {
        createdId = await ref.read(createTagProvider)(name: name, color: _color);
      } else {
        await ref.read(updateTagProvider)(
          id: widget.tagId!,
          name: name,
          color: _color,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop();
      if (messenger == null) return;
      if (createdId != null) {
        final id = createdId;
        r9UndoToastOn(
          messenger,
          ds,
          s,
          s.createdTag(name),
          success: s.undoDone,
          undo: () async {
            final live = tagRef.read(tagsProvider).valueOrNull ?? const [];
            if (!live.any((row) => row.id == id)) {
              return s.undoRestoreAgainDeleted(name);
            }
            final map =
                tagRef.read(todoTagIdsMapProvider).valueOrNull ?? const {};
            final used = map.values.any((ids) => ids.contains(id));
            if (used) return s.undoCannotUsedTag(name);
            try {
              await tagRef.read(deleteTagProvider)(id);
              return null;
            } catch (error) {
              return s.undoFailed('$error');
            }
          },
        );
        return;
      }
      final before = previous;
      if (before == null) return;
      r9UndoToastOn(
        messenger,
        ds,
        s,
        s.renamedTag(name),
        success: s.undoDone,
        undo: () async {
          try {
            await tagRef.read(updateTagProvider)(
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
      debugPrint('settings: tag save failed: $error');
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = s.error;
      });
    }
  }

  Future<void> _delete(Tag tag) async {
    final s = context.r9s;
    final confirmed = await r9Confirm(
      context,
      title: s.deleteTag,
      body: s.tagDeleteBody(tag.name),
      confirmLabel: s.delete,
      danger: true,
    );
    if (!confirmed || !mounted) return;
    final ds = context.r9;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final tagRef = r9CapturedContainer(context);
    final before = tag;
    setState(() => _busy = true);
    try {
      await ref.read(deleteTagProvider)(tag.id);
      if (!mounted) return;
      Navigator.of(context).pop();
      if (messenger == null) return;
      r9UndoToastOn(
        messenger,
        ds,
        s,
        s.deletedTag(tag.name),
        success: s.undoDone,
        undo: () async {
          final live = tagRef.read(tagsProvider).valueOrNull ?? const [];
          if (live.any((row) => row.id == before.id)) {
            return s.undoRestoreAgainDeleted(before.name);
          }
          try {
            await tagRef.read(createTagProvider)(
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
      debugPrint('settings: tag delete failed: $error');
      if (!mounted) return;
      setState(() => _busy = false);
      r9Toast(context, s.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.r9s;
    final ds = context.r9;
    final tags = ref.watch(tagsProvider).valueOrNull ?? const [];
    final tag = _current(tags);
    if (!_seeded) {
      if (widget.tagId == null) {
        _seeded = true;
      } else if (tag != null) {
        _seeded = true;
        _name.text = tag.name;
        _color = tag.color.toUpperCase();
      }
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        R9SettingsTextField(
          label: s.tagName,
          controller: _name,
          hint: s.tagNameHint,
          autofocus: true,
          onSubmitted: (_) => _save(tags),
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
        if (tag != null) ...[
          R9SectionHead(label: s.deleteTag),
          R9SettingsNote(s.tagDeleteBody(tag.name)),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: R9Button(
              label: s.deleteTag,
              variant: R9ButtonVariant.danger,
              onPressed: _busy ? null : () => _delete(tag),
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
              label: widget.tagId == null ? s.create : s.save,
              variant: R9ButtonVariant.primary,
              onPressed: _busy ? null : () => _save(tags),
            ),
          ],
        ),
      ],
    );
  }
}
