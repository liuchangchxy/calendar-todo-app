import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../domain/providers/default_tab_provider.dart';
import '../../../../domain/providers/events_provider.dart';
import '../../../../domain/providers/feature_flags_provider.dart';
import '../../../../domain/providers/locale_provider.dart';
import '../../../../domain/providers/tags_provider.dart';
import '../../../../domain/providers/theme_provider.dart';
import '../../../../domain/providers/todos_provider.dart';
import '../../../../domain/providers/todos_ui_prefs_provider.dart';
import '../../primitives.dart';
import 'settings_common.dart';

/// Settings · 通用. Six live settings as overview rows, plus the AI switch and
/// a data overview — the prototype's General section. Account lives only in
/// the Me hub, so it has no section here (settings.js general()).
class R9GeneralSettings extends ConsumerWidget {
  const R9GeneralSettings({super.key, required this.onJump});

  final ValueChanged<R9SettingsSection> onJump;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.r9s;
    final mode = ref.watch(themeModeProvider);
    final accent = ref.watch(themeColorProvider);
    final locale = ref.watch(localeProvider);
    final startup = ref.watch(defaultTabProvider);
    final hideCompleted = ref.watch(hideCompletedProvider).valueOrNull ?? false;
    final calendars = ref.watch(calendarsProvider).valueOrNull ?? const [];
    final flags = ref.watch(featureFlagsProvider).valueOrNull;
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
    // Counts below must say "failed" or "loading" rather than draw zeros that
    // look like real emptiness.
    final dataSources = <AsyncValue<Object?>>[
      ref.watch(hideCompletedProvider),
      ref.watch(calendarsProvider),
      ref.watch(tagsProvider),
      ref.watch(r9SettingsLiveTodosProvider),
      ref.watch(r9SettingsLiveEventsProvider),
      ref.watch(deletedTodosProvider),
      ref.watch(deletedEventsProvider),
    ];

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
        // settings.js general(): the overview rows follow `.set-head` directly —
        // no second “通用” heading before them.
        R9SettingsCard(
          children: [
            R9Field(
              overview: true,
              label: s.theme,
              value: themeLabel,
              icon: Icons.chevron_right,
              onTap: () => onJump(R9SettingsSection.appearance),
            ),
            R9Field(
              overview: true,
              label: s.accent,
              value: s.accentName(accent.zhName, accent.enName),
              icon: Icons.chevron_right,
              onTap: () => onJump(R9SettingsSection.appearance),
            ),
            R9Field(
              overview: true,
              label: s.language,
              value: languageLabel,
              icon: Icons.chevron_right,
              onTap: () => onJump(R9SettingsSection.appearance),
            ),
            R9Field(
              overview: true,
              label: s.startup,
              value: startupLabel,
              icon: Icons.chevron_right,
              onTap: () => onJump(R9SettingsSection.appearance),
            ),
            R9Field(
              overview: true,
              label: s.defaultCalendar,
              value: defaultCalendar?.name ?? s.notSet,
              icon: Icons.chevron_right,
              onTap: () => onJump(R9SettingsSection.calendar),
            ),
            R9Field(
              overview: true,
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
              // settings.js general(): this row is titled “AI 配置与审核” and
              // carries a small “打开” button at the right edge, not the
              // endpoint value.
              overview: true,
              label: s.aiConfigReview,
              value: '',
              trailing: R9Button(
                label: s.open,
                small: true,
                onPressed: () => onJump(R9SettingsSection.ai),
              ),
              onTap: () => onJump(R9SettingsSection.ai),
            ),
          ],
        ),
        R9SettingsNote(s.aiOffNote),
        R9SectionHead(label: s.dataOverview),
        R9SettingsDataState(
          sources: dataSources,
          onRetry: () {
            ref.invalidate(calendarsProvider);
            ref.invalidate(tagsProvider);
            ref.invalidate(r9SettingsLiveTodosProvider);
            ref.invalidate(r9SettingsLiveEventsProvider);
            ref.invalidate(deletedTodosProvider);
            ref.invalidate(deletedEventsProvider);
          },
          child: R9SettingsStatStrip(
            stats: [
              (
                s.statTodos,
                todos.where((todo) => todo.parentId == null).length,
              ),
              (s.statEvents, events.length),
              (s.statCalendars, calendars.length),
              (s.statTags, tags.length),
              (s.statTrash, deletedTodos.length + deletedEvents.length),
            ],
          ),
        ),
        // settings.js general() ends at the stat strip — the backup caveat
        // belongs to the Data section, which already owns it.
      ],
    );
  }
}
