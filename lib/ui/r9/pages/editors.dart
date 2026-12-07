import 'dart:typed_data';

import 'package:dayspark_recurrence/dayspark_recurrence.dart';
import 'package:flutter/foundation.dart' show setEquals;
import 'package:drift/drift.dart' show Value;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../../data/file_downloader.dart';
import '../../../data/local/database/app_database.dart';
import '../../../domain/models/calendar_event_adapter.dart';
import '../../../domain/providers/ai_provider.dart';
import '../../../domain/providers/attachments_provider.dart';
import '../../../domain/providers/database_provider.dart';
import '../../../domain/providers/events_provider.dart';
import '../../../domain/providers/reminders_provider.dart';
import '../../../domain/providers/tags_provider.dart';
import '../../../domain/providers/todos_provider.dart';
import '../../../domain/records/record_scope.dart';
import '../../../domain/records/todo_occurrence.dart';
import '../../../domain/records/todo_recurrence.dart';
import '../../../domain/services/attachment_files.dart';
import '../../../domain/services/attachment_service.dart';
import '../../../domain/utils/due_semantics.dart';
import '../../../l10n/r9_editor_strings.dart';
import '../data.dart';
import '../feedback.dart';
import '../primitives.dart';
import 'pickers/date_pickers.dart';
import '../tokens.dart';

part 'editors/pickers.dart';
part 'editors/todo_editor.dart';
part 'editors/event_editor.dart';

/// Opens the full editor for one to-do. Returns true when a write landed.
///
/// [occurrenceId] is passed when the detail pane was opened from one instance
/// of a series; completion then targets that instance while every other field
/// still belongs to the series row.
Future<bool> showTodoEditor(
  BuildContext context,
  WidgetRef ref, {
  required Todo todo,
  String? occurrenceId,
}) async {
  final l = R9EditorStrings.of(context);
  final result = await _showEditorModal<bool>(
    context,
    maxWidth: 720,
    builder: (_) => _TodoEditorSheet(todo: todo, occurrenceId: occurrenceId),
  );
  if (result == true && context.mounted) _showSnack(context, l.saved);
  return result ?? false;
}

/// Opens the full editor for one event. For a repeating event the editor
/// writes the series row: [occurrenceStart] only changes the copy that explains
/// which dates the edit reaches.
Future<bool> showEventEditor(
  BuildContext context,
  WidgetRef ref, {
  required CalendaEventAdapter event,
  DateTime? occurrenceStart,
}) async {
  final l = R9EditorStrings.of(context);
  final result = await _showEditorModal<bool>(
    context,
    maxWidth: 720,
    builder: (_) => _EventEditorSheet(
      event: event,
      occurrenceStart: occurrenceStart,
    ),
  );
  if (result == true && context.mounted) _showSnack(context, l.saved);
  return result ?? false;
}

/// The single completion entry point for the detail pane.
///
/// A repeating to-do cannot be completed as a row: the writer requires the
/// occurrence the user means. This asks for it, and reports failure without
/// leaking the raw exception.
Future<({bool changed, String? occurrenceId})> toggleTodoCompletion(
  BuildContext context,
  WidgetRef ref, {
  required Todo todo,
  required bool completed,
  String? occurrenceId,
}) async {
  try {
    if (occurrenceId != null) {
      await ref.read(toggleTodoProvider)(
        id: todo.id,
        isCompleted: completed,
        occurrenceId: occurrenceId,
      );
      return (changed: true, occurrenceId: occurrenceId);
    }
    final recurring = r9TodoRecurring(todo);
    if (!recurring) {
      await ref.read(toggleTodoProvider)(id: todo.id, isCompleted: completed);
      return (changed: true, occurrenceId: null);
    }
    if (todo.status == 'COMPLETED') {
      await ref.read(toggleTodoProvider)(id: todo.id, isCompleted: false);
      return (changed: true, occurrenceId: null);
    }
    final selected = await showR9OccurrencePicker(
      context,
      ref,
      todo: todo,
    );
    if (selected == null || !context.mounted) {
      return (changed: false, occurrenceId: null);
    }
    await ref.read(toggleTodoProvider)(
      id: todo.id,
      isCompleted: completed,
      occurrenceId: selected.occurrenceId,
    );
    return (changed: true, occurrenceId: selected.occurrenceId);
  } catch (error) {
    debugPrint('r9 detail: completion failed: $error');
    if (context.mounted) {
      _showSnack(context, R9EditorStrings.of(context).completionFailed);
    }
    return (changed: false, occurrenceId: null);
  }
}

/// Opens a stored attachment with the platform's share/open surface.
Future<void> openR9Attachment(
  BuildContext context,
  WidgetRef ref,
  Attachment attachment,
) async {
  final l = R9EditorStrings.of(context);
  try {
    final bytes = await ref.read(loadAttachmentBytesProvider)(attachment.id);
    if (!context.mounted) return;
    if (bytes == null) {
      _showSnack(context, l.attachmentUnavailable);
      return;
    }
    final mime = attachmentMimeType(
      stored: attachment.mimeType,
      fileName: attachment.fileName,
    );
    if (ref.read(isWebProvider)) {
      ref.read(webBytesDownloaderProvider)(
        bytes: Uint8List.fromList(bytes),
        filename: attachment.fileName,
        mimeType: mime,
      );
      return;
    }
    await Share.shareXFiles([
      XFile.fromData(
        Uint8List.fromList(bytes),
        name: attachment.fileName,
        mimeType: mime,
      ),
    ], subject: attachment.fileName);
  } catch (error) {
    debugPrint('r9 detail: attachment open failed: $error');
    if (context.mounted) _showSnack(context, l.attachmentOpenFailed);
  }
}

Future<T?> _showEditorModal<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  double maxWidth = 680,
}) {
  final desktop =
      MediaQuery.sizeOf(context).width >= R9Size.desktopBreakpoint;
  if (desktop) {
    return showDialog<T>(
      context: context,
      barrierColor: context.r9.scrim,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(24),
        child: AnimatedPadding(
          duration: R9Motion.fast,
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(dialogContext).bottom,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: maxWidth,
              maxHeight: MediaQuery.sizeOf(dialogContext).height * 0.92,
            ),
            child: builder(dialogContext),
          ),
        ),
      ),
    );
  }
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    // Drag-to-dismiss would slip past the unsaved-work confirmation, so the
    // editor closes through its own buttons, the barrier or Escape only.
    enableDrag: false,
    backgroundColor: Colors.transparent,
    barrierColor: context.r9.scrim,
    constraints: const BoxConstraints(maxWidth: 640),
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
      ),
      child: SizedBox(
        height: MediaQuery.sizeOf(sheetContext).height * 0.94,
        child: builder(sheetContext),
      ),
    ),
  );
}

class _EditorShell extends StatelessWidget {
  const _EditorShell({
    required this.title,
    required this.onClose,
    required this.child,
    required this.footer,
    required this.desktop,
    this.actions = const [],
  });

  final String title;
  final VoidCallback onClose;
  final Widget child;
  final Widget footer;
  final bool desktop;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return Material(
      color: ds.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(desktop ? R9Size.r6 : R9Size.r7),
          topRight: Radius.circular(desktop ? R9Size.r6 : R9Size.r7),
          bottomLeft: Radius.circular(desktop ? R9Size.r6 : 0),
          bottomRight: Radius.circular(desktop ? R9Size.r6 : 0),
        ),
        side: BorderSide(color: ds.line),
      ),
      child: Column(
        children: [
          _EditorHeader(title: title, onClose: onClose, actions: actions),
          Expanded(child: child),
          footer,
        ],
      ),
    );
  }
}

class _EditorHeader extends StatelessWidget {
  const _EditorHeader({
    required this.title,
    required this.onClose,
    this.actions = const [],
  });

  final String title;
  final VoidCallback onClose;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return Container(
      height: 54,
      padding: const EdgeInsets.fromLTRB(18, 0, 10, 0),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: ds.line)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: R9Type.sheetTitle.copyWith(color: ds.ink),
            ),
          ),
          ...actions,
          R9IconButton(
            icon: Icons.close,
            iconSize: 16,
            onPressed: onClose,
          ),
        ],
      ),
    );
  }
}

/// Leaving an editor with unsaved work asks first. A sheet that silently
/// throws edits away on Escape, a barrier tap or Cancel is the reason people
/// stop trusting the close button.
Future<bool> _confirmEditorDiscard(BuildContext context) async {
  final l = R9EditorStrings.of(context);
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(l.unsavedTitle),
      content: Text(l.unsavedBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(l.keepEditing),
        ),
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(l.discardChanges),
        ),
      ],
    ),
  );
  return result == true;
}

class _EditorFooter extends StatelessWidget {
  const _EditorFooter({
    required this.saving,
    required this.onCancel,
    required this.onSave,
    required this.cancelLabel,
    required this.saveLabel,
    required this.savingLabel,
  });

  final bool saving;
  final VoidCallback onCancel;
  final VoidCallback onSave;
  final String cancelLabel;
  final String saveLabel;
  final String savingLabel;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 14),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: ds.lineSoft)),
      ),
      child: Row(
        children: [
          const Spacer(),
          R9Button(
            label: cancelLabel,
            variant: R9ButtonVariant.ghost,
            onPressed: saving ? null : onCancel,
          ),
          const SizedBox(width: 8),
          R9Button(
            label: saving ? savingLabel : saveLabel,
            variant: R9ButtonVariant.primary,
            onPressed: saving ? null : onSave,
          ),
        ],
      ),
    );
  }
}

class _EditorSection extends StatelessWidget {
  const _EditorSection({
    required this.title,
    required this.children,
    this.action,
  });

  final String title;
  final List<Widget> children;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        R9SectionHead(label: title, action: action),
        ...children,
      ],
    );
  }
}

class _EditorField extends StatelessWidget {
  const _EditorField({
    required this.label,
    required this.value,
    this.icon,
    this.onTap,
    this.mutedValue = false,
  });

  final String label;
  final String value;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool mutedValue;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return R9Field(
      label: label,
      value: value,
      icon: icon,
      onTap: onTap,
      mutedValue: mutedValue,
      trailing: onTap == null
          ? null
          : Icon(Icons.chevron_right, size: 14, color: ds.faint),
    );
  }
}

class _EditorInput extends StatelessWidget {
  const _EditorInput({
    required this.label,
    required this.controller,
    required this.hint,
    this.style,
    this.minLines = 1,
    this.maxLines = 1,
    this.autofocus = false,
  });

  final String label;
  final TextEditingController controller;
  final String hint;
  final TextStyle? style;
  final int minLines;
  final int maxLines;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            label,
            style: R9Type.fieldLabel.copyWith(color: ds.muted),
          ),
          const SizedBox(height: 4),
          TextField(
            controller: controller,
            autofocus: autofocus,
            minLines: minLines,
            maxLines: maxLines,
            style: (style ?? R9Type.body).copyWith(color: ds.ink),
            decoration: InputDecoration(
              isCollapsed: true,
              hintText: hint,
              hintStyle: (style ?? R9Type.body).copyWith(color: ds.faint),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              disabledBorder: InputBorder.none,
            ),
          ),
          const SizedBox(height: 8),
          Divider(height: 1, color: ds.lineSoft),
        ],
      ),
    );
  }
}

class _EditorNote extends StatelessWidget {
  const _EditorNote(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return Container(
      margin: const EdgeInsets.only(top: 10, bottom: 6),
      padding: const EdgeInsets.fromLTRB(11, 9, 11, 9),
      decoration: BoxDecoration(
        color: ds.surface2,
        borderRadius: BorderRadius.circular(R9Size.r4),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, size: 13, color: ds.muted),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              text,
              style: R9Type.meta.copyWith(color: ds.muted, height: 1.55),
            ),
          ),
        ],
      ),
    );
  }
}

class _EditorError extends StatelessWidget {
  const _EditorError({
    required this.message,
    required this.retryLabel,
    required this.onRetry,
  });

  final String message;
  final String retryLabel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: R9Type.body.copyWith(color: ds.muted),
            ),
            const SizedBox(height: 12),
            R9Button(label: retryLabel, onPressed: onRetry),
          ],
        ),
      ),
    );
  }
}

class _EmptyHint extends StatelessWidget {
  const _EmptyHint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Text(
      text,
      style: R9Type.meta.copyWith(color: context.r9.faint),
    ),
  );
}

void _showSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showR9SnackBar(SnackBar(content: Text(message)));
}
