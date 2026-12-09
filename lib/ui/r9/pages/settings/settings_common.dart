import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/local/database/app_database.dart';
import '../../../../domain/providers/database_provider.dart';
import '../../../../l10n/r9_settings_strings.dart';
import '../../feedback.dart';
import '../../primitives.dart';
import '../../tokens.dart';

/// The settings surface's addressable sections. The first nine are the
/// prototype's fixed left column; account and AI are their own sub-pages
/// reached from General, exactly as the prototype keeps them out of the nine.
enum R9SettingsSection {
  general,
  appearance,
  todo,
  calendar,
  tags,
  data,
  notifications,
  trash,
  about,
  account,
  ai,
}

extension R9SettingsSectionNav on R9SettingsSection {
  bool get inPrimaryNav => index < 9;

  String label(R9SettingsStrings s) => switch (this) {
    R9SettingsSection.general => s.sectionGeneral,
    R9SettingsSection.appearance => s.sectionAppearance,
    R9SettingsSection.todo => s.sectionTodo,
    R9SettingsSection.calendar => s.sectionCalendar,
    R9SettingsSection.tags => s.sectionTags,
    R9SettingsSection.data => s.sectionData,
    R9SettingsSection.notifications => s.sectionNotifications,
    R9SettingsSection.trash => s.sectionTrash,
    R9SettingsSection.about => s.sectionAbout,
    R9SettingsSection.account => s.sectionAccount,
    R9SettingsSection.ai => s.sectionAi,
  };

  IconData get icon => switch (this) {
    R9SettingsSection.general => Icons.tune,
    R9SettingsSection.appearance => Icons.palette_outlined,
    R9SettingsSection.todo => R9Icons.todo,
    R9SettingsSection.calendar => Icons.calendar_today_outlined,
    R9SettingsSection.tags => Icons.sell_outlined,
    R9SettingsSection.data => Icons.inventory_2_outlined,
    R9SettingsSection.notifications => R9Icons.reminder,
    R9SettingsSection.trash => Icons.delete_outline,
    R9SettingsSection.about => Icons.info_outline,
    R9SettingsSection.account => Icons.person_outline,
    R9SettingsSection.ai => Icons.auto_awesome_outlined,
  };
}

extension R9SettingsL10n on BuildContext {
  R9SettingsStrings get r9s => R9SettingsStrings(Localizations.localeOf(this));
}

/// The palette the prototype uses for both calendars and tags. One list keeps
/// the two pickers from drifting apart.
const List<String> r9SettingsColors = [
  '#5F7183',
  '#8A7B5F',
  '#A8481E',
  '#5E7A64',
  '#7D6E86',
  '#7D5416',
  '#85525F',
  '#3F6B68',
  '#2D4F7C',
];

/// A scrollable settings body, capped at a readable measure on wide windows.
class R9SettingsScroll extends StatelessWidget {
  const R9SettingsScroll({
    super.key,
    required this.children,
    this.maxWidth = 720,
  });

  final List<Widget> children;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final desktop = context.r9Desktop;
    // `.set-body` is `padding:24px 30px 28px`; the phone's `.set-inner-m` is
    // `14px 16px 24px`. The account page shares this wrapper and uses the same
    // measures instead of a tighter custom gutter.
    final gutter = desktop ? 30.0 : 16.0;
    return Scrollbar(
      child: ListView(
        padding: EdgeInsets.fromLTRB(gutter, desktop ? 18 : 14, gutter, 36),
        children: [
          Align(
            alignment: Alignment.topLeft,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A page title plus a one-paragraph explanation, matching `.set-head`.
class R9SettingsHeader extends StatelessWidget {
  const R9SettingsHeader({super.key, required this.title, required this.intro});

  final String title;
  final String intro;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            style: R9Type.sectionTitle.copyWith(fontSize: 23, color: ds.ink),
          ),
          const SizedBox(height: 5),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Text(
              intro,
              style: R9Type.body.copyWith(
                fontSize: 12,
                height: 1.65,
                color: ds.muted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A bordered group of rows, the settings equivalent of the prototype's
/// `.set-list` / `.rowset` surface.
class R9SettingsCard extends StatelessWidget {
  const R9SettingsCard({super.key, required this.children, this.padding});

  final List<Widget> children;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return Container(
      decoration: BoxDecoration(
        color: ds.surface,
        borderRadius: BorderRadius.circular(R9Size.r5),
        border: Border.all(color: ds.line),
      ),
      clipBehavior: Clip.antiAlias,
      padding: padding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

/// A labelled row with a switch, used by the preference sections.
class R9SettingsToggleRow extends StatelessWidget {
  const R9SettingsToggleRow({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.description,
    this.divider = true,
  });

  final String label;
  final String? description;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final bool divider;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        // The prototype's rows read as one control: tapping anywhere on the
        // row flips the switch, not just the 34px knob.
        onTap: onChanged == null ? null : () => onChanged!(!value),
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
          decoration: BoxDecoration(
            border: divider
                ? Border(bottom: BorderSide(color: ds.lineSoft))
                : null,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label,
                      style: R9Type.fieldLabel.copyWith(
                        fontSize: 13,
                        color: ds.ink,
                      ),
                    ),
                    if (description != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        description!,
                        style: R9Type.meta.copyWith(color: ds.muted),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              R9Switch(value: value, onChanged: onChanged ?? (_) {}),
            ],
          ),
        ),
      ),
    );
  }
}

/// A plain explanatory block, matching the prototype's `.ok-note` / `.note`.
class R9SettingsNote extends StatelessWidget {
  const R9SettingsNote(
    this.text, {
    super.key,
    this.tone = R9SettingsNoteTone.muted,
  });

  final String text;
  final R9SettingsNoteTone tone;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    final color = switch (tone) {
      R9SettingsNoteTone.muted => ds.muted,
      R9SettingsNoteTone.success => ds.ok,
      R9SettingsNoteTone.danger => ds.danger,
    };
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Text(text, style: R9Type.meta.copyWith(color: color, height: 1.6)),
    );
  }
}

enum R9SettingsNoteTone { muted, success, danger }

/// Label + text field, styled like the prototype's `.srch` / `.frow`.
class R9SettingsTextField extends StatelessWidget {
  const R9SettingsTextField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.obscure = false,
    this.keyboardType,
    this.autofocus = false,
    this.onChanged,
    this.onSubmitted,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final bool obscure;
  final TextInputType? keyboardType;
  final bool autofocus;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: R9Type.fieldLabel.copyWith(color: ds.muted)),
        const SizedBox(height: 5),
        TextField(
          controller: controller,
          obscureText: obscure,
          keyboardType: keyboardType,
          autofocus: autofocus,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          style: R9Type.fieldValue.copyWith(fontSize: 13.5, color: ds.ink),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: R9Type.fieldValue.copyWith(color: ds.faint),
            filled: true,
            fillColor: ds.surface,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 11,
              vertical: 12,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(R9Size.r3),
              borderSide: BorderSide(color: ds.line),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(R9Size.r3),
              borderSide: BorderSide(color: ds.primary),
            ),
          ),
        ),
      ],
    );
  }
}

/// base.css `.form`: one bordered card whose rows stack a small label over an
/// input, separated by hairlines — the account form and the AI config section
/// are drawn this way, not as a column of individually outlined fields.
class R9SettingsForm extends StatelessWidget {
  const R9SettingsForm({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return Container(
      margin: const EdgeInsets.only(top: 6),
      decoration: BoxDecoration(
        color: ds.surface,
        border: Border.all(color: ds.line),
        borderRadius: BorderRadius.circular(R9Size.r5),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(height: 1, thickness: 1, color: ds.lineSoft),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// One `.frow` inside [R9SettingsForm].
class R9SettingsFormField extends StatelessWidget {
  const R9SettingsFormField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.obscure = false,
    this.keyboardType,
    this.autofocus = false,
    this.onSubmitted,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final bool obscure;
  final TextInputType? keyboardType;
  final bool autofocus;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return Padding(
      padding: const EdgeInsets.fromLTRB(13, 11, 13, 11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: R9Type.micro.copyWith(
              fontSize: 10.5,
              letterSpacing: 0.04,
              color: ds.muted,
            ),
          ),
          const SizedBox(height: 4),
          SizedBox(
            height: 26,
            child: TextField(
              controller: controller,
              obscureText: obscure,
              keyboardType: keyboardType,
              autofocus: autofocus,
              onSubmitted: onSubmitted,
              style: R9Type.fieldValue.copyWith(fontSize: 13.5, color: ds.ink),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: R9Type.fieldValue.copyWith(color: ds.faint),
                isCollapsed: true,
                // `.frow input` is a bare line inside the card — the theme's
                // outlined, filled field would draw a second box per row.
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 5),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// base.css `.field-err`: the form's own error line, inside the card.
class R9SettingsFormError extends StatelessWidget {
  const R9SettingsFormError(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return Padding(
      padding: const EdgeInsets.fromLTRB(13, 10, 13, 10),
      child: Text(text, style: R9Type.meta.copyWith(color: ds.danger)),
    );
  }
}

/// Circular colour swatches; the selected one carries the ink ring.
class R9SettingsSwatches extends StatelessWidget {
  const R9SettingsSwatches({
    super.key,
    required this.selected,
    required this.onSelected,
    this.colors = r9SettingsColors,
  });

  final String selected;
  final ValueChanged<String> onSelected;
  final List<String> colors;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    final palette = colors.contains(selected) ? colors : [selected, ...colors];
    return Wrap(
      spacing: 9,
      runSpacing: 9,
      children: [
        for (final hex in palette)
          _Swatch(
            hex: hex,
            selected: hex.toLowerCase() == selected.toLowerCase(),
            onTap: () => onSelected(hex),
            ring: ds.ink,
            surface: ds.surface,
            border: ds.line,
          ),
      ],
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.hex,
    required this.selected,
    required this.onTap,
    required this.ring,
    required this.surface,
    required this.border,
  });

  final String hex;
  final bool selected;
  final VoidCallback onTap;
  final Color ring;
  final Color surface;
  final Color border;

  @override
  Widget build(BuildContext context) {
    final color = r9SettingsColor(hex);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: selected ? ring : border),
          boxShadow: selected
              ? [
                  BoxShadow(color: surface, spreadRadius: 2),
                  BoxShadow(color: ring, spreadRadius: 3.5),
                ]
              : null,
        ),
      ),
    );
  }
}

Color r9SettingsColor(String hex) {
  final raw = hex.replaceAll('#', '').trim();
  final value = int.tryParse(raw, radix: 16);
  if (value == null) return const Color(0xFF5F7183);
  return Color(0xFF000000 | value);
}

/// A compact metric strip (todos · events · calendars · tags · trash).
class R9SettingsStatStrip extends StatelessWidget {
  const R9SettingsStatStrip({super.key, required this.stats});

  final List<(String label, int value)> stats;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return Container(
      margin: const EdgeInsets.only(top: 10),
      decoration: BoxDecoration(
        color: ds.surface,
        borderRadius: BorderRadius.circular(R9Size.r5),
        border: Border.all(color: ds.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth >= 520 ? stats.length : 2;
          return Wrap(
            children: [
              for (var i = 0; i < stats.length; i++)
                SizedBox(
                  width: constraints.maxWidth / columns,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      border: Border(
                        right: BorderSide(
                          color: i % columns == columns - 1
                              ? Colors.transparent
                              : ds.lineSoft,
                        ),
                        bottom: BorderSide(
                          color: i < stats.length - columns
                              ? ds.lineSoft
                              : Colors.transparent,
                        ),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${stats[i].$2}',
                          style: R9Type.sectionTitle.copyWith(
                            fontSize: 17,
                            color: ds.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          stats[i].$1,
                          style: R9Type.micro.copyWith(color: ds.muted),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// One workflow card for the Data section (two columns on wide layouts).
class R9SettingsTaskCard extends StatelessWidget {
  const R9SettingsTaskCard({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
    this.enabled = true,
  });

  final IconData icon;
  final String title;
  final String description;
  final VoidCallback? onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: Material(
        color: ds.surface,
        borderRadius: BorderRadius.circular(R9Size.r5),
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(R9Size.r5),
          child: Container(
            constraints: const BoxConstraints(minHeight: 64),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(R9Size.r5),
              border: Border.all(color: ds.line),
            ),
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: ds.surface3,
                    borderRadius: BorderRadius.circular(R9Size.r3),
                  ),
                  alignment: Alignment.center,
                  child: Icon(icon, size: 15, color: ds.ink2),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: R9Type.blockTitle.copyWith(color: ds.ink),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        description,
                        style: R9Type.micro.copyWith(color: ds.muted),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, size: 14, color: ds.faint),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A light sheet frame: title, scrollable body, bottom actions.
class R9SettingsSheet extends StatelessWidget {
  const R9SettingsSheet({
    super.key,
    required this.title,
    required this.children,
    this.footer,
  });

  final String title;
  final List<Widget> children;
  final List<Widget>? footer;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 50,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: ds.line)),
              ),
              alignment: Alignment.centerLeft,
              child: Text(
                title,
                style: R9Type.sheetTitle.copyWith(fontSize: 15, color: ds.ink),
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: children,
                ),
              ),
            ),
            if (footer != null)
              Container(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: ds.line)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    for (var i = 0; i < footer!.length; i++) ...[
                      if (i > 0) const SizedBox(width: 8),
                      footer![i],
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

Future<T?> showR9SettingsSheet<T>(
  BuildContext context, {
  required String title,
  required List<Widget> children,
  List<Widget>? footer,
}) {
  return showR9Sheet<T>(
    context,
    desktopDialog: true,
    builder: (ctx) =>
        R9SettingsSheet(title: title, footer: footer, children: children),
  );
}

/// A confirmation dialog in the R9 surface language.
Future<bool> r9Confirm(
  BuildContext context, {
  required String title,
  required String body,
  required String confirmLabel,
  String? cancelLabel,
  bool danger = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) {
      final ds = ctx.r9;
      final strings = ctx.r9s;
      return Dialog(
        backgroundColor: ds.surface,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(R9Size.r6),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: R9Type.sectionTitle.copyWith(color: ds.ink)),
                const SizedBox(height: 8),
                Text(
                  body,
                  style: R9Type.body.copyWith(
                    fontSize: 13,
                    color: ds.ink2,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    R9Button(
                      label: cancelLabel ?? strings.cancel,
                      variant: R9ButtonVariant.ghost,
                      onPressed: () => Navigator.of(ctx).pop(false),
                    ),
                    const SizedBox(width: 8),
                    R9Button(
                      label: confirmLabel,
                      variant: danger
                          ? R9ButtonVariant.danger
                          : R9ButtonVariant.primary,
                      onPressed: () => Navigator.of(ctx).pop(true),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
  return result == true;
}

/// A calendar picker used by move-contents, import target and trash restore.
Future<int?> r9PickCalendar(
  BuildContext context, {
  required String title,
  required List<Calendar> calendars,
  int? selectedId,
  bool showNote = false,
  String? note,
}) {
  return showR9SettingsSheet<int>(
    context,
    title: title,
    children: [
      if (showNote && note != null) R9SettingsNote(note),
      R9SettingsCard(
        children: [
          for (var i = 0; i < calendars.length; i++)
            _CalendarChoice(
              calendar: calendars[i],
              selected: calendars[i].id == selectedId,
              divider: i < calendars.length - 1,
              onTap: () => Navigator.of(context).pop(calendars[i].id),
            ),
        ],
      ),
    ],
    footer: [
      R9Button(
        label: context.r9s.cancel,
        variant: R9ButtonVariant.ghost,
        onPressed: () => Navigator.of(context).pop(),
      ),
    ],
  );
}

class _CalendarChoice extends StatelessWidget {
  const _CalendarChoice({
    required this.calendar,
    required this.selected,
    required this.divider,
    required this.onTap,
  });

  final Calendar calendar;
  final bool selected;
  final bool divider;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          border: divider
              ? Border(bottom: BorderSide(color: ds.lineSoft))
              : null,
        ),
        child: Row(
          children: [
            R9Dot(color: r9SettingsColor(calendar.color), size: 10),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                calendar.name,
                style: R9Type.fieldValue.copyWith(color: ds.ink),
              ),
            ),
            if (calendar.isDefault)
              Padding(
                padding: const EdgeInsets.only(left: 6),
                child: Text(
                  context.r9s.defaultBadge,
                  style: R9Type.micro.copyWith(color: ds.primary),
                ),
              ),
            if (selected)
              const Padding(
                padding: EdgeInsets.only(left: 8),
                child: Icon(Icons.check, size: 14),
              ),
          ],
        ),
      ),
    );
  }
}

/// Shows a themed snack bar without depending on Material's default colours.
void r9Toast(BuildContext context, String message) {
  if (!context.mounted) return;
  final ds = context.r9;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showR9SnackBar(
      SnackBar(
        backgroundColor: ds.ink,
        behavior: SnackBarBehavior.floating,
        content: Text(
          message,
          style: R9Type.body.copyWith(color: ds.bg, fontSize: 12.5),
        ),
      ),
    );
}

/// A small inline loading/error panel shared by the pages.
class R9SettingsAsyncBody<T> extends StatelessWidget {
  const R9SettingsAsyncBody({
    super.key,
    required this.value,
    required this.builder,
    this.onRetry,
  });

  final AsyncValue<T> value;
  final Widget Function(T value) builder;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return value.when(
      data: builder,
      loading: () => Padding(
        padding: const EdgeInsets.symmetric(vertical: 28),
        child: Center(
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2, color: ds.primary),
          ),
        ),
      ),
      error: (error, stack) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Row(
          children: [
            Expanded(
              child: Text(
                context.r9s.error,
                style: R9Type.body.copyWith(color: ds.danger),
              ),
            ),
            if (onRetry != null)
              R9Button(
                label: context.r9s.retry,
                variant: R9ButtonVariant.ghost,
                small: true,
                onPressed: onRetry,
              ),
          ],
        ),
      ),
    );
  }
}

/// Distinguishes "loading", "really empty" and "failed" for a group of
/// settings data sources, without hiding a value that is merely refreshing.
///
/// A first load with no value shows a spinner or an error with retry. A
/// failure on top of an already-rendered value keeps the stale value visible
/// but adds an explicit banner, so a refresh failure is never disguised as
/// current data.
class R9SettingsDataState extends StatelessWidget {
  const R9SettingsDataState({
    super.key,
    required this.sources,
    required this.onRetry,
    required this.child,
  });

  final List<AsyncValue<Object?>> sources;
  final VoidCallback onRetry;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    final failed = sources.where((source) => source.hasError).toList();
    final loading = sources.any(
      (source) => source.isLoading && !source.hasValue,
    );
    final noValue = sources.every((source) => !source.hasValue);
    if (loading && failed.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 18),
        child: Center(
          child: SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }
    if (failed.isNotEmpty && noValue) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Row(
          children: [
            Expanded(
              child: Text(
                context.r9s.error,
                style: R9Type.body.copyWith(color: ds.danger),
              ),
            ),
            R9Button(
              label: context.r9s.retry,
              variant: R9ButtonVariant.ghost,
              small: true,
              onPressed: onRetry,
            ),
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (failed.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    context.r9s.error,
                    style: R9Type.meta.copyWith(color: ds.danger),
                  ),
                ),
                R9Button(
                  label: context.r9s.retry,
                  variant: R9ButtonVariant.ghost,
                  small: true,
                  onPressed: onRetry,
                ),
              ],
            ),
          ),
        child,
      ],
    );
  }
}

/// Every live (non-trashed) todo, including subtasks. Used for the overview
/// counts and per-calendar content counts.
final r9SettingsLiveTodosProvider = StreamProvider<List<Todo>>((ref) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.todos)..where((t) => t.deletedAt.isNull())).watch();
});

/// Every live (non-trashed) event.
final r9SettingsLiveEventsProvider = StreamProvider<List<Event>>((ref) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.events)..where((e) => e.deletedAt.isNull())).watch();
});

/// Event↔tag associations, so tag usage counts cover events as well as todos.
final r9SettingsEventTagsProvider = StreamProvider<List<EventTag>>((ref) {
  final db = ref.watch(databaseProvider);
  return db.select(db.eventTags).watch();
});

/// Look up the default calendar without trusting row order.
Calendar? r9DefaultCalendar(Iterable<Calendar> calendars) {
  for (final calendar in calendars) {
    if (calendar.isDefault) return calendar;
  }
  return null;
}

Map<int, int> r9CalendarContentCounts({
  required List<Todo> todos,
  required List<Event> events,
}) {
  final counts = <int, int>{};
  for (final todo in todos) {
    counts.update(todo.calendarId, (value) => value + 1, ifAbsent: () => 1);
  }
  for (final event in events) {
    counts.update(event.calendarId, (value) => value + 1, ifAbsent: () => 1);
  }
  return counts;
}
