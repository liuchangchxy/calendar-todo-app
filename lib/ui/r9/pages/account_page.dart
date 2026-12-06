import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/r9_settings_strings.dart';
import '../primitives.dart';
import '../state.dart';
import '../tokens.dart';
import 'settings/account_settings.dart';

/// Account & Sync as its own auxiliary page (the prototype's `accountView`).
///
/// The body is the same widget Settings → Account & sync shows, so the two
/// entry points cannot drift: login, the sync state in words, a manual round,
/// the device list, server change and a guarded sign-out all live in one place.
class R9AccountPage extends ConsumerWidget {
  const R9AccountPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ds = context.r9;
    final s = R9SettingsStrings(Localizations.localeOf(context));
    return Column(
      children: [
        Container(
          height: 54,
          padding: EdgeInsets.symmetric(horizontal: context.r9Desktop ? 18 : 8),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: ds.line)),
          ),
          child: Row(
            children: [
              R9IconButton(
                icon: context.r9Desktop ? Icons.close : Icons.arrow_back,
                iconSize: 18,
                onPressed: () =>
                    ref.read(r9WorkspaceProvider.notifier).closeOverlay(),
              ),
              const SizedBox(width: 6),
              Text(
                s.accountAndSync,
                style: R9Type.rowTitle.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: ds.ink,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              // Prototype `.aux-in>*` clamps the account body to 640px.
              constraints: const BoxConstraints(maxWidth: 640),
              child: const R9AccountSettings(),
            ),
          ),
        ),
      ],
    );
  }
}
