import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// R9.1 design tokens, measured from the frozen HTML prototype's effective CSS.
///
/// The prototype is the specification: hierarchy is role-based (page date 31,
/// detail title 24, section head 16, list title 14.5/15, body 13–13.5, meta
/// 11.5, caption 10.5), not a four-step multiplier. Weights stop at 600.
abstract final class R9Type {
  static const List<String> fallback = [
    'SF Pro Text',
    'PingFang SC',
    'Hiragino Sans GB',
    'Microsoft YaHei',
    'Noto Sans SC',
    'Segoe UI',
  ];

  static const TextStyle pageDate = TextStyle(
    fontSize: 31,
    fontWeight: FontWeight.w600,
    height: 1.15,
    letterSpacing: -0.31,
    fontFamilyFallback: fallback,
  );

  static const TextStyle pageContext = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    height: 1.45,
    fontFamilyFallback: fallback,
  );

  static const TextStyle headMeta = TextStyle(
    fontSize: 11.5,
    fontWeight: FontWeight.w400,
    height: 1.45,
    fontFeatures: [FontFeature.tabularFigures()],
    fontFamilyFallback: fallback,
  );

  static const TextStyle detailTitle = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w600,
    height: 1.3,
    fontFamilyFallback: fallback,
  );

  static const TextStyle detailTitleMobile = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    height: 1.3,
    fontFamilyFallback: fallback,
  );

  static const TextStyle sheetTitle = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w600,
    height: 1.35,
    fontFamilyFallback: fallback,
  );

  static const TextStyle sectionTitle = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.3,
    fontFamilyFallback: fallback,
  );

  static const TextStyle groupLabel = TextStyle(
    fontSize: 11.5,
    fontWeight: FontWeight.w600,
    height: 1.25,
    letterSpacing: 0.3,
    fontFamilyFallback: fallback,
  );

  static const TextStyle rowTitle = TextStyle(
    fontSize: 14.5,
    fontWeight: FontWeight.w500,
    height: 1.4,
    fontFamilyFallback: fallback,
  );

  static const TextStyle rowTitleMobile = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w500,
    height: 1.4,
    fontFamilyFallback: fallback,
  );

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

  static const TextStyle meta = TextStyle(
    fontSize: 11.5,
    fontWeight: FontWeight.w400,
    height: 1.45,
    fontFamilyFallback: fallback,
  );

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

  static const TextStyle gutter = TextStyle(
    fontSize: 11.5,
    fontWeight: FontWeight.w400,
    height: 1.3,
    fontFeatures: [FontFeature.tabularFigures()],
    fontFamilyFallback: fallback,
  );

  static const TextStyle body = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    height: 1.5,
    fontFamilyFallback: fallback,
  );

  static const TextStyle composerInput = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w500,
    height: 1.35,
    fontFamilyFallback: fallback,
  );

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

abstract final class R9Size {
  static const double desktopBreakpoint = 1000;
  static const double narrowDesktop = 1180;
  static const double wideDesktop = 1440;

  static const double topBarHeight = 54;
  static const double rowMinHeight = 62;
  static const double rowMinHeightMobile = 58;
  static const double checkSize = 19;
  static const double checkHit = 44;
  static const double timeGutter = 62;
  static const double blockRadius = 8;
  static const double composerWidth = 680;
  static const double composerBarHeight = 42;
  static const double dockHeight = 64;
  static const double detailPaneWidth = 400;
  static const double detailPaneWide = 420;
  static const double pageGutter = 30;
  static const double pageGutterMobile = 20;

  static const double r1 = 3;
  static const double r2 = 5;
  static const double r3 = 6;
  static const double r4 = 7;
  static const double r5 = 8;
  static const double r6 = 10;
  static const double r7 = 18;
}

abstract final class R9Motion {
  static const Duration fast = Duration(milliseconds: 140);
  static const Duration base = Duration(milliseconds: 200);
  static const Duration slow = Duration(milliseconds: 300);
  static const Curve enter = Curves.easeOutCubic;
  static const Curve exit = Curves.easeInCubic;
}

extension R9Context on BuildContext {
  /// The Direction C token set installed by the R9 theme.
  DsColors get r9 => Theme.of(this).extension<DsColors>() ?? DsColors.light;

  bool get r9Desktop =>
      MediaQuery.sizeOf(this).width >= R9Size.desktopBreakpoint;

  /// Desktop chrome below the narrow-desktop breakpoint: the Today header steps
  /// its date down to 26px and drops the clock there (prototype `@media
  /// (max-width:1180px)`).
  bool get r9NarrowDesktop {
    final width = MediaQuery.sizeOf(this).width;
    return width >= R9Size.desktopBreakpoint && width < R9Size.narrowDesktop;
  }

  /// The prototype's `xwide` band (≥1440): the only width where the detail
  /// pane can sit beside the calendar while the planning rail stays open.
  bool get r9XWideDesktop =>
      MediaQuery.sizeOf(this).width >= R9Size.wideDesktop;

  bool get r9Dark => Theme.of(this).brightness == Brightness.dark;
}

/// Prototype vocabulary on top of the existing Direction C token set: the CSS
/// calls these `--muted` and `--ok`, while `DsColors` names the same values
/// `ink3` and `success`.
extension R9DsColors on DsColors {
  Color get muted => ink3;
  Color get ok => success;
  Color get accent => primary;
}

/// One glyph per product concept.
///
/// The same concept must wear the same symbol everywhere: a calendar for an
/// event, a clock for a planned block, an alarm for a deadline. Using a
/// checkbox for "plan" read as "complete", and a clock for "deadline" read as
/// "time of day", so the detail pane, composer, calendar toolbar and rows all
/// disagreed about what the user was looking at.
abstract final class R9Icons {
  /// 日程 — a calendar entry.
  static const event = Icons.event_outlined;

  /// 待办 — a to-do record itself.
  static const todo = Icons.checklist;

  /// 计划执行 — a time block reserved to work on a to-do.
  static const plan = Icons.schedule;

  /// 截止时间 — the instant a to-do must be done by.
  static const deadline = Icons.alarm;

  /// 提醒 — a notification before the deadline.
  static const reminder = Icons.notifications_none;

  /// 优先级 — importance, coloured by level.
  static const priority = Icons.flag;

  /// 重复 — a recurring series.
  static const repeat = Icons.repeat;
}

/// The accent a priority level wears. High reads urgent, medium cautionary,
/// low quiet, and none is neutral — one mapping shared by every surface.
Color r9PriorityTone(DsColors colors, int level) => switch (level) {
  3 => colors.danger,
  2 => colors.warn,
  _ => colors.ink3,
};

/// Importance also has a shape, not only a colour: a high-priority item wears
/// the filled flag, medium/low the outline. That keeps "important" legible
/// beside the clock/red treatment that means "overdue" and keeps the two from
/// being read as the same signal.
IconData r9PriorityIcon(int level) =>
    level >= 3 ? Icons.flag : Icons.outlined_flag;
