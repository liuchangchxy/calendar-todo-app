import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../domain/providers/account_provider.dart';
import '../../../../domain/providers/default_tab_provider.dart';
import '../../../../domain/providers/events_provider.dart';
import '../../../../domain/providers/feature_flags_provider.dart';
import '../../../../domain/providers/locale_provider.dart';
import '../../../../domain/providers/tags_provider.dart';
import '../../../../domain/providers/theme_provider.dart';
import '../../../../domain/providers/todos_provider.dart';
import '../../../../domain/providers/todos_ui_prefs_provider.dart';
import '../../primitives.dart';
import '../../tokens.dart';
import 'settings_common.dart';

/// Settings · 通用. Six live settings as overview rows, plus the AI switch,
/// account entry and a data overview — the prototype's General section.
class R9GeneralSettings extends ConsumerWidget {
  const R9GeneralSettings({super.key, required this.onJump});

  final ValueChanged<R9SettingsSection> onJump;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.r9s;
    final ds = context.r9;
    final mode = ref.watch(themeModeProvider);
    final accent = ref.watch(themeColorProvider);
    final locale = ref.watch(localeProvider);
    final startup = ref.watch(defaultTabProvider);
    final hideCompleted = ref.watch(hideCompletedProvider).valueOrNull ?? false;
    final calendars = ref.watch(calendarsProvider).valueOrNull ?? const [];
    final flags = ref.watch(featureFlagsProvider).valueOrNull;
    final account = ref.watch(accountAuthProvider).valueOrNull;
    final tags = ref.watch(tagsProvider).valueOrNull ?? const [];
    final todos =
        ref.watch(r9SettingsLiveTodosProvider).valueOrNull ?? const [];
    final events =
        ref.watch(r9SettingsLiveEventsProvider).valueOrNull ?? const [];
    final deletedTodos =
        ref.watch(deletedTodosProvider).valueOrNull ?? const [];
    final deletedEvents =
        ref.watch(deletedEventsProvider).valueOrNull ?? const [];
    final defaultCalendar = r9DefaultCalendar(calendars);
    final aiOn = flags?.isEnabled(FeatureFlag.aiAssistant) ?? false;

    final themeLabel = switch (mode) {
      ThemeMode.system => s.themeSystem,
      ThemeMode.light => s.themeLight,
      ThemeMode.dark => s.themeDark,
    };
    final languageLabel = locale == null
        ? s.languageSystem
        : (locale.languageCode == 'zh' ? s.languageZh : s.languageEn);
    final startupLabel = switch (startup) {
      AppTab.action => s.startupToday,
      AppTab.todos => s.startupTodo,
      AppTab.calendar => s.startupCalendar,
    };

    return R9SettingsScroll(
      children: [
        R9SettingsHeader(title: s.sectionGeneral, intro: s.generalIntro),
        R9SectionHead(label: s.sectionGeneral),
        R9SettingsCard(
          children: [
            R9Field(
              label: s.theme,
              value: themeLabel,
              icon: Icons.chevron_right,
              onTap: () => onJump(R9SettingsSection.appearance),
            ),
            R9Field(
              label: s.accent,
              value: s.accentName(accent.zhName, accent.enName),
              icon: Icons.chevron_right,
              onTap: () => onJump(R9SettingsSection.appearance),
            ),
            R9Field(
              label: s.language,
              value: languageLabel,
              icon: Icons.chevron_right,
              onTap: () => onJump(R9SettingsSection.appearance),
            ),
            R9Field(
              label: s.startup,
              value: startupLabel,
              icon: Icons.chevron_right,
              onTap: () => onJump(R9SettingsSection.appearance),
            ),
            R9Field(
              label: s.defaultCalendar,
              value: defaultCalendar?.name ?? s.notSet,
              icon: Icons.chevron_right,
              onTap: () => onJump(R9SettingsSection.calendar),
            ),
            R9Field(
              label: s.completedTodos,
              value: hideCompleted ? s.hidden : s.shown,
              icon: Icons.chevron_right,
              onTap: () => onJump(R9SettingsSection.todo),
            ),
          ],
        ),
        R9SectionHead(label: s.aiAssistant),
        R9SettingsCard(
          children: [
            R9SettingsToggleRow(
              label: s.enableAi,
              value: aiOn,
              onChanged: (value) => ref.read(setFeatureFlagProvider)(
                FeatureFlag.aiAssistant,
                value,
              ),
            ),
            R9Field(
              label: s.aiConfigEntry,
              value: aiOn ? s.aiOn : s.aiOff,
              icon: Icons.chevron_right,
              onTap: () => onJump(R9SettingsSection.ai),
            ),
          ],
        ),
        R9SettingsNote(s.aiOffNote),
        R9SectionHead(label: s.accountAndSync),
        R9SettingsCard(
          children: [
            R9Field(
              label: s.sectionAccount,
              value: account?.email ?? s.accountLocalOnly,
              icon: Icons.chevron_right,
              onTap: () => onJump(R9SettingsSection.account),
            ),
          ],
        ),
        R9SectionHead(label: s.dataOverview),
        R9SettingsStatStrip(
          stats: [
            (s.statTodos, todos.where((todo) => todo.parentId == null).length),
            (s.statEvents, events.length),
            (s.statCalendars, calendars.length),
            (s.statTags, tags.length),
            (s.statTrash, deletedTodos.length + deletedEvents.length),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          s.dataBackupNote,
          style: R9Type.micro.copyWith(color: ds.muted, height: 1.6),
        ),
      ],
    );
  }
}
