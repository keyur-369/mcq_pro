import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';

/// Shared surface and focus tokens aligned with the Arctic Ice design system.
class ArcticLoginPalette {
  ArcticLoginPalette._();

  static const Color inputSurface = Color(0xFFF5FAFC);
  static const Color inputFocusedBorder = AdminArcticPalette.arcticBlue;
  static const Color inputBorder = AdminArcticPalette.cardBorder;
  static const Color createAccountLink = AdminArcticPalette.arcticBlue;
  static const Color mobileBackgroundTop = AdminArcticPalette.frostWhite;
  static const Color mobileBackgroundBottom = Color(0xFFF3FAFD);
}

/// Arctic Ice MCQ Pro rounded-square graduation cap emblem matching Admin Console.
class McqProArcticLogo extends StatelessWidget {
  const McqProArcticLogo({super.key, this.size = 76, this.onDark = false});

  final double size;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final radius = size * 0.27;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF289FC6),
            AdminArcticPalette.arcticBlue,
            AdminArcticPalette.oceanBlue,
          ],
        ),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: onDark
              ? AdminArcticPalette.iceBlue.withValues(alpha: 0.45)
              : AdminArcticPalette.iceBlue,
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: AdminArcticPalette.deepArctic.withValues(
              alpha: onDark ? 0.28 : 0.14,
            ),
            blurRadius: size * 0.24,
            offset: Offset(0, size * 0.08),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            top: size * 0.08,
            left: size * 0.1,
            right: size * 0.1,
            height: size * 0.28,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(radius * 0.75),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.white.withValues(alpha: 0.24),
                    Colors.white.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
          Icon(AppIcons.school, color: Colors.white, size: size * 0.52),
        ],
      ),
    );
  }
}

/// Layered Ice Blue and Frost White wave decorations painted behind mobile/tablet screens.
class ArcticWavePainter extends CustomPainter {
  const ArcticWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final topBackWave = Paint()
      ..color = AdminArcticPalette.iceBlue.withValues(alpha: 0.36)
      ..style = PaintingStyle.fill;
    final topBackPath = Path()
      ..moveTo(0, 0)
      ..lineTo(w, 0)
      ..lineTo(w, h * 0.16)
      ..cubicTo(w * 0.7, h * 0.23, w * 0.3, h * 0.09, 0, h * 0.18)
      ..close();
    canvas.drawPath(topBackPath, topBackWave);

    final topSheen = Paint()
      ..color = Colors.white.withValues(alpha: 0.62)
      ..style = PaintingStyle.fill;
    final topSheenPath = Path()
      ..moveTo(0, 0)
      ..lineTo(w * 0.8, 0)
      ..quadraticBezierTo(w * 0.42, h * 0.11, 0, h * 0.08)
      ..close();
    canvas.drawPath(topSheenPath, topSheen);

    final bottomBackWave = Paint()
      ..color = AdminArcticPalette.iceBlue.withValues(alpha: 0.38)
      ..style = PaintingStyle.fill;
    final bottomBackPath = Path()
      ..moveTo(0, h * 0.84)
      ..cubicTo(w * 0.28, h * 0.77, w * 0.68, h * 0.91, w, h * 0.81)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(bottomBackPath, bottomBackWave);

    final bottomFrontWave = Paint()
      ..color = AdminArcticPalette.glacierBlue.withValues(alpha: 0.18)
      ..style = PaintingStyle.fill;
    final bottomFrontPath = Path()
      ..moveTo(0, h * 0.91)
      ..cubicTo(w * 0.36, h * 0.96, w * 0.72, h * 0.86, w, h * 0.93)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(bottomFrontPath, bottomFrontWave);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Non-interactive Arctic Frost White page background with subtle Ice Blue waves.
class ArcticLoginBackground extends StatelessWidget {
  const ArcticLoginBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            ArcticLoginPalette.mobileBackgroundTop,
            ArcticLoginPalette.mobileBackgroundBottom,
            ArcticLoginPalette.mobileBackgroundTop,
          ],
        ),
      ),
      child: Stack(
        children: [
          const Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(painter: ArcticWavePainter()),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

/// Desktop split-screen organic dark-to-light Arctic Ice wave canvas matching the reference.
class ArcticSplitLoginBackground extends StatelessWidget {
  const ArcticSplitLoginBackground({
    super.key,
    required this.child,
    this.splitRatio = 0.455,
  });

  final Widget child;
  final double splitRatio;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            Color(0xFFF3FAFD),
            AdminArcticPalette.frostWhite,
            Color(0xFFD6F1FC),
          ],
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _DesktopSplitWavePainter(splitRatio: splitRatio),
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _DesktopSplitWavePainter extends CustomPainter {
  const _DesktopSplitWavePainter({this.splitRatio = 0.455});

  final double splitRatio;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rightStart = math.max(0.0, splitRatio - 0.04);
    final internalEdge = math.min(1.0, splitRatio + 0.065);

    // 1. Subtle Frost White / Ice Blue waves across the right pane background only
    final rightTopWave = Paint()
      ..color = AdminArcticPalette.iceBlue.withValues(alpha: 0.34)
      ..style = PaintingStyle.fill;
    final rightTopPath = Path()
      ..moveTo(w * rightStart, 0)
      ..lineTo(w, 0)
      ..lineTo(w, h * 0.14)
      ..cubicTo(
        w * (rightStart + (1 - rightStart) * 0.68),
        h * 0.06,
        w * (rightStart + (1 - rightStart) * 0.34),
        h * 0.14,
        w * rightStart,
        h * 0.04,
      )
      ..close();
    canvas.drawPath(rightTopPath, rightTopWave);

    final rightBottomBack = Paint()
      ..color = AdminArcticPalette.iceBlue.withValues(alpha: 0.42)
      ..style = PaintingStyle.fill;
    final rightBottomBackPath = Path()
      ..moveTo(w * math.max(0.0, rightStart - 0.015), h * 0.89)
      ..cubicTo(
        w * (rightStart + (1 - rightStart) * 0.36),
        h * 0.96,
        w * (rightStart + (1 - rightStart) * 0.70),
        h * 0.80,
        w,
        h * 0.87,
      )
      ..lineTo(w, h)
      ..lineTo(w * math.max(0.0, rightStart - 0.015), h)
      ..close();
    canvas.drawPath(rightBottomBackPath, rightBottomBack);

    final rightBottomFront = Paint()
      ..color = AdminArcticPalette.glacierBlue.withValues(alpha: 0.18)
      ..style = PaintingStyle.fill;
    final rightBottomFrontPath = Path()
      ..moveTo(w * math.max(0.0, splitRatio - 0.025), h * 0.94)
      ..cubicTo(
        w * (splitRatio + (1 - splitRatio) * 0.40),
        h * 0.89,
        w * (splitRatio + (1 - splitRatio) * 0.72),
        h * 0.98,
        w,
        h * 0.92,
      )
      ..lineTo(w, h)
      ..lineTo(w * math.max(0.0, splitRatio - 0.025), h)
      ..close();
    canvas.drawPath(rightBottomFrontPath, rightBottomFront);

    // 2. Full-height Dark Arctic panel flush with the left, top-left, and bottom-left edges
    final panelPath = Path()
      ..moveTo(0, 0)
      ..lineTo(w * splitRatio, 0)
      ..cubicTo(
        w * (splitRatio + 0.017),
        h * 0.28,
        w * math.max(0.0, splitRatio - 0.020),
        h * 0.72,
        w * splitRatio,
        h,
      )
      ..lineTo(0, h)
      ..close();

    final panelRect = Rect.fromLTWH(0, 0, w * (splitRatio + 0.03), h);
    final panelPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          AdminArcticPalette.deepArctic,
          AdminArcticPalette.oceanBlue,
          Color(0xFF0E496B),
        ],
      ).createShader(panelRect)
      ..style = PaintingStyle.fill;

    canvas.drawPath(panelPath, panelPaint);

    // 3. Smooth continuous wave accents clipped cleanly inside the dark panel
    canvas.save();
    canvas.clipPath(panelPath);

    final topInternalWave = Paint()
      ..color = AdminArcticPalette.arcticBlue.withValues(alpha: 0.22)
      ..style = PaintingStyle.fill;
    final topInternalPath = Path()
      ..moveTo(0, 0)
      ..lineTo(w * internalEdge, 0)
      ..lineTo(w * internalEdge, h * 0.12)
      ..cubicTo(
        w * (internalEdge * 0.65),
        h * 0.20,
        w * (internalEdge * 0.31),
        h * 0.06,
        0,
        h * 0.16,
      )
      ..close();
    canvas.drawPath(topInternalPath, topInternalWave);

    final bottomInternalWave = Paint()
      ..color = AdminArcticPalette.arcticBlue.withValues(alpha: 0.24)
      ..style = PaintingStyle.fill;
    final bottomInternalPath = Path()
      ..moveTo(0, h * 0.84)
      ..cubicTo(
        w * (internalEdge * 0.35),
        h * 0.76,
        w * (internalEdge * 0.65),
        h * 0.92,
        w * internalEdge,
        h * 0.82,
      )
      ..lineTo(w * internalEdge, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(bottomInternalPath, bottomInternalWave);

    final bottomSheen = Paint()
      ..color = AdminArcticPalette.glacierBlue.withValues(alpha: 0.14)
      ..style = PaintingStyle.fill;
    final bottomSheenPath = Path()
      ..moveTo(0, h * 0.91)
      ..cubicTo(
        w * (internalEdge * 0.38),
        h * 0.96,
        w * (internalEdge * 0.69),
        h * 0.87,
        w * internalEdge,
        h * 0.93,
      )
      ..lineTo(w * internalEdge, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(bottomSheenPath, bottomSheen);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _DesktopSplitWavePainter oldDelegate) =>
      oldDelegate.splitRatio != splitRatio;
}

/// Feature highlight row displayed inside [LoginBrandingPanel] on desktop/landscape tablet.
class LoginFeatureItem extends StatelessWidget {
  const LoginFeatureItem({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    this.compact = false,
  });

  final IconData icon;
  final String title;
  final String description;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: compact ? 40 : 44,
          height: compact ? 40 : 44,
          decoration: BoxDecoration(
            color: AdminArcticPalette.arcticBlue.withValues(alpha: 0.36),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: AdminArcticPalette.glacierBlue.withValues(alpha: 0.45),
            ),
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: compact ? 20 : 21, color: Colors.white),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: compact ? 14.5 : 15.5,
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                  fontFamilyFallback: AdminArcticPalette.fontFallback,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                description,
                style: TextStyle(
                  color: AdminArcticPalette.iceBlue.withValues(alpha: 0.92),
                  fontSize: compact ? 12.5 : 13.5,
                  fontWeight: FontWeight.w500,
                  height: 1.35,
                  fontFamilyFallback: AdminArcticPalette.fontFallback,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Dark Arctic branding column rendered over [ArcticSplitLoginBackground].
class LoginBrandingPanel extends StatelessWidget {
  const LoginBrandingPanel({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      right: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final showIllustration = constraints.maxHeight >= 560;
          final horizontalPad = compact ? 28.0 : 44.0;
          final verticalPad = compact ? 24.0 : 32.0;

          return SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: horizontalPad,
              vertical: verticalPad,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: math.max(
                  0.0,
                  constraints.maxHeight - verticalPad * 2,
                ),
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 360),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Centered logo, heading, and subtitle matching reference
                      McqProArcticLogo(
                        size: compact ? 64 : 74,
                        onDark: true,
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'MCQ Pro',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: compact ? 26 : 30,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                          height: 1.1,
                          fontFamilyFallback: AdminArcticPalette.fontFallback,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Online Learning Platform',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AdminArcticPalette.iceBlue.withValues(
                            alpha: 0.92,
                          ),
                          fontSize: compact ? 13.5 : 14.5,
                          fontWeight: FontWeight.w600,
                          fontFamilyFallback: AdminArcticPalette.fontFallback,
                        ),
                      ),

                      SizedBox(height: compact ? 24 : 30),

                      // Three feature highlights aligned together
                      LoginFeatureItem(
                        icon: AppIcons.assignmentDone,
                        title: 'MCQ Practice & Tests',
                        description:
                            'Attempt topic-wise and full-length tests.',
                        compact: compact,
                      ),
                      SizedBox(height: compact ? 16 : 20),
                      LoginFeatureItem(
                        icon: AppIcons.menuBook,
                        title: 'Study Materials',
                        description: 'Access curated notes and resources.',
                        compact: compact,
                      ),
                      SizedBox(height: compact ? 16 : 20),
                      LoginFeatureItem(
                        icon: AppIcons.analytics,
                        title: 'Track Your Progress',
                        description:
                            'Monitor performance and improve learning.',
                        compact: compact,
                      ),

                      if (showIllustration) ...[
                        SizedBox(height: compact ? 18 : 26),
                        ArcticEducationIllustration(
                          width: compact ? 170 : 196,
                          height: compact ? 116 : 134,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Reusable vector books, graduation cap, and leaf botanical illustration for dark branding panels.
class ArcticEducationIllustration extends StatelessWidget {
  const ArcticEducationIllustration({
    super.key,
    this.width = 196,
    this.height = 134,
  });

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: const RepaintBoundary(
        child: CustomPaint(painter: _LoginEducationIllustrationPainter()),
      ),
    );
  }
}

class _LoginEducationIllustrationPainter extends CustomPainter {
  const _LoginEducationIllustrationPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Botanical leaf sprigs behind stacked books matching reference
    final leafPaint = Paint()
      ..color = AdminArcticPalette.oceanBlue.withValues(alpha: 0.9)
      ..style = PaintingStyle.fill;
    final stemPaint = Paint()
      ..color = AdminArcticPalette.arcticBlue.withValues(alpha: 0.72)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    final stemPath = Path()
      ..moveTo(w * 0.16, h * 0.86)
      ..quadraticBezierTo(w * 0.08, h * 0.62, w * 0.12, h * 0.36);
    canvas.drawPath(stemPath, stemPaint);

    void drawLeaf(Offset base, double angle, double len) {
      canvas.save();
      canvas.translate(base.dx, base.dy);
      canvas.rotate(angle);
      final p = Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(len * 0.5, -len * 0.42, len, 0)
        ..quadraticBezierTo(len * 0.5, len * 0.42, 0, 0);
      canvas.drawPath(p, leafPaint);
      canvas.restore();
    }

    drawLeaf(Offset(w * 0.13, h * 0.68), -0.9, 19);
    drawLeaf(Offset(w * 0.11, h * 0.54), -1.1, 17);
    drawLeaf(Offset(w * 0.12, h * 0.42), -1.35, 15);
    drawLeaf(Offset(w * 0.15, h * 0.59), -2.2, 15);

    final bottomCover = Paint()..color = AdminArcticPalette.arcticBlue;
    final bottomPages = Paint()..color = AdminArcticPalette.iceBlue;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.14, h * 0.72, w * 0.76, h * 0.18),
        const Radius.circular(8),
      ),
      bottomCover,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.24, h * 0.745, w * 0.63, h * 0.13),
        const Radius.circular(5),
      ),
      bottomPages,
    );

    final pageLine = Paint()
      ..color = AdminArcticPalette.glacierBlue.withValues(alpha: 0.72)
      ..strokeWidth = 1.4;
    canvas.drawLine(
      Offset(w * 0.28, h * 0.79),
      Offset(w * 0.82, h * 0.79),
      pageLine,
    );
    canvas.drawLine(
      Offset(w * 0.28, h * 0.835),
      Offset(w * 0.82, h * 0.835),
      pageLine,
    );

    final topCover = Paint()..color = AdminArcticPalette.glacierBlue;
    final topPages = Paint()..color = AdminArcticPalette.frostWhite;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.18, h * 0.54, w * 0.68, h * 0.16),
        const Radius.circular(8),
      ),
      topCover,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.27, h * 0.565, w * 0.56, h * 0.11),
        const Radius.circular(5),
      ),
      topPages,
    );

    final capBase = Paint()..color = AdminArcticPalette.oceanBlue;
    final capCrown = Path()
      ..moveTo(w * 0.34, h * 0.38)
      ..lineTo(w * 0.34, h * 0.51)
      ..quadraticBezierTo(w * 0.52, h * 0.57, w * 0.7, h * 0.51)
      ..lineTo(w * 0.7, h * 0.38)
      ..close();
    canvas.drawPath(capCrown, capBase);

    final mortarTop = Paint()..color = AdminArcticPalette.glacierBlue;
    final mortarEdge = Paint()
      ..color = AdminArcticPalette.iceBlue.withValues(alpha: 0.82)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    final diamond = Path()
      ..moveTo(w * 0.52, h * 0.14)
      ..lineTo(w * 0.86, h * 0.31)
      ..lineTo(w * 0.52, h * 0.45)
      ..lineTo(w * 0.18, h * 0.31)
      ..close();
    canvas.drawPath(diamond, mortarTop);
    canvas.drawPath(diamond, mortarEdge);

    final tasselPaint = Paint()
      ..color = AdminArcticPalette.iceBlue
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(
      Offset(w * 0.52, h * 0.3),
      3.5,
      Paint()..color = AdminArcticPalette.frostWhite,
    );
    final cord = Path()
      ..moveTo(w * 0.52, h * 0.3)
      ..lineTo(w * 0.74, h * 0.37)
      ..lineTo(w * 0.74, h * 0.52);
    canvas.drawPath(cord, tasselPaint);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.715, h * 0.5, 5.5, 11),
        const Radius.circular(3),
      ),
      Paint()..color = AdminArcticPalette.iceBlue,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Shared Arctic Ice permanently labeled input field.
class ArcticTextFormField extends StatelessWidget {
  const ArcticTextFormField({
    super.key,
    required this.label,
    required this.hintText,
    required this.controller,
    required this.prefixIcon,
    this.focusNode,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.none,
    this.textInputAction,
    this.autofillHints,
    this.obscureText = false,
    this.enabled = true,
    this.readOnly = false,
    this.helperText,
    this.fillColor,
    this.borderRadius = 13.0,
    this.suffixIcon,
    this.validator,
    this.onFieldSubmitted,
    this.minHeight = 54.0,
    this.labelFontSize = 14.0,
    this.labelSpacing = 8.0,
    this.contentPadding = const EdgeInsets.symmetric(
      horizontal: 16,
      vertical: 16,
    ),
  });

  final String label;
  final String hintText;
  final TextEditingController controller;
  final IconData prefixIcon;
  final FocusNode? focusNode;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final bool obscureText;
  final bool enabled;
  final bool readOnly;
  final String? helperText;
  final Color? fillColor;
  final double borderRadius;
  final Widget? suffixIcon;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onFieldSubmitted;
  final double minHeight;
  final double labelFontSize;
  final double labelSpacing;
  final EdgeInsetsGeometry contentPadding;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    final isFocused = focusNode?.hasFocus ?? false;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: labelFontSize,
            fontWeight: FontWeight.w500,
            color: AdminArcticPalette.deepArctic,
            fontFamilyFallback: AdminArcticPalette.fontFallback,
          ),
        ),
        SizedBox(height: labelSpacing),
        TextFormField(
          controller: controller,
          focusNode: focusNode,
          obscureText: obscureText,
          enabled: enabled,
          readOnly: readOnly,
          keyboardType: keyboardType,
          textCapitalization: textCapitalization,
          textInputAction: textInputAction,
          autofillHints: autofillHints,
          validator: validator,
          onFieldSubmitted: onFieldSubmitted,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: enabled
                ? AdminArcticPalette.deepArctic
                : AdminArcticPalette.textSecondary,
            fontFamilyFallback: AdminArcticPalette.fontFallback,
          ),
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AdminArcticPalette.textMuted,
            ),
            helperText: helperText,
            helperMaxLines: 2,
            helperStyle: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: AdminArcticPalette.textSecondary,
            ),
            filled: true,
            fillColor: fillColor ?? ArcticLoginPalette.inputSurface,
            constraints: BoxConstraints(minHeight: minHeight),
            contentPadding: contentPadding,
            prefixIcon: Icon(
              prefixIcon,
              size: 20,
              color: !enabled
                  ? AdminArcticPalette.oceanBlue.withValues(alpha: 0.72)
                  : isFocused
                  ? ArcticLoginPalette.inputFocusedBorder
                  : AdminArcticPalette.textSecondary,
            ),
            suffixIcon: suffixIcon,
            errorMaxLines: 2,
            border: OutlineInputBorder(
              borderRadius: radius,
              borderSide: const BorderSide(
                color: ArcticLoginPalette.inputBorder,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: radius,
              borderSide: const BorderSide(
                color: ArcticLoginPalette.inputBorder,
              ),
            ),
            disabledBorder: OutlineInputBorder(
              borderRadius: radius,
              borderSide: const BorderSide(
                color: ArcticLoginPalette.inputBorder,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: radius,
              borderSide: const BorderSide(
                color: ArcticLoginPalette.inputFocusedBorder,
                width: 1.7,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: radius,
              borderSide: const BorderSide(
                color: AdminArcticPalette.error,
                width: 1.3,
              ),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: radius,
              borderSide: const BorderSide(
                color: AdminArcticPalette.error,
                width: 1.7,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Arctic Ice permanently labeled password field with visibility toggle.
class ArcticPasswordField extends StatelessWidget {
  const ArcticPasswordField({
    super.key,
    required this.controller,
    required this.obscureText,
    required this.onToggleVisibility,
    this.label = 'Password',
    this.hintText = 'Enter your password',
    this.prefixIcon = AppIcons.lockOutline,
    this.textInputAction = TextInputAction.done,
    this.autofillHints = const [AutofillHints.password],
    this.focusNode,
    this.validator,
    this.onFieldSubmitted,
    this.minHeight = 54.0,
    this.labelFontSize = 14.0,
    this.labelSpacing = 8.0,
    this.contentPadding = const EdgeInsets.symmetric(
      horizontal: 16,
      vertical: 16,
    ),
  });

  final TextEditingController controller;
  final bool obscureText;
  final VoidCallback onToggleVisibility;
  final String label;
  final String hintText;
  final IconData prefixIcon;
  final TextInputAction textInputAction;
  final Iterable<String>? autofillHints;
  final FocusNode? focusNode;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onFieldSubmitted;
  final double minHeight;
  final double labelFontSize;
  final double labelSpacing;
  final EdgeInsetsGeometry contentPadding;

  @override
  Widget build(BuildContext context) {
    return ArcticTextFormField(
      label: label,
      hintText: hintText,
      controller: controller,
      focusNode: focusNode,
      prefixIcon: prefixIcon,
      obscureText: obscureText,
      textInputAction: textInputAction,
      autofillHints: autofillHints,
      minHeight: minHeight,
      labelFontSize: labelFontSize,
      labelSpacing: labelSpacing,
      contentPadding: contentPadding,
      validator: validator,
      onFieldSubmitted: onFieldSubmitted,
      suffixIcon: IconButton(
        tooltip: obscureText ? 'Show password' : 'Hide password',
        onPressed: onToggleVisibility,
        constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
        visualDensity: VisualDensity.compact,
        icon: Icon(
          obscureText ? AppIcons.visibilityOff : AppIcons.visibility,
          size: 20,
          color: AdminArcticPalette.textSecondary,
        ),
      ),
    );
  }
}

/// Full-width Ocean Blue to Arctic Blue CTA button with stable dimensions.
class ArcticPrimaryButton extends StatefulWidget {
  const ArcticPrimaryButton({
    super.key,
    required this.label,
    required this.isLoading,
    required this.onPressed,
    this.icon = AppIcons.arrowForward,
    this.borderRadius = 999.0,
    this.height = 56.0,
    this.leadingIcon = false,
  });

  final String label;
  final bool isLoading;
  final VoidCallback onPressed;
  final IconData icon;
  final double borderRadius;
  final double height;
  final bool leadingIcon;

  @override
  State<ArcticPrimaryButton> createState() => _ArcticPrimaryButtonState();
}

class _ArcticPrimaryButtonState extends State<ArcticPrimaryButton> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final disabled = widget.isLoading;
    final radius = BorderRadius.circular(widget.borderRadius);

    return MouseRegion(
      cursor: disabled ? SystemMouseCursors.basic : SystemMouseCursors.click,
      onEnter: disabled ? null : (_) => setState(() => _hovered = true),
      onExit: disabled ? null : (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: widget.height,
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: radius,
          gradient: LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: disabled
                ? [
                    AdminArcticPalette.oceanBlue.withValues(alpha: 0.65),
                    AdminArcticPalette.arcticBlue.withValues(alpha: 0.65),
                  ]
                : _hovered
                ? const [Color(0xFF0B415E), Color(0xFF197291)]
                : const [
                    AdminArcticPalette.oceanBlue,
                    AdminArcticPalette.arcticBlue,
                  ],
          ),
          border: _focused
              ? Border.all(color: AdminArcticPalette.iceBlue, width: 2)
              : null,
          boxShadow: [
            BoxShadow(
              color: AdminArcticPalette.deepArctic.withValues(
                alpha: disabled ? 0.04 : (_hovered ? 0.14 : 0.08),
              ),
              blurRadius: _hovered ? 12 : 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: radius,
          child: InkWell(
            onTap: disabled ? null : widget.onPressed,
            onFocusChange: (focused) {
              if (_focused != focused) setState(() => _focused = focused);
            },
            borderRadius: radius,
            splashColor: Colors.white.withValues(alpha: 0.18),
            highlightColor: Colors.white.withValues(alpha: 0.08),
            child: Center(
              child: widget.isLoading
                  ? const SpinKitThreeBounce(color: Colors.white, size: 20)
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: widget.leadingIcon
                          ? [
                              Icon(widget.icon, color: Colors.white, size: 19),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  widget.label,
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 1,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.2,
                                    fontFamilyFallback:
                                        AdminArcticPalette.fontFallback,
                                  ),
                                ),
                              ),
                            ]
                          : [
                              Flexible(
                                child: Text(
                                  widget.label,
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 1,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.2,
                                    fontFamilyFallback:
                                        AdminArcticPalette.fontFallback,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Icon(widget.icon, color: Colors.white, size: 19),
                            ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Centered white login card containing ONLY the required email/password fields & actions.
class LoginFormCard extends StatelessWidget {
  const LoginFormCard({
    super.key,
    required this.formKey,
    required this.emailController,
    required this.passwordController,
    required this.emailFocusNode,
    required this.passwordFocusNode,
    required this.obscurePassword,
    required this.isLoading,
    required this.isMobile,
    required this.onTogglePasswordVisibility,
    required this.onSubmit,
    required this.onCreateAccount,
    this.centerHeading = false,
    this.emailValidator,
    this.passwordValidator,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final FocusNode emailFocusNode;
  final FocusNode passwordFocusNode;
  final bool obscurePassword;
  final bool isLoading;
  final bool isMobile;
  final bool centerHeading;
  final VoidCallback onTogglePasswordVisibility;
  final VoidCallback onSubmit;
  final VoidCallback onCreateAccount;
  final FormFieldValidator<String>? emailValidator;
  final FormFieldValidator<String>? passwordValidator;

  @override
  Widget build(BuildContext context) {
    const radius = 24.0;
    final padding = isMobile
        ? const EdgeInsets.all(22)
        : const EdgeInsets.all(32);

    return Container(
      decoration: BoxDecoration(
        color: AdminArcticPalette.cardSurface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: AdminArcticPalette.cardBorder.withValues(alpha: 0.9),
        ),
        boxShadow: [
          BoxShadow(
            color: AdminArcticPalette.deepArctic.withValues(alpha: 0.055),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: padding,
      child: AutofillGroup(
        child: Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Column(
                crossAxisAlignment: centerHeading
                    ? CrossAxisAlignment.center
                    : CrossAxisAlignment.start,
                children: [
                  Text(
                    'Welcome Back',
                    textAlign: centerHeading
                        ? TextAlign.center
                        : TextAlign.start,
                    style: TextStyle(
                      fontSize: isMobile ? 25 : 30,
                      fontWeight: FontWeight.w800,
                      color: AdminArcticPalette.deepArctic,
                      letterSpacing: -0.3,
                      height: 1.15,
                      fontFamilyFallback: AdminArcticPalette.fontFallback,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Log in to continue learning',
                    textAlign: centerHeading
                        ? TextAlign.center
                        : TextAlign.start,
                    style: TextStyle(
                      fontSize: isMobile ? 14.5 : 15,
                      fontWeight: FontWeight.w500,
                      color: AdminArcticPalette.textSecondary,
                      fontFamilyFallback: AdminArcticPalette.fontFallback,
                    ),
                  ),
                ],
              ),
              SizedBox(height: isMobile ? 20 : 26),
              ArcticTextFormField(
                label: 'Email address',
                hintText: 'Enter your email address',
                controller: emailController,
                focusNode: emailFocusNode,
                prefixIcon: AppIcons.mailOutline,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [
                  AutofillHints.email,
                  AutofillHints.username,
                ],
                validator: emailValidator,
                onFieldSubmitted: (_) => passwordFocusNode.requestFocus(),
              ),
              SizedBox(height: isMobile ? 16 : 18),
              ArcticPasswordField(
                controller: passwordController,
                focusNode: passwordFocusNode,
                obscureText: obscurePassword,
                onToggleVisibility: onTogglePasswordVisibility,
                validator: passwordValidator,
                onFieldSubmitted: (_) => onSubmit(),
              ),
              SizedBox(height: isMobile ? 20 : 24),
              ArcticPrimaryButton(
                label: 'Log In',
                isLoading: isLoading,
                onPressed: onSubmit,
              ),
              SizedBox(height: isMobile ? 18 : 22),
              const Divider(
                height: 1,
                thickness: 1,
                color: AdminArcticPalette.cardBorder,
              ),
              SizedBox(height: isMobile ? 16 : 18),
              Center(
                child: Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 4,
                  children: [
                    const Text(
                      'New to MCQ Pro?',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: AdminArcticPalette.textSecondary,
                        fontFamilyFallback: AdminArcticPalette.fontFallback,
                      ),
                    ),
                    TextButton(
                      onPressed: isLoading ? null : onCreateAccount,
                      style: TextButton.styleFrom(
                        foregroundColor: ArcticLoginPalette.createAccountLink,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 4,
                        ),
                        minimumSize: const Size(0, 34),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        textStyle: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          fontFamilyFallback: AdminArcticPalette.fontFallback,
                        ),
                      ),
                      child: const Text('Create Account'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
