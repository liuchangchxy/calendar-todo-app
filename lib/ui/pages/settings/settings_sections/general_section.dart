import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dayspark/domain/providers/default_tab_provider.dart';
import 'package:dayspark/domain/providers/events_provider.dart';
import 'package:dayspark/domain/providers/locale_provider.dart';
import 'package:dayspark/domain/providers/theme_provider.dart';
import 'package:dayspark/domain/providers/todos_ui_prefs_provider.dart';
import 'package:dayspark/domain/utils/default_calendar.dart';
import 'package:dayspark/l10n/app_localizations.dart';
import 'package:dayspark/ui/design/ds.dart';

/// Settings · 通用 (R9.1 §15.2).
///
/// An overview, not a second copy of the controls: each row prints the current
/// value and sends the user to the section that owns it. Editing happens once,
/// in one place.
class GeneralSection extends ConsumerWidget {
  const GeneralSection({super.key, required this.onJump});

  /// Section index the row belongs to, in the 9-item order.
  final ValueChanged<int> onJump;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final mode = ref.watch(themeModeProvider);
    final accent = ref.watch(themeColorProvider);
    final locale = ref.watch(localeProvider);
    final startup = ref.watch(defaultTabProvider);
    final hideCompleted = ref.watch(hideCompletedProvider).valueOrNull ?? false;
    final calendars = ref.watch(calendarsProvider).valueOrNull ?? const [];
    final defaultCalendar = defaultCalendarOf(calendars);

    final themeLabel = switch (mode) {
      ThemeMode.dark => l.themeDark,
      ThemeMode.light => l.themeLight,
      ThemeMode.system => l.themeSystem,
    };
    final languageLabel = locale == null
        ? l.languageSystem
        : (locale.languageCode == 'zh' ? l.languageChinese : 'English');
    final startupLabel = switch (startup) {
      AppTab.action => l.today,
      AppTab.todos => l.todos,
      AppTab.calendar => l.calendar,
    };

    return DsGroup(
      children: [
        DsSettingRow(
          key: const ValueKey('general-theme'),
          label: l.theme,
          value: themeLabel,
          onTap: () => onJump(1),
        ),
        DsSettingRow(
          key: const ValueKey('general-accent'),
          label: l.accentLabel,
          value: accent.nameFor(Localizations.localeOf(context)),
          onTap: () => onJump(1),
        ),
        DsSettingRow(
          key: const ValueKey('general-language'),
          label: l.language,
          value: languageLabel,
          onTap: () => onJump(1),
        ),
        DsSettingRow(
          key: const ValueKey('general-startup'),
          label: l.defaultTab,
          value: startupLabel,
          onTap: () => onJump(1),
        ),
        DsSettingRow(
          key: const ValueKey('general-default-calendar'),
          label: l.defaultCalendarLabel,
          value: defaultCalendar?.name ?? l.notSet,
          onTap: () => onJump(3),
        ),
        DsSettingRow(
          key: const ValueKey('general-completed'),
          label: l.completedTodosLabel,
          value: hideCompleted ? l.hidden : l.shown,
          onTap: () => onJump(2),
        ),
      ],
    );
  }
}
