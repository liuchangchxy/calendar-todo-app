import 'package:flutter/material.dart';

import 'package:dayspark/core/theme/app_spacing.dart';
import 'package:dayspark/l10n/app_localizations.dart';
import 'package:dayspark/ui/pages/settings/settings_sections/account_section.dart';
import 'package:dayspark/ui/shell/workspace_page.dart';

/// Account & Sync as its own surface (R9.1 §17).
///
/// It used to be a section inside Settings. The spec keeps it out of that
/// left column: it is reached from the desktop bar's account entry and from
/// Mobile · 我的, and it owns the sign-in / sync-status / devices state on its
/// own page rather than sharing a scroll with preferences.
class AccountPage extends StatelessWidget {
  const AccountPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return WorkspacePage(
      title: l.accountAndSync,
      maxContentWidth: 640,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.s5,
          AppSpacing.s2,
          AppSpacing.s5,
          AppSpacing.s8,
        ),
        child: const AccountSection(showHeader: false),
      ),
    );
  }
}
