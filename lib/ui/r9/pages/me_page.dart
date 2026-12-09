import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/providers/account_provider.dart';
import '../../../domain/providers/cloud_sync_provider.dart';
import '../../../domain/providers/events_provider.dart';
import '../../../domain/providers/feature_flags_provider.dart';
import '../../../domain/providers/sync_client_provider.dart';
import '../../../domain/providers/tags_provider.dart';
import '../../../domain/providers/theme_provider.dart';
import '../../../domain/providers/todos_provider.dart';
import '../../../domain/providers/todos_ui_prefs_provider.dart';
import '../../../domain/sync/cloud/cloud_sync_settings.dart';
import '../../../l10n/r9_strings.dart';
import '../../../l10n/r9_me_strings.dart';
import '../../../l10n/r9_settings_strings.dart';
import '../data.dart';
import '../primitives.dart';
import '../state.dart';
import '../tokens.dart';
import 'settings/settings_common.dart';

/// The 我的 hub (me.js `meView`).
///
/// Four captioned groups, each entry carrying one live value — the prototype's
/// directory rather than a settings list. Account & AI open their own
/// auxiliary pages; everything else drills into the matching settings section
/// and returns to this hub.
class R9MePage extends ConsumerWidget {
  const R9MePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ds = context.r9;
    final s = R9SettingsStrings(Localizations.localeOf(context));
    final account = ref.watch(accountAuthProvider).valueOrNull;
    final sync = ref.watch(activeSyncStatusProvider);
    final syncConfigured = ref.watch(syncConfiguredProvider);
    final source = ref.watch(syncSettingsProvider).valueOrNull?.source;
    final webDav = source == CloudSyncSource.webdav;
    final pendingSync = ref.watch(r9PendingSyncCountProvider).valueOrNull ?? 0;
    final flags = ref.watch(featureFlagsProvider).valueOrNull;
    final mode = ref.watch(themeModeProvider);
    final accent = ref.watch(themeColorProvider);
    final calendars = ref.watch(calendarsProvider).valueOrNull ?? const [];
    final tags = ref.watch(tagsProvider).valueOrNull ?? const [];
    final deletedTodos =
        ref.watch(deletedTodosProvider).valueOrNull ?? const [];
    final deletedEvents =
        ref.watch(deletedEventsProvider).valueOrNull ?? const [];
    final hideCompleted = ref.watch(hideCompletedProvider).valueOrNull ?? false;
    final aiOn = flags?.isEnabled(FeatureFlag.aiAssistant) ?? false;
    final email = account?.email;
    final loggedIn = email != null;
    final initial = loggedIn && email.isNotEmpty
        ? email.substring(0, 1).toUpperCase()
        : null;

    final themeLabel = switch (mode) {
      ThemeMode.system => s.themeSystem,
      ThemeMode.light => s.themeLight,
      ThemeMode.dark => s.themeDark,
    };
    final syncState = r9SyncStateOf(
      configured: syncConfigured,
      status: sync,
      pending: pendingSync,
    );
    final syncLabel = switch (syncState) {
      R9SyncState.localOnly => r9s.localOnly,
      R9SyncState.syncing => r9s.syncing,
      R9SyncState.synced => r9s.synced,
      R9SyncState.waiting => r9s.syncWaiting,
      R9SyncState.offline => r9s.syncOffline,
      R9SyncState.authRequired => r9s.syncAuthRequired,
      R9SyncState.rejected => r9s.syncRejected,
      R9SyncState.failed => r9s.syncFailed,
    };

    void openSection(R9SettingsSection section) => ref
        .read(r9WorkspaceProvider.notifier)
        .openOverlay(R9Overlay.settings, settingsSection: section.name);

    final groups = <(String, List<Widget>)>[
      (
        s.meAccountGroup,
        [
          _MeEntry(
            icon: Icons.person_outline,
            label: s.meEntryAccount,
            value: webDav ? s.sourceWebDavTitle : (email ?? s.meNotSignedIn),
            onTap: () => ref
                .read(r9WorkspaceProvider.notifier)
                .openOverlay(R9Overlay.account),
          ),
          _MeEntry(
            icon: Icons.auto_awesome_outlined,
            label: s.meEntryAi,
            value: aiOn ? s.meAiOn : s.meAiOff,
            onTap: () => ref
                .read(r9WorkspaceProvider.notifier)
                .openOverlay(R9Overlay.ai),
          ),
        ],
      ),
      (
        s.meManageGroup,
        [
          _MeEntry(
            icon: Icons.calendar_today_outlined,
            label: s.meEntryCalendar,
            value: s.meCount(calendars.length),
            onTap: () => openSection(R9SettingsSection.calendar),
          ),
          _MeEntry(
            icon: Icons.sell_outlined,
            label: s.meEntryTags,
            value: s.meCount(tags.length),
            onTap: () => openSection(R9SettingsSection.tags),
          ),
          _MeEntry(
            icon: Icons.delete_outline,
            label: s.meEntryTrash,
            value: s.meItems(deletedTodos.length + deletedEvents.length),
            onTap: () => openSection(R9SettingsSection.trash),
          ),
        ],
      ),
      (
        s.mePrefsGroup,
        [
          _MeEntry(
            icon: Icons.palette_outlined,
            label: s.meEntryAppearance,
            value:
                '$themeLabel · ${s.accentName(accent.zhName, accent.enName)}',
            onTap: () => openSection(R9SettingsSection.appearance),
          ),
          _MeEntry(
            icon: Icons.checklist,
            label: s.meEntryTodo,
            value: hideCompleted ? s.meHideDone : s.meShowDone,
            onTap: () => openSection(R9SettingsSection.todo),
          ),
          _MeEntry(
            icon: R9Icons.reminder,
            label: s.meEntryNotify,
            value: s.meNotifyLabel,
            onTap: () => openSection(R9SettingsSection.notifications),
          ),
        ],
      ),
      (
        s.meDataGroup,
        [
          _MeEntry(
            icon: Icons.inventory_2_outlined,
            label: s.meEntryData,
            value: s.meDataLabel,
            onTap: () => openSection(R9SettingsSection.data),
          ),
          _MeEntry(
            icon: Icons.info_outline,
            label: s.meEntryAbout,
            value: s.meAboutLabel,
            onTap: () => openSection(R9SettingsSection.about),
          ),
        ],
      ),
    ];

    final list = ListView(
      padding: EdgeInsets.fromLTRB(
        context.r9Desktop ? 26 : 16,
        context.r9Desktop ? 16 : 6,
        context.r9Desktop ? 26 : 16,
        28,
      ),
      children: [
        if (context.r9Desktop) ...[
          Text(
            s.meTitle,
            style: R9Type.pageDate.copyWith(fontSize: 26, color: ds.ink),
          ),
          const SizedBox(height: 14),
        ],
        _AccountCard(
          initial: initial,
          loggedIn: loggedIn || webDav,
          title: webDav
              ? s.sourceWebDavTitle
              : (loggedIn ? s.meLocalAccount : s.meNotSignedIn),
          subtitle: webDav
              ? syncLabel
              : (loggedIn ? '$email · $syncLabel' : syncLabel),
          syncHealthy: syncConfigured && sync.lastError == null,
          onTap: () => ref
              .read(r9WorkspaceProvider.notifier)
              .openOverlay(R9Overlay.account),
        ),
        const SizedBox(height: 18),
        for (final (caption, entries) in groups) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(0, 12, 0, 4),
            child: Text(
              caption.toUpperCase(),
              style: R9Type.groupLabel.copyWith(
                fontSize: 10,
                letterSpacing: 1.2,
                color: ds.muted,
              ),
            ),
          ),
          _MeGroup(children: entries),
          const SizedBox(height: 6),
        ],
        const SizedBox(height: 2),
        Text(
          s.meHubNote,
          style: R9Type.micro.copyWith(color: ds.faint, height: 1.6),
        ),
        const SizedBox(height: 12),
        Center(
          child: Text(
            'DaySpark R9.1',
            style: R9Type.micro.copyWith(color: ds.faint),
          ),
        ),
      ],
    );
    if (context.r9Desktop) return list;
    // mobile.js `meView` opens with `.m-top` — a pinned “我的” band above the
    // account card and the entries.
    return Column(
      children: [
        R9MobilePageHeader(title: s.meTitle),
        Expanded(child: list),
      ],
    );
  }
}

class _AccountCard extends StatelessWidget {
  const _AccountCard({
    required this.initial,
    required this.loggedIn,
    required this.title,
    required this.subtitle,
    required this.syncHealthy,
    required this.onTap,
  });

  final String? initial;
  final bool loggedIn;
  final String title;
  final String subtitle;
  final bool syncHealthy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(R9Size.r3),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(0, 0, 0, 8),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: ds.surface,
                shape: BoxShape.circle,
                border: Border.all(color: ds.line),
              ),
              alignment: Alignment.center,
              child: initial == null
                  ? Icon(Icons.person_outline, size: 22, color: ds.ink2)
                  : Text(
                      initial!,
                      style: R9Type.sectionTitle.copyWith(
                        fontSize: 18,
                        color: ds.ink2,
                      ),
                    ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: R9Type.rowTitle.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: ds.ink,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: loggedIn
                              ? (syncHealthy ? ds.success : ds.warn)
                              : ds.faint,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: R9Type.meta.copyWith(color: ds.muted),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// me.js `.grp2`: a flat directory section — captioned rows separated by rules,
/// not a stack of cards.
class _MeGroup extends StatelessWidget {
  const _MeGroup({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(children: children);
  }
}

class _MeEntry extends StatelessWidget {
  const _MeEntry({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: ds.lineSoft)),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 24,
              child: Center(child: Icon(icon, size: 17, color: ds.muted)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: R9Type.body.copyWith(fontSize: 14, color: ds.ink),
              ),
            ),
            Flexible(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 168),
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: R9Type.meta.copyWith(fontSize: 11.5, color: ds.muted),
                ),
              ),
            ),
            const SizedBox(width: 6),
            Icon(Icons.chevron_right, size: 13, color: ds.faint),
          ],
        ),
      ),
    );
  }
}
