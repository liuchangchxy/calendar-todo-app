import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dayspark/core/theme/app_spacing.dart';
import 'package:dayspark/core/utils/color_utils.dart';
import 'package:dayspark/data/local/database/app_database.dart' show Tag;
import 'package:dayspark/domain/providers/tags_provider.dart';
import 'package:dayspark/l10n/app_localizations.dart';
import 'package:dayspark/ui/design/ds.dart';
import 'package:dayspark/ui/pages/tags/tags_page.dart'
    show showTagEditor, confirmDeleteTag;

/// Settings · 标签 (R9.1 §15.6).
///
/// The CRUD lives here directly — no "manage tags ›" detour. The editor and
/// the delete confirmation are the same ones the Tags page uses, so the two
/// surfaces can never drift.
class TagSettingsSection extends ConsumerWidget {
  const TagSettingsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final tagsAsync = ref.watch(tagsProvider);

    return tagsAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(AppSpacing.s4),
        child: Center(child: CupertinoActivityIndicator()),
      ),
      error: (error, _) => DsGroup(
        children: [
          DsSettingRow(
            label: l.actionFailedRetry,
            trailing: DsButton(
              label: l.retry,
              tone: DsButtonTone.ghost,
              small: true,
              onPressed: () => ref.invalidate(tagsProvider),
            ),
          ),
        ],
      ),
      data: (tags) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (tags.isEmpty)
            DsGroup(
              children: [
                DsSettingRow(
                  key: const ValueKey('tag-settings-empty'),
                  label: l.noTags,
                  value: l.tagEmptyHint,
                ),
              ],
            )
          else
            DsGroup(
              children: [
                for (final tag in tags) _tagRow(context, ref, l, tag),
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
              key: const ValueKey('tag-settings-add'),
              label: l.createTag,
              icon: CupertinoIcons.add,
              tone: DsButtonTone.secondary,
              expand: true,
              onPressed: () => showTagEditor(context, ref),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tagRow(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l,
    Tag tag,
  ) {
    return DsSettingRow(
      key: ValueKey('tag-settings-${tag.id}'),
      label: tag.name,
      leading: DsDot(color: ColorUtils.parseHex(tag.color), size: 8),
      trailing: DsIconButton(
        icon: CupertinoIcons.delete,
        size: 16,
        compact: true,
        tooltip: l.deleteTag,
        onPressed: () => confirmDeleteTag(context, ref, tag),
      ),
      onTap: () => showTagEditor(context, ref, tag: tag),
    );
  }
}
