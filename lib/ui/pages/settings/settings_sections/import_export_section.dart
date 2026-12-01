import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';

import 'package:dayspark/data/file_downloader.dart';
import 'package:dayspark/data/file_reader.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';

import 'package:dayspark/domain/providers/database_provider.dart';
import 'package:dayspark/domain/services/backup_service.dart';
import 'package:dayspark/domain/services/ics_service.dart';
import 'package:dayspark/l10n/app_localizations.dart';
import 'package:dayspark/core/theme/app_spacing.dart';
import 'package:dayspark/core/theme/app_theme.dart';
import 'package:dayspark/core/theme/app_typography.dart';
import 'package:dayspark/ui/design/ds.dart';

class ImportExportSection extends ConsumerWidget {
  const ImportExportSection({super.key, this.showHeader = false});

  /// True when the section is rendered on its own rather than inside a
  /// labelled group card.
  final bool showHeader;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showHeader)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.xs,
            ),
            child: Text(l.data, style: AppTypography.title),
          ),
        // §19.1: four independent workflows, so four task cards — not four
        // identical settings rows. Each says what it moves and where it goes.
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.s4,
            AppSpacing.s2,
            AppSpacing.s4,
            AppSpacing.s4,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _DataTaskCard(
                key: const ValueKey('data-task-import-ics'),
                icon: CupertinoIcons.tray_arrow_down,
                title: l.importIcs,
                description: l.dataTaskImportDesc,
                onTap: () => _importIcs(context, ref),
              ),
              const SizedBox(height: AppSpacing.s2),
              _DataTaskCard(
                key: const ValueKey('data-task-export-ics'),
                icon: CupertinoIcons.tray_arrow_up,
                title: l.exportIcs,
                description: l.dataTaskExportDesc,
                onTap: () => _exportIcs(context, ref),
              ),
              const SizedBox(height: AppSpacing.s2),
              _DataTaskCard(
                key: const ValueKey('data-task-export-backup'),
                icon: CupertinoIcons.archivebox,
                title: l.fullBackup,
                description: l.dataTaskBackupDesc,
                onTap: () => _exportBackup(context, ref),
              ),
              const SizedBox(height: AppSpacing.s2),
              _DataTaskCard(
                key: const ValueKey('data-task-restore-backup'),
                icon: CupertinoIcons.arrow_counterclockwise,
                title: l.restoreBackup,
                description: l.dataTaskRestoreDesc,
                onTap: () => _restoreBackup(context, ref),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _exportBackup(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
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
        return;
      }
      final dir = await getApplicationDocumentsDirectory();
      final path = '${dir.path}/$filename';
      await File(path).writeAsBytes(bytes, flush: true);
      try {
        await Share.shareXFiles([XFile(path)], subject: 'DaySpark Backup');
      } on UnimplementedError {
        messenger.showSnackBar(SnackBar(content: Text(l.exportedTo(path))));
      }
    } catch (e) {
      debugPrint('backup: export failed: $e');
      messenger.showSnackBar(SnackBar(content: Text(l.exportFailed)));
    }
  }

  /// §19.3: validate → summary → confirm → restore → result.
  ///
  /// The product no longer offers "Merge backup" as a concept. Restore keeps
  /// this device's rows and adds/updates the package's, and the summary says
  /// how much that is — including whether the package carries planning and
  /// per-occurrence state, so the UI never calls an old file a complete backup.
  Future<void> _restoreBackup(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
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
      debugPrint('backup: inspect failed: $error');
      messenger.showSnackBar(SnackBar(content: Text(l.restoreInvalidFile)));
      return;
    }
    if (!context.mounted) return;

    final confirmed = await _confirmRestore(
      context,
      l,
      inspected.summary,
    );
    if (confirmed != true || !context.mounted) return;

    try {
      await service.restoreZip(inspected.bytes);
      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => DsDialog(
          key: const ValueKey('backup-restored'),
          title: l.restoreBackup,
          width: 460,
          actions: [
            const Spacer(),
            DsButton(
              label: l.ok,
              onPressed: () => Navigator.of(ctx).pop(),
            ),
          ],
          child: Text(
            l.backupRestored,
            style: AppTypography.body.copyWith(color: ctx.ds.ink2),
          ),
        ),
      );
    } catch (error) {
      debugPrint('backup: restore failed: $error');
      messenger.showSnackBar(SnackBar(content: Text(l.restoreFailed)));
    }
  }

  Future<bool?> _confirmRestore(
    BuildContext context,
    AppLocalizations l,
    BackupSummary summary,
  ) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) {
        final ds = ctx.ds;
        final exported = summary.exportedAt;
        return DsDialog(
          key: const ValueKey('backup-summary'),
          title: l.restoreBackup,
          width: 520,
          actions: [
            const Spacer(),
            DsButton(
              label: l.cancel,
              tone: DsButtonTone.ghost,
              onPressed: () => Navigator.of(ctx).pop(false),
            ),
            const SizedBox(width: AppSpacing.s2),
            DsButton(
              key: const ValueKey('backup-summary-restore'),
              label: l.restore,
              onPressed: () => Navigator.of(ctx).pop(true),
            ),
          ],
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (exported != null)
                Text(
                  l.backupExportedAt(
                    DateFormat.yMd(
                      Localizations.localeOf(ctx).toString(),
                    ).add_Hm().format(exported),
                  ),
                  style: AppTypography.small.copyWith(color: ds.ink3),
                ),
              const SizedBox(height: AppSpacing.s2),
              DsGroup(
                margin: EdgeInsets.zero,
                children: [
                  DsSettingRow(label: l.myCalendars, value: '${summary.calendars}'),
                  DsSettingRow(label: l.events, value: '${summary.events}'),
                  DsSettingRow(
                    label: l.todos,
                    value: '${summary.todos} (${summary.unfinishedTodos})',
                  ),
                  DsSettingRow(
                    label: l.tags,
                    value: '${summary.tags}',
                  ),
                  DsSettingRow(
                    label: l.attachments,
                    value: '${summary.attachments}',
                  ),
                  DsSettingRow(
                    label: l.plannedExecution,
                    value: '${summary.allocations}',
                  ),
                  DsSettingRow(
                    label: l.recurringInstances,
                    value: '${summary.instanceStates}',
                  ),
                  DsSettingRow(
                    label: l.trash,
                    value: '${summary.trashItems}',
                  ),
                ],
              ),
              if (!summary.coversPlanning) ...[
                const SizedBox(height: AppSpacing.s2),
                Text(
                  l.restoreOlderPackageNote,
                  style: AppTypography.small.copyWith(color: ds.ink3),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  /// §19.2: file → target calendar → preview → import → result.
  ///
  /// Nothing is written until the preview has been seen and confirmed; the
  /// result separates imported from skipped duplicates and lists each failing
  /// row, because "3 failed" alone is not a report.
  Future<void> _importIcs(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final db = ref.read(databaseProvider);

    final calendars = await (db.select(db.calendars)).get();
    if (calendars.isEmpty) {
      messenger.showSnackBar(SnackBar(content: Text(l.noCalendarToImport)));
      return;
    }
    if (!context.mounted) return;

    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['ics'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;
    if (!context.mounted) return;

    final targetId = await showDsSheet<int>(
      context: context,
      title: l.importTo,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final calendar in calendars)
            DsSettingRow(
              label: calendar.name,
              selected: calendar.isDefault,
              onTap: () => Navigator.of(context).pop(calendar.id),
            ),
        ],
      ),
    );
    if (targetId == null || !context.mounted) return;
    final target = calendars.firstWhere((c) => c.id == targetId);

    final String content;
    try {
      final file = result.files.first;
      content = kIsWeb
          ? decodeWebIcsBytes(file.bytes!)
          : await readFileNative(file.path!);
    } catch (error) {
      debugPrint('ics: read failed: $error');
      messenger.showSnackBar(SnackBar(content: Text(l.importFailed)));
      return;
    }

    // Preview parses the same content the import will read.
    final IcsPreview preview;
    try {
      preview = await IcsService(db).previewIcs(content, targetId);
    } catch (error) {
      debugPrint('ics: preview failed: $error');
      messenger.showSnackBar(SnackBar(content: Text(l.importFailed)));
      return;
    }
    if (!context.mounted) return;

    final confirmed = await _confirmImport(
      context,
      l,
      preview,
      target.name,
    );
    if (confirmed != true || !context.mounted) return;

    try {
      final imported = await IcsService(db).importIcs(content, targetId);
      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => _ImportResultDialog(result: imported),
      );
    } catch (error) {
      debugPrint('ics: import failed: $error');
      messenger.showSnackBar(SnackBar(content: Text(l.importFailed)));
    }
  }

  Future<bool?> _confirmImport(
    BuildContext context,
    AppLocalizations l,
    IcsPreview preview,
    String calendarName,
  ) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) {
        final ds = ctx.ds;
        return DsDialog(
          key: const ValueKey('ics-preview'),
          title: l.importIcs,
          width: 520,
          actions: [
            const Spacer(),
            DsButton(
              label: l.cancel,
              tone: DsButtonTone.ghost,
              onPressed: () => Navigator.of(ctx).pop(false),
            ),
            const SizedBox(width: AppSpacing.s2),
            DsButton(
              key: const ValueKey('ics-preview-import'),
              label: l.import,
              onPressed: () => Navigator.of(ctx).pop(true),
            ),
          ],
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DsGroup(
                margin: EdgeInsets.zero,
                children: [
                  DsSettingRow(label: l.events, value: '${preview.events}'),
                  DsSettingRow(label: l.todos, value: '${preview.todos}'),
                  DsSettingRow(
                    label: l.duplicates,
                    value: '${preview.duplicates}',
                  ),
                  DsSettingRow(
                    label: l.failedRows,
                    value: '${preview.failed}',
                    danger: preview.failed > 0,
                  ),
                  DsSettingRow(label: l.calendar, value: calendarName),
                ],
              ),
              if (preview.duplicates > 0) ...[
                const SizedBox(height: AppSpacing.s2),
                Text(
                  l.importDuplicatesNote,
                  style: AppTypography.small.copyWith(color: ds.ink3),
                ),
              ],
              if (preview.failures.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.s2),
                for (final failure in preview.failures.take(5))
                  Text(
                    '· ${failure.label}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.small.copyWith(color: ds.danger),
                  ),
              ],
            ],
          ),
        );
      },
    );
  }

  /// Export always writes every calendar: a partial export that silently
  /// skipped calendars would look complete and not be.
  Future<void> _exportIcs(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final db = ref.read(databaseProvider);
    try {
      if ((await (db.select(db.calendars)).get()).isEmpty) {
        messenger.showSnackBar(SnackBar(content: Text(l.nothingToExport)));
        return;
      }
      final service = IcsService(db);
      final content = await service.exportCalendar();
      final filename =
          'dayspark-calendars-${DateTime.now().millisecondsSinceEpoch}.ics';
      if (ref.read(isWebProvider)) {
        ref.read(webFileDownloaderProvider)(
          content: content,
          filename: filename,
        );
        return;
      }
      final path = await service.saveIcsToFile(content, filename);
      try {
        await Share.shareXFiles([XFile(path)], subject: 'DaySpark Calendars');
      } on UnimplementedError {
        messenger.showSnackBar(SnackBar(content: Text(l.exportedTo(path))));
      }
    } catch (error) {
      debugPrint('ics: export failed: $error');
      messenger.showSnackBar(SnackBar(content: Text(l.exportFailed)));
    }
  }
}

/// §19.1: one card per workflow — icon, job, and what it moves. These are
/// four distinct tasks, not four rows of the same settings list.
class _DataTaskCard extends StatelessWidget {
  const _DataTaskCard({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String description;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Material(
      color: ds.surface,
      borderRadius: AppRadii.card,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.s4),
          decoration: BoxDecoration(
            borderRadius: AppRadii.card,
            border: Border.all(color: ds.lineSoft),
          ),
          child: Row(
            children: [
              Icon(icon, size: 20, color: ds.ink2),
              const SizedBox(width: AppSpacing.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTypography.bodyStrong.copyWith(color: ds.ink),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      description,
                      style: AppTypography.small.copyWith(color: ds.ink3),
                    ),
                  ],
                ),
              ),
              Icon(CupertinoIcons.chevron_right, size: 14, color: ds.faint),
            ],
          ),
        ),
      ),
    );
  }
}

/// §19.2 result: imported, skipped duplicates and each failed row, named.
class _ImportResultDialog extends StatelessWidget {
  const _ImportResultDialog({required this.result});

  final IcsImportResult result;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final ds = context.ds;
    return DsDialog(
      key: const ValueKey('ics-result'),
      title: l.importIcs,
      width: 520,
      actions: [
        const Spacer(),
        DsButton(
          label: l.ok,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DsGroup(
            margin: EdgeInsets.zero,
            children: [
              DsSettingRow(
                label: l.importedRows,
                value: '${result.imported}',
              ),
              DsSettingRow(
                label: l.duplicates,
                value: '${result.duplicates}',
              ),
              DsSettingRow(
                label: l.failedRows,
                value: '${result.failed}',
                danger: result.failed > 0,
              ),
            ],
          ),
          for (final failure in result.failures) ...[
            const SizedBox(height: AppSpacing.s2),
            Text(
              failure.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.small.copyWith(color: ds.danger),
            ),
            Text(
              failure.reason,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.small.copyWith(color: ds.ink3),
            ),
          ],
        ],
      ),
    );
  }
}

/// Decodes raw bytes from a Web-uploaded ICS file as strict UTF-8.
String decodeWebIcsBytes(List<int> bytes) => utf8.decode(bytes);

/// Decodes raw bytes from an uploaded ICS file as strict UTF-8.
String decodeIcsBytes(List<int> bytes) => decodeWebIcsBytes(bytes);
