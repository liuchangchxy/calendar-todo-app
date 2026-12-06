import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../domain/providers/default_tab_provider.dart';
import '../../../../domain/providers/locale_provider.dart';
import '../../../../domain/providers/theme_provider.dart';
import '../../primitives.dart';
import '../../tokens.dart';
import 'settings_common.dart';

/// Settings · 外观. Theme, accent, interface language and start page.
class R9AppearanceSettings extends ConsumerWidget {
  const R9AppearanceSettings({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.r9s;
    final themeMode = ref.watch(themeModeProvider);
    final accent = ref.watch(themeColorProvider);
    final locale = ref.watch(localeProvider);
    final startup = ref.watch(defaultTabProvider);
    final brightness = Theme.of(context).brightness;
    final languageTag = locale == null
        ? 'system'
        : (locale.languageCode == 'zh' ? 'zh' : 'en');

    return R9SettingsScroll(
      children: [
        R9SettingsHeader(title: s.sectionAppearance, intro: s.appearanceIntro),
        R9SectionHead(label: s.themeSection),
        R9SettingsCard(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      s.theme,
                      style: R9Type.fieldLabel.copyWith(
                        fontSize: 13,
                        color: context.r9.ink,
                      ),
                    ),
                  ),
                  R9Segmented<ThemeMode>(
                    value: themeMode,
                    onChanged: (mode) =>
                        ref.read(themeModeProvider.notifier).setThemeMode(mode),
                    options: [
                      R9SegmentedOption(ThemeMode.system, s.themeSystem),
                      R9SegmentedOption(ThemeMode.light, s.themeLight),
                      R9SegmentedOption(ThemeMode.dark, s.themeDark),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        R9SectionHead(label: s.accentSection),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final option in AppAccent.values)
              _AccentChoice(
                label: s.accentName(option.zhName, option.enName),
                color: option.resolve(brightness),
                selected: option == accent,
                onTap: () =>
                    ref.read(themeColorProvider.notifier).setAccent(option),
              ),
          ],
        ),
        R9SectionHead(label: s.languageSection),
        R9SettingsCard(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      s.language,
                      style: R9Type.fieldLabel.copyWith(
                        fontSize: 13,
                        color: context.r9.ink,
                      ),
                    ),
                  ),
                  R9Segmented<String>(
                    value: languageTag,
                    onChanged: (tag) {
                      final notifier = ref.read(localeProvider.notifier);
                      switch (tag) {
                        case 'zh':
                          notifier.setLocale(const Locale('zh'));
                        case 'en':
                          notifier.setLocale(const Locale('en'));
                        default:
                          notifier.setLocale(null);
                      }
                    },
                    options: [
                      R9SegmentedOption('system', s.languageSystem),
                      R9SegmentedOption('zh', s.languageZh),
                      R9SegmentedOption('en', s.languageEn),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        R9SettingsNote(s.languageNote),
        R9SectionHead(label: s.startupSection),
        R9SettingsCard(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      s.startup,
                      style: R9Type.fieldLabel.copyWith(
                        fontSize: 13,
                        color: context.r9.ink,
                      ),
                    ),
                  ),
                  R9Segmented<AppTab>(
                    value: startup,
                    onChanged: (tab) => ref
                        .read(defaultTabProvider.notifier)
                        .setDefaultTab(tab),
                    options: [
                      R9SegmentedOption(AppTab.action, s.startupToday),
                      R9SegmentedOption(AppTab.todos, s.startupTodo),
                      R9SegmentedOption(AppTab.calendar, s.startupCalendar),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        R9SettingsNote(s.startupNote),
      ],
    );
  }
}

class _AccentChoice extends StatelessWidget {
  const _AccentChoice({
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return Material(
      color: selected ? ds.surface : Colors.transparent,
      borderRadius: BorderRadius.circular(R9Size.r4),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(R9Size.r4),
        child: Container(
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(R9Size.r4),
            border: Border.all(color: selected ? ds.ink : ds.line),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              R9Dot(color: color, size: 14),
              const SizedBox(width: 6),
              Text(
                label,
                style: R9Type.micro.copyWith(
                  fontSize: 11.5,
                  color: selected ? ds.ink : ds.ink2,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
