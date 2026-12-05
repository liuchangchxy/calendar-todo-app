import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'package:dayspark/core/theme/app_theme.dart';
import 'package:dayspark/core/theme/app_typography.dart';
import 'package:dayspark/ui/design/ds.dart';
import 'package:dayspark/ui/design/r9.dart';

/// A″ primitives rebuilt to the R9.1 prototype's effective measurements.
///
/// The old file copied `a2-visual-rebase-2026-11-15` (30px group heads, 52px
/// rows, 15/400 titles, block cards for deadlines). The accepted R9.1 design
/// is denser and less card-like: a 31px page date, a 36px group head with a
/// disclosure arrow, a 62px row whose checkbox is a 19px ring with the due
/// state on the right edge, and three time objects told apart by shape —
/// a tinted event block, a dashed plan block, a hairline deadline marker.
/// Geometry and type come from `r9.dart`; colours stay on the Direction C
/// tokens, so nothing here invents a value.
///
/// The old names are kept for Todo, Calendar and the detail pane, which are
/// not rebuilt this round. Their parameters still work; what changed is what
/// they draw.

const double kA2TopBarHeight = 56;
const double kA2GroupHeadHeight = R9Size.groupHeadHeight;
const double kA2RowMinHeight = R9Size.rowMinHeight;

/// The width the ring occupies at the head of a row; text that has no ring
/// still starts one slot and one gap in, so the column holds.
const double kA2CheckSlot = 24;
const double kA2CaptureHeight = 48;
const double kA2DockHeight = 56;
const double kA2TimeColumn = R9Size.timeGutter;
const double kA2BlockRadius = R9Size.blockRadius;

TextStyle _t(
  double size,
  FontWeight weight,
  Color color, {
  double? height,
  double? letterSpacing,
  bool tabular = false,
}) {
  return TextStyle(
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    letterSpacing: letterSpacing,
    fontFeatures: tabular ? AppTypography.tabular : null,
    fontFamilyFallback: AppTypography.fallback,
  );
}

class A2Clock extends StatelessWidget {
  const A2Clock({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 5,
          height: 5,
          decoration: BoxDecoration(color: ds.primary, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: _t(11.5, FontWeight.w500, ds.ink2, height: 1, tabular: true),
        ),
      ],
    );
  }
}

/// The mobile page head: a 21/600 title, an optional 9.5–11.5px context line,
/// the clock, then icon actions. It never carries a date picker — browsing
/// lives on the strip below it. On a window the date gets its own 31/600
/// treatment inside Today; this head is the phone's, where a 31px date and a
/// separate weekday line would spend 70px on chrome the page needs.
class A2DayHead extends StatelessWidget {
  const A2DayHead({
    super.key,
    required this.title,
    this.subtitle,
    this.clock,
    this.actions = const <Widget>[],
    this.padding = const EdgeInsets.only(left: 18, right: 4),
  });

  final String title;
  final String? subtitle;
  final String? clock;
  final List<Widget> actions;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final sub = subtitle;
    return Container(
      height: kA2TopBarHeight,
      padding: padding,
      decoration: BoxDecoration(
        color: ds.bg,
        border: Border(bottom: BorderSide(color: ds.line)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _t(21, FontWeight.w600, ds.ink, height: 1.2),
                ),
                if (sub != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Text(
                      sub,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _t(10.5, FontWeight.w400, ds.ink3, height: 1.4),
                    ),
                  ),
              ],
            ),
          ),
          if (clock != null) ...[
            A2Clock(label: clock!),
            const SizedBox(width: 6),
          ],
          ...actions,
        ],
      ),
    );
  }
}

/// 48x48 hit area, 19px glyph, tertiary ink. `boxed` draws the 30px framed
/// square the desktop design uses for a create action.
class A2IconAction extends StatelessWidget {
  const A2IconAction({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.boxed = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool boxed;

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
          child: InkWell(
            onTap: onPressed,
            splashFactory: NoSplash.splashFactory,
            overlayColor: const WidgetStatePropertyAll(Colors.transparent),
            child: SizedBox(
              width: 48,
              height: 48,
              child: Center(
                child: boxed
                    ? Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: ds.surface,
                          border: Border.all(color: ds.line),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Icon(icon, size: 15, color: ds.ink2),
                      )
                    : Icon(icon, size: 19, color: ds.ink3),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The prototype's group head: 36 high, an arrow that only appears when the
/// group can fold, an 11.5/600 label in `ink2`, a bare count in `muted`, and
/// "还有 N 项" on the right when rows are hidden.
///
/// It is not a tinted strip and it carries no dot: in the accepted design the
/// only coloured mark in this row is the deadline group's warn text, and the
/// rows themselves already open with a calendar dot.
class A2GroupHead extends StatelessWidget {
  const A2GroupHead({
    super.key,
    required this.label,
    this.count,
    this.countLabel,
    this.danger = false,
    this.tone,
    this.trailing,
    this.onTap,
    this.padding,
    this.topBorder = false,
    this.expanded,
    this.mobile = false,
    this.topGap,
  });

  final String label;
  final int? count;

  /// Rendered instead of the bare number when the design spells the unit out
  /// ("8 项").
  final String? countLabel;
  final bool danger;

  /// Overrides the label colour. R9.1 draws every head in `ink2`; the tone
  /// survives for surfaces whose own rules name a colour.
  final Color? tone;
  final Widget? trailing;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? padding;
  final bool topBorder;

  /// Null hides the arrow; true/false draws ⌄/›. The prototype rotates ⌄ 90°
  /// when open, so the closed state reads as "there is more here".
  final bool? expanded;

  /// The phone's head: `.m-h` is 38 high with a 12px gap above it, flush with
  /// the list's 16px gutter. The desktop `.grp` is 36 high with a 6px gap.
  final bool mobile;

  /// Overrides the gap above the head. R9.1's phone uses 12px, but the first
  /// head under the Now card starts 7px after it, because the card's own
  /// bottom margin already supplies part of the prototype's 12px gap.
  final double? topGap;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final color = tone ?? (danger ? ds.danger : ds.ink2);
    final foldable = onTap != null && expanded != null;
    final row = Container(
      constraints: BoxConstraints(
        minHeight: mobile ? R9Size.groupHeadHeightMobile : kA2GroupHeadHeight,
      ),
      padding:
          padding ??
          (mobile
              ? EdgeInsets.zero
              : const EdgeInsets.symmetric(horizontal: 2)),
      margin: EdgeInsets.only(top: topGap ?? (mobile ? 12 : 6)),
      decoration: BoxDecoration(
        color: ds.bg,
        border: topBorder ? Border(top: BorderSide(color: ds.line)) : null,
      ),
      child: Row(
        children: [
          if (foldable) ...[
            Padding(
              padding: const EdgeInsets.only(left: 4, right: 3),
              child: AnimatedRotation(
                turns: expanded! ? 0.25 : 0,
                duration: const Duration(milliseconds: 140),
                child: Icon(
                  CupertinoIcons.chevron_down,
                  size: 11,
                  color: ds.faint,
                ),
              ),
            ),
          ],
          // The label takes the slack so the count and the trailing control
          // sit on the right edge. A Flexible label beside a Spacer split the
          // free width in half and parked the count mid-row.
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _t(12, FontWeight.w600, color, height: 1.2),
            ),
          ),
          if (countLabel != null) ...[
            const SizedBox(width: 7),
            Text(
              countLabel!,
              style: _t(
                11.5,
                FontWeight.w400,
                ds.ink3,
                height: 1.2,
                tabular: true,
              ),
            ),
          ] else if (count != null) ...[
            const SizedBox(width: 7),
            Text(
              '$count',
              style: _t(
                11.5,
                FontWeight.w400,
                ds.ink3,
                height: 1.2,
                tabular: true,
              ),
            ),
          ],
          if (trailing != null) ...[
            const Spacer(),
            const SizedBox(width: 8),
            trailing!,
          ] else
            const Spacer(),
        ],
      ),
    );
    if (onTap == null) return row;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: row,
      ),
    );
  }
}

/// One line of 12px metadata, centred, each part allowed to shrink so a long
/// deadline never pushes the row wider than the screen.
class A2MetaLine extends StatelessWidget {
  const A2MetaLine({super.key, required this.parts});

  final List<Widget> parts;

  /// Only prose gives way. A separator, a spacer or a chip is a fixed mark:
  /// letting flex hand every part an equal share truncated the due time to
  /// "Due today 1…" while the dot beside it kept its full width.
  static bool shrinks(Widget part) => part is A2MetaText;

  @override
  Widget build(BuildContext context) {
    // A completed row can carry four marks (plan, done-at, original due,
    // calendar). Fixed marks that refuse to shrink add up past the row and
    // overflow it, so the whole line also clips: the prose gives way first,
    // and anything still over is cut rather than painted outside the card.
    return SizedBox(
      height: 18,
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.centerLeft,
          maxWidth: double.infinity,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final part in parts)
                if (shrinks(part))
                  Flexible(fit: FlexFit.loose, child: part)
                else
                  part,
            ],
          ),
        ),
      ),
    );
  }
}

/// The calendar's colour as a 4px dot in a row's meta line. R9.1 marks the
/// calendar before its name so a glance tells "which part of life" the row
/// belongs to; the timeline carries the same colour as a block rail.
class A2CalendarDot extends StatelessWidget {
  const A2CalendarDot({super.key, required this.color, this.size = 4});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 5),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
    );
  }
}

class A2MetaText extends StatelessWidget {
  const A2MetaText(
    this.text, {
    super.key,
    this.color,
    this.weight = FontWeight.w400,
  });

  final String text;
  final Color? color;
  final FontWeight weight;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Text(
      text,
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.ellipsis,
      style: _t(
        11.5,
        weight,
        color ?? ds.ink3,
        height: 1.5,
      ).copyWith(fontFeatures: AppTypography.tabular),
    );
  }
}

class A2Sep extends StatelessWidget {
  const A2Sep({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Text('·', style: _t(11.5, FontWeight.w400, context.ds.ink3)),
    );
  }
}

/// The Direction C due capsule: `surface-2` with a 5px primary dot, and a
/// danger fill once the item is overdue. Overdue is only ever judged on the
/// Today page, so every other surface passes `overdue: false`.
class A2DueCapsule extends StatelessWidget {
  const A2DueCapsule({super.key, required this.label, this.overdue = false});

  final String label;
  final bool overdue;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: overdue ? ds.dangerSoft : ds.surface2,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(
              color: overdue ? ds.danger : ds.primary,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              style: _t(
                11,
                FontWeight.w500,
                overdue ? ds.danger : ds.ink2,
                height: 14 / 11,
              ).copyWith(fontFeatures: AppTypography.tabular),
            ),
          ),
        ],
      ),
    );
  }
}

/// A 4-radius inline chip used inside a block's meta line ("去安排").
class A2InlineChip extends StatelessWidget {
  const A2InlineChip({
    super.key,
    required this.label,
    this.color,
    this.background,
    this.onTap,
  });

  final String label;
  final Color? color;
  final Color? background;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final chip = Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: background ?? ds.surface2,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        maxLines: 1,
        softWrap: false,
        style: _t(11, FontWeight.w500, color ?? ds.ink2, height: 1),
      ),
    );
    if (onTap == null) return chip;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(onTap: onTap, child: chip),
    );
  }
}

/// The prototype's list row: a 19px ring in a 44px target, a 14.5/500 title
/// that may take two lines, one 11.5px metadata line, and an optional right
/// column for the due state. A hairline closes the row; the row itself has no
/// card, no radius and no shadow.
///
/// [trailing] sits on the right edge of the text column (the prototype's
/// "今天截止"). A caller that needs an action on hover puts it in a row-side
/// slot — the Todo page already does, and it is not part of this round.
class A2Row extends StatelessWidget {
  const A2Row({
    super.key,
    required this.title,
    this.meta = const <Widget>[],
    this.checked = false,
    this.onToggle,
    this.onTap,
    this.trailing,
    this.showCheck = true,
    this.titleMaxLines = 2,
    this.selected = false,
    this.padding,
    this.titleColor,
    this.background,
    this.checkColor,
    this.mobile = false,
    this.note,
    this.priority = false,
  });

  final String title;
  final List<Widget> meta;
  final bool checked;
  final ValueChanged<bool>? onToggle;
  final VoidCallback? onTap;
  final Widget? trailing;
  final bool showCheck;
  final int titleMaxLines;
  final bool selected;
  final EdgeInsetsGeometry? padding;
  final Color? titleColor;
  final Color? background;

  /// The tick's fill when checked. Defaults to ink: in R9.1 the accent belongs
  /// to "now", the selected date and the primary action, not to every tick.
  final Color? checkColor;

  /// The phone's row: 15/500 title, 58 floor, a 44px tick target flush left.
  final bool mobile;

  /// A second line under the meta — R9.1's `.m-row .due`, the deadline the
  /// phone prints on its own line instead of in the right-hand gutter.
  final Widget? note;

  /// R9.1's `.pflag`: a boxed "!" before a priority-3 title. The phone row
  /// never draws it, only the desktop list does.
  final bool priority;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final height = mobile ? R9Size.rowMinHeightMobile : R9Size.rowMinHeight;
    // R9.1's desktop row pads 8 top and bottom, the phone row 10 with no side
    // padding; the prototype's `.row` / `.m-row` values, not a rounded grid.
    final effectivePadding =
        padding ??
        (mobile
            ? const EdgeInsets.fromLTRB(0, 2, 0, 2)
            : const EdgeInsets.fromLTRB(4, 8, 4, 8));
    final titleStyle =
        _t(
          mobile ? 15 : 14.5,
          FontWeight.w500,
          titleColor ?? (checked ? ds.doneInk : ds.ink),
          height: 1.4,
        ).copyWith(
          decoration: checked ? TextDecoration.lineThrough : null,
          decorationColor: ds.doneInk,
        );
    final row = Container(
      constraints: BoxConstraints(minHeight: height),
      padding: effectivePadding,
      decoration: selected
          ? BoxDecoration(
              color: ds.surface2,
              borderRadius: BorderRadius.circular(R9Size.r3),
            )
          : background == null
          ? null
          : BoxDecoration(color: background),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (showCheck)
            DsCheck(
              checked: checked,
              onChanged: onToggle,
              label: title,
              size: mobile ? 21 : R9Size.checkSize,
              compact: mobile,
              targetWidth: mobile ? 44 : 24,
              targetHeight: 44,
              fillColor: checkColor ?? ds.ink,
            )
          else
            SizedBox(width: mobile ? 44 : 24, height: 44),
          SizedBox(width: mobile ? 8 : 11),
          Expanded(
            child: Padding(
              padding: mobile
                  ? const EdgeInsets.symmetric(vertical: 4)
                  : EdgeInsets.zero,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: mobile ? 48 : 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: mobile
                      ? MainAxisAlignment.center
                      : MainAxisAlignment.start,
                  children: [
                    if (priority && !mobile)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            width: 13,
                            height: 13,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              border: Border.all(color: ds.danger),
                              borderRadius: BorderRadius.circular(2),
                            ),
                            child: Text(
                              '!',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                height: 1,
                                color: ds.danger,
                                fontFamilyFallback: AppTypography.fallback,
                              ),
                            ),
                          ),
                          const SizedBox(width: 2),
                          Flexible(
                            child: Text(
                              title,
                              maxLines: titleMaxLines,
                              overflow: TextOverflow.ellipsis,
                              style: titleStyle,
                            ),
                          ),
                        ],
                      )
                    else
                      Text(
                        title,
                        maxLines: titleMaxLines,
                        overflow: TextOverflow.ellipsis,
                        style: titleStyle,
                      ),
                    if (meta.isNotEmpty) ...[
                      SizedBox(height: mobile ? 2 : 3),
                      A2MetaLine(parts: meta),
                    ],
                    if (note != null) ...[
                      SizedBox(height: mobile ? 2 : 4),
                      note!,
                    ],
                  ],
                ),
              ),
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 8), trailing!],
        ],
      ),
    );
    final decorated = DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: ds.lineSoft)),
      ),
      child: row,
    );
    if (onTap == null) return decorated;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: decorated,
      ),
    );
  }
}

/// The bottom capture row: a 16px tertiary plus, a 15px placeholder, and the
/// 11px key hint. There is no filled button here — the one filled primary on
/// a screen belongs to the composer and the calendar FAB.
class A2CaptureBar extends StatefulWidget {
  const A2CaptureBar({
    super.key,
    required this.placeholder,
    required this.hint,
    required this.onSubmit,
    this.onFocusChange,
    this.fieldKey,
  });

  final String placeholder;
  final String hint;
  final Future<void> Function(String text) onSubmit;
  final ValueChanged<bool>? onFocusChange;
  final Key? fieldKey;

  @override
  State<A2CaptureBar> createState() => A2CaptureBarState();
}

class A2CaptureBarState extends State<A2CaptureBar> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocus);
  }

  void _onFocus() {
    if (mounted) setState(() {});
    widget.onFocusChange?.call(_focus.hasFocus);
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocus);
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    _controller.clear();
    await widget.onSubmit(text);
    if (!mounted) return;
    _focus.requestFocus();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final active = _focus.hasFocus;
    return Container(
      height: kA2CaptureHeight,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: ds.bg,
        border: Border(top: BorderSide(color: ds.lineSoft)),
      ),
      child: Row(
        children: [
          Icon(CupertinoIcons.plus, size: 16, color: ds.ink3),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              key: widget.fieldKey,
              controller: _controller,
              focusNode: _focus,
              maxLines: 1,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
              cursorColor: ds.primary,
              style: _t(
                15,
                FontWeight.w400,
                active ? ds.ink : ds.ink3,
                height: 1.45,
              ),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.zero,
                hintText: widget.placeholder,
                hintStyle: _t(15, FontWeight.w400, ds.ink3, height: 1.45),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            widget.hint,
            style: _t(
              11,
              FontWeight.w400,
              ds.faint,
            ).copyWith(fontFeatures: AppTypography.tabular),
          ),
        ],
      ),
    );
  }
}

/// 「安排到这一天」: the only create entry on a browsed date. A 44-high filled
/// button with its one-line context label above it.
class A2PlanBar extends StatelessWidget {
  const A2PlanBar({
    super.key,
    required this.label,
    required this.actionLabel,
    required this.onPressed,
    this.caption,
  });

  final String label;
  final String actionLabel;
  final VoidCallback onPressed;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
      decoration: BoxDecoration(
        color: ds.bg,
        border: Border(top: BorderSide(color: ds.lineSoft)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _t(12, FontWeight.w400, ds.ink3, height: 1.4),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 44,
            child: FilledButton(
              onPressed: onPressed,
              style: FilledButton.styleFrom(
                backgroundColor: ds.primary,
                foregroundColor: ds.onPrimary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(CupertinoIcons.plus, size: 16, color: ds.onPrimary),
                  const SizedBox(width: 8),
                  Text(
                    actionLabel,
                    style: _t(15, FontWeight.w600, ds.onPrimary),
                  ),
                ],
              ),
            ),
          ),
          if (caption != null) ...[
            const SizedBox(height: 6),
            Text(
              caption!,
              textAlign: TextAlign.center,
              style: _t(11, FontWeight.w400, ds.faint),
            ),
          ],
        ],
      ),
    );
  }
}

/// The Direction C empty state: a surface-2 box, 13/500 title, 12px hint.
class A2Empty extends StatelessWidget {
  const A2Empty({
    super.key,
    required this.title,
    this.hint,
    this.action,
    this.icon,
  });

  final String title;
  final String? hint;
  final Widget? action;

  /// The mark above the text. The design gives the empty box a clock, so the
  /// page reads as "nothing on the clock" rather than as a failure.
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: ds.surface2,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: ds.surface3,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 24, color: ds.ink3),
                ),
                const SizedBox(height: 12),
              ],
              Text(
                title,
                textAlign: TextAlign.center,
                style: _t(13, FontWeight.w500, ds.ink2),
              ),
              if (hint != null) ...[
                const SizedBox(height: 6),
                Text(
                  hint!,
                  textAlign: TextAlign.center,
                  style: _t(12, FontWeight.w400, ds.ink3, height: 1.5),
                ),
              ],
              if (action != null) ...[const SizedBox(height: 12), action!],
            ],
          ),
        ),
      ),
    );
  }
}

enum A2BlockKind { event, allocation, due }

/// A timeline object. The prototype separates the three kinds by shape, not
/// only by colour (§3.1, rule 3):
///
/// * **Event** — a tinted block (`cal colour × 11%` on paper) with a 3px left
///   edge and a radius on the right side only. Not checkable.
/// * **Allocation (plan)** — paper with a dashed edge and a 3px tinted left
///   edge, an empty square and a 「计划」 tag. This is provisional time, and the
///   broken edge is what says so.
/// * **Due** — no block at all: a warn (or danger) hairline through the rail,
///   a small square marker, and the title with 「截止 · 不占时间轴」. A deadline
///   never occupies a span on the timeline.
class A2Block extends StatelessWidget {
  const A2Block({
    super.key,
    required this.kind,
    required this.title,
    this.accent,
    this.fill,
    this.meta = const <Widget>[],
    this.checked = false,
    this.onToggle,
    this.onTap,
    this.trailing,
    this.done = false,
    this.scopeLabel,
    this.planLabel,
  });

  final A2BlockKind kind;
  final String title;
  final Color? accent;

  /// Overrides the filled background. The event block takes the calendar
  /// tint blended onto paper, so the same calendar reads the same on every
  /// surface without a second palette.
  final Color? fill;
  final List<Widget> meta;
  final bool checked;
  final ValueChanged<bool>? onToggle;
  final VoidCallback? onTap;
  final Widget? trailing;
  final bool done;

  /// Due only: the small trailing note after the title ("截止 · 不占时间轴").
  final String? scopeLabel;

  /// Plan only: the 「计划」 tag that names the block's nature in words.
  final String? planLabel;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final edge =
        accent ??
        switch (kind) {
          A2BlockKind.event => ds.ink3,
          A2BlockKind.allocation => ds.work,
          A2BlockKind.due => ds.warn,
        };
    final background =
        fill ??
        switch (kind) {
          A2BlockKind.event => ds.surface,
          A2BlockKind.allocation => ds.surface,
          A2BlockKind.due => ds.surface,
        };
    final titleStyle =
        _t(
          kind == A2BlockKind.event ? 14 : 13.5,
          FontWeight.w600,
          done ? ds.doneInk : ds.ink,
          height: 1.32,
        ).copyWith(
          decoration: done ? TextDecoration.lineThrough : null,
          decorationColor: ds.doneInk,
        );
    final metaRow = meta.isEmpty
        ? null
        : SizedBox(
            height: 17,
            child: ClipRect(
              child: OverflowBox(
                alignment: Alignment.centerLeft,
                maxWidth: double.infinity,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final part in meta)
                      if (A2MetaLine.shrinks(part))
                        Flexible(fit: FlexFit.loose, child: part)
                      else
                        part,
                    if (planLabel != null) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: ds.surface3,
                          borderRadius: BorderRadius.circular(R9Size.r1),
                        ),
                        child: Text(
                          planLabel!,
                          style: _t(
                            10,
                            FontWeight.w400,
                            ds.ink2,
                            height: 1.3,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );

    Widget content() {
      switch (kind) {
        case A2BlockKind.event:
          return Padding(
            padding: const EdgeInsets.fromLTRB(11, 9, 10, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: titleStyle,
                      ),
                    ),
                    if (trailing != null) trailing!,
                  ],
                ),
                if (metaRow != null) ...[const SizedBox(height: 3), metaRow],
              ],
            ),
          );
        case A2BlockKind.allocation:
          // The prototype's plan block carries one control, not two: a 12px
          // outlined square that names the kind and completes the task. The
          // old ring + square pair showed the same action twice.
          return Padding(
            padding: const EdgeInsets.fromLTRB(12, 9, 10, 9),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                DsCheck(
                  checked: checked,
                  onChanged: onToggle,
                  label: title,
                  size: 12,
                  square: true,
                  compact: true,
                  targetWidth: 16,
                  targetHeight: 16,
                  fillColor: ds.ink,
                  borderColor: edge,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: titleStyle,
                      ),
                      if (metaRow != null) ...[
                        const SizedBox(height: 3),
                        metaRow,
                      ],
                    ],
                  ),
                ),
                if (trailing != null) ...[const SizedBox(width: 6), trailing!],
              ],
            ),
          );
        case A2BlockKind.due:
          // A deadline does not own a block: a hairline and a title say it.
          return Padding(
            padding: const EdgeInsets.fromLTRB(0, 6, 0, 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style:
                                  _t(
                                    12,
                                    FontWeight.w600,
                                    done ? ds.doneInk : edge,
                                    height: 1.35,
                                  ).copyWith(
                                    decoration: done
                                        ? TextDecoration.lineThrough
                                        : null,
                                    decorationColor: ds.doneInk,
                                  ),
                            ),
                          ),
                          if (scopeLabel != null) ...[
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                scopeLabel!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: _t(
                                  10.5,
                                  FontWeight.w400,
                                  ds.faint,
                                  height: 1.3,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (metaRow != null) ...[
                        const SizedBox(height: 2),
                        metaRow,
                      ],
                    ],
                  ),
                ),
                if (trailing != null) ...[const SizedBox(width: 6), trailing!],
              ],
            ),
          );
      }
    }

    final Widget base;
    if (kind == A2BlockKind.due) {
      base = content();
    } else if (kind == A2BlockKind.event) {
      final tinted = fill ?? ds.surface;
      base = ClipRRect(
        borderRadius: const BorderRadius.horizontal(
          right: Radius.circular(R9Size.blockRadius),
        ),
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          decoration: BoxDecoration(
            color: tinted,
            // `.tl-block` carries a 1px frame on every side; the left one is
            // the calendar edge, the other three keep the block's 59px height.
            border: Border(
              left: BorderSide(color: edge, width: 3),
              top: BorderSide(color: Colors.transparent),
              bottom: BorderSide(color: Colors.transparent),
              right: BorderSide(color: Colors.transparent),
            ),
          ),
          child: content(),
        ),
      );
    } else {
      // Dashed edge outside the clip so its full 1px stroke survives; the
      // paper fill sits inside and cannot paint over it.
      base = R9DashedBorder(
        color: ds.line,
        radius: R9Size.blockRadius,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(R9Size.blockRadius),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            decoration: BoxDecoration(
              color: background,
              border: Border(
                left: BorderSide(color: edge, width: 3),
                top: BorderSide(color: Colors.transparent),
                bottom: BorderSide(color: Colors.transparent),
                right: BorderSide(color: Colors.transparent),
              ),
            ),
            child: content(),
          ),
        ),
      );
    }
    if (onTap == null) return base;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: base,
      ),
    );
  }
}

/// A timeline row: a 62px time gutter, a 16px rail, then the object.
///
/// The rail carries the calendar dot for events and plans, which is how the
/// prototype stitches the day into one vertical line rather than a stack of
/// cards. A deadline hides the dot and shows a squared marker instead (see
/// [A2DueRow]).
class A2TimelineItem extends StatelessWidget {
  const A2TimelineItem({
    super.key,
    required this.timeLabel,
    this.durationLabel,
    this.timeColor,
    required this.child,
    this.timeColumn = kA2TimeColumn,
    this.railColor,
    this.railVisible = true,
    this.railDot = true,
    this.trailingLabel,
  });

  final String timeLabel;
  final String? durationLabel;
  final Color? timeColor;
  final Widget child;
  final double timeColumn;

  /// The calendar's colour for the rail dot. Null hides the dot and leaves
  /// only the line, which a bare deadline uses.
  final Color? railColor;
  final bool railVisible;
  final bool railDot;

  /// The right-hand secondary label ("45 分") that sits under the clock in
  /// the prototype's wider gutter.
  final String? trailingLabel;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    // `.tl-row`: 62px clock, 9px gap, 16px rail, 9px gap, block; 3px vertical
    // padding around the row. The block starts 96px into the column.
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: timeColumn,
            child: Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    timeLabel,
                    maxLines: 1,
                    softWrap: false,
                    style: _t(
                      11.5,
                      FontWeight.w400,
                      timeColor ?? ds.ink3,
                      height: 1.3,
                      tabular: true,
                    ),
                  ),
                  if (durationLabel != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      durationLabel!,
                      maxLines: 1,
                      softWrap: false,
                      style: _t(10.5, FontWeight.w400, ds.faint, height: 1.3),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(width: 9),
          SizedBox(
            width: 16,
            child: railVisible
                ? Padding(
                    padding: const EdgeInsets.only(top: 15),
                    child: Center(
                      child: railDot
                          ? R9Dot(color: railColor ?? ds.faint, size: 7)
                          : const SizedBox(width: 7, height: 7),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
          const SizedBox(width: 9),
          Expanded(child: child),
        ],
      ),
    );
  }
}

/// A deadline on the timeline: a warn (or danger) hairline through the rail,
/// an 8px square marker, the clock, and the title with its scope note. It has
/// no block, because a deadline is a constraint on the day, not a span in it.
///
/// Tapping it opens the task; the row is the target, not a checkbox.
class A2DueRow extends StatelessWidget {
  const A2DueRow({
    super.key,
    required this.timeLabel,
    required this.title,
    required this.scopeLabel,
    this.accent,
    this.onTap,
    this.timeColumn = kA2TimeColumn,
    this.trailing,
  });

  final String timeLabel;
  final String title;
  final String scopeLabel;
  final Color? accent;
  final VoidCallback? onTap;
  final double timeColumn;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tone = accent ?? ds.warn;
    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: timeColumn,
            child: Text(
              timeLabel,
              textAlign: TextAlign.right,
              maxLines: 1,
              softWrap: false,
              style: _t(
                11.5,
                FontWeight.w600,
                tone,
                height: 1.3,
                tabular: true,
              ),
            ),
          ),
          const SizedBox(width: 9),
          SizedBox(
            width: 16,
            child: SizedBox(
              height: 18,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    child: Center(
                      child: Container(
                        width: 1,
                        color: tone.withValues(alpha: 0.5),
                      ),
                    ),
                  ),
                  Container(width: 8, height: 8, color: tone),
                ],
              ),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(right: 10),
              child: Row(
                children: [
                  // The title yields first; the scope note yields after it.
                  // Neither may claim its intrinsic width, or the 26-word
                  // English scope text pushes the trailing state off the row
                  // on a phone. Once both have given way, the row clips.
                  Flexible(
                    child: Text(
                      title,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                      style: _t(12, FontWeight.w600, tone, height: 1.35),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      scopeLabel,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                      style: _t(10.5, FontWeight.w400, ds.faint, height: 1.3),
                    ),
                  ),
                  if (trailing != null) ...[
                    const SizedBox(width: 8),
                    trailing!,
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
    if (onTap == null) return row;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: row,
      ),
    );
  }
}

/// The calendar create key: 48 square, 8 radius, filled, bottom-right.
class A2Fab extends StatelessWidget {
  const A2Fab({super.key, required this.onPressed, required this.tooltip});

  final VoidCallback onPressed;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Positioned(
      right: 16,
      bottom: 72,
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: ds.primary,
          borderRadius: BorderRadius.circular(8),
          elevation: 0,
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              width: 48,
              height: 48,
              child: Icon(CupertinoIcons.plus, size: 20, color: ds.onPrimary),
            ),
          ),
        ),
      ),
    );
  }
}

/// R9.1 §6.1 — the one creation entry the three workspaces share.
///
/// On a window it is the prototype's 680px centred bar: a 42px paper row, a
/// muted plus, the placeholder, and the `N` key hint on the right. On a phone
/// it is a 46px row inset 12px, above the dock, with no key hint. Tapping
/// anywhere opens the unified composer, which owns the kind switch and every
/// field; accepting text here would be a second, poorer draft — exactly the
/// "quick form loses fields" failure the spec forbids.
class A2ComposerBar extends StatelessWidget {
  const A2ComposerBar({
    super.key,
    required this.placeholder,
    required this.onTap,
    this.trailing = const <Widget>[],
    this.hasDraft = false,
    this.draftPlaceholder,
    this.desktop,
  });

  final String placeholder;
  final VoidCallback onTap;

  /// Right-hand affordances (kind chips, shortcuts). They sit outside the tap
  /// target so a chip never triggers the composer's default kind by accident.
  final List<Widget> trailing;

  /// A live session draft: the bar then says so with a dot instead of the key
  /// hint, so "继续未完成的草稿" is a fact the page can state (§6.7).
  final bool hasDraft;

  /// Overrides the desktop placeholder when a draft exists.
  final String? draftPlaceholder;

  /// Null follows the breakpoint; callers that know the platform pass it so a
  /// test's 390-wide surface draws the phone bar rather than the window one.
  final bool? desktop;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final wide =
        desktop ?? MediaQuery.sizeOf(context).width >= R9Size.desktopBreakpoint;
    final label = hasDraft ? (draftPlaceholder ?? placeholder) : placeholder;
    final body = Material(
      color: ds.surface,
      borderRadius: BorderRadius.circular(R9Size.r5),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(R9Size.r5),
        mouseCursor: SystemMouseCursors.click,
        splashFactory: NoSplash.splashFactory,
        overlayColor: WidgetStatePropertyAll(ds.free.withValues(alpha: 0.7)),
        child: Container(
          height: wide ? R9Size.composerBarHeight : 46,
          padding: EdgeInsets.fromLTRB(wide ? 12 : 11, 0, 10, 0),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(R9Size.r5),
            border: Border.all(color: ds.line),
          ),
          child: Row(
            children: [
              Icon(CupertinoIcons.plus, size: wide ? 13 : 14, color: ds.ink3),
              SizedBox(width: wide ? 9 : 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _t(
                    wide ? 13 : 13.5,
                    FontWeight.w400,
                    ds.ink3,
                    height: 1.45,
                  ),
                ),
              ),
              if (trailing.isNotEmpty) ...[
                const SizedBox(width: 8),
                ...trailing,
              ],
              if (hasDraft && trailing.isEmpty)
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: ds.primary,
                    shape: BoxShape.circle,
                  ),
                )
              else if (wide && !hasDraft && trailing.isEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: ds.line),
                    borderRadius: BorderRadius.circular(R9Size.r1),
                  ),
                  child: Text(
                    'N',
                    style: _t(9.5, FontWeight.w400, ds.faint, height: 1.45),
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    if (!wide) {
      return Container(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
        color: ds.bg,
        child: body,
      );
    }
    return Container(
      color: ds.bg,
      padding: const EdgeInsets.fromLTRB(26, 6, 26, 16),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: R9Size.composerWidth),
          child: SizedBox(width: double.infinity, child: body),
        ),
      ),
    );
  }
}
