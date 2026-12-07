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
        // settings.js appearance(): each preference is a `.quick` row of pill
        // buttons under its own section head — not a card of labelled fields.
        _QuickRow<ThemeMode>(
          value: themeMode,
          onChanged: (mode) =>
              ref.read(themeModeProvider.notifier).setThemeMode(mode),
          options: [
            (ThemeMode.system, s.themeSystem),
            (ThemeMode.light, s.themeLight),
            (ThemeMode.dark, s.themeDark),
          ],
        ),
        R9SectionHead(label: s.accentSection),
        Wrap(
          spacing: 7,
          runSpacing: 7,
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
        _QuickRow<String>(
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
            ('system', s.languageSystem),
            ('zh', s.languageZh),
            ('en', s.languageEn),
          ],
        ),
        R9SettingsNote(s.languageNote),
        R9SectionHead(label: s.startupSection),
        _QuickRow<AppTab>(
          value: startup,
          onChanged: (tab) =>
              ref.read(defaultTabProvider.notifier).setDefaultTab(tab),
          options: [
            (AppTab.action, s.startupToday),
            (AppTab.todos, s.startupTodo),
            (AppTab.calendar, s.startupCalendar),
          ],
        ),
        R9SettingsNote(s.startupNote),
      ],
    );
  }
}

/// base.css `.quick`: a wrapped row of 27px bordered pills; the selected pill
/// fills with ink. The prototype's appearance page is three of these rows.
class _QuickRow<T> extends StatelessWidget {
  const _QuickRow({
    required this.value,
    required this.onChanged,
    required this.options,
  });

  final T value;
  final ValueChanged<T> onChanged;
  final List<(T, String)> options;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Wrap(
        spacing: 5,
        runSpacing: 5,
        children: [
          for (final (option, label) in options)
            Material(
              color: option == value ? ds.ink : ds.surface,
              borderRadius: BorderRadius.circular(5),
              child: InkWell(
                onTap: () => onChanged(option),
                borderRadius: BorderRadius.circular(5),
                child: Container(
                  // base.css `.quick button` is 27px on desktop; the ≤999px
                  // `.m-scroll .quick button` override makes it 40px / 12.5px
                  // with 13px side padding.
                  height: context.r9Desktop ? 27 : 40,
                  padding: EdgeInsets.symmetric(
                    horizontal: context.r9Desktop ? 9 : 13,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(
                      color: option == value ? ds.ink : ds.line,
                    ),
                  ),
                  // A bare Container with `alignment` would stretch to the
                  // Wrap's full width; widthFactor 1 shrink-wraps the pill.
                  child: Center(
                    widthFactor: 1,
                    child: Text(
                      label,
                      style: R9Type.meta.copyWith(
                        fontSize: context.r9Desktop ? 11.5 : 12.5,
                        color: option == value ? ds.bg : ds.ink2,
                        fontWeight: option == value
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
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
          // `.ac-grid button` is 34px on desktop; the ≤999px rule raises it
          // to a 48px-tall cell on phones.
          height: context.r9Desktop ? 34 : 48,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            // The ring is a shadow behind the chip, so the box needs its own
            // fill; without it the shadow shows through the whole cell.
            color: selected ? ds.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(R9Size.r4),
            border: Border.all(color: selected ? ds.ink : ds.line),
            // `.ac-grid button.on` adds `box-shadow: 0 0 0 1px var(--ink)`
            // on top of the border, so the chosen chip reads as a 2px ring.
            boxShadow: selected
                ? [BoxShadow(color: ds.ink, spreadRadius: 1)]
                : null,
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
