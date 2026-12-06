import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../data/file_downloader.dart';
import '../../../../domain/providers/database_provider.dart';
import '../../../../domain/providers/events_provider.dart';
import '../../../../domain/providers/tags_provider.dart';
import '../../../../domain/providers/todos_provider.dart';
import '../../../../domain/services/backup_service.dart';
import '../../../../domain/services/ics_service.dart';
import '../../primitives.dart';
import '../../tokens.dart';
import 'settings_common.dart';

/// Settings · 数据. Four independent interoperability workflows plus a live
/// overview of what is on this device.
class R9DataSettings extends ConsumerWidget {
  const R9DataSettings({super.key, required this.onJump});

  final ValueChanged<R9SettingsSection> onJump;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.r9s;
    final calendars = ref.watch(calendarsProvider).valueOrNull ?? const [];
    final tags = ref.watch(tagsProvider).valueOrNull ?? const [];
    final todos =
        ref.watch(r9SettingsLiveTodosProvider).valueOrNull ?? const [];
    final events =
        ref.watch(r9SettingsLiveEventsProvider).valueOrNull ?? const [];
    final deletedTodos =
        ref.watch(deletedTodosProvider).valueOrNull ?? const [];
    final deletedEvents =
        ref.watch(deletedEventsProvider).valueOrNull ?? const [];

    final cards = [
      R9SettingsTaskCard(
        icon: Icons.file_upload_outlined,
        title: s.importIcs,
        description: s.importIcsDesc,
        onTap: () => _importIcs(context, ref),
      ),
      R9SettingsTaskCard(
        icon: Icons.file_download_outlined,
        title: s.exportIcs,
        description: s.exportIcsDesc,
        onTap: () => _exportIcs(context, ref),
      ),
      R9SettingsTaskCard(
        icon: Icons.inventory_2_outlined,
        title: s.exportBackup,
        description: s.exportBackupDesc,
        onTap: () => _exportBackup(context, ref),
      ),
      R9SettingsTaskCard(
        icon: Icons.restore_outlined,
        title: s.restoreBackup,
        description: s.restoreBackupDesc,
        onTap: () => _restoreBackup(context, ref),
      ),
    ];

    return R9SettingsScroll(
      children: [
        R9SettingsHeader(title: s.dataTitle, intro: s.dataIntro),
        LayoutBuilder(
          builder: (context, constraints) {
            final twoColumns = constraints.maxWidth >= 520;
            if (!twoColumns) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < cards.length; i++) ...[
                    if (i > 0) const SizedBox(height: 8),
                    cards[i],
                  ],
                ],
              );
            }
            final width = (constraints.maxWidth - 9) / 2;
            return Wrap(
              spacing: 9,
              runSpacing: 9,
              children: [
                for (final card in cards) SizedBox(width: width, child: card),
              ],
            );
          },
        ),
        R9SectionHead(label: s.currentData),
        R9SettingsStatStrip(
          stats: [
            (s.statTodos, todos.where((todo) => todo.parentId == null).length),
            (s.statEvents, events.length),
            (s.statCalendars, calendars.length),
            (s.statTags, tags.length),
            (s.statTrash, deletedTodos.length + deletedEvents.length),
          ],
        ),
        R9SettingsNote(s.dataBackupNote),
        R9SectionHead(label: s.sectionTrash),
        R9SettingsTaskCard(
          icon: Icons.delete_outline,
          title: s.dataTrashEntry,
          description: s.dataTrashEntryDesc,
          onTap: () => onJump(R9SettingsSection.trash),
        ),
      ],
    );
  }

  Future<void> _exportBackup(BuildContext context, WidgetRef ref) async {
    final s = context.r9s;
    try {
      final bytes = await BackupService(ref.read(databaseProvider)).exportZip();
      final filename =
          'dayspark-backup-${DateTime.now().millisecondsSinceEpoch}.zip';
      if (ref.read(isWebProvider)) {
        ref.read(webBytesDownloaderProvider)(
          bytes: bytes,
          filename: filename,
          mimeType: 'application/zip',
        );
        if (context.mounted) r9Toast(context, s.exportedTo(filename));
        return;
      }
      final dir = await getApplicationDocumentsDirectory();
      final path = '${dir.path}/$filename';
      await File(path).writeAsBytes(bytes, flush: true);
      try {
        await Share.shareXFiles([XFile(path)], subject: 'DaySpark Backup');
      } on UnimplementedError {
        if (context.mounted) r9Toast(context, s.exportedTo(path));
      }
    } catch (error) {
      debugPrint('settings: backup export failed: $error');
      if (context.mounted) r9Toast(context, s.exportFailed);
    }
  }

  Future<void> _restoreBackup(BuildContext context, WidgetRef ref) async {
    final s = context.r9s;
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['zip'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;
    final picked = result.files.first;
    final service = BackupService(ref.read(databaseProvider));
    final ({BackupSummary summary, List<int> bytes}) inspected;
    try {
      final bytes =
          picked.bytes ??
          (picked.path == null ? null : await File(picked.path!).readAsBytes());
      if (bytes == null) throw StateError('backup file has no content');
      inspected = await service.inspectZip(bytes);
    } catch (error) {
      debugPrint('settings: backup inspect failed: $error');
      if (context.mounted) r9Toast(context, s.restoreInvalidFile);
      return;
    }
    if (!context.mounted) return;
    final confirmed = await _confirmRestore(context, inspected.summary);
    if (!confirmed || !context.mounted) return;
    try {
      await service.restoreZip(inspected.bytes);
      if (context.mounted) r9Toast(context, s.restoreDone);
    } catch (error) {
      debugPrint('settings: backup restore failed: $error');
      if (context.mounted) r9Toast(context, s.restoreFailed);
    }
  }

  Future<bool> _confirmRestore(
    BuildContext context,
    BackupSummary summary,
  ) async {
    final s = context.r9s;
    final result = await showR9SettingsSheet<bool>(
      context,
      title: s.backupSummaryTitle,
      children: [
        if (summary.exportedAt != null)
          R9SettingsNote(
            '${s.backupExportedAt} ${s.shortDateTime(summary.exportedAt!)}',
          ),
        R9SettingsCard(
          children: [
            R9Field(label: s.statCalendars, value: '${summary.calendars}'),
            R9Field(label: s.statEvents, value: '${summary.events}'),
            R9Field(
              label: s.statTodos,
              value: '${summary.todos} (${summary.unfinishedTodos})',
            ),
            R9Field(label: s.statTags, value: '${summary.tags}'),
            R9Field(label: s.remindersLabel, value: '${summary.reminders}'),
            R9Field(label: s.attachmentsLabel, value: '${summary.attachments}'),
            R9Field(label: s.planningLabel, value: '${summary.allocations}'),
            R9Field(
              label: s.instancesLabel,
              value: '${summary.instanceStates}',
            ),
            R9Field(label: s.trashLabel, value: '${summary.trashItems}'),
          ],
        ),
        R9SettingsNote(
          summary.coversPlanning ? s.restoreConfirmBody : s.olderPackageNote,
        ),
      ],
      footer: [
        R9Button(
          label: s.cancel,
          variant: R9ButtonVariant.ghost,
          onPressed: () => Navigator.of(context).pop(false),
        ),
        R9Button(
          label: s.restoreBackup,
          variant: R9ButtonVariant.primary,
          onPressed: () => Navigator.of(context).pop(true),
        ),
      ],
    );
    return result ?? false;
  }

  Future<void> _exportIcs(BuildContext context, WidgetRef ref) async {
    final s = context.r9s;
    final calendars = ref.read(calendarsProvider).valueOrNull ?? const [];
    if (calendars.isEmpty) {
      r9Toast(context, s.nothingToExport);
      return;
    }
    try {
      final service = IcsService(ref.read(databaseProvider));
      final content = await service.exportCalendar();
      final filename =
          'dayspark-calendars-${DateTime.now().millisecondsSinceEpoch}.ics';
      final path = await service.saveIcsToFile(content, filename);
      if (kIsWeb) {
        if (context.mounted) r9Toast(context, s.exportedTo(filename));
        return;
      }
      try {
        await Share.shareXFiles([XFile(path)], subject: 'DaySpark Calendars');
      } on UnimplementedError {
        if (context.mounted) r9Toast(context, s.exportedTo(path));
      }
    } catch (error) {
      debugPrint('settings: ics export failed: $error');
      if (context.mounted) r9Toast(context, s.exportFailed);
    }
  }

  Future<void> _importIcs(BuildContext context, WidgetRef ref) async {
    final s = context.r9s;
    final calendars = ref.read(calendarsProvider).valueOrNull ?? const [];
    if (calendars.isEmpty) {
      r9Toast(context, s.noCalendarToImport);
      return;
    }
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['ics'],
      withData: true,
    );
    if (result == null || result.files.isEmpty || !context.mounted) return;
    final picked = result.files.first;

    final targetId = await r9PickCalendar(
      context,
      title: s.chooseTargetCalendar,
      calendars: calendars,
      selectedId: r9DefaultCalendar(calendars)?.id,
    );
    if (targetId == null || !context.mounted) return;

    final String content;
    try {
      content = picked.bytes != null
          ? utf8.decode(picked.bytes!)
          : await File(picked.path!).readAsString();
    } catch (error) {
      debugPrint('settings: ics read failed: $error');
      if (context.mounted) r9Toast(context, s.importFailed);
      return;
    }

    final service = IcsService(ref.read(databaseProvider));
    final IcsPreview preview;
    try {
      preview = await service.previewIcs(content, targetId);
    } catch (error) {
      debugPrint('settings: ics preview failed: $error');
      if (context.mounted) r9Toast(context, s.importFailed);
      return;
    }
    if (!context.mounted) return;
    final targetName = calendars
        .firstWhere(
          (calendar) => calendar.id == targetId,
          orElse: () => calendars.first,
        )
        .name;
    final confirmed = await _confirmImport(context, preview, targetName);
    if (!confirmed || !context.mounted) return;

    try {
      final imported = await service.importIcs(content, targetId);
      if (context.mounted) await _showImportResult(context, imported);
    } catch (error) {
      debugPrint('settings: ics import failed: $error');
      if (context.mounted) r9Toast(context, s.importFailed);
    }
  }

  Future<bool> _confirmImport(
    BuildContext context,
    IcsPreview preview,
    String calendarName,
  ) async {
    final s = context.r9s;
    final result = await showR9SettingsSheet<bool>(
      context,
      title: s.previewTitle,
      children: [
        R9SettingsCard(
          children: [
            R9Field(label: s.statEvents, value: '${preview.events}'),
            R9Field(label: s.statTodos, value: '${preview.todos}'),
            R9Field(label: s.duplicates, value: '${preview.duplicates}'),
            R9Field(label: s.failedRows, value: '${preview.failed}'),
            R9Field(label: s.sectionCalendar, value: calendarName),
          ],
        ),
        if (preview.failures.isNotEmpty) ...[
          R9SettingsNote(s.importFailureNote),
          for (final failure in preview.failures.take(5))
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                '· ${failure.label}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: R9Type.micro.copyWith(color: context.r9.danger),
              ),
            ),
        ],
        R9SettingsNote(s.importConfirmNote),
      ],
      footer: [
        R9Button(
          label: s.cancel,
          variant: R9ButtonVariant.ghost,
          onPressed: () => Navigator.of(context).pop(false),
        ),
        R9Button(
          label: s.importIcs,
          variant: R9ButtonVariant.primary,
          onPressed: () => Navigator.of(context).pop(true),
        ),
      ],
    );
    return result ?? false;
  }

  Future<void> _showImportResult(
    BuildContext context,
    IcsImportResult result,
  ) async {
    final s = context.r9s;
    await showR9SettingsSheet<void>(
      context,
      title: s.importResultTitle,
      children: [
        R9SettingsCard(
          children: [
            R9Field(label: s.importedRows, value: '${result.imported}'),
            R9Field(label: s.duplicates, value: '${result.duplicates}'),
            R9Field(label: s.failedRows, value: '${result.failed}'),
          ],
        ),
        if (result.failures.isNotEmpty) ...[
          R9SettingsNote(s.importFailureNote),
          for (final failure in result.failures.take(8))
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    failure.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: R9Type.micro.copyWith(color: context.r9.danger),
                  ),
                  Text(
                    failure.reason,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: R9Type.micro.copyWith(color: context.r9.muted),
                  ),
                ],
              ),
            ),
        ],
      ],
      footer: [
        R9Button(
          label: s.ok,
          variant: R9ButtonVariant.primary,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}
