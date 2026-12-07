import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../primitives.dart';
import '../state.dart';
import '../tokens.dart';
import 'settings/about_settings.dart';
import 'settings/account_settings.dart';
import 'settings/ai_settings.dart';
import 'settings/appearance_settings.dart';
import 'settings/calendar_settings.dart';
import 'settings/data_settings.dart';
import 'settings/general_settings.dart';
import 'settings/notification_settings.dart';
import 'settings/settings_common.dart';
import 'settings/tag_settings.dart';
import 'settings/todo_settings.dart';
import 'settings/trash_settings.dart';

/// R9.1 settings: the prototype's nine-section left column on desktop, a
/// drill-down list on mobile. Account & Sync and the AI assistant are their
/// own sub-pages, reached from General, so the nine stay nine.
class R9SettingsPage extends ConsumerStatefulWidget {
  const R9SettingsPage({super.key, this.initialSection});

  /// Entry points outside Settings (e.g. Me → About DaySpark) can open the
  /// overlay directly on a section instead of General.
  final R9SettingsSection? initialSection;

  @override
  ConsumerState<R9SettingsPage> createState() => _R9SettingsPageState();
}

class _R9SettingsPageState extends ConsumerState<R9SettingsPage> {
  late R9SettingsSection _section =
      widget.initialSection ?? R9SettingsSection.general;
  bool _mobileDetail = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // A deep-linked section should show its body immediately on mobile.
    if (widget.initialSection != null &&
        widget.initialSection != R9SettingsSection.general &&
        !context.r9Desktop) {
      _mobileDetail = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final desktop = context.r9Desktop;
    return Column(
      children: [
        _header(context, desktop),
        Expanded(
          child: desktop
              ? _desktopBody(context)
              : (_mobileDetail ? _mobileBody(context) : _mobileList(context)),
        ),
      ],
    );
  }

  Widget _header(BuildContext context, bool desktop) {
    final ds = context.r9;
    final s = context.r9s;
    final title = !desktop && _mobileDetail
        ? _section.label(s)
        : s.settingsTitle;
    final back = R9IconButton(
      icon: desktop ? Icons.close : Icons.arrow_back,
      iconSize: 18,
      tooltip: desktop ? s.close : (_mobileDetail ? s.back : s.backToWorkspace),
      onPressed: () {
        if (desktop) {
          ref.read(r9WorkspaceProvider.notifier).closeOverlay();
        } else if (_mobileDetail) {
          setState(() => _mobileDetail = false);
        } else {
          ref.read(r9WorkspaceProvider.notifier).closeOverlay();
        }
      },
    );
    final titleText = Text(
      title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: desktop ? TextAlign.start : TextAlign.center,
      style: R9Type.rowTitle.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: ds.ink,
      ),
    );
    return Container(
      height: desktop ? R9Size.topBarHeight : 52,
      padding: EdgeInsets.symmetric(horizontal: desktop ? 18 : 8),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: ds.line)),
      ),
      // base.css `.m-sub-top`: the phone sub-page title is centred between a
      // 44px back button and a 40px spacer. The desktop band keeps the original
      // back-then-title alignment.
      child: desktop
          ? Row(
              children: [
                back,
                const SizedBox(width: 6),
                Expanded(child: titleText),
              ],
            )
          : Row(
              children: [
                back,
                Expanded(child: Center(child: titleText)),
                const SizedBox(width: 40),
              ],
            ),
    );
  }

  Widget _desktopBody(BuildContext context) {
    final ds = context.r9;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(width: 212, child: _nav(context)),
        Container(width: 1, color: ds.line),
        Expanded(
          child: Column(
            children: [
              if (!_section.inPrimaryNav) _crumb(context),
              Expanded(
                // base.css `.set-inner { max-width: 620px }`: the settings
                // column reads as a compact document, not a full-width table.
                child: Align(
                  alignment: Alignment.topLeft,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 620),
                    child: _sectionBody(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _nav(BuildContext context) {
    final ds = context.r9;
    final s = context.r9s;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 16, 10, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 10),
            child: Text(
              s.settingsTitle.toUpperCase(),
              style: R9Type.groupLabel.copyWith(
                fontSize: 11,
                letterSpacing: 1.2,
                color: ds.muted,
              ),
            ),
          ),
          for (final section in R9SettingsSection.values)
            if (section.inPrimaryNav)
              _NavItem(
                section: section,
                selected: _section == section,
                onTap: () => setState(() => _section = section),
              ),
          const Spacer(),
          Container(height: 1, color: ds.lineSoft),
          const SizedBox(height: 10),
          _NavItem(
            section: R9SettingsSection.general,
            icon: Icons.arrow_back,
            label: s.backToWorkspace,
            selected: false,
            onTap: () => ref.read(r9WorkspaceProvider.notifier).closeOverlay(),
          ),
        ],
      ),
    );
  }

  Widget _crumb(BuildContext context) {
    final s = context.r9s;
    return Padding(
      padding: const EdgeInsets.fromLTRB(30, 10, 30, 0),
      child: Align(
        alignment: Alignment.centerLeft,
        child: R9Button(
          label: s.back,
          icon: Icons.arrow_back,
          variant: R9ButtonVariant.ghost,
          small: true,
          onPressed: () => setState(() => _section = R9SettingsSection.general),
        ),
      ),
    );
  }

  Widget _mobileList(BuildContext context) {
    final ds = context.r9;
    final s = context.r9s;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
      children: [
        R9SettingsCard(
          children: [
            for (final section in R9SettingsSection.values)
              if (section.inPrimaryNav)
                _MobileEntry(
                  icon: section.icon,
                  label: section.label(s),
                  divider: section != R9SettingsSection.about,
                  onTap: () => setState(() {
                    _section = section;
                    _mobileDetail = true;
                  }),
                ),
          ],
        ),
        const SizedBox(height: 14),
        R9SettingsNote(s.generalIntro),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: R9Button(
            label: s.backToWorkspace,
            icon: Icons.arrow_back,
            variant: R9ButtonVariant.ghost,
            onPressed: () =>
                ref.read(r9WorkspaceProvider.notifier).closeOverlay(),
          ),
        ),
        const SizedBox(height: 8),
        Text('DaySpark R9.1', style: R9Type.micro.copyWith(color: ds.faint)),
      ],
    );
  }

  Widget _mobileBody(BuildContext context) {
    return Column(
      children: [
        if (!_section.inPrimaryNav) _crumb(context),
        Expanded(child: _sectionBody()),
      ],
    );
  }

  Widget _sectionBody() {
    switch (_section) {
      case R9SettingsSection.general:
        return R9GeneralSettings(onJump: _jump);
      case R9SettingsSection.appearance:
        return const R9AppearanceSettings();
      case R9SettingsSection.todo:
        return const R9TodoSettings();
      case R9SettingsSection.calendar:
        return const R9CalendarSettings();
      case R9SettingsSection.tags:
        return const R9TagSettings();
      case R9SettingsSection.data:
        return const R9DataSettings();
      case R9SettingsSection.notifications:
        return const R9NotificationSettings();
      case R9SettingsSection.trash:
        return const R9TrashSettings();
      case R9SettingsSection.about:
        return const R9AboutSettings();
      case R9SettingsSection.account:
        return const R9AccountSettings();
      case R9SettingsSection.ai:
        return const R9AiSettings();
    }
  }

  void _jump(R9SettingsSection section) {
    setState(() {
      _section = section;
      if (!context.r9Desktop) _mobileDetail = true;
    });
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.section,
    required this.selected,
    required this.onTap,
    this.icon,
    this.label,
  });

  final R9SettingsSection section;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    final s = context.r9s;
    final resolvedIcon = icon ?? section.icon;
    return Material(
      color: selected ? ds.navActive : Colors.transparent,
      borderRadius: BorderRadius.circular(R9Size.r3),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(R9Size.r3),
        child: Container(
          height: 38,
          margin: const EdgeInsets.only(bottom: 1),
          padding: const EdgeInsets.symmetric(horizontal: 9),
          child: Row(
            children: [
              Icon(
                resolvedIcon,
                size: 14,
                color: selected ? ds.primary : ds.faint,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  label ?? section.label(s),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: R9Type.meta.copyWith(
                    fontSize: 12.5,
                    color: selected ? ds.ink : ds.ink2,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MobileEntry extends StatelessWidget {
  const _MobileEntry({
    required this.icon,
    required this.label,
    required this.divider,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool divider;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 50),
        padding: const EdgeInsets.symmetric(horizontal: 13),
        decoration: BoxDecoration(
          border: divider
              ? Border(bottom: BorderSide(color: ds.lineSoft))
              : null,
        ),
        child: Row(
          children: [
            Icon(icon, size: 17, color: ds.muted),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: R9Type.fieldValue.copyWith(fontSize: 14, color: ds.ink),
              ),
            ),
            Icon(Icons.chevron_right, size: 15, color: ds.faint),
          ],
        ),
      ),
    );
  }
}
