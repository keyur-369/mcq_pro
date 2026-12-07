import 'package:flutter/material.dart';
import 'package:mcq_test_app/core/widgets/app_content_width.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';

/// Lightweight Arctic Ice page background with subtle native vector waves.
class AdminArcticBackground extends StatelessWidget {
  const AdminArcticBackground({
    super.key,
    required this.child,
    this.constrainContent = true,
    this.maxWidth = AdminBreakpoints.desktopContentMax,
    this.showHeaderWaves = false,
  });

  final Widget child;
  final bool constrainContent;
  final double maxWidth;
  final bool showHeaderWaves;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: [0.0, 0.35, 1.0],
          colors: [
            AdminArcticPalette.pageBackgroundTop,
            AdminArcticPalette.pageBackgroundMid,
            AdminArcticPalette.pageBackgroundBottom,
          ],
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _ArcticBackgroundWavesPainter(
                    showHeaderWaves: showHeaderWaves,
                  ),
                ),
              ),
            ),
          ),
          if (constrainContent)
            AppContentWidth(
              maxWidth: maxWidth,
              applyGutter: false,
              child: child,
            )
          else
            child,
        ],
      ),
    );
  }
}

class _ArcticBackgroundWavesPainter extends CustomPainter {
  const _ArcticBackgroundWavesPainter({this.showHeaderWaves = false});

  final bool showHeaderWaves;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    if (showHeaderWaves) {
      // Desktop / tablet top frost sweep matching Image 2 header wave
      final headerBase = Paint()
        ..color = Colors.white.withValues(alpha: 0.45)
        ..style = PaintingStyle.fill;
      final headerPath = Path()
        ..moveTo(0, 0)
        ..lineTo(w, 0)
        ..lineTo(w, h * 0.11)
        ..cubicTo(w * 0.72, h * 0.17, w * 0.34, h * 0.08, 0, h * 0.15)
        ..close();
      canvas.drawPath(headerPath, headerBase);

      final headerAccent = Paint()
        ..color = AdminArcticPalette.iceBlue.withValues(alpha: 0.25)
        ..style = PaintingStyle.fill;
      final headerAccentPath = Path()
        ..moveTo(w * 0.42, 0)
        ..quadraticBezierTo(w * 0.74, h * 0.13, w, h * 0.06)
        ..lineTo(w, 0)
        ..close();
      canvas.drawPath(headerAccentPath, headerAccent);
    } else {
      // Soft top-right frost sheen (mobile)
      final topMist = Paint()
        ..color = Colors.white.withValues(alpha: 0.32)
        ..style = PaintingStyle.fill;
      final topPath = Path()
        ..moveTo(w * 0.25, 0)
        ..quadraticBezierTo(w * 0.65, h * 0.14, w, h * 0.08)
        ..lineTo(w, 0)
        ..close();
      canvas.drawPath(topPath, topMist);
    }

    // Lower soft ice-blue wave
    final lowerIcePaint = Paint()
      ..color = AdminArcticPalette.iceBlue.withValues(alpha: 0.24)
      ..style = PaintingStyle.fill;
    final lowerIcePath = Path()
      ..moveTo(0, h * 0.78)
      ..cubicTo(w * 0.28, h * 0.70, w * 0.62, h * 0.86, w, h * 0.74)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(lowerIcePath, lowerIcePaint);

    // Bottom frost-white wave highlight
    final bottomFrostPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.52)
      ..style = PaintingStyle.fill;
    final bottomFrostPath = Path()
      ..moveTo(0, h * 0.87)
      ..cubicTo(w * 0.35, h * 0.94, w * 0.70, h * 0.80, w, h * 0.88)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(bottomFrostPath, bottomFrostPaint);
  }

  @override
  bool shouldRepaint(covariant _ArcticBackgroundWavesPainter oldDelegate) =>
      oldDelegate.showHeaderWaves != showHeaderWaves;
}
