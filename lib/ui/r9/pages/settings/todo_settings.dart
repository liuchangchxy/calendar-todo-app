import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../domain/providers/todos_ui_prefs_provider.dart';
import '../../state.dart';
import '../../tokens.dart';
import 'settings_common.dart';

/// Settings · 待办. The three browsing preferences with real user value.
class R9TodoSettings extends ConsumerWidget {
  const R9TodoSettings({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.r9s;
    final ds = context.r9;
    final workspace = ref.watch(r9WorkspaceProvider);
    final hideCompleted = ref.watch(hideCompletedProvider).valueOrNull ?? false;
    final sixThings = ref.watch(sixThingsModeProvider);

    return R9SettingsScroll(
      children: [
        R9SettingsHeader(title: s.sectionTodo, intro: s.todoIntro),
        R9SettingsCard(
          children: [
            R9SettingsToggleRow(
              label: s.showCompleted,
              description: s.showCompletedNote,
              value: workspace.showDone,
              onChanged: (value) =>
                  ref.read(r9WorkspaceProvider.notifier).setShowDone(value),
            ),
            R9SettingsToggleRow(
              label: s.hideCompleted,
              value: hideCompleted,
              onChanged: (value) => ref.read(setHideCompletedProvider)(value),
            ),
            R9SettingsToggleRow(
              label: s.sixThings,
              description: s.sixThingsDesc,
              value: sixThings,
              divider: false,
              onChanged: (value) =>
                  ref.read(sixThingsModeProvider.notifier).setEnabled(value),
            ),
          ],
        ),
        R9SettingsNote(s.sixThingsNote),
        const SizedBox(height: 4),
        Text(
          s.showCompletedNote,
          style: R9Type.micro.copyWith(color: ds.muted, height: 1.6),
        ),
      ],
    );
  }
}
