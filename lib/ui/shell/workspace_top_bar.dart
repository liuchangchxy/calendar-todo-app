import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:dayspark/core/theme/app_spacing.dart';
import 'package:dayspark/core/theme/app_theme.dart';
import 'package:dayspark/core/theme/app_typography.dart';
import 'package:dayspark/core/utils/date_formatters.dart';
import 'package:dayspark/domain/providers/calendar_view_provider.dart';
import 'package:dayspark/domain/providers/default_tab_provider.dart';
import 'package:dayspark/domain/providers/sync_client_provider.dart';
import 'package:dayspark/domain/sync/sync_engine.dart';
import 'package:dayspark/l10n/app_localizations.dart';
import 'package:dayspark/ui/design/a2.dart';
import 'package:dayspark/ui/widgets/calendar/view_switcher.dart';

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
    final locale = Localizations.localeOf(context).toLanguageTag();
    final browse = ref.watch(viewedDateProvider);
    final now = (clock ?? DateTime.now)();
    final today = current == AppTab.action;
    final monthMode =
        current == AppTab.calendar &&
        ref.watch(calendarViewModeProvider) == CalendarViewMode.month;

    return LayoutBuilder(
      builder: (context, constraints) {
        // A narrow desktop window keeps every destination and drops the
        // words that only repeat the icon; the design's own breakpoint is
        // where the timeline loses usable width if the bar keeps them.
        final labelled = constraints.maxWidth >= 1180;
        final showDate = current != null;
        final showSyncLabel = constraints.maxWidth >= 1300;
        // Today answers to the clock: its date is a read-out, not a browsable
        // day, so the arrows never appear there (§7.1).
        final shownDate = today
            ? DateTime(now.year, now.month, now.day)
            : browse;
        return Container(
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s5),
          decoration: BoxDecoration(
            color: ds.bg,
            border: Border(bottom: BorderSide(color: ds.line)),
          ),
          child: Row(
            children: [
              const _Brand(),
              if (showDate) ...[
                const SizedBox(width: AppSpacing.s3),
                Container(width: 1, height: 20, color: ds.line),
                const SizedBox(width: AppSpacing.s2),
                if (!today)
                  _NavStep(
                    icon: CupertinoIcons.chevron_back,
                    tooltip: monthMode ? l.previousPeriod : l.previousDay,
                    onPressed: () => _step(ref, browse, monthMode, -1),
                  ),
                Flexible(
                  child: Text(
                    '${DateFormat.MMMd(locale).format(shownDate)} · '
                    '${DateFormat.E(locale).format(shownDate)}',
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: ds.ink,
                      fontFeatures: AppTypography.tabular,
                      fontFamilyFallback: AppTypography.fallback,
                    ),
                  ),
                ),
                if (!today)
                  _NavStep(
                    icon: CupertinoIcons.chevron_forward,
                    tooltip: monthMode ? l.nextPeriod : l.nextDay,
                    onPressed: () => _step(ref, browse, monthMode, 1),
                  ),
              ],
              const SizedBox(width: AppSpacing.s3),
              A2Clock(label: DateFormatters.formatTime(now)),
              const Spacer(),
              _NavItem(
                key: const ValueKey('nav-today-desktop'),
                label: l.today,
                icon: CupertinoIcons.house,
                selected: current == AppTab.action,
                labelled: labelled,
                onTap: () => onSelect(AppTab.action),
              ),
              _NavItem(
                key: const ValueKey('nav-todos-desktop'),
                label: l.todos,
                icon: CupertinoIcons.checkmark_circle,
                selected: current == AppTab.todos,
                labelled: labelled,
                onTap: () => onSelect(AppTab.todos),
              ),
              _NavItem(
                key: const ValueKey('nav-calendar-desktop'),
                label: l.calendar,
                icon: CupertinoIcons.calendar,
                selected: current == AppTab.calendar,
                labelled: labelled,
                onTap: () => onSelect(AppTab.calendar),
              ),
              const SizedBox(width: AppSpacing.s3),
              _BarAction(
                key: const ValueKey('nav-search-desktop'),
                icon: CupertinoIcons.search,
                label: l.search,
                hint: labelled ? '⌘K' : null,
                labelled: labelled,
                onTap: () => _open(context, '/search'),
              ),
              const SizedBox(width: AppSpacing.s1),
              _BarAction(
                key: const ValueKey('nav-ai-desktop'),
                icon: CupertinoIcons.sparkles,
                label: l.aiShort,
                labelled: labelled,
                onTap: () => _open(context, '/ai-chat'),
              ),
              const SizedBox(width: AppSpacing.s3),
              _SyncBadge(showLabel: showSyncLabel),
              const SizedBox(width: AppSpacing.s2),
              Tooltip(
                message: l.accountAndSync,
                child: GestureDetector(
                  key: const ValueKey('nav-account-desktop'),
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _open(context, '/account'),
                  child: Container(
                    width: 30,
                    height: 30,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: ds.surface2,
                      shape: BoxShape.circle,
                      border: Border.all(color: ds.line),
                    ),
                    child: Text(
                      l.meLabel,
                      style: AppTypography.small.copyWith(
                        color: ds.ink2,
                        fontWeight: FontWeight.w500,
                        height: 1,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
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

  /// A day step barely moves the month grid, so on that surface the arrows
  /// page the month and keep the browsed day (clamped) — the same contract
  /// the calendar page's own month header uses.
  void _step(WidgetRef ref, DateTime from, bool monthMode, int direction) {
    if (!monthMode) {
      ref.read(viewedDateProvider.notifier).state = from.add(
        Duration(days: direction),
      );
      return;
    }
    final first = DateTime(from.year, from.month + direction, 1);
    final lastDay = DateTime(first.year, first.month + 1, 0).day;
    ref.read(viewedDateProvider.notifier).state = DateTime(
      first.year,
      first.month,
      from.day.clamp(1, lastDay),
    );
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
        Container(
          width: 22,
          height: 22,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: ds.primary,
            borderRadius: BorderRadius.circular(5),
          ),
          child: Text(
            'D',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              height: 1,
              color: ds.onPrimary,
              fontFamilyFallback: AppTypography.fallback,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.s3),
        Flexible(
          child: Text(
            l.appName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.2,
              color: ds.ink,
              fontFamilyFallback: AppTypography.fallback,
            ),
          ),
        ),
      ],
    );
  }
}

class _NavStep extends StatelessWidget {
  const _NavStep({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(6),
        child: SizedBox(
          width: 28,
          height: 28,
          child: Icon(icon, size: 14, color: ds.ink3),
        ),
      ),
    );
  }
}

/// The underlined destination of §4.1. The design marks the current
/// workspace with an ink rule under its label, not a second background chip.
class _NavItem extends StatelessWidget {
  const _NavItem({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.labelled,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final bool labelled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final color = selected ? ds.ink : ds.ink2;
    final item = MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: selected ? ds.ink : Colors.transparent,
                width: 2,
              ),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: color),
              if (labelled) ...[
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    color: color,
                    fontFamilyFallback: AppTypography.fallback,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
    if (labelled) return item;
    return Tooltip(message: label, child: item);
  }
}

/// Search and AI keep the design's labelled entry when the bar has room; the
/// shortcut hint only rides search, where it is the existing muscle memory.
class _BarAction extends StatelessWidget {
  const _BarAction({
    super.key,
    required this.icon,
    required this.label,
    required this.labelled,
    required this.onTap,
    this.hint,
  });

  final IconData icon;
  final String label;
  final bool labelled;
  final VoidCallback onTap;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final content = MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: 28,
          padding: EdgeInsets.symmetric(horizontal: labelled ? 9 : 7),
          decoration: BoxDecoration(
            color: ds.surface,
            border: Border.all(color: ds.line),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: ds.ink2),
              if (labelled) ...[
                const SizedBox(width: 5),
                Text(
                  label,
                  style: AppTypography.small.copyWith(
                    color: ds.ink2,
                    height: 1,
                  ),
                ),
                if (hint != null) ...[
                  const SizedBox(width: 6),
                  Text(
                    hint!,
                    style: AppTypography.small.copyWith(
                      color: ds.ink3,
                      height: 1,
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
    if (labelled) return content;
    return Tooltip(message: label, child: content);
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
