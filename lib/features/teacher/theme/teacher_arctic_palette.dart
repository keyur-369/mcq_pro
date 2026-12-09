import 'package:flutter/material.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';
import 'package:mcq_test_app/features/student/widgets/student_dashboard_components.dart';

/// Navigation destinations across the Teacher Console shell on Desktop/Tablet Web.
enum TeacherWebDestination {
  dashboard,
  createTest,
  publishedTests,
  draftTests,
  archivedTests,
  students,
  analytics,
  materials,
  messages,
  profile,
}

/// Arctic Ice palette and spacing system scoped to the entire Teacher module.
///
/// Aligns with [StudentArcticPalette] and [AdminArcticPalette] while keeping
/// consistent spacing on the `4, 8, 12, 16, 20, 24, 32` scale.
class TeacherArcticPalette {
  TeacherArcticPalette._();

  // Core Arctic Ice tokens
  static const Color primaryNavy = Color(0xFF0C3448);
  static const Color deepNavyAlt = Color(0xFF0D3548);
  static const Color primaryBlue = Color(0xFF0E506D);
  static const Color primaryTeal = Color(0xFF006D85);
  static const Color tealAccent = Color(0xFF087F9C);
  static const Color secondaryBlue = Color(0xFF0E7490);
  static const Color cyanAccent = Color(0xFF58BEDB);

  // Backgrounds & surfaces
  static const Color pageBackground = Color(0xFFEDF8FC);
  static const Color lightBackgroundAlt = Color(0xFFEAF7FC);
  static const Color lightCyan = Color(0xFFDDF3FA);
  static const Color selectedBg = Color(0xFFDCEFF5);
  static const Color softSurface = Color(0xFFF3FAFD);
  static const Color cardBackground = Color(0xFFFFFFFF);
  static const Color disabledBg = Color(0xFFF1F5F9);
  static const Color rowHover = Color(0xFFF4FAFD);

  // Borders & dividers
  static const Color cardBorder = Color(0xFFCDE3EB);
  static const Color borderAlt = Color(0xFFD5E6EC);
  static const Color rowDivider = Color(0xFFE6F2F6);

  // Typography
  static const Color primaryText = Color(0xFF102B3F);
  static const Color secondaryText = Color(0xFF607D8B);
  static const Color mutedText = Color(0xFF647B86);
  static const List<String> fontFallback = AdminArcticPalette.fontFallback;

  // Semantic accents
  static const Color successGreen = Color(0xFF16A34A);
  static const Color successBg = Color(0xFFEAF8EF);
  static const Color successBorder = Color(0xFFBBE7CB);

  static const Color errorRed = Color(0xFFDC2626);
  static const Color errorBg = Color(0xFFFEF0F0);
  static const Color errorBorder = Color(0xFFF5C6C6);

  static const Color warningAmber = Color(0xFFD97706);
  static const Color warningBg = Color(0xFFFFF7E6);
  static const Color warningBorder = Color(0xFFF3DEAE);

  // External resource badge accents
  static const Color youtubeRed = Color(0xFFFF0000);
  static const Color driveGreen = Color(0xFF0F9D58);

  // Consistent 4/8/12/16/20/24/32 spacing scale
  static const double s4 = 4.0;
  static const double s8 = 8.0;
  static const double s12 = 12.0;
  static const double s16 = 16.0;
  static const double s20 = 20.0;
  static const double s24 = 24.0;
  static const double s32 = 32.0;

  // Layout breakpoints
  static const double mobileMaxWidth = 600.0;
  static const double desktopMinWidth = 1024.0;
  static const double wideContentMax = 1380.0;

  static List<BoxShadow> get cardShadow => StudentArcticPalette.cardShadow;

  static List<BoxShadow> get dialogShadow => [
    BoxShadow(
      color: primaryNavy.withValues(alpha: 0.16),
      blurRadius: 24,
      offset: const Offset(0, 10),
    ),
  ];

  /// Standard bordered Arctic Ice `InputDecoration` used across Teacher forms.
  static InputDecoration inputDecoration({
    required String hintText,
    String? labelText,
    IconData? prefixIcon,
    Widget? suffixIcon,
    EdgeInsetsGeometry? contentPadding,
  }) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: cardBorder),
    );
    return InputDecoration(
      labelText: labelText,
      hintText: hintText,
      hintStyle: const TextStyle(
        color: secondaryText,
        fontSize: 13.5,
        fontWeight: FontWeight.w500,
      ),
      labelStyle: const TextStyle(
        color: secondaryText,
        fontSize: 13.5,
        fontWeight: FontWeight.w600,
      ),
      prefixIcon: prefixIcon != null
          ? Icon(prefixIcon, size: 19, color: primaryBlue)
          : null,
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: cardBackground,
      contentPadding:
          contentPadding ??
          const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: border,
      enabledBorder: border,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: tealAccent, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: errorRed),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: errorRed, width: 1.6),
      ),
    );
  }
}
