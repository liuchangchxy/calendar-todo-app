import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:dayspark/core/theme/app_spacing.dart';
import 'package:dayspark/core/theme/app_theme.dart';
import 'package:dayspark/l10n/app_localizations.dart';
import 'package:dayspark/ui/design/ds.dart';
import 'package:dayspark/ui/shell/workspace_page.dart';

/// Mobile · 我的 (R9.1 §16).
///
/// Not a fourth workspace: it is the tool hub the phone needs because the
/// desktop bar's avatar, AI entry and Settings column have nowhere to live on
/// a narrow screen. It has no composer and highlights no business workspace.
/// Every entry pushes its own page, so returning always lands back here at the
/// same scroll position.
class MePage extends StatelessWidget {
  const MePage({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return WorkspacePage(
      title: l.meTab,
      child: ListView(
        padding: const EdgeInsets.only(bottom: AppSpacing.s8),
        children: [
          _Group(
            title: l.accountAndServices,
            rows: [
              _Row(
                id: 'me-account',
                icon: CupertinoIcons.person_crop_circle,
                label: l.accountAndSync,
                route: '/account',
              ),
              _Row(
                id: 'me-ai',
                icon: CupertinoIcons.sparkles,
                label: l.aiAssistant,
                route: '/ai-chat',
              ),
            ],
          ),
          _Group(
            title: l.manageGroup,
            rows: [
              _Row(
                id: 'me-calendars',
                icon: CupertinoIcons.calendar,
                label: l.calendar,
                route: '/calendars',
              ),
              _Row(
                id: 'me-tags',
                icon: CupertinoIcons.tag,
                label: l.tags,
                route: '/tags',
              ),
              _Row(
                id: 'me-trash',
                icon: CupertinoIcons.trash,
                label: l.trash,
                route: '/trash',
              ),
            ],
          ),
          _Group(
            title: l.preferencesGroup,
            rows: [
              _Row(
                id: 'me-appearance',
                icon: CupertinoIcons.paintbrush,
                label: l.appearanceLabel,
                route: '/settings?section=appearance',
              ),
              _Row(
                id: 'me-todos',
                icon: CupertinoIcons.checkmark_circle,
                label: l.todos,
                route: '/settings?section=todos',
              ),
              _Row(
                id: 'me-notifications',
                icon: CupertinoIcons.bell,
                label: l.notifications,
                route: '/settings?section=notifications',
              ),
            ],
          ),
          _Group(
            title: l.dataAndAppGroup,
            rows: [
              _Row(
                id: 'me-data',
                icon: CupertinoIcons.archivebox,
                label: l.data,
                route: '/settings?section=data',
              ),
              _Row(
                id: 'me-about',
                icon: CupertinoIcons.info_circle,
                label: l.about,
                route: '/about',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Row {
  const _Row({
    required this.id,
    required this.icon,
    required this.label,
    required this.route,
  });

  final String id;
  final IconData icon;
  final String label;
  final String route;
}

class _Group extends StatelessWidget {
  const _Group({required this.title, required this.rows});

  final String title;
  final List<_Row> rows;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.s4,
            AppSpacing.s5,
            AppSpacing.s4,
            AppSpacing.s2,
          ),
          child: Text(
            title,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.02,
              color: ds.ink3,
            ),
          ),
        ),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: AppSpacing.s4),
          decoration: BoxDecoration(
            color: ds.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: ds.line),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (var i = 0; i < rows.length; i++) ...[
                if (i > 0)
                  Divider(height: 1, thickness: 1, color: ds.lineSoft),
                DsSettingRow(
                  key: ValueKey(rows[i].id),
                  label: rows[i].label,
                  leading: Icon(rows[i].icon, size: 17, color: ds.ink2),
                  trailing: Icon(
                    CupertinoIcons.chevron_right,
                    size: 14,
                    color: ds.faint,
                  ),
                  onTap: () => context.push(rows[i].route),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
