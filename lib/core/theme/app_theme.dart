import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mcq_test_app/core/constants/app_colors.dart';
import 'package:mcq_test_app/core/theme/app_tokens.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_theme.dart';

/// The app's single source of visual truth.
///
/// Screens should read from this theme (`Theme.of(context).textTheme`,
/// `FilledButton`, `Card`) rather than hand-rolling `TextStyle`s and
/// `BoxDecoration`s, so the look stays consistent as the app grows.
class AppTheme {
  /// Nunito, with the bundled Gujarati face as fallback.
  ///
  /// Two things this fixes. The family is Nunito rather than Outfit: rounded
  /// and warm, which is what the chosen direction is built on. And the
  /// fallback is new — `NotoSansGujarati.ttf` was already bundled but used
  /// only by the PDF exporter, so Gujarati question text in the UI rendered
  /// in whatever face the OS happened to pick, differing per device and
  /// never matching the app's own type.
  ///
  /// Note that google_fonts fetches at runtime on mobile and is disabled
  /// outright on web (see `main.dart`), so on web this resolves to the
  /// platform default until the face is bundled as an asset.
  static TextStyle _font({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? height,
    double? letterSpacing,
  }) {
    return GoogleFonts.nunito(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
    ).copyWith(fontFamilyFallback: const <String>['NotoSansGujarati']);
  }

  static const ColorScheme _lightScheme = ColorScheme.light(
    primary: AppColors.primary,
    onPrimary: Colors.white,
    primaryContainer: AppColors.primarySoft,
    onPrimaryContainer: AppColors.primaryDark,
    secondary: AppColors.secondary,
    onSecondary: Colors.white,
    tertiary: AppColors.accent,
    onTertiary: Colors.white,
    surface: AppColors.surface,
    onSurface: AppColors.textPrimary,
    surfaceContainerLowest: Colors.white,
    surfaceContainerLow: AppColors.background,
    surfaceContainer: AppColors.cardLight,
    onSurfaceVariant: AppColors.textSecondary,
    error: AppColors.error,
    onError: Colors.white,
    outline: AppColors.border,
    outlineVariant: AppColors.borderLight,
  );

  static ThemeData get lightTheme {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: _lightScheme,
      scaffoldBackgroundColor: AppColors.background,
    );

    return base.copyWith(
      canvasColor: AppColors.surface,
      splashFactory: InkSparkle.splashFactory,
      visualDensity: VisualDensity.standard,
      textTheme: _textTheme,

      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        foregroundColor: AppColors.textPrimary,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: _font(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
          letterSpacing: -0.4,
        ),
        iconTheme: const IconThemeData(color: AppColors.textPrimary, size: 22),
      ),

      // Flat card: a hairline border reads the edge, no stacked glow.
      cardTheme: const CardThemeData(
        color: AppColors.card,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.lgAll,
          side: BorderSide(color: AppColors.border),
        ),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.cardLight,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpace.lg,
          vertical: AppSpace.lg,
        ),
        hintStyle: _font(
          color: AppColors.textMuted,
          fontSize: 15,
          fontWeight: FontWeight.w500,
        ),
        labelStyle: _font(
          color: AppColors.textSecondary,
          fontWeight: FontWeight.w600,
        ),
        floatingLabelStyle: _font(
          color: AppColors.primary,
          fontWeight: FontWeight.w600,
        ),
        prefixIconColor: AppColors.textSecondary,
        suffixIconColor: AppColors.textSecondary,
        border: _inputBorder(AppColors.border),
        enabledBorder: _inputBorder(AppColors.border),
        focusedBorder: _inputBorder(AppColors.primary, width: 2),
        errorBorder: _inputBorder(AppColors.error, width: 1.5),
        focusedErrorBorder: _inputBorder(AppColors.error, width: 2),
      ),

      // Primary action. Flat, generous hit area, no shadow.
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.border,
          disabledForegroundColor: AppColors.textMuted,
          minimumSize: const Size(64, 52),
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.xl),
          elevation: 0,
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
          textStyle: _font(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: 0,
          ),
        ),
      ),

      // Kept for the ~115 existing ElevatedButton call sites: same flat look,
      // so screens migrate to FilledButton gradually without a visual split.
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.border,
          disabledForegroundColor: AppColors.textMuted,
          minimumSize: const Size(64, 52),
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.xl),
          elevation: 0,
          shadowColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
          textStyle: _font(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: 0,
          ),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          minimumSize: const Size(64, 52),
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.xl),
          side: const BorderSide(color: AppColors.border, width: 1.5),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
          textStyle: _font(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          minimumSize: const Size(48, 44),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.smAll),
          textStyle: _font(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),

      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: AppColors.textSecondary,
          minimumSize: const Size(44, 44),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.smAll),
        ),
      ),

      chipTheme: ChipThemeData(
        backgroundColor: AppColors.cardLight,
        selectedColor: AppColors.primary,
        secondarySelectedColor: AppColors.primary,
        checkmarkColor: Colors.white,
        side: const BorderSide(color: AppColors.border),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.smAll),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.md,
          vertical: AppSpace.sm,
        ),
        labelStyle: WidgetStateTextStyle.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return _font(
            fontWeight: FontWeight.w600,
            fontSize: 13,
            color: selected ? Colors.white : AppColors.textSecondary,
          );
        }),
        secondaryLabelStyle: _font(
          fontWeight: FontWeight.w600,
          fontSize: 13,
          color: Colors.white,
        ),
      ),

      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.xlAll),
        titleTextStyle: _font(
          fontSize: 19,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
          letterSpacing: -0.3,
        ),
        contentTextStyle: _font(
          fontSize: 14.5,
          height: 1.45,
          fontWeight: FontWeight.w500,
          color: AppColors.textSecondary,
        ),
      ),

      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        showDragHandle: true,
        dragHandleColor: AppColors.border,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.xl),
          ),
        ),
      ),

      listTileTheme: const ListTileThemeData(
        contentPadding: EdgeInsets.symmetric(
          horizontal: AppSpace.lg,
          vertical: AppSpace.xs,
        ),
        shape: RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
        iconColor: AppColors.textSecondary,
      ),

      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        indicatorColor: AppColors.primarySoft,
        indicatorShape: const RoundedRectangleBorder(
          borderRadius: AppRadius.smAll,
        ),
        height: 68,
        labelTextStyle: WidgetStatePropertyAll(
          _font(fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ),

      tabBarTheme: TabBarThemeData(
        labelColor: AppColors.primary,
        unselectedLabelColor: AppColors.textMuted,
        indicatorColor: AppColors.primary,
        indicatorSize: TabBarIndicatorSize.label,
        dividerColor: Colors.transparent,
        labelStyle: _font(fontSize: 14, fontWeight: FontWeight.w600),
        unselectedLabelStyle: _font(fontSize: 14, fontWeight: FontWeight.w500),
      ),

      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.primary,
        linearTrackColor: AppColors.cardLight,
        linearMinHeight: 8,
      ),

      dividerTheme: const DividerThemeData(
        color: AppColors.borderLight,
        thickness: 1,
        space: AppSpace.xl,
      ),

      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.textPrimary,
        elevation: 0,
        insetPadding: const EdgeInsets.all(AppSpace.lg),
        contentTextStyle: _font(
          color: Colors.white,
          fontWeight: FontWeight.w500,
          fontSize: 14,
        ),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
      ),

      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: AppColors.textPrimary,
          borderRadius: AppRadius.smAll,
        ),
        textStyle: _font(color: Colors.white, fontSize: 12),
      ),
    );
  }

  static OutlineInputBorder _inputBorder(Color color, {double width = 1}) {
    return OutlineInputBorder(
      borderRadius: AppRadius.mdAll,
      borderSide: BorderSide(color: color, width: width),
    );
  }

  /// Line heights are deliberately generous: question text is often Gujarati,
  /// which needs more leading than Latin to stay readable.
  static TextTheme get _textTheme {
    // This is the app's default type. Every style not overridden below
    // inherits from it, so leaving it on the old family would have kept most
    // text in the app unchanged however many individual styles were swapped.
    final baseText = GoogleFonts.nunitoTextTheme(
      ThemeData.light().textTheme.apply(
        bodyColor: AppColors.textPrimary,
        displayColor: AppColors.textPrimary,
        fontFamilyFallback: const <String>['NotoSansGujarati'],
      ),
    );

    return baseText.copyWith(
      displayLarge: _font(
        color: AppColors.textPrimary,
        fontWeight: FontWeight.w800,
        letterSpacing: -1,
        height: 1.1,
      ),
      displayMedium: _font(
        color: AppColors.textPrimary,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.8,
        height: 1.15,
      ),
      displaySmall: _font(
        color: AppColors.textPrimary,
        fontWeight: FontWeight.w700,
        height: 1.2,
      ),
      headlineLarge: _font(
        color: AppColors.textPrimary,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.6,
        height: 1.2,
      ),
      headlineMedium: _font(
        color: AppColors.textPrimary,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
        height: 1.25,
      ),
      headlineSmall: _font(
        color: AppColors.textPrimary,
        fontWeight: FontWeight.w700,
        height: 1.3,
      ),
      titleLarge: _font(
        color: AppColors.textPrimary,
        fontWeight: FontWeight.w600,
        fontSize: 17,
        height: 1.3,
      ),
      titleMedium: _font(
        color: AppColors.textPrimary,
        fontWeight: FontWeight.w600,
        fontSize: 15,
        height: 1.35,
      ),
      titleSmall: _font(
        color: AppColors.textSecondary,
        fontWeight: FontWeight.w600,
        fontSize: 13,
        height: 1.35,
      ),
      bodyLarge: _font(
        color: AppColors.textPrimary,
        fontSize: 16,
        fontWeight: FontWeight.w500,
        height: 1.5,
      ),
      bodyMedium: _font(
        color: AppColors.textSecondary,
        fontSize: 14,
        fontWeight: FontWeight.w500,
        height: 1.5,
      ),
      bodySmall: _font(
        color: AppColors.textMuted,
        fontSize: 12,
        fontWeight: FontWeight.w500,
        height: 1.45,
      ),
      labelLarge: _font(
        color: AppColors.textPrimary,
        fontWeight: FontWeight.w600,
        fontSize: 14,
      ),
      labelMedium: _font(
        color: AppColors.textSecondary,
        fontWeight: FontWeight.w600,
        fontSize: 12,
      ),
      labelSmall: _font(
        color: AppColors.textMuted,
        fontWeight: FontWeight.w500,
        fontSize: 11,
      ),
    );
  }

  /// Dedicated Arctic Ice Material 3 theme for the Admin Console.
  static ThemeData get adminArcticTheme => AdminArcticThemeScope.themeData;

  /// Dark mode is not implemented yet: ~1700 call sites still reference the
  /// fixed light palette directly (`AppColors.textPrimary` is near-black,
  /// surfaces are hardcoded white), so a genuinely dark scheme would render
  /// unreadable. Returning the light theme keeps behaviour correct until those
  /// call sites read from `ColorScheme`.
  static ThemeData get darkTheme => lightTheme;
}
