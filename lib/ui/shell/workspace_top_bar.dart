import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:dayspark/core/theme/app_theme.dart';
import 'package:dayspark/core/theme/app_typography.dart';
import 'package:dayspark/core/utils/date_formatters.dart';
import 'package:dayspark/domain/providers/default_tab_provider.dart';
import 'package:dayspark/domain/providers/sync_client_provider.dart';
import 'package:dayspark/domain/sync/sync_engine.dart';
import 'package:dayspark/l10n/app_localizations.dart';
import 'package:dayspark/domain/providers/account_provider.dart';
import 'package:dayspark/domain/providers/theme_provider.dart';
import 'package:dayspark/ui/design/r9.dart';

/// R9.1 §4.1: the one desktop bar — DaySpark · Today · Todo · Calendar ·
/// Search · AI · Account.
///
/// The same widget draws the bar over a workspace and over an auxiliary
/// surface (Settings, Search, a detail page). Only the workspace pages pass a
/// [current] tab, so the bar never claims the user is in Today/Todo/Calendar
/// while they are not. A pushed page that belongs to a workspace still reads
/// as the product's single chrome instead of growing a second navigation
/// concept; the page itself owns its title and back arrow.
class WorkspaceTopBar extends ConsumerWidget {
  const WorkspaceTopBar({
    super.key,
    required this.onSelect,
    this.current,
    this.clock,
  });

  /// The highlighted business workspace, or null on an auxiliary surface.
  final AppTab? current;

  /// Selects a workspace. On a pushed page the host returns to the workspace
  /// instead of merely changing a provider the covered page would have read.
  final ValueChanged<AppTab> onSelect;

  /// Overrides the wall clock. Pages that own a clock hand it down so the bar
  /// and the page under it never print different times.
  final DateTime Function()? clock;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final ds = context.ds;
    final now = (clock ?? DateTime.now)();

    final themeMode = ref.watch(themeModeProvider);
    final account = ref.watch(
      accountAuthProvider.select((state) => state.valueOrNull?.email),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        // The prototype's bar is one row at any width: brand, three text
        // destinations, then the utility group. Below 1180 the shortcut hint
        // drops and the sync word becomes a dot; the destinations never turn
        // into icons, because the words are how a first-time user learns the
        // three workspaces.
        final showHint = constraints.maxWidth >= 1180;
        final showSyncLabel = constraints.maxWidth >= 1300;
        final narrow = constraints.maxWidth < 1180;
        return Container(
          height: 54,
          padding: const EdgeInsets.symmetric(horizontal: 26),
          decoration: BoxDecoration(
            color: ds.bg,
            border: Border(bottom: BorderSide(color: ds.line)),
          ),
          child: Row(
            children: [
              const _Brand(),
              const SizedBox(width: 26),
              _BarLink(
                key: const ValueKey('nav-today-desktop'),
                label: l.today,
                selected: current == AppTab.action,
                onTap: () => onSelect(AppTab.action),
              ),
              const SizedBox(width: 24),
              _BarLink(
                key: const ValueKey('nav-todos-desktop'),
                label: l.todos,
                selected: current == AppTab.todos,
                onTap: () => onSelect(AppTab.todos),
              ),
              const SizedBox(width: 24),
              _BarLink(
                key: const ValueKey('nav-calendar-desktop'),
                label: l.calendar,
                selected: current == AppTab.calendar,
                onTap: () => onSelect(AppTab.calendar),
              ),
              // The page owns its date. A bar-wide date read-out would put a
              // third reading of "when" on one screen; the prototype keeps the
              // day in the page head and the clock only here.
              const Spacer(),
              _BarSearch(
                key: const ValueKey('nav-search-desktop'),
                label: l.search,
                hint: showHint ? '⌘K' : null,
                onTap: () => _open(context, '/search'),
              ),
              const SizedBox(width: 10),
              _BarButton(
                key: const ValueKey('nav-ai-desktop'),
                icon: CupertinoIcons.sparkles,
                accentIcon: true,
                label: l.aiShort,
                onTap: () => _open(context, '/ai-chat'),
              ),
              const SizedBox(width: 10),
              Text(
                DateFormatters.formatTime(now),
                style: R9Type.meta.copyWith(
                  color: ds.ink2,
                  fontFeatures: AppTypography.tabular,
                ),
              ),
              const SizedBox(width: 10),
              _SyncBadge(showLabel: showSyncLabel && !narrow),
              const SizedBox(width: 10),
              _Avatar(
                key: const ValueKey('nav-account-desktop'),
                label: _initial(account),
                onTap: () => _open(context, '/account'),
              ),
              const SizedBox(width: 4),
              _BarIcon(
                icon: CupertinoIcons.settings,
                tooltip: l.settings,
                onTap: () => _open(context, '/settings'),
              ),
              _BarIcon(
                icon: themeMode == ThemeMode.dark
                    ? CupertinoIcons.sun_max
                    : CupertinoIcons.moon,
                tooltip:
                    themeMode == ThemeMode.dark ? l.themeLight : l.themeDark,
                onTap: () => ref
                    .read(themeModeProvider.notifier)
                    .setThemeMode(
                      themeMode == ThemeMode.dark
                          ? ThemeMode.light
                          : ThemeMode.dark,
                    ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _initial(String? email) {
    final trimmed = email?.trim() ?? '';
    if (trimmed.isEmpty) return '?';
    return trimmed.characters.first.toUpperCase();
  }

  /// The active page can already be the destination; opening it again would
  /// stack a second copy behind the same back button.
  void _open(BuildContext context, String location) {
    final router = GoRouter.maybeOf(context);
    if (router == null) return;
    if (router.routerDelegate.currentConfiguration.uri.path == location) {
      return;
    }
    router.push(location);
  }

}

class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final l = AppLocalizations.of(context)!;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // The prototype's mark is an ink tile with a paper "D", not an accent
        // tile: the accent in this bar is reserved for the AI spark.
        Container(
          width: 22,
          height: 22,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: ds.ink,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            'D',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              height: 1,
              color: ds.bg,
              fontFamilyFallback: AppTypography.fallback,
            ),
          ),
        ),
        const SizedBox(width: 9),
        Flexible(
          child: Text(
            l.appName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: R9Type.pageContext.copyWith(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.14,
              color: ds.ink,
            ),
          ),
        ),
      ],
    );
  }
}

/// The prototype's text destination: 13.5/400 muted, 600 ink when active with
/// a 2px ink rule sitting on the bar's bottom border. No icon beside the word:
/// three words are faster to scan than three icon+word pairs, and the old
/// bar's glyphs were the main thing that made it read as a different product.
class _BarLink extends StatelessWidget {
  const _BarLink({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: 54,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 2),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: selected ? ds.ink : Colors.transparent,
                width: 2,
              ),
            ),
          ),
          child: Text(
            label,
            maxLines: 1,
            style: R9Type.pageContext.copyWith(
              color: selected ? ds.ink : ds.ink3,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ),
      ),
    );
  }
}

/// The bar's search affordance: a 32-high paper box with a 12px glyph, the
/// word, and the shortcut key. It is the only rounded control on the left half
/// of the bar, which is what makes it read as an entry rather than a tab.
class _BarSearch extends StatelessWidget {
  const _BarSearch({
    super.key,
    required this.label,
    required this.onTap,
    this.hint,
  });

  final String label;
  final String? hint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 9),
          decoration: BoxDecoration(
            color: ds.surface,
            border: Border.all(color: ds.line),
            borderRadius: BorderRadius.circular(R9Size.r4),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(CupertinoIcons.search, size: 12, color: ds.ink3),
              const SizedBox(width: 7),
              Text(
                label,
                style: R9Type.meta.copyWith(color: ds.ink3),
              ),
              if (hint != null) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: ds.line),
                    borderRadius: BorderRadius.circular(R9Size.r1),
                    color: ds.bg,
                  ),
                  child: Text(
                    hint!,
                    style: R9Type.hint.copyWith(
                      fontSize: 9.5,
                      color: ds.faint,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// The AI entry: same box as search, with the spark glyph in the accent. That
/// is the one accent use the bar is allowed — it marks the assistant, not a
/// second primary action.
class _BarButton extends StatelessWidget {
  const _BarButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.accentIcon = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool accentIcon;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: ds.surface,
            border: Border.all(color: ds.line),
            borderRadius: BorderRadius.circular(R9Size.r4),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 12,
                color: accentIcon ? ds.primary : ds.ink2,
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: R9Type.meta.copyWith(color: ds.ink2),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A 30px account avatar: a paper circle with a hairline, the email's initial
/// inside. Signed out, it says "?" rather than pretending to be a user.
class _Avatar extends StatelessWidget {
  const _Avatar({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Tooltip(
      message: AppLocalizations.of(context)!.accountAndSync,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: ds.surface,
              shape: BoxShape.circle,
              border: Border.all(color: ds.line),
            ),
            child: Text(
              label,
              style: R9Type.meta.copyWith(
                fontSize: 11,
                color: ds.ink3,
                height: 1,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A bare 32px icon in the bar's utility group: settings and the theme
/// switch. No frame — the framed boxes are search and AI, and a third framed
/// box would flatten the difference between an entry and a toggle.
class _BarIcon extends StatelessWidget {
  const _BarIcon({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(R9Size.r3),
              ),
              child: Icon(icon, size: 14, color: ds.ink3),
            ),
          ),
        ),
      ),
    );
  }
}

class _SyncBadge extends ConsumerWidget {
  const _SyncBadge({required this.showLabel});

  final bool showLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ds = context.ds;
    final l = AppLocalizations.of(context)!;
    final status = ref.watch(syncStatusProvider);
    final failed = status.lastError != null;
    // §20.3: no connection is a working state, not an error — say "Offline"
    // so the app does not look broken while local edits are being kept.
    final offline = status.lastFailure == SyncFailure.offline;
    final at = status.lastSyncAt;
    final label = offline
        ? l.offlineShort
        : failed
        ? l.syncPhaseError
        : at == null
        ? l.notSynced
        : l.syncedAt(DateFormatters.formatTime(at.toLocal()));
    return Tooltip(
      message: label,
      child: Row(
        key: const ValueKey('workspace-sync-badge'),
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(
              color: failed && !offline ? ds.danger : ds.doneInk,
              shape: BoxShape.circle,
            ),
          ),
          if (showLabel) ...[
            const SizedBox(width: 5),
            Text(
              label,
              style: AppTypography.small.copyWith(
                color: failed && !offline ? ds.danger : ds.ink3,
                fontFeatures: AppTypography.tabular,
                height: 1,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
