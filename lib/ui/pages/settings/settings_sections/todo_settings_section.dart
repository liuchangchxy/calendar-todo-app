import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dayspark/core/theme/app_theme.dart';
import 'package:dayspark/domain/providers/todos_ui_prefs_provider.dart';
import 'package:dayspark/l10n/app_localizations.dart';
import 'package:dayspark/ui/design/ds.dart';

/// Settings · 待办 (R9.1 §15.4).
///
/// Only preferences with real user value: showing or hiding completed rows.
/// "Six Things" is no longer advertised as a product capability.
class TodoSettingsSection extends ConsumerWidget {
  const TodoSettingsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final hideCompleted = ref.watch(hideCompletedProvider).valueOrNull;

    return DsGroup(
      children: [
        DsSettingRow(
          key: const ValueKey('todo-pref-hide-completed'),
          label: l.hideCompleted,
          value: hideCompleted == null
              ? null
              : (hideCompleted ? l.hideCompleted : l.showCompleted),
          trailing: Switch.adaptive(
            value: hideCompleted ?? false,
            activeTrackColor: context.ds.primary,
            onChanged: hideCompleted == null
                ? null
                : (value) =>
                      ref.read(setHideCompletedProvider)(value),
          ),
          onTap: hideCompleted == null
              ? null
              : () => ref.read(setHideCompletedProvider)(!hideCompleted),
        ),
      ],
    );
  }
}
