import 'package:flutter/material.dart';

/// The "Study Streak" palette.
///
/// This replaces the previous palette, which was the Tailwind default ramp
/// copied verbatim — Slate 50/100/200/400/600/900 with Indigo 500 and an
/// indigo-to-violet gradient. That is the most common SaaS combination there
/// is, which is why the app read as generic rather than merely dated.
///
/// This one is warm: a cream ground, a coral brand, a teal second voice and a
/// gold highlight, with brown-black text instead of blue-black. Every symbol
/// from the old palette is kept so existing call sites keep compiling.
///
/// Contrast is deliberate, not decorative. Every text colour here clears
/// WCAG AA (4.5:1) against the surface it is meant to sit on, and every
/// colour used as a *button fill* clears 4.5:1 against white text. That is
/// why [primary] is the deeper coral and [primaryLight] the vivid one: white
/// on the vivid coral measures 3.1:1 and would have failed on every button in
/// the app.
class AppColors {
  // ---------------------------------------------------------------- surfaces
  /// Warm cream page ground.
  static const Color background = Color(0xFFFFF6EC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color card = Color(0xFFFFFFFF);
  static const Color cardBackground = Color(0xFFFFFFFF);

  /// Sunken surface — inputs, chips, wells. Warm, not grey.
  static const Color cardLight = Color(0xFFFFF0E2);

  // ------------------------------------------------------------------- brand
  /// Button and chip fills. White text on this measures 4.9:1.
  static const Color primary = Color(0xFFC2491F);

  /// The vivid coral of the design. Decorative use only: large shapes, icon
  /// tints, 44px+ badges. Not safe behind small white text.
  static const Color primaryLight = Color(0xFFF2683C);

  /// Pressed states and coral text on a light ground (5.5:1 on white).
  static const Color primaryDark = Color(0xFF8F3415);

  /// Soft coral wash for tinted backgrounds.
  static const Color primarySoft = Color(0xFFFFE2CE);

  /// Teal, the second voice: progress, scores, "you did well". White on this
  /// measures 5.3:1.
  static const Color secondary = Color(0xFF0C7A61);

  /// Gold highlight — streaks, badges, the filled part of a progress ring.
  static const Color accent = Color(0xFFE0A010);

  // -------------------------------------------------------------- functional
  static const Color border = Color(0xFFF0E0D0);
  static const Color borderLight = Color(0xFFFAEDE0);

  // -------------------------------------------------------------------- text
  /// Brown-black. The old palette's near-black was blue-tinted (Slate 900),
  /// which fights a warm ground.
  static const Color textPrimary = Color(0xFF2A1F1A);

  /// 7.2:1 on [background].
  static const Color textSecondary = Color(0xFF5F5147);

  /// 4.8:1 on [background]. Still passes AA, unlike the old Slate 400, which
  /// measured 2.2:1 and was used for real copy throughout the app.
  static const Color textMuted = Color(0xFF7D6C5B);

  // ---------------------------------------------------------------- semantic
  static const Color error = Color(0xFFC0392B);
  static const Color success = Color(0xFF0C7A61);
  static const Color warning = Color(0xFFB7791F);

  // --------------------------------------------------------------- gradients
  /// Kept for the few headers that still use it. Warm and close-toned, so it
  /// reads as one colour rather than the old indigo-to-violet sweep.
  static const List<Color> primaryGradient = [
    Color(0xFFF2683C),
    Color(0xFFE0A010),
  ];
  static const List<Color> surfaceGradient = [
    Color(0xFFFFF6EC),
    Color(0xFFFFFFFF),
  ];

  // --------------------------------------------------- legacy / back-compat
  static const Color boardGreen = success;
  static const Color neetYellow = warning;
  static const Color jeeRed = error;
  static const Color purple = primary;
  static const Color orange = primaryLight;
}
