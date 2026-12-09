import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../domain/providers/todos_ui_prefs_provider.dart';
import 'settings_common.dart';

/// Settings · 待办. The browsing preferences with real user value.
class R9TodoSettings extends ConsumerWidget {
  const R9TodoSettings({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.r9s;
    final hideCompleted = ref.watch(hideCompletedProvider).valueOrNull ?? false;
    final sixThings = ref.watch(sixThingsModeProvider);
    final showCalendar = ref.watch(todoShowCalendarProvider);
    final showDue = ref.watch(todoShowDueProvider);

    return R9SettingsScroll(
      children: [
        R9SettingsHeader(title: s.sectionTodo, intro: s.todoIntro),
        R9SettingsCard(
          children: [
            // One switch, persisted. The prototype keeps a single `showDone`
            // preference (`settings.js` todoSec); a second, session-only
            // "hide completed" switch used to sit below this one and could
            // disagree with it, so both were collapsed into this row.
            R9SettingsToggleRow(
              label: s.showCompleted,
              description: s.showCompletedNote,
              value: !hideCompleted,
              onChanged: (value) => ref.read(setHideCompletedProvider)(!value),
            ),
            R9SettingsToggleRow(
              label: s.listCalendarName,
              description: s.listCalendarNameDesc,
              value: showCalendar,
              onChanged: (value) =>
                  ref.read(todoShowCalendarProvider.notifier).set(value),
            ),
            R9SettingsToggleRow(
              label: s.listDueTime,
              description: s.listDueTimeDesc,
              value: showDue,
              onChanged: (value) =>
                  ref.read(todoShowDueProvider.notifier).set(value),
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
      ],
    );
  }
}
