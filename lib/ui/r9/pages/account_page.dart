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
    final desktop = context.r9Desktop;
    final title = Text(
      s.accountAndSync,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: desktop ? TextAlign.start : TextAlign.center,
      style: desktop
          // me.js accountView `.aux-top span`: 12.5px muted beside the back.
          ? R9Type.meta.copyWith(fontSize: 12.5, color: ds.muted)
          : R9Type.rowTitle.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: ds.ink,
            ),
    );
    final back = R9IconButton(
      icon: Icons.arrow_back,
      iconSize: 18,
      onPressed: () => ref.read(r9WorkspaceProvider.notifier).closeOverlay(),
    );
    return Column(
      children: [
        Container(
          // me.js accountView: desktop `.aux-top` is 50px with the title next
          // to the back arrow; phone `.m-sub-top` is 52px with a centred title.
          height: desktop ? 50 : 52,
          padding: EdgeInsets.symmetric(horizontal: desktop ? 18 : 8),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: ds.line)),
          ),
          child: desktop
              ? Row(
                  children: [
                    back,
                    const SizedBox(width: 10),
                    Expanded(child: title),
                  ],
                )
              : Row(
                  children: [
                    back,
                    Expanded(child: Center(child: title)),
                    const SizedBox(width: 40),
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
