import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_arctic_card.dart';

enum AdminOverviewIllustrationType { students, teachers, tests, attempts }

/// Compact Arctic KPI card with top-left icon badge, large figure,
/// compact label, subtle Frost White wave tint, and light-blue vector glyph.
class AdminOverviewCard extends StatelessWidget {
  const AdminOverviewCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.badgeBackgroundColor,
    required this.badgeIconColor,
    this.illustrationType,
    this.iconWidget,
    this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color badgeBackgroundColor;
  final Color badgeIconColor;
  final AdminOverviewIllustrationType? illustrationType;
  final Widget? iconWidget;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return AdminArcticCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      backgroundDecoration: Stack(
        children: [
          const Positioned.fill(
            child: CustomPaint(painter: _CardFrostWavePainter()),
          ),
          Positioned(
            right: 8,
            top: 22,
            bottom: 20,
            child: Center(
              child: SizedBox(
                width: 54,
                height: 54,
                child: illustrationType == null
                    ? Icon(icon, size: 44, color: AdminArcticPalette.iceBlue)
                    : CustomPaint(
                        painter: _OverviewIllustrationPainter(
                          type: illustrationType!,
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: badgeBackgroundColor,
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: iconWidget ?? Icon(icon, color: badgeIconColor, size: 18),
          ),
          const SizedBox(height: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 54),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    maxLines: 1,
                    style: const TextStyle(
                      fontSize: 26,
                      height: 1.05,
                      fontWeight: FontWeight.w800,
                      color: AdminArcticPalette.textPrimary,
                      letterSpacing: -0.4,
                      fontFamilyFallback: AdminArcticPalette.fontFallback,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  label,
                  maxLines: 1,
                  style: const TextStyle(
                    color: AdminArcticPalette.textSecondary,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    fontFamilyFallback: AdminArcticPalette.fontFallback,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CardFrostWavePainter extends CustomPainter {
  const _CardFrostWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final primaryWave = Paint()
      ..color = AdminArcticPalette.frostWhite.withValues(alpha: 0.78)
      ..style = PaintingStyle.fill;
    final path1 = Path()
      ..moveTo(0, h * 0.78)
      ..cubicTo(w * 0.35, h * 0.62, w * 0.66, h * 0.90, w, h * 0.50)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(path1, primaryWave);

    final cornerGlow = Paint()
      ..color = AdminArcticPalette.iceBlue.withValues(alpha: 0.16)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(w * 0.92, h * 0.12), w * 0.22, cornerGlow);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _OverviewIllustrationPainter extends CustomPainter {
  const _OverviewIllustrationPainter({required this.type});

  final AdminOverviewIllustrationType type;

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width, size.height);
    canvas.save();
    canvas.translate((size.width - s) / 2, (size.height - s) / 2);

    switch (type) {
      case AdminOverviewIllustrationType.students:
        _paintStudents(canvas, s);
      case AdminOverviewIllustrationType.teachers:
        _paintTeachers(canvas, s);
      case AdminOverviewIllustrationType.tests:
        _paintTests(canvas, s);
      case AdminOverviewIllustrationType.attempts:
        _paintAttempts(canvas, s);
    }

    canvas.restore();
  }

  void _paintStudents(Canvas canvas, double s) {
    final sideFill = Paint()
      ..color = AdminArcticPalette.iceBlue.withValues(alpha: 0.95)
      ..style = PaintingStyle.fill;
    final centerFill = Paint()
      ..color = AdminArcticPalette.glacierBlue.withValues(alpha: 0.90)
      ..style = PaintingStyle.fill;

    // Left student
    canvas.drawCircle(Offset(s * 0.24, s * 0.38), s * 0.11, sideFill);
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(s * 0.08, s * 0.53, s * 0.32, s * 0.26),
        topLeft: Radius.circular(s * 0.14),
        topRight: Radius.circular(s * 0.14),
        bottomLeft: Radius.circular(s * 0.06),
        bottomRight: Radius.circular(s * 0.06),
      ),
      sideFill,
    );

    // Right student
    canvas.drawCircle(Offset(s * 0.76, s * 0.38), s * 0.11, sideFill);
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(s * 0.60, s * 0.53, s * 0.32, s * 0.26),
        topLeft: Radius.circular(s * 0.14),
        topRight: Radius.circular(s * 0.14),
        bottomLeft: Radius.circular(s * 0.06),
        bottomRight: Radius.circular(s * 0.06),
      ),
      sideFill,
    );

    // Center student (foreground)
    final rimPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.03;

    canvas.drawCircle(Offset(s * 0.50, s * 0.32), s * 0.135, centerFill);
    canvas.drawCircle(Offset(s * 0.50, s * 0.32), s * 0.135, rimPaint);

    final bodyRect = RRect.fromRectAndCorners(
      Rect.fromLTWH(s * 0.27, s * 0.49, s * 0.46, s * 0.34),
      topLeft: Radius.circular(s * 0.20),
      topRight: Radius.circular(s * 0.20),
      bottomLeft: Radius.circular(s * 0.08),
      bottomRight: Radius.circular(s * 0.08),
    );
    canvas.drawRRect(bodyRect, centerFill);
    canvas.drawRRect(bodyRect, rimPaint);
  }

  void _paintTeachers(Canvas canvas, double s) {
    // Presentation board
    final boardBg = Paint()
      ..color = AdminArcticPalette.frostWhite
      ..style = PaintingStyle.fill;
    final boardStroke = Paint()
      ..color = AdminArcticPalette.glacierBlue.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.045;

    final boardRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(s * 0.38, s * 0.18, s * 0.52, s * 0.38),
      Radius.circular(s * 0.06),
    );
    canvas.drawRRect(boardRect, boardBg);
    canvas.drawRRect(boardRect, boardStroke);

    // Stand leg
    canvas.drawLine(
      Offset(s * 0.64, s * 0.56),
      Offset(s * 0.64, s * 0.68),
      boardStroke,
    );

    // Teacher figure
    final personPaint = Paint()
      ..color = AdminArcticPalette.arcticBlue.withValues(alpha: 0.78)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(s * 0.26, s * 0.36), s * 0.115, personPaint);
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(s * 0.10, s * 0.52, s * 0.34, s * 0.31),
        topLeft: Radius.circular(s * 0.16),
        topRight: Radius.circular(s * 0.16),
        bottomLeft: Radius.circular(s * 0.06),
        bottomRight: Radius.circular(s * 0.06),
      ),
      personPaint,
    );

    // Pointer / arm towards board
    final armPaint = Paint()
      ..color = AdminArcticPalette.glacierBlue
      ..strokeWidth = s * 0.06
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(s * 0.36, s * 0.60),
      Offset(s * 0.54, s * 0.42),
      armPaint,
    );

    // Small secondary student dot
    final studentDot = Paint()
      ..color = AdminArcticPalette.glacierBlue.withValues(alpha: 0.85)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(s * 0.64, s * 0.74), s * 0.065, studentDot);
  }

  void _paintTests(Canvas canvas, double s) {
    final docFill = Paint()
      ..color = AdminArcticPalette.iceBlue.withValues(alpha: 0.90)
      ..style = PaintingStyle.fill;
    final linePaint = Paint()
      ..color = AdminArcticPalette.glacierBlue
      ..strokeWidth = s * 0.055
      ..strokeCap = StrokeCap.round;

    final docRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(s * 0.18, s * 0.16, s * 0.54, s * 0.68),
      Radius.circular(s * 0.08),
    );
    canvas.drawRRect(docRect, docFill);

    // Document lines
    canvas.drawLine(
      Offset(s * 0.30, s * 0.33),
      Offset(s * 0.60, s * 0.33),
      linePaint,
    );
    canvas.drawLine(
      Offset(s * 0.30, s * 0.46),
      Offset(s * 0.60, s * 0.46),
      linePaint,
    );
    canvas.drawLine(
      Offset(s * 0.30, s * 0.59),
      Offset(s * 0.48, s * 0.59),
      linePaint,
    );

    // Checkmark badge on bottom-right
    final checkCircle = Paint()
      ..color = AdminArcticPalette.glacierBlue
      ..style = PaintingStyle.fill;
    final checkCenter = Offset(s * 0.68, s * 0.72);
    canvas.drawCircle(checkCenter, s * 0.17, checkCircle);

    final checkStroke = Paint()
      ..color = AdminArcticPalette.oceanBlue
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.065
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final checkPath = Path()
      ..moveTo(s * 0.60, s * 0.72)
      ..lineTo(s * 0.66, s * 0.78)
      ..lineTo(s * 0.78, s * 0.64);
    canvas.drawPath(checkPath, checkStroke);
  }

  void _paintAttempts(Canvas canvas, double s) {
    final center = Offset(s * 0.48, s * 0.54);

    // Outer target ring
    canvas.drawCircle(
      center,
      s * 0.33,
      Paint()
        ..color = AdminArcticPalette.iceBlue.withValues(alpha: 0.9)
        ..style = PaintingStyle.fill,
    );
    // White ring
    canvas.drawCircle(
      center,
      s * 0.24,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.fill,
    );
    // Mid glacier ring
    canvas.drawCircle(
      center,
      s * 0.17,
      Paint()
        ..color = AdminArcticPalette.glacierBlue
        ..style = PaintingStyle.fill,
    );
    // Inner white + bullseye
    canvas.drawCircle(
      center,
      s * 0.10,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.fill,
    );
    canvas.drawCircle(
      center,
      s * 0.055,
      Paint()
        ..color = AdminArcticPalette.arcticBlue
        ..style = PaintingStyle.fill,
    );

    // Arrow shaft from top-right to center
    final arrowPaint = Paint()
      ..color = AdminArcticPalette.oceanBlue.withValues(alpha: 0.85)
      ..strokeWidth = s * 0.055
      ..strokeCap = StrokeCap.round;
    final tail = Offset(s * 0.84, s * 0.18);
    canvas.drawLine(tail, center, arrowPaint);

    // Arrow fletching
    final featherPaint = Paint()
      ..color = AdminArcticPalette.glacierBlue
      ..style = PaintingStyle.fill;
    final feather1 = Path()
      ..moveTo(s * 0.76, s * 0.26)
      ..lineTo(s * 0.77, s * 0.14)
      ..lineTo(s * 0.87, s * 0.15)
      ..close();
    final feather2 = Path()
      ..moveTo(s * 0.76, s * 0.26)
      ..lineTo(s * 0.88, s * 0.27)
      ..lineTo(s * 0.87, s * 0.15)
      ..close();
    canvas.drawPath(feather1, featherPaint);
    canvas.drawPath(feather2, featherPaint);
  }

  @override
  bool shouldRepaint(covariant _OverviewIllustrationPainter oldDelegate) =>
      oldDelegate.type != type;
}
