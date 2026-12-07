import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../l10n/r9_strings.dart';
import 'tokens.dart';

/// The prototype's visual primitives (button, chip, segmented control, switch,
/// field, check, badge, dashed box). They are deliberately small and flat:
/// paper fills, hairline borders, 6–8px radii, one accent.
class R9Shadows {
  static const List<BoxShadow> one = [
    BoxShadow(color: Color(0x12191A17), blurRadius: 8, offset: Offset(0, 2)),
  ];

  static List<BoxShadow> two(BuildContext context) => [
    BoxShadow(
      color: context.r9Dark ? const Color(0x9E000000) : const Color(0x38191A17),
      blurRadius: 48,
      spreadRadius: -22,
      offset: const Offset(0, 18),
    ),
  ];
}

class R9Icon extends StatelessWidget {
  const R9Icon(this.icon, {super.key, this.size = 14, this.color});

  final IconData icon;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) =>
      Icon(icon, size: size, color: color ?? context.r9.muted, shadows: null);
}

class R9IconButton extends StatelessWidget {
  const R9IconButton({
    super.key,
    required this.icon,
    this.onPressed,
    this.size = 32,
    this.iconSize = 16,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final double size;
  final double iconSize;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    final button = SizedBox(
      width: size,
      height: size,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(R9Size.r3),
        child: InkWell(
          borderRadius: BorderRadius.circular(R9Size.r3),
          hoverColor: ds.surface2,
          onTap: onPressed,
          child: Icon(icon, size: iconSize, color: ds.muted),
        ),
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip!, child: button);
  }
}

enum R9ButtonVariant { standard, primary, accent, ghost, danger }

/// `base.css .section-h button`: a section action is a bare text link —
/// 11.5px, muted, no border, no fill — not a small bordered button. The
/// prototype uses these for 编辑 / 新增 / ＋添加 / + 安排时间.
class R9TextAction extends StatelessWidget {
  const R9TextAction({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    final color = onPressed == null ? ds.faint : ds.muted;
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        minimumSize: const Size(0, 28),
        padding: const EdgeInsets.symmetric(horizontal: 2),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        foregroundColor: ds.ink,
        overlayColor: ds.surface2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 11, color: color),
            const SizedBox(width: 3),
          ],
          Text(
            label,
            style: R9Type.meta.copyWith(fontSize: 11.5, color: color),
          ),
        ],
      ),
    );
  }
}

class R9Button extends StatelessWidget {
  const R9Button({
    super.key,
    required this.label,
    this.onPressed,
    this.variant = R9ButtonVariant.standard,
    this.small = false,
    this.icon,
    this.stretch = false,
    this.large = false,
    this.tall = false,
    this.height,
  });

  final String label;
  final VoidCallback? onPressed;
  final R9ButtonVariant variant;
  final bool small;
  final IconData? icon;

  /// base.css `.form-acts .btn`: the action row's buttons are flex:1 and the
  /// label is centred, so a pair fills the form's width evenly.
  final bool stretch;

  /// `.form-acts .btn` is 36px tall, a step above the 32px standalone button.
  final bool large;

  /// `.m-cdraft .cd-foot .btn`: the phone sheet lifts its actions to 40px.
  final bool tall;

  /// An explicit height, for the one surface that steps outside the scale:
  /// the phone detail footer's `.m-scroll>.dp-foot .btn` is 44px.
  final double? height;

  double get _height =>
      height ?? (tall ? 40 : (small ? 28 : (large ? 36 : 32)));

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    final (bg, fg, border) = switch (variant) {
      R9ButtonVariant.standard => (ds.surface, ds.ink2, ds.line),
      R9ButtonVariant.primary => (ds.ink, ds.bg, ds.ink),
      R9ButtonVariant.accent => (ds.primary, ds.onPrimary, ds.primary),
      R9ButtonVariant.ghost => (
        Colors.transparent,
        ds.muted,
        Colors.transparent,
      ),
      R9ButtonVariant.danger => (ds.dangerSoft, ds.danger, ds.dangerSoft),
    };
    final disabled = onPressed == null;
    // `.btn.sm{font-size:11.5px}`; the phone sheet keeps the 12px label on its
    // taller 40px action.
    final labelStyle =
        (variant == R9ButtonVariant.primary || variant == R9ButtonVariant.accent
                ? R9Type.buttonStrong
                : R9Type.button)
            .copyWith(
              fontSize: small ? 11.5 : null,
              color: disabled ? fg.withValues(alpha: 0.6) : fg,
            );
    return SizedBox(
      height: _height,
      width: stretch ? double.infinity : null,
      child: Material(
        color: disabled ? bg.withValues(alpha: 0.45) : bg,
        borderRadius: BorderRadius.circular(R9Size.r4),
        child: InkWell(
          borderRadius: BorderRadius.circular(R9Size.r4),
          hoverColor: variant == R9ButtonVariant.ghost
              ? ds.surface2
              : ds.ink.withValues(alpha: 0.05),
          onTap: onPressed,
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: small ? 9 : 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(R9Size.r4),
              border: Border.all(color: border),
            ),
            child: Row(
              mainAxisSize: stretch ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: stretch
                  ? MainAxisAlignment.center
                  : MainAxisAlignment.start,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: small ? 12 : 13, color: fg),
                  const SizedBox(width: 5),
                ],
                Text(label, style: labelStyle),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class R9Chip extends StatelessWidget {
  const R9Chip({
    super.key,
    required this.label,
    this.onTap,
    this.onRemove,
    this.selected = false,
    this.soft = false,
    this.tone,
    this.icon,
    this.leading,
    this.large = false,
  });

  final String label;
  final VoidCallback? onTap;
  final VoidCallback? onRemove;
  final bool selected;
  final bool soft;
  final R9ChipTone? tone;
  final IconData? icon;
  final Widget? leading;

  /// `base.css .m-scroll .chip`: phone detail pages lift chips to 32px with a
  /// 12px label and a 24px remove target.
  final bool large;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    final (bg, fg, border) = switch (tone) {
      R9ChipTone.warn => (ds.warnSoft, ds.warn, Colors.transparent),
      R9ChipTone.danger => (ds.dangerSoft, ds.danger, Colors.transparent),
      null when selected => (ds.ink, ds.bg, ds.ink),
      null when soft => (ds.surface2, ds.ink2, ds.surface2),
      _ => (ds.surface, ds.ink2, ds.line),
    };
    final content = Container(
      height: large ? 32 : 25,
      padding: EdgeInsets.symmetric(horizontal: large ? 10 : 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(R9Size.r2),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 4)],
          if (icon != null) ...[
            Icon(icon, size: large ? 12 : 11, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: R9Type.micro.copyWith(color: fg, fontSize: large ? 12 : 11),
          ),
          if (onRemove != null) ...[
            const SizedBox(width: 2),
            GestureDetector(
              onTap: onRemove,
              // `.chip .x` is an 18px target; the phone lifts it to 24px.
              child: SizedBox(
                width: large ? 24 : 18,
                height: large ? 24 : 18,
                child: Icon(
                  Icons.close,
                  size: large ? 13 : 12,
                  color: ds.faint,
                ),
              ),
            ),
          ],
        ],
      ),
    );
    if (onTap == null) return content;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(onTap: onTap, child: content),
    );
  }
}

enum R9ChipTone { warn, danger }

class R9SegmentedOption<T> {
  const R9SegmentedOption(this.value, this.label, {this.tone});

  final T value;
  final String label;

  /// The accent a segment wears when it is selected. Priority uses it so the
  /// level reads at a glance instead of being one more grey word: high is
  /// red, medium amber, low quiet. Null keeps the neutral ink treatment.
  final Color Function(DsColors colors)? tone;
}

class R9Segmented<T> extends StatelessWidget {
  const R9Segmented({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    this.large = false,
    this.expanded = false,
    this.mini = false,
    this.inline = false,
    this.disabled = false,
  });

  final List<R9SegmentedOption<T>> options;
  final T value;
  final ValueChanged<T> onChanged;
  final bool large;

  /// `base.css .prio button[disabled]` / detail.js `scopeThis`: a segment that
  /// belongs to the whole series cannot be changed from one occurrence.
  final bool disabled;

  /// Fills the available width with equal segments. The prototype's phone
  /// tab rows (`.m-filters .m-tabs`, `.m-calbar .m-tabs`) do this.
  final bool expanded;

  /// `base.css .seg-mini`: the composer's "more" row. 24px segments at 11px,
  /// 4px radius, 2px track padding, and no shadow on the thumb.
  final bool mini;

  /// `base.css .prio-inline`: the detail pane's priority row. A 2px track
  /// pad, 26px segments and 10px horizontal padding so four levels fit
  /// inline at the right edge of a `.field` row.
  final bool inline;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return Container(
      padding: EdgeInsets.all(mini || inline ? 2 : 3),
      decoration: BoxDecoration(
        color: ds.surface3,
        borderRadius: BorderRadius.circular(mini ? R9Size.r3 : R9Size.r5),
      ),
      child: Row(
        mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
        children: [
          for (final option in options)
            if (expanded)
              Expanded(
                child: _Segment(
                  label: option.label,
                  selected: option.value == value,
                  tone: option.tone,
                  large: large,
                  mini: mini,
                  inline: inline,
                  disabled: disabled,
                  onTap: () => onChanged(option.value),
                ),
              )
            else
              _Segment(
                label: option.label,
                selected: option.value == value,
                tone: option.tone,
                large: large,
                mini: mini,
                inline: inline,
                disabled: disabled,
                onTap: () => onChanged(option.value),
              ),
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.selected,
    required this.large,
    this.tone,
    this.mini = false,
    this.inline = false,
    this.disabled = false,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool large;
  final Color Function(DsColors colors)? tone;
  final bool mini;
  final bool inline;
  final bool disabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    final accent = tone?.call(ds);
    return GestureDetector(
      onTap: disabled ? null : onTap,
      child: AnimatedContainer(
        duration: R9Motion.fast,
        curve: R9Motion.enter,
        height: inline ? 26 : (mini ? 24 : (large ? 31 : 27)),
        padding: EdgeInsets.symmetric(
          horizontal: inline ? 10 : (mini ? 8 : (large ? 13 : 11)),
        ),
        decoration: BoxDecoration(
          color: selected ? ds.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(mini ? 4 : R9Size.r3),
          boxShadow: selected && !mini ? R9Shadows.one : null,
        ),
        alignment: Alignment.center,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (accent != null && selected) ...[
              Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(
                  color: disabled ? ds.faint : accent,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: (mini ? R9Type.micro : R9Type.button).copyWith(
                fontSize: mini || inline ? 11 : null,
                color: disabled
                    ? ds.faint
                    : (selected ? (accent ?? ds.ink) : ds.muted),
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class R9Switch extends StatelessWidget {
  const R9Switch({super.key, required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onChanged(!value),
      // The visual track stays compact (38×22), but the touch target is the
      // phone minimum 44×44. Rows that already flip on a whole-row tap keep
      // doing so; this only makes standalone switches reachable.
      child: SizedBox(
        width: 44,
        height: 44,
        child: Center(
          child: AnimatedContainer(
            duration: R9Motion.fast,
            curve: R9Motion.enter,
            // base.css `button.sw`: 38×22 track, 18px knob, accent when on. The
            // prototype's every real toggle is a <button class="sw">, so it takes
            // the accent fill — the ink variant only styled the 6px meta dot.
            width: 38,
            height: 22,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: value ? ds.primary : ds.surface3,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: value ? ds.primary : ds.line),
            ),
            child: AnimatedAlign(
              duration: R9Motion.fast,
              curve: R9Motion.enter,
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  color: value ? ds.onPrimary : ds.surface,
                  shape: BoxShape.circle,
                  boxShadow: R9Shadows.one,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class R9Check extends StatelessWidget {
  const R9Check({
    super.key,
    required this.done,
    required this.onTap,
    this.semanticLabel,
  });

  final bool done;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return Semantics(
      button: true,
      label: semanticLabel,
      child: SizedBox(
        width: 44,
        height: 44,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Center(
            child: AnimatedContainer(
              duration: R9Motion.fast,
              curve: R9Motion.enter,
              width: R9Size.checkSize,
              height: R9Size.checkSize,
              decoration: BoxDecoration(
                color: done ? ds.ink : ds.surface,
                shape: BoxShape.circle,
                border: Border.all(color: done ? ds.ink : ds.line, width: 1.5),
              ),
              child: done ? Icon(Icons.check, size: 11, color: ds.bg) : null,
            ),
          ),
        ),
      ),
    );
  }
}

class R9Field extends StatelessWidget {
  const R9Field({
    super.key,
    required this.label,
    required this.value,
    this.onTap,
    this.icon,
    this.valueColor,
    this.trailing,
    this.mutedValue = false,
    this.overview = false,
    this.minHeight,
    this.valueTag,
    this.valueTagColor,
  });

  final String label;
  final String value;
  final VoidCallback? onTap;
  final IconData? icon;
  final Color? valueColor;
  final Widget? trailing;
  final bool mutedValue;

  /// `detail.js dueLine`'s trailing `.tagtext`: `本次派生` (muted) or `已逾期`
  /// (red) sits 6px after the value, outside the ellipsised text.
  final String? valueTag;
  final Color? valueTagColor;

  /// settings.js `.ovw-row` anatomy: a 76px key column, then a left-aligned
  /// value that takes the slack, then the chevron at the far right. The
  /// default `.field` anatomy right-aligns the value instead.
  final bool overview;

  /// `.field{min-height:48px}` by default; `.m-scroll>.dp-body .field` lifts
  /// the phone detail rows to 52px. Callers that need the phone height pass
  /// it explicitly so settings cards keep their own rhythm.
  final double? minHeight;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    final rowHeight = minHeight ?? 48.0;
    if (overview) {
      final row = SizedBox(
        height: 44,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              SizedBox(
                width: 76,
                child: Text(
                  label,
                  style: R9Type.micro.copyWith(fontSize: 11.5, color: ds.muted),
                ),
              ),
              Expanded(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: R9Type.fieldValue.copyWith(
                    color: valueColor ?? (mutedValue ? ds.faint : ds.ink2),
                  ),
                ),
              ),
              if (trailing != null) trailing!,
              if (icon != null) Icon(icon, size: 12, color: ds.faint),
            ],
          ),
        ),
      );
      if (onTap == null) return row;
      return InkWell(onTap: onTap, child: row);
    }
    final row = Container(
      constraints: BoxConstraints(minHeight: rowHeight),
      padding: const EdgeInsets.symmetric(horizontal: 2),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: ds.lineSoft)),
      ),
      child: Row(
        children: [
          // `.field .fk`: the subject glyph leads the key (`I('calendar', 12)
          // 截止`), 6px before the label — not after it.
          if (icon != null && icon != Icons.chevron_right) ...[
            Icon(icon, size: 12, color: ds.faint),
            const SizedBox(width: 6),
          ],
          Text(label, style: R9Type.fieldLabel.copyWith(color: ds.muted)),
          // `.field` is space-between with `.fv` right-aligned and shrinking:
          // the value must be the only flexible child, or a trailing button
          // (AI 配置与审核 · 打开) drifts to the middle of the row.
          const SizedBox(width: 14),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Flexible(
                  child: Text(
                    value,
                    textAlign: TextAlign.right,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: R9Type.fieldValue.copyWith(
                      color: valueColor ?? (mutedValue ? ds.faint : ds.ink2),
                    ),
                  ),
                ),
                if (valueTag != null) ...[
                  const SizedBox(width: 6),
                  Text(
                    valueTag!,
                    style: R9Type.micro.copyWith(
                      fontSize: 10,
                      color: valueTagColor ?? ds.muted,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 6), trailing!],
          if (icon == Icons.chevron_right) ...[
            const SizedBox(width: 5),
            Icon(icon, size: 12, color: ds.faint),
          ],
        ],
      ),
    );
    if (onTap == null) return row;
    return InkWell(onTap: onTap, child: row);
  }
}

class R9Badge extends StatelessWidget {
  const R9Badge(this.label, {super.key, this.tone});

  final String label;
  final R9BadgeTone? tone;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    final (bg, fg, border) = switch (tone) {
      R9BadgeTone.due => (ds.warnSoft, ds.warn, Colors.transparent),
      R9BadgeTone.plan => (ds.surface, ds.ink2, ds.line),
      R9BadgeTone.series => (Colors.transparent, ds.faint, ds.line),
      null => (ds.surface3, ds.ink2, Colors.transparent),
    };
    return Container(
      height: 17,
      padding: const EdgeInsets.symmetric(horizontal: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(R9Size.r1),
        border: Border.all(color: border),
      ),
      alignment: Alignment.center,
      child: Text(
        label,
        style: R9Type.micro.copyWith(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: fg,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

enum R9BadgeTone { due, plan, series }

class R9Dot extends StatelessWidget {
  const R9Dot({super.key, required this.color, this.size = 7});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

/// A one-pixel dashed rounded border, used for provisional plan blocks and the
/// "unplanned" doorway. The fill stays paper; the broken edge carries meaning.
class R9DashedBorder extends StatelessWidget {
  const R9DashedBorder({
    super.key,
    required this.child,
    this.color,
    this.radius = 6,
    this.dash = 4,
    this.gap = 3,
    this.stroke = 1,
  });

  final Widget child;
  final Color? color;
  final double radius;
  final double dash;
  final double gap;
  final double stroke;

  @override
  Widget build(BuildContext context) {
    final paint = color ?? context.r9.line;
    return CustomPaint(
      foregroundPainter: _DashedPainter(
        color: paint,
        radius: radius,
        dash: dash,
        gap: gap,
        stroke: stroke,
      ),
      child: Padding(padding: EdgeInsets.all(stroke), child: child),
    );
  }
}

class _DashedPainter extends CustomPainter {
  const _DashedPainter({
    required this.color,
    required this.radius,
    required this.dash,
    required this.gap,
    required this.stroke,
  });

  final Color color;
  final double radius;
  final double dash;
  final double gap;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    final rect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rect);
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = (distance + dash).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance = end + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedPainter old) =>
      old.color != color ||
      old.radius != radius ||
      old.dash != dash ||
      old.gap != gap ||
      old.stroke != stroke;
}

class R9GroupHeader extends StatelessWidget {
  const R9GroupHeader({
    super.key,
    required this.label,
    required this.count,
    required this.open,
    required this.onTap,
    this.hiddenCount = 0,
    this.trailing,
    this.countAtEnd = false,
    this.divider = false,
    this.chevron = true,
  });

  final String label;
  final int count;
  final bool open;
  final VoidCallback onTap;
  final int hiddenCount;
  final Widget? trailing;

  /// mobile.js `.m-grp` (the Todo page's phone groups) puts the count at the
  /// far right of a 44px hairline row; `.m-h` (Today) keeps it beside the
  /// label. Both forms exist in the prototype, so the caller picks.
  final bool countAtEnd;

  /// The Todo phone groups draw a bottom hairline; Today's `.m-h` does not.
  final bool divider;

  /// mobile.js `.m-h` (Today's phone groups) has no disclosure chevron — the
  /// count and the “还有 N 项” action carry the state. `.m-grp` and the
  /// desktop `.grp` both show one.
  final bool chevron;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    // mobile.js `.m-h`: a 38px row whose “还有 N 项” is an accent action, not a
    // grey footnote; calendar.js/today.js `.grp` keeps the quiet desktop form.
    final compact = !context.r9Desktop;
    final countStyle = R9Type.meta.copyWith(color: ds.muted);
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: BoxConstraints(
          minHeight: compact ? (countAtEnd ? 44 : 38) : 36,
        ),
        padding: EdgeInsets.symmetric(vertical: compact ? 0 : 6),
        decoration: compact && divider
            ? BoxDecoration(
                border: Border(bottom: BorderSide(color: ds.lineSoft)),
              )
            : null,
        child: Row(
          children: [
            if (chevron) ...[
              AnimatedRotation(
                duration: R9Motion.fast,
                turns: open ? 0.25 : 0,
                child: Icon(Icons.chevron_right, size: 12, color: ds.faint),
              ),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: compact
                  ? R9Type.groupLabel.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: ds.ink2,
                    )
                  : R9Type.groupLabel.copyWith(color: ds.ink2),
            ),
            if (!countAtEnd) ...[
              const SizedBox(width: 6),
              Text('$count', style: countStyle),
            ],
            const Spacer(),
            if (countAtEnd) Text('$count', style: countStyle),
            if (!open && hiddenCount > 0)
              Padding(
                padding: EdgeInsets.only(left: countAtEnd ? 8 : 0),
                child: Text(
                  r9s.moreItems(hiddenCount),
                  style: compact
                      ? R9Type.meta.copyWith(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: ds.primary,
                        )
                      : R9Type.micro.copyWith(color: ds.muted),
                ),
              ),
            if (trailing != null) trailing!,
          ],
        ),
      ),
    );
  }
}

class R9SectionHead extends StatelessWidget {
  const R9SectionHead({
    super.key,
    required this.label,
    this.action,
    this.count,
    this.topPadding = 18,
  });

  final String label;
  final Widget? action;

  /// `.section-h .ct`: a right-aligned counter (子任务 `0/1`) that sits next to
  /// the action when both exist.
  final String? count;

  /// `.section` pads 18px above its head; the prototype overrides this to 10
  /// for the 标签 head nested inside 整理.
  final double topPadding;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return LayoutBuilder(
      builder: (context, constraints) {
        return Padding(
          padding: EdgeInsets.only(top: topPadding, bottom: 6),
          child: Row(
            // base.css `.section-h` is `justify-content:space-between`: the
            // label takes the slack and the action hugs its own content at the
            // right edge. Two `Flexible`s would split the row in half and
            // centre the action.
            children: [
              Expanded(
                child: Text(
                  label.toUpperCase(),
                  // The frozen prototype is Chinese and always fits on one
                  // line. English section titles ("Planned execution") are
                  // longer and must wrap inside a narrow detail pane instead
                  // of being truncated to "PLANNED EXECUTI…".
                  maxLines: 2,
                  softWrap: true,
                  overflow: TextOverflow.ellipsis,
                  style: R9Type.groupLabel.copyWith(
                    fontSize: 11,
                    letterSpacing: 1.3,
                    color: ds.muted,
                  ),
                ),
              ),
              if (count != null) ...[
                const SizedBox(width: 8),
                Text(
                  count!,
                  style: R9Type.micro.copyWith(
                    fontSize: 11,
                    color: ds.muted,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
              if (action != null) ...[
                const SizedBox(width: 8),
                // A narrow detail pane must never overflow: the actions scroll
                // sideways instead of painting outside the surface.
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: constraints.maxWidth * 0.62,
                  ),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: action!,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// mobile.js `.m-top`: the phone's pinned page header. A 56px band with an
/// 18px inset, a 21px semibold title, an optional weekday beside it and a row
/// of 44px icon actions on the right. Every phone page (Today, Todo, Me,
/// Calendar) uses this band; the content scrolls beneath it.
class R9MobilePageHeader extends StatelessWidget {
  const R9MobilePageHeader({
    super.key,
    required this.title,
    this.contextLabel,
    this.actions = const [],
  });

  final String title;
  final String? contextLabel;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return Container(
      height: 56,
      padding: const EdgeInsets.only(left: 18, right: 4),
      decoration: BoxDecoration(
        color: ds.bg,
        border: Border(bottom: BorderSide(color: ds.line)),
      ),
      child: Row(
        children: [
          Flexible(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: R9Type.pageDate.copyWith(
                fontSize: 21,
                height: 1.2,
                letterSpacing: 0,
                color: ds.ink,
              ),
            ),
          ),
          const Spacer(),
          // mobile.js `top()`: the weekday sits at the far end of the band,
          // just before the action button — h1 flexes, so the label floats
          // right rather than hugging the date.
          if (contextLabel != null) ...[
            Text(
              contextLabel!,
              style: R9Type.pageContext.copyWith(fontSize: 13, color: ds.muted),
            ),
            const SizedBox(width: 10),
          ],
          ...actions,
        ],
      ),
    );
  }
}

class R9EmptyState extends StatelessWidget {
  const R9EmptyState({
    super.key,
    required this.title,
    required this.body,
    this.action,
    this.compact = false,
  });

  final String title;
  final String body;
  final Widget? action;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: compact ? 20 : 30, horizontal: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: R9Type.sectionTitle.copyWith(color: ds.ink)),
          const SizedBox(height: 7),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Text(
              body,
              style: R9Type.body.copyWith(
                fontSize: 12.5,
                color: ds.muted,
                height: 1.65,
              ),
            ),
          ),
          if (action != null) ...[const SizedBox(height: 12), action!],
        ],
      ),
    );
  }
}

/// Shared surface chrome: the prototype's 10px overlay with a 48px shadow.
class R9Surface extends StatelessWidget {
  const R9Surface({
    super.key,
    required this.child,
    this.radius = R9Size.r6,
    this.padding,
    this.border = true,
    this.elevated = false,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry? padding;
  final bool border;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: ds.surface,
        borderRadius: BorderRadius.circular(radius),
        border: border ? Border.all(color: ds.line) : null,
        boxShadow: elevated ? R9Shadows.two(context) : null,
      ),
      child: child,
    );
  }
}

Future<T?> showR9Sheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool isScrollControlled = true,
  bool desktopDialog = false,
}) {
  final desktop = context.r9Desktop;
  if (desktop && desktopDialog) {
    return showDialog<T>(
      context: context,
      barrierColor: context.r9.scrim,
      builder: (context) => Dialog(
        backgroundColor: context.r9.surface,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(R9Size.r6),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440, maxHeight: 720),
          child: builder(context),
        ),
      ),
    );
  }
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    backgroundColor: context.r9.surface,
    barrierColor: context.r9.scrim,
    constraints: const BoxConstraints(maxWidth: 560),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(R9Size.r7)),
    ),
    builder: builder,
  );
}
