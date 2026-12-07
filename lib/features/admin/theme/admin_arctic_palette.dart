import 'package:flutter/material.dart';

/// Responsive viewport breakpoints for the Admin Console.
class AdminBreakpoints {
  AdminBreakpoints._();

  /// Mobile: < 600 logical px.
  static const double mobileMax = 600.0;

  /// Portrait tablet vs landscape tablet split.
  static const double tabletLandscapeMin = 900.0;

  /// Desktop: >= 1200 logical px.
  static const double desktopMin = 1200.0;

  /// Max readable content width inside the main pane on wide monitors.
  static const double desktopContentMax = 1360.0;

  static bool isMobile(double width) => width < mobileMax;
  static bool isTablet(double width) =>
      width >= mobileMax && width < desktopMin;
  static bool isDesktop(double width) => width >= desktopMin;
}

/// Arctic Ice color palette and layout tokens scoped to the Admin Console.
///
/// Kept isolated from global `AppColors` so Student and Teacher dashboards
/// remain completely untouched.
class AdminArcticPalette {
  AdminArcticPalette._();

  // ------------------------------------------------------- core Arctic palette
  static const Color deepArctic = Color(0xFF0B2A3D);
  static const Color oceanBlue = Color(0xFF104E6F);
  static const Color arcticBlue = Color(0xFF1E7EA0);
  static const Color glacierBlue = Color(0xFF4DB6D6);
  static const Color iceBlue = Color(0xFFA9E4F7);
  static const Color frostWhite = Color(0xFFE6F8FF);
  static const Color cardSurface = Color(0xFFFFFFFF);

  // --------------------------------------------------------- supporting colors
  static const Color textPrimary = deepArctic;
  static const Color textSecondary = Color(0xFF526D7C);
  static const Color textMuted = Color(0xFF6B8594);
  static const Color cardBorder = Color(0xFFD0E7F0);

  static const Color success = Color(0xFF16A34A);
  static const Color error = Color(0xFFDC2626);
  static const Color warning = Color(0xFFF59E0B);

  // --------------------------------------------------------- derived surfaces
  static const Color pageBackgroundTop = Color(0xFFDFF4FC);
  static const Color pageBackgroundMid = Color(0xFFEEF9FE);
  static const Color pageBackgroundBottom = frostWhite;

  static const Color innerPanelSurface = Color(0xFFF7FCFF);
  static const Color innerPanelBorder = Color(0xFFE1F1F8);
  static const Color segmentedTrack = frostWhite;
  static const Color segmentedBorder = Color(0xFFC5E8F7);

  static const Color quickActionTop = Color(0xFFDDF5FD);
  static const Color quickActionBottom = iceBlue;

  /// Ensures English and Gujarati text render cleanly together.
  static const List<String> fontFallback = <String>['NotoSansGujarati'];

  // ------------------------------------------------------------- performance
  static const Color englishBar = oceanBlue; // #104E6F
  static const Color gujaratiBar = arcticBlue; // #1E7EA0
  static const Color progressTrack = frostWhite; // #E6F8FF

  // ---------------------------------------------------------- card icon tints
  static const Color studentsBadgeBg = Color(0xFFE0F2FE);
  static const Color studentsBadgeIcon = oceanBlue;

  static const Color teachersBadgeBg = Color(0xFFDDF4F3);
  static const Color teachersBadgeIcon = Color(0xFF0F7D8C);

  static const Color testsBadgeBg = Color(0xFFDCF3FA);
  static const Color testsBadgeIcon = arcticBlue;

  static const Color attemptsBadgeBg = Color(0xFFEEE6F7);
  static const Color attemptsBadgeIcon = Color(0xFF5D2D6E);

  static const Color vaultBadgeBg = frostWhite;
  static const Color vaultBadgeIcon = oceanBlue;

  static const Color materialsBadgeBg = Color(0xFFDCF5F3);
  static const Color materialsBadgeIcon = Color(0xFF0F7D8C);

  // ------------------------------------------------------- 8pt spacing scale
  static const double space1 = 8.0;
  static const double space2 = 16.0;
  static const double space3 = 24.0;
  static const double space4 = 32.0;

  static const double screenPaddingMobile = 16.0;
  static const double screenPaddingDesktop = 24.0;
  static const double cardRadius = 16.0;
  static const double panelRadius = 18.0;
  static const double chipRadius = 12.0;

  // Backward-compatible alias
  static const double screenPadding = screenPaddingMobile;

  static List<BoxShadow> get cardShadow => [
    BoxShadow(
      color: deepArctic.withValues(alpha: 0.055),
      blurRadius: 14,
      offset: const Offset(0, 4),
    ),
  ];

  static List<BoxShadow> get panelShadow => [
    BoxShadow(
      color: deepArctic.withValues(alpha: 0.06),
      blurRadius: 18,
      offset: const Offset(0, 6),
    ),
  ];

  static List<BoxShadow> get headerShadow => [
    BoxShadow(
      color: deepArctic.withValues(alpha: 0.22),
      blurRadius: 16,
      offset: const Offset(0, 6),
    ),
  ];
}
