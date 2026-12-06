import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/providers/account_provider.dart';
import '../../../domain/providers/feature_flags_provider.dart';
import '../../../domain/providers/sync_client_provider.dart';
import '../../../l10n/r9_strings.dart';
import '../state.dart';
import '../tokens.dart';

class R9MePage extends ConsumerWidget {
  const R9MePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ds = context.r9;
    final account = ref.watch(accountAuthProvider).valueOrNull;
    final sync = ref.watch(syncStatusProvider);
    final flags = ref.watch(featureFlagsProvider).valueOrNull;
    final email = account?.email;
    final initial = (email == null || email.isEmpty)
        ? '?'
        : email.substring(0, 1).toUpperCase();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        Text(
          r9s.me,
          style: R9Type.pageDate.copyWith(fontSize: 26, color: ds.ink),
        ),
        const SizedBox(height: 14),
        InkWell(
          onTap: () => ref
              .read(r9WorkspaceProvider.notifier)
              .openOverlay(R9Overlay.account),
          borderRadius: BorderRadius.circular(R9Size.r5),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: ds.surface,
              border: Border.all(color: ds.line),
              borderRadius: BorderRadius.circular(R9Size.r5),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: ds.surface3,
                    shape: BoxShape.circle,
                    border: Border.all(color: ds.line),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    initial,
                    style: R9Type.sectionTitle.copyWith(
                      fontSize: 15,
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
                        email ?? r9s.localOnly,
                        style: R9Type.rowTitle.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: ds.ink,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        email == null
                            ? r9s.loginToSync
                            : sync.lastSyncAt == null
                            ? r9s.loggedInWaiting
                            : r9s.loggedInSynced,
                        style: R9Type.meta.copyWith(color: ds.muted),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, size: 16, color: ds.faint),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        _Entry(
          icon: Icons.settings_outlined,
          label: r9s.settings,
          onTap: () => ref
              .read(r9WorkspaceProvider.notifier)
              .openOverlay(R9Overlay.settings),
        ),
        _Entry(
          icon: Icons.person_outline,
          label: r9s.accountAndSync,
          onTap: () => ref
              .read(r9WorkspaceProvider.notifier)
              .openOverlay(R9Overlay.account),
        ),
        if (flags?.isEnabled(FeatureFlag.aiAssistant) == true)
          _Entry(
            icon: Icons.auto_awesome_outlined,
            label: r9s.aiAssistant,
            onTap: () => ref
                .read(r9WorkspaceProvider.notifier)
                .openOverlay(R9Overlay.ai),
          ),
        _Entry(
          icon: Icons.info_outline,
          label: r9s.aboutDaySpark,
          onTap: () => ref
              .read(r9WorkspaceProvider.notifier)
              .openOverlay(R9Overlay.settings, settingsSection: 'about'),
        ),
        const SizedBox(height: 20),
        Center(
          child: Text(
            r9s.versionLine,
            style: R9Type.micro.copyWith(color: ds.faint),
          ),
        ),
      ],
    );
  }
}

class _Entry extends StatelessWidget {
  const _Entry({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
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
            Icon(icon, size: 18, color: ds.muted),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: R9Type.body.copyWith(fontSize: 14, color: ds.ink),
              ),
            ),
            Icon(Icons.chevron_right, size: 15, color: ds.faint),
          ],
        ),
      ),
    );
  }
}
