import 'package:flutter/material.dart';

/// R9.1 type roles, measured from the prototype's effective CSS.
///
/// The prototype does not use one four-step ramp: a page date is 31, a detail
/// title 24, a section head 16, a list title 14.5 on a window and 15–16 on a
/// phone, body 13–13.5, meta 11–11.5, a group caption 10.5. Roles, not a
/// multiplier. Weights stay at 400 / 500 / 600 — 700 reads as marketing inside
/// an app.
///
/// Sizes are logical pixels. The prototype's CSS px map almost 1:1 onto them;
/// what must not be copied mechanically are line heights, because Flutter's
/// text metrics and the browser's differ. Heights here are chosen so a CJK
/// line box clears the prototype's visual rhythm, not so the numbers match.
abstract final class R9Type {
  /// The same fallback chain the rest of the app carries. A button's
  /// `ButtonStyle.textStyle` replaces rather than merges the inherited style,
  /// so every role has to name the chain itself or CJK can render as boxes.
  static const List<String> fallback = [
    'Segoe UI',
    'SF Pro Text',
    'PingFang SC',
    'Hiragino Sans GB',
    'Microsoft YaHei',
    'Noto Sans SC',
  ];

  /// Today/Todo/Calendar page date: 31 / 600, 1.15, letter-spacing -0.01em.
  static const TextStyle pageDate = TextStyle(
    fontSize: 31,
    fontWeight: FontWeight.w600,
    height: 1.15,
    letterSpacing: -0.31,
    fontFamilyFallback: fallback,
  );

  /// The weekday beside the date, and the header's secondary line: 13 / 400.
  static const TextStyle pageContext = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    height: 1.45,
    fontFamilyFallback: fallback,
  );

  /// The right side of a page head ("21:48 · 5 项今天截止 · 6 项逾期"): 11.5.
  static const TextStyle headMeta = TextStyle(
    fontSize: 11.5,
    fontWeight: FontWeight.w400,
    height: 1.45,
    fontFamilyFallback: fallback,
  );

  /// Detail title and now-card title: 24 / 600 on desktop, 20 mobile.
  static const TextStyle detailTitle = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w600,
    height: 1.3,
    fontFamilyFallback: fallback,
  );

  /// A sheet or modal's own title: 17 / 600.
  static const TextStyle sheetTitle = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w600,
    height: 1.35,
    fontFamilyFallback: fallback,
  );

  /// Section head and calendar strip title: 16 / 600.
  static const TextStyle sectionTitle = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.3,
    fontFamilyFallback: fallback,
  );

  /// Group caption ("今天截止", "已逾期") and the list's small caps zone head:
  /// 11.5 / 600. The prototype tracks this 0.12em only when it is uppercase;
  /// CJK keeps 0.3 so the four characters do not read as one block.
  static const TextStyle groupLabel = TextStyle(
    fontSize: 11.5,
    fontWeight: FontWeight.w600,
    height: 1.25,
    letterSpacing: 0.3,
    fontFamilyFallback: fallback,
  );

  /// Desktop list title: 14.5 / 500.
  static const TextStyle rowTitle = TextStyle(
    fontSize: 14.5,
    fontWeight: FontWeight.w500,
    height: 1.4,
    fontFamilyFallback: fallback,
  );

  /// Phone list title: 15 / 500. The phone carries the same density on a
  /// smaller measure, so its title gains half a point rather than losing it.
  static const TextStyle rowTitleMobile = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w500,
    height: 1.4,
    fontFamilyFallback: fallback,
  );

  /// Event block title: 14 / 600; plan block 13.5 / 600.
  static const TextStyle blockTitle = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.32,
    fontFamilyFallback: fallback,
  );

  static const TextStyle planTitle = TextStyle(
    fontSize: 13.5,
    fontWeight: FontWeight.w600,
    height: 1.35,
    fontFamilyFallback: fallback,
  );

  /// Row metadata: 11.5.
  static const TextStyle meta = TextStyle(
    fontSize: 11.5,
    fontWeight: FontWeight.w400,
    height: 1.45,
    fontFamilyFallback: fallback,
  );

  /// Block metadata: 11.5, and the due line's scope note: 10.5.
  static const TextStyle blockMeta = TextStyle(
    fontSize: 11.5,
    fontWeight: FontWeight.w400,
    height: 1.4,
    fontFamilyFallback: fallback,
  );

  static const TextStyle micro = TextStyle(
    fontSize: 10.5,
    fontWeight: FontWeight.w400,
    height: 1.4,
    fontFamilyFallback: fallback,
  );

  /// Time gutter: 11.5, tabular.
  static const TextStyle gutter = TextStyle(
    fontSize: 11.5,
    fontWeight: FontWeight.w400,
    height: 1.3,
    fontFeatures: [FontFeature.tabularFigures()],
    fontFamilyFallback: fallback,
  );

  /// Body copy in a form or note: 13 / 400 over 1.5.
  static const TextStyle body = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    height: 1.5,
    fontFamilyFallback: fallback,
  );

  /// The composer's own input: 15 / 500 (desktop draft), 16 / 500 (sheet).
  static const TextStyle composerInput = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w500,
    height: 1.35,
    fontFamilyFallback: fallback,
  );

  /// Field label inside a sheet: 12.5 muted; value 13.
  static const TextStyle fieldLabel = TextStyle(
    fontSize: 12.5,
    fontWeight: FontWeight.w400,
    height: 1.4,
    fontFamilyFallback: fallback,
  );

  static const TextStyle fieldValue = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    height: 1.4,
    fontFeatures: [FontFeature.tabularFigures()],
    fontFamilyFallback: fallback,
  );

  /// Button label: 12 / 400 for secondary, 12 / 600 for primary.
  static const TextStyle button = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 1.3,
    fontFamilyFallback: fallback,
  );

  static const TextStyle buttonStrong = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    height: 1.3,
    fontFamilyFallback: fallback,
  );

  /// The composer's footer hint and the phone dock's label: 10.5 / 11.
  static const TextStyle hint = TextStyle(
    fontSize: 10.5,
    fontWeight: FontWeight.w400,
    height: 1.4,
    fontFamilyFallback: fallback,
  );

  static const TextStyle dockLabel = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w500,
    height: 1.2,
    fontFamilyFallback: fallback,
  );
}

/// Geometry shared by the rebuilt surfaces. Values are the prototype's, not
/// rounded to a 4/8 grid: the design is denser than the old v030 ramp and a
/// snapped 62 → 64 changes the rhythm of a 900-high window.
abstract final class R9Size {
  static const double desktopBreakpoint = 1000;
  static const double narrowDesktop = 1180;
  static const double wideDesktop = 1440;

  static const double pageHeadHeight = 0; // intrinsic: padding + 31px line
  static const double groupHeadHeight = 36;
  static const double groupHeadHeightMobile = 38;
  static const double rowMinHeight = 62;
  static const double rowMinHeightMobile = 58;
  static const double checkSize = 19;
  static const double checkHit = 44;
  static const double timeGutter = 62;
  static const double blockRadius = 8;
  static const double composerWidth = 680;
  static const double composerBarHeight = 42;
  static const double dockHeight = 64;

  static const double r1 = 3;
  static const double r2 = 5;
  static const double r3 = 6;
  static const double r4 = 7;
  static const double r5 = 8;
  static const double r6 = 10;
  static const double r7 = 18;
}

/// A one-pixel dashed border, used by the plan block and the "still unplanned"
/// doorway. A plan block must read as provisional without relying on colour:
/// its fill is paper and its edge is broken.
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
    final paint = color ?? Theme.of(context).colorScheme.outline;
    // Paint on the foreground and inset the child by the stroke: a background
    // painter behind an opaque child fill loses its inner half, which is why
    // the plan block's dashed edge kept disappearing under the paper fill.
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
    // Trace the rounded rectangle once, then dash along its path. Skipping the
    // two arcs would break the corners of a 48-high block that is all corner.
    final path = Path()..addRRect(rect);
    final metrics = path.computeMetrics();
    for (final metric in metrics) {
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

/// A circle of a calendar's own colour with the paper surface knocked out
/// behind it, so it can sit on any block fill without a halo.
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
