import 'package:flutter/material.dart';
import 'package:mcq_test_app/core/constants/app_colors.dart';

/// Design tokens for MCQ Pro.
///
/// Every radius, gap and shadow in the app should come from here. Before this
/// file existed the UI used 14 different corner radii and two stacked,
/// brand-tinted shadows on every card, which is what made the app read as
/// dated. Pick the nearest token instead of inventing a value.
class AppRadius {
  AppRadius._();

  /// Chips, badges, small inputs.
  static const double sm = 12;

  /// Default: buttons, fields, list rows.
  static const double md = 16;

  /// Cards and panels.
  static const double lg = 22;

  /// Sheets, dialogs, hero surfaces.
  static const double xl = 28;

  /// Fully rounded (pills, avatars).
  static const double pill = 999;

  static BorderRadius all(double r) => BorderRadius.circular(r);

  static const BorderRadius smAll = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius mdAll = BorderRadius.all(Radius.circular(md));
  static const BorderRadius lgAll = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius xlAll = BorderRadius.all(Radius.circular(xl));
}

/// A 4pt spacing scale. Use these instead of arbitrary SizedBox heights.
class AppSpace {
  AppSpace._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;

  static const Widget gapXs = SizedBox(height: xs, width: xs);
  static const Widget gapSm = SizedBox(height: sm, width: sm);
  static const Widget gapMd = SizedBox(height: md, width: md);
  static const Widget gapLg = SizedBox(height: lg, width: lg);
  static const Widget gapXl = SizedBox(height: xl, width: xl);
}

/// Shadows. Modern UI uses at most one, very soft, neutral shadow — never a
/// brand-coloured glow, which is the strongest "a few years ago" signal.
class AppShadow {
  AppShadow._();

  /// No shadow. The default for cards: a hairline border carries the edge.
  static const List<BoxShadow> none = <BoxShadow>[];

  /// Barely-there lift for cards that need to separate from a busy background.
  static List<BoxShadow> get subtle => [
    BoxShadow(
      color: const Color(0xFF0F172A).withValues(alpha: 0.04),
      blurRadius: 12,
      offset: const Offset(0, 2),
    ),
  ];

  /// For raised, interactive surfaces: bottom sheets, menus, popovers.
  static List<BoxShadow> get overlay => [
    BoxShadow(
      color: const Color(0xFF0F172A).withValues(alpha: 0.10),
      blurRadius: 28,
      offset: const Offset(0, 12),
    ),
  ];
}

/// Layout breakpoints and the maximum width readable content should ever reach.
///
/// The app was written phone-first with no breakpoints, so on web every screen
/// stretched edge to edge across a desktop window. [AppBreakpoints.contentMax]
/// is the cap used by `AppContentWidth`.
class AppBreakpoints {
  AppBreakpoints._();

  /// Below this, lay out as a phone (single column).
  static const double compact = 600;

  /// Below this, lay out as a tablet (two columns where it helps).
  static const double medium = 1024;

  /// Readable line length cap for body content on large screens.
  static const double contentMax = 1100;

  /// Narrower cap for single-column forms and auth screens.
  static const double formMax = 520;

  static bool isCompact(BuildContext context) =>
      MediaQuery.sizeOf(context).width < compact;

  static bool isMedium(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    return w >= compact && w < medium;
  }

  static bool isExpanded(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= medium;

  /// Column count for responsive grids: 1 phone, 2 tablet, 3 desktop.
  static int columns(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    if (w < compact) return 1;
    if (w < medium) return 2;
    return 3;
  }

  /// Horizontal page padding that grows with the viewport.
  static double gutter(BuildContext context) =>
      MediaQuery.sizeOf(context).width < compact ? AppSpace.lg : AppSpace.xl;
}

/// Semantic surface colours resolved from the palette, so screens stop
/// reaching for raw `Colors.white` / `Color(0xFF...)` literals.
class AppSurface {
  AppSurface._();

  static const Color base = AppColors.background;
  static const Color card = AppColors.surface;
  static const Color sunken = AppColors.cardLight;
  static const Color hairline = AppColors.border;
}
