import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';

/// ThemeExtension holding custom Arctic Ice design tokens for the Admin Console.
@immutable
class AdminArcticTokens extends ThemeExtension<AdminArcticTokens> {
  const AdminArcticTokens({
    required this.sidebarBackground,
    required this.selectedSidebarBackground,
    required this.selectedSidebarForeground,
    required this.mobileHeaderBackground,
    required this.screenBackground,
    required this.cardBackground,
    required this.innerPanelBackground,
    required this.border,
    required this.secondaryText,
    required this.interactiveIcon,
    required this.decorativePrimary,
    required this.decorativeSecondary,
    required this.englishProgress,
    required this.gujaratiProgress,
    required this.progressTrack,
    required this.success,
    required this.error,
    required this.warning,
  });

  final Color sidebarBackground;
  final Color selectedSidebarBackground;
  final Color selectedSidebarForeground;
  final Color mobileHeaderBackground;
  final Color screenBackground;
  final Color cardBackground;
  final Color innerPanelBackground;
  final Color border;
  final Color secondaryText;
  final Color interactiveIcon;
  final Color decorativePrimary;
  final Color decorativeSecondary;
  final Color englishProgress;
  final Color gujaratiProgress;
  final Color progressTrack;
  final Color success;
  final Color error;
  final Color warning;

  static const AdminArcticTokens light = AdminArcticTokens(
    sidebarBackground: AdminArcticPalette.deepArctic,
    selectedSidebarBackground: AdminArcticPalette.iceBlue,
    selectedSidebarForeground: AdminArcticPalette.deepArctic,
    mobileHeaderBackground: AdminArcticPalette.oceanBlue,
    screenBackground: AdminArcticPalette.frostWhite,
    cardBackground: AdminArcticPalette.cardSurface,
    innerPanelBackground: AdminArcticPalette.innerPanelSurface,
    border: AdminArcticPalette.cardBorder,
    secondaryText: AdminArcticPalette.textSecondary,
    interactiveIcon: AdminArcticPalette.arcticBlue,
    decorativePrimary: AdminArcticPalette.glacierBlue,
    decorativeSecondary: AdminArcticPalette.iceBlue,
    englishProgress: AdminArcticPalette.englishBar,
    gujaratiProgress: AdminArcticPalette.gujaratiBar,
    progressTrack: AdminArcticPalette.progressTrack,
    success: AdminArcticPalette.success,
    error: AdminArcticPalette.error,
    warning: AdminArcticPalette.warning,
  );

  @override
  AdminArcticTokens copyWith({
    Color? sidebarBackground,
    Color? selectedSidebarBackground,
    Color? selectedSidebarForeground,
    Color? mobileHeaderBackground,
    Color? screenBackground,
    Color? cardBackground,
    Color? innerPanelBackground,
    Color? border,
    Color? secondaryText,
    Color? interactiveIcon,
    Color? decorativePrimary,
    Color? decorativeSecondary,
    Color? englishProgress,
    Color? gujaratiProgress,
    Color? progressTrack,
    Color? success,
    Color? error,
    Color? warning,
  }) {
    return AdminArcticTokens(
      sidebarBackground: sidebarBackground ?? this.sidebarBackground,
      selectedSidebarBackground:
          selectedSidebarBackground ?? this.selectedSidebarBackground,
      selectedSidebarForeground:
          selectedSidebarForeground ?? this.selectedSidebarForeground,
      mobileHeaderBackground:
          mobileHeaderBackground ?? this.mobileHeaderBackground,
      screenBackground: screenBackground ?? this.screenBackground,
      cardBackground: cardBackground ?? this.cardBackground,
      innerPanelBackground: innerPanelBackground ?? this.innerPanelBackground,
      border: border ?? this.border,
      secondaryText: secondaryText ?? this.secondaryText,
      interactiveIcon: interactiveIcon ?? this.interactiveIcon,
      decorativePrimary: decorativePrimary ?? this.decorativePrimary,
      decorativeSecondary: decorativeSecondary ?? this.decorativeSecondary,
      englishProgress: englishProgress ?? this.englishProgress,
      gujaratiProgress: gujaratiProgress ?? this.gujaratiProgress,
      progressTrack: progressTrack ?? this.progressTrack,
      success: success ?? this.success,
      error: error ?? this.error,
      warning: warning ?? this.warning,
    );
  }

  @override
  AdminArcticTokens lerp(ThemeExtension<AdminArcticTokens>? other, double t) {
    if (other is! AdminArcticTokens) return this;
    return AdminArcticTokens(
      sidebarBackground:
          Color.lerp(sidebarBackground, other.sidebarBackground, t)!,
      selectedSidebarBackground: Color.lerp(
        selectedSidebarBackground,
        other.selectedSidebarBackground,
        t,
      )!,
      selectedSidebarForeground: Color.lerp(
        selectedSidebarForeground,
        other.selectedSidebarForeground,
        t,
      )!,
      mobileHeaderBackground:
          Color.lerp(mobileHeaderBackground, other.mobileHeaderBackground, t)!,
      screenBackground:
          Color.lerp(screenBackground, other.screenBackground, t)!,
      cardBackground: Color.lerp(cardBackground, other.cardBackground, t)!,
      innerPanelBackground:
          Color.lerp(innerPanelBackground, other.innerPanelBackground, t)!,
      border: Color.lerp(border, other.border, t)!,
      secondaryText: Color.lerp(secondaryText, other.secondaryText, t)!,
      interactiveIcon: Color.lerp(interactiveIcon, other.interactiveIcon, t)!,
      decorativePrimary:
          Color.lerp(decorativePrimary, other.decorativePrimary, t)!,
      decorativeSecondary:
          Color.lerp(decorativeSecondary, other.decorativeSecondary, t)!,
      englishProgress: Color.lerp(englishProgress, other.englishProgress, t)!,
      gujaratiProgress:
          Color.lerp(gujaratiProgress, other.gujaratiProgress, t)!,
      progressTrack: Color.lerp(progressTrack, other.progressTrack, t)!,
      success: Color.lerp(success, other.success, t)!,
      error: Color.lerp(error, other.error, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
    );
  }
}

/// Centralized Material 3 ThemeData builder for the Admin Console.
class AdminArcticTheme {
  AdminArcticTheme._();

  static TextStyle _font({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? height,
    double? letterSpacing,
  }) {
    return GoogleFonts.inter(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
    ).copyWith(fontFamilyFallback: AdminArcticPalette.fontFallback);
  }

  static const ColorScheme _colorScheme = ColorScheme.light(
    primary: AdminArcticPalette.oceanBlue,
    onPrimary: Colors.white,
    primaryContainer: AdminArcticPalette.iceBlue,
    onPrimaryContainer: AdminArcticPalette.deepArctic,
    secondary: AdminArcticPalette.arcticBlue,
    onSecondary: Colors.white,
    secondaryContainer: AdminArcticPalette.frostWhite,
    onSecondaryContainer: AdminArcticPalette.oceanBlue,
    tertiary: AdminArcticPalette.glacierBlue,
    onTertiary: AdminArcticPalette.deepArctic,
    surface: AdminArcticPalette.cardSurface,
    onSurface: AdminArcticPalette.deepArctic,
    surfaceContainerLowest: AdminArcticPalette.cardSurface,
    surfaceContainerLow: AdminArcticPalette.frostWhite,
    surfaceContainer: AdminArcticPalette.innerPanelSurface,
    onSurfaceVariant: AdminArcticPalette.textSecondary,
    error: AdminArcticPalette.error,
    onError: Colors.white,
    outline: AdminArcticPalette.cardBorder,
    outlineVariant: AdminArcticPalette.innerPanelBorder,
  );

  static ThemeData build() {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: _colorScheme,
      scaffoldBackgroundColor: AdminArcticPalette.frostWhite,
    );

    final baseTextTheme = GoogleFonts.interTextTheme(
      ThemeData.light().textTheme.apply(
        bodyColor: AdminArcticPalette.deepArctic,
        displayColor: AdminArcticPalette.deepArctic,
        fontFamilyFallback: AdminArcticPalette.fontFallback,
      ),
    );

    final textTheme = baseTextTheme.copyWith(
      displayLarge: _font(
        fontWeight: FontWeight.w800,
        color: AdminArcticPalette.deepArctic,
        letterSpacing: -0.8,
        height: 1.1,
      ),
      headlineMedium: _font(
        fontSize: 22,
        fontWeight: FontWeight.w800,
        color: AdminArcticPalette.deepArctic,
        letterSpacing: -0.4,
        height: 1.2,
      ),
      headlineSmall: _font(
        fontSize: 18,
        fontWeight: FontWeight.w800,
        color: AdminArcticPalette.deepArctic,
        height: 1.25,
      ),
      titleLarge: _font(
        fontSize: 17,
        fontWeight: FontWeight.w700,
        color: AdminArcticPalette.deepArctic,
        height: 1.3,
      ),
      titleMedium: _font(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: AdminArcticPalette.deepArctic,
        height: 1.35,
      ),
      titleSmall: _font(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: AdminArcticPalette.textSecondary,
        height: 1.35,
      ),
      bodyLarge: _font(
        fontSize: 15,
        fontWeight: FontWeight.w500,
        color: AdminArcticPalette.deepArctic,
        height: 1.45,
      ),
      bodyMedium: _font(
        fontSize: 13.5,
        fontWeight: FontWeight.w500,
        color: AdminArcticPalette.textSecondary,
        height: 1.45,
      ),
      bodySmall: _font(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: AdminArcticPalette.textMuted,
        height: 1.4,
      ),
      labelLarge: _font(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: AdminArcticPalette.deepArctic,
      ),
      labelMedium: _font(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: AdminArcticPalette.textSecondary,
      ),
      labelSmall: _font(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: AdminArcticPalette.textMuted,
      ),
    );

    OutlineInputBorder inputBorder(Color color, {double width = 1}) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: color, width: width),
        );

    return base.copyWith(
      canvasColor: AdminArcticPalette.cardSurface,
      splashFactory: InkSparkle.splashFactory,
      visualDensity: VisualDensity.standard,
      textTheme: textTheme,
      extensions: const <ThemeExtension<dynamic>>[AdminArcticTokens.light],
      appBarTheme: AppBarTheme(
        backgroundColor: AdminArcticPalette.oceanBlue,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: _font(
          fontSize: 19,
          fontWeight: FontWeight.w800,
          color: Colors.white,
          letterSpacing: -0.3,
        ),
        iconTheme: const IconThemeData(color: Colors.white, size: 22),
      ),
      cardTheme: CardThemeData(
        color: AdminArcticPalette.cardSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AdminArcticPalette.cardRadius),
          side: const BorderSide(color: AdminArcticPalette.cardBorder),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AdminArcticPalette.oceanBlue,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AdminArcticPalette.cardBorder,
          disabledForegroundColor: AdminArcticPalette.textMuted,
          minimumSize: const Size(64, 46),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          elevation: 0,
          shadowColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: _font(fontSize: 14, fontWeight: FontWeight.w700),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AdminArcticPalette.oceanBlue,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AdminArcticPalette.cardBorder,
          disabledForegroundColor: AdminArcticPalette.textMuted,
          minimumSize: const Size(64, 46),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: _font(fontSize: 14, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AdminArcticPalette.oceanBlue,
          minimumSize: const Size(64, 44),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          side: const BorderSide(
            color: AdminArcticPalette.cardBorder,
            width: 1.2,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: _font(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AdminArcticPalette.oceanBlue,
          minimumSize: const Size(44, 40),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: _font(fontSize: 13.5, fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AdminArcticPalette.cardSurface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        hintStyle: _font(
          color: AdminArcticPalette.textMuted,
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
        ),
        labelStyle: _font(
          color: AdminArcticPalette.textSecondary,
          fontWeight: FontWeight.w600,
        ),
        floatingLabelStyle: _font(
          color: AdminArcticPalette.oceanBlue,
          fontWeight: FontWeight.w700,
        ),
        prefixIconColor: AdminArcticPalette.arcticBlue,
        suffixIconColor: AdminArcticPalette.textSecondary,
        border: inputBorder(AdminArcticPalette.cardBorder),
        enabledBorder: inputBorder(AdminArcticPalette.cardBorder),
        focusedBorder: inputBorder(AdminArcticPalette.oceanBlue, width: 1.6),
        errorBorder: inputBorder(AdminArcticPalette.error, width: 1.4),
        focusedErrorBorder: inputBorder(AdminArcticPalette.error, width: 1.8),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: AdminArcticPalette.deepArctic,
        indicatorColor: AdminArcticPalette.iceBlue,
        selectedIconTheme: const IconThemeData(
          color: AdminArcticPalette.deepArctic,
          size: 22,
        ),
        unselectedIconTheme: IconThemeData(
          color: Colors.white.withValues(alpha: 0.85),
          size: 22,
        ),
        selectedLabelTextStyle: _font(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: AdminArcticPalette.iceBlue,
        ),
        unselectedLabelTextStyle: _font(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: Colors.white.withValues(alpha: 0.85),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AdminArcticPalette.cardSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        indicatorColor: AdminArcticPalette.iceBlue,
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        labelTextStyle: WidgetStatePropertyAll(
          _font(fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AdminArcticPalette.cardSurface,
        selectedColor: AdminArcticPalette.oceanBlue,
        secondarySelectedColor: AdminArcticPalette.iceBlue,
        checkmarkColor: Colors.white,
        side: const BorderSide(color: AdminArcticPalette.cardBorder),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        labelStyle: WidgetStateTextStyle.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return _font(
            fontWeight: FontWeight.w600,
            fontSize: 12.5,
            color: selected ? Colors.white : AdminArcticPalette.deepArctic,
          );
        }),
        secondaryLabelStyle: _font(
          fontWeight: FontWeight.w600,
          fontSize: 12.5,
          color: AdminArcticPalette.deepArctic,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AdminArcticPalette.cardSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AdminArcticPalette.cardBorder),
        ),
        titleTextStyle: _font(
          fontSize: 18,
          fontWeight: FontWeight.w800,
          color: AdminArcticPalette.deepArctic,
        ),
        contentTextStyle: _font(
          fontSize: 14,
          height: 1.45,
          fontWeight: FontWeight.w500,
          color: AdminArcticPalette.textSecondary,
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: AdminArcticPalette.deepArctic,
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: _font(color: Colors.white, fontSize: 12),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AdminArcticPalette.oceanBlue,
        linearTrackColor: AdminArcticPalette.frostWhite,
        linearMinHeight: 8,
      ),
      dataTableTheme: DataTableThemeData(
        headingRowColor: const WidgetStatePropertyAll(
          AdminArcticPalette.frostWhite,
        ),
        dataRowColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.hovered)) {
            return AdminArcticPalette.frostWhite.withValues(alpha: 0.55);
          }
          return AdminArcticPalette.cardSurface;
        }),
        headingTextStyle: _font(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: AdminArcticPalette.deepArctic,
        ),
        dataTextStyle: _font(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: AdminArcticPalette.deepArctic,
        ),
        dividerThickness: 1,
        horizontalMargin: 16,
        columnSpacing: 20,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AdminArcticPalette.deepArctic,
        elevation: 0,
        insetPadding: const EdgeInsets.all(16),
        contentTextStyle: _font(
          color: Colors.white,
          fontWeight: FontWeight.w600,
          fontSize: 13.5,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      scrollbarTheme: ScrollbarThemeData(
        thumbVisibility: const WidgetStatePropertyAll(true),
        radius: const Radius.circular(8),
        thickness: const WidgetStatePropertyAll(6),
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.hovered) ||
              states.contains(WidgetState.dragged)) {
            return AdminArcticPalette.arcticBlue.withValues(alpha: 0.75);
          }
          return AdminArcticPalette.glacierBlue.withValues(alpha: 0.55);
        }),
        trackColor: WidgetStatePropertyAll(
          AdminArcticPalette.frostWhite.withValues(alpha: 0.5),
        ),
      ),
    );
  }
}

/// Scopes the centralized Arctic Ice Material 3 ThemeData to Admin screens
/// without affecting Student or Teacher dashboards.
class AdminArcticThemeScope extends StatelessWidget {
  const AdminArcticThemeScope({super.key, required this.child});

  final Widget child;

  static final ThemeData themeData = AdminArcticTheme.build();

  @override
  Widget build(BuildContext context) {
    return Theme(data: themeData, child: child);
  }
}
