import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';

/// Arctic Ice palette constants dedicated to the Splash Screen.
class SplashArcticPalette {
  SplashArcticPalette._();

  static const Color darkNavy = Color(0xFF0C3448);
  static const Color primaryBlue = Color(0xFF0E506D);
  static const Color tealAccent = Color(0xFF087F9C);
  static const Color cyan = Color(0xFF58BEDB);
  static const Color lightCyan = Color(0xFFDDF3FA);
  static const Color background = Color(0xFFEDF8FC);
  static const Color white = Color(0xFFFFFFFF);
  static const Color primaryText = Color(0xFF102B3F);
  static const Color secondaryText = Color(0xFF607D8B);
}

/// Paints subtle translucent Arctic Ice waves, minimal geometric circles,
/// and a soft cyan glow behind the centered logo.
class ArcticSplashBackgroundPainter extends CustomPainter {
  const ArcticSplashBackgroundPainter({
    required this.entranceProgress,
    required this.ambientProgress,
    required this.logoCenter,
    required this.logoSize,
    required this.reduceMotion,
  });

  final double entranceProgress;
  final double ambientProgress;
  final Offset logoCenter;
  final double logoSize;
  final bool reduceMotion;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final fade = entranceProgress.clamp(0.0, 1.0);
    if (fade <= 0) return;

    final phase = reduceMotion ? 0.0 : ambientProgress * 2 * math.pi;

    // 1. Soft radial cyan highlight behind centered logo (zero heavy blur).
    final glowRadius =
        logoSize * (1.75 + (reduceMotion ? 0.0 : 0.08 * math.sin(phase)));
    final glowRect = Rect.fromCircle(center: logoCenter, radius: glowRadius);
    canvas.drawCircle(
      logoCenter,
      glowRadius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            SplashArcticPalette.cyan.withValues(alpha: 0.22 * fade),
            SplashArcticPalette.lightCyan.withValues(alpha: 0.34 * fade),
            SplashArcticPalette.background.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.45, 1.0],
        ).createShader(glowRect),
    );

    // 2. Minimal decorative circles with gentle ambient drift.
    final driftX = reduceMotion ? 0.0 : math.sin(phase) * 14.0;
    final driftY = reduceMotion ? 0.0 : math.cos(phase) * 10.0;

    canvas.drawCircle(
      Offset(w * 0.14 + driftX, h * 0.18 + driftY),
      math.min(w, h) * 0.14,
      Paint()
        ..color = SplashArcticPalette.lightCyan.withValues(alpha: 0.55 * fade),
    );
    canvas.drawCircle(
      Offset(w * 0.88 - driftX * 0.8, h * 0.24 - driftY),
      math.min(w, h) * 0.10,
      Paint()..color = SplashArcticPalette.cyan.withValues(alpha: 0.09 * fade),
    );

    // Subtle geometric ring halo around the logo area.
    canvas.drawCircle(
      logoCenter,
      logoSize * 0.92,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = SplashArcticPalette.cyan.withValues(alpha: 0.18 * fade),
    );

    // 3. Translucent bottom Arctic Ice wave layers with smooth slide-in.
    final waveOffsetY = (1.0 - Curves.easeOutCubic.transform(fade)) * 28.0;
    final waveDrift = reduceMotion ? 0.0 : math.sin(phase) * (w * 0.02);

    final backWavePath = Path()
      ..moveTo(0, h * 0.78 + waveOffsetY)
      ..cubicTo(
        w * 0.28 + waveDrift,
        h * 0.72 + waveOffsetY,
        w * 0.65 - waveDrift,
        h * 0.86 + waveOffsetY,
        w,
        h * 0.76 + waveOffsetY,
      )
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      backWavePath,
      Paint()
        ..color = SplashArcticPalette.cyan.withValues(alpha: 0.14 * fade)
        ..style = PaintingStyle.fill,
    );

    final midWavePath = Path()
      ..moveTo(0, h * 0.85 + waveOffsetY * 0.75)
      ..cubicTo(
        w * 0.34 - waveDrift,
        h * 0.92 + waveOffsetY * 0.75,
        w * 0.72 + waveDrift,
        h * 0.79 + waveOffsetY * 0.75,
        w,
        h * 0.87 + waveOffsetY * 0.75,
      )
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      midWavePath,
      Paint()
        ..color = SplashArcticPalette.lightCyan.withValues(alpha: 0.78 * fade)
        ..style = PaintingStyle.fill,
    );

    final frostHighlight = Path()
      ..moveTo(0, h * 0.92 + waveOffsetY * 0.5)
      ..cubicTo(
        w * 0.30,
        h * 0.89 + waveOffsetY * 0.5,
        w * 0.74,
        h * 0.96 + waveOffsetY * 0.5,
        w,
        h * 0.90 + waveOffsetY * 0.5,
      )
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      frostHighlight,
      Paint()
        ..color = SplashArcticPalette.white.withValues(alpha: 0.58 * fade)
        ..style = PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(covariant ArcticSplashBackgroundPainter oldDelegate) {
    return oldDelegate.entranceProgress != entranceProgress ||
        oldDelegate.ambientProgress != ambientProgress ||
        oldDelegate.logoCenter != logoCenter ||
        oldDelegate.logoSize != logoSize ||
        oldDelegate.reduceMotion != reduceMotion;
  }
}

/// Reveals `"MCQ PRO"` cleanly across sequential typing steps while reserving
/// full width/height from frame 0 so nothing shifts during typing.
class SplashTypingTitle extends StatelessWidget {
  const SplashTypingTitle({
    super.key,
    required this.title,
    required this.typingProgress,
    required this.ambientProgress,
    required this.fontSize,
    required this.showCursor,
    required this.baseStyle,
  });

  final String title;

  /// Normalized `0.0 -> 1.0` progress across Phase 3 (`1000-1800ms`).
  final double typingProgress;
  final double ambientProgress;
  final double fontSize;
  final bool showCursor;
  final TextStyle baseStyle;

  // Step counts that skip the whitespace pause cleanly:
  // M -> MC -> MCQ -> MCQ P -> MCQ PR -> MCQ PRO.
  static const List<int> _typingSteps = <int>[1, 2, 3, 5, 6, 7];

  @override
  Widget build(BuildContext context) {
    final style = baseStyle.copyWith(
      fontSize: fontSize,
      fontWeight: FontWeight.w900,
      letterSpacing: fontSize >= 42 ? 5.0 : 3.8,
      height: 1.15,
      color: SplashArcticPalette.darkNavy,
      fontFamilyFallback: AdminArcticPalette.fontFallback,
    );

    final progress = typingProgress.clamp(0.0, 1.0);
    if (progress <= 0.0 && !showCursor) {
      return Opacity(opacity: 0, child: Text(title, style: style));
    }

    int visibleLength = 0;
    if (title == 'MCQ PRO' && _typingSteps.isNotEmpty) {
      if (progress >= 1.0) {
        visibleLength = title.length;
      } else {
        final rawStep = (progress * _typingSteps.length).floor().clamp(
          0,
          _typingSteps.length - 1,
        );
        visibleLength = progress > 0.0 ? _typingSteps[rawStep] : 0;
      }
    } else {
      visibleLength = (progress * title.length).round().clamp(0, title.length);
    }

    final revealedText = title.substring(0, visibleLength);
    final hiddenSuffix = title.substring(visibleLength);

    // Measure revealed prefix width accurately so the cursor tracks every glyph
    // without moving the centered placeholder.
    final textScaler = MediaQuery.textScalerOf(context);
    double cursorLeft = 0;
    double textHeight = textScaler.scale(fontSize) * 1.15;
    if (showCursor) {
      final textPainter = TextPainter(
        text: TextSpan(text: revealedText, style: style),
        textDirection: Directionality.of(context),
        textScaler: textScaler,
        maxLines: 1,
      )..layout();
      cursorLeft = textPainter.width;
      textHeight = math.max(textHeight, textPainter.height);
    }

    final cursorBlink =
        0.45 + 0.55 * (0.5 + 0.5 * math.sin(ambientProgress * 2 * math.pi * 6));

    return Semantics(
      label: title,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Stack(
          alignment: Alignment.centerLeft,
          clipBehavior: Clip.none,
          children: [
            // Anchors complete text box width & height before animation starts.
            Opacity(
              opacity: 0,
              child: Text(title, maxLines: 1, style: style),
            ),
            ExcludeSemantics(
              child: RichText(
                maxLines: 1,
                textScaler: textScaler,
                text: TextSpan(
                  style: style,
                  children: [
                    TextSpan(
                      text: revealedText,
                      style: style.copyWith(
                        color: SplashArcticPalette.darkNavy,
                      ),
                    ),
                    TextSpan(
                      text: hiddenSuffix,
                      style: style.copyWith(color: Colors.transparent),
                    ),
                  ],
                ),
              ),
            ),
            if (showCursor)
              Positioned(
                left: cursorLeft + 2,
                top: textHeight * 0.14,
                bottom: textHeight * 0.16,
                child: Opacity(
                  opacity: cursorBlink,
                  child: Container(
                    width: 3,
                    decoration: BoxDecoration(
                      color: SplashArcticPalette.tealAccent,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Minimal Arctic Ice indeterminate loading bar with status caption.
class SplashLoadingIndicator extends StatelessWidget {
  const SplashLoadingIndicator({
    super.key,
    required this.ambientProgress,
    required this.width,
    required this.reduceMotion,
    required this.textStyle,
  });

  final double ambientProgress;
  final double width;
  final bool reduceMotion;
  final TextStyle textStyle;

  @override
  Widget build(BuildContext context) {
    final t = reduceMotion ? 0.35 : (ambientProgress * 2.2) % 1.0;
    final capsuleWidth = width * 0.38;
    final travel = width + capsuleWidth;
    final capsuleStart = (t * travel) - capsuleWidth;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: width,
          height: 4.5,
          decoration: BoxDecoration(
            color: SplashArcticPalette.lightCyan,
            borderRadius: BorderRadius.circular(999),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              Positioned(
                left: capsuleStart,
                top: 0,
                bottom: 0,
                width: capsuleWidth,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    gradient: const LinearGradient(
                      colors: [
                        SplashArcticPalette.darkNavy,
                        SplashArcticPalette.primaryBlue,
                        SplashArcticPalette.tealAccent,
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Preparing your workspace...',
          textAlign: TextAlign.center,
          style: textStyle.copyWith(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: SplashArcticPalette.secondaryText,
            letterSpacing: 0.25,
            fontFamilyFallback: AdminArcticPalette.fontFallback,
          ),
        ),
      ],
    );
  }
}

/// Expands a crisp Arctic Navy/Cyan circular reveal outward from the logo
/// during Phase 6 exit without white/black flash frames.
class CircularRevealTransitionPainter extends CustomPainter {
  const CircularRevealTransitionPainter({
    required this.progress,
    required this.center,
    required this.initialRadius,
  });

  final double progress;
  final Offset center;
  final double initialRadius;

  @override
  void paint(Canvas canvas, Size size) {
    final t = Curves.easeInOutCubic.transform(progress.clamp(0.0, 1.0));
    if (t <= 0.0) return;

    final maxDx = math.max(center.dx, size.width - center.dx);
    final maxDy = math.max(center.dy, size.height - center.dy);
    final maxRadius = math.sqrt(maxDx * maxDx + maxDy * maxDy) * 1.08;
    final currentRadius =
        initialRadius + (maxRadius - initialRadius) * t;

    final rect = Rect.fromCircle(center: center, radius: currentRadius);
    final rimMix = (t * 1.4).clamp(0.0, 1.0);
    final rimColor = Color.lerp(
      SplashArcticPalette.tealAccent,
      SplashArcticPalette.primaryBlue,
      rimMix,
    )!;

    canvas.drawCircle(
      center,
      currentRadius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            SplashArcticPalette.darkNavy,
            Color.lerp(
              SplashArcticPalette.primaryBlue,
              SplashArcticPalette.darkNavy,
              rimMix,
            )!,
            rimColor,
          ],
          stops: const [0.0, 0.72, 1.0],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant CircularRevealTransitionPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.center != center ||
        oldDelegate.initialRadius != initialRadius;
  }
}
