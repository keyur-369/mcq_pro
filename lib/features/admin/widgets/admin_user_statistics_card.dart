import 'package:flutter/material.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_arctic_card.dart';

enum AdminUserStatRole { student, teacher }

enum AdminUserStatStateKind { total, active, disabled }

/// Shared three-column KPI statistics row for Admin Students & Teachers directories.
class AdminUserStatisticsGrid extends StatelessWidget {
  const AdminUserStatisticsGrid({
    super.key,
    required this.role,
    required this.total,
    required this.active,
    required this.disabled,
    required this.isMobile,
  });

  final AdminUserStatRole role;
  final int total;
  final int active;
  final int disabled;
  final bool isMobile;

  @override
  Widget build(BuildContext context) {
    final gap = isMobile ? 10.0 : 14.0;
    return Row(
      children: [
        Expanded(
          child: AdminUserStatisticsCard(
            role: role,
            kind: AdminUserStatStateKind.total,
            value: total,
          ),
        ),
        SizedBox(width: gap),
        Expanded(
          child: AdminUserStatisticsCard(
            role: role,
            kind: AdminUserStatStateKind.active,
            value: active,
          ),
        ),
        SizedBox(width: gap),
        Expanded(
          child: AdminUserStatisticsCard(
            role: role,
            kind: AdminUserStatStateKind.disabled,
            value: disabled,
          ),
        ),
      ],
    );
  }
}

/// Shared Arctic Ice KPI card with responsive compact mode (`< 175px`),
/// top-left icon badge, large bold count, Frost wave, and vector illustration.
class AdminUserStatisticsCard extends StatelessWidget {
  const AdminUserStatisticsCard({
    super.key,
    required this.role,
    required this.kind,
    required this.value,
  });

  final AdminUserStatRole role;
  final AdminUserStatStateKind kind;
  final int value;

  @override
  Widget build(BuildContext context) {
    final config = _UserStatConfig.resolve(role: role, kind: kind);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 175;

        if (isCompact) {
          return Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AdminArcticPalette.cardSurface,
              borderRadius: BorderRadius.circular(AdminArcticPalette.cardRadius),
              border: Border.all(
                color: config.accentColor.withValues(alpha: 0.22),
              ),
              boxShadow: AdminArcticPalette.cardShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(config.icon, size: 20, color: config.accentColor),
                const SizedBox(height: 8),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '$value',
                    style: TextStyle(
                      fontSize: 22,
                      height: 1,
                      fontWeight: FontWeight.w800,
                      color: config.valueColor,
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  config.shortLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AdminArcticPalette.textSecondary,
                  ),
                ),
              ],
            ),
          );
        }

        final showIllustration = constraints.maxWidth >= 210;

        return AdminArcticCard(
          radius: AdminArcticPalette.cardRadius,
          borderColor: AdminArcticPalette.cardBorder,
          padding: const EdgeInsets.fromLTRB(18, 15, 16, 15),
          backgroundDecoration: Stack(
            children: [
              Positioned.fill(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _UserStatWavePainter(waveColor: config.waveColor),
                  ),
                ),
              ),
              if (showIllustration)
                Positioned(
                  right: 16,
                  bottom: 10,
                  child: SizedBox(
                    width: 66,
                    height: 54,
                    child: RepaintBoundary(
                      child: CustomPaint(
                        painter: _UserStatIllustrationPainter(
                          role: role,
                          kind: kind,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: config.iconBackgroundColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Icon(config.icon, size: 19, color: config.accentColor),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: EdgeInsets.only(right: showIllustration ? 64 : 0),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '$value',
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 30,
                      height: 1.05,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                      color: config.valueColor,
                      fontFamilyFallback: AdminArcticPalette.fontFallback,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Padding(
                padding: EdgeInsets.only(right: showIllustration ? 64 : 0),
                child: Text(
                  config.fullLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AdminArcticPalette.textPrimary,
                    fontFamilyFallback: AdminArcticPalette.fontFallback,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _UserStatConfig {
  const _UserStatConfig({
    required this.fullLabel,
    required this.shortLabel,
    required this.icon,
    required this.accentColor,
    required this.valueColor,
    required this.iconBackgroundColor,
    required this.waveColor,
  });

  final String fullLabel;
  final String shortLabel;
  final IconData icon;
  final Color accentColor;
  final Color valueColor;
  final Color iconBackgroundColor;
  final Color waveColor;

  static _UserStatConfig resolve({
    required AdminUserStatRole role,
    required AdminUserStatStateKind kind,
  }) {
    final isTeacher = role == AdminUserStatRole.teacher;
    final plural = isTeacher ? 'Teachers' : 'Students';

    switch (kind) {
      case AdminUserStatStateKind.total:
        return _UserStatConfig(
          fullLabel: 'Total $plural',
          shortLabel: 'Total',
          icon: isTeacher ? AppIcons.peopleAlt : AppIcons.groups,
          accentColor: AdminArcticPalette.arcticBlue,
          valueColor: AdminArcticPalette.deepArctic,
          iconBackgroundColor: const Color(0xFFDDF3FC),
          waveColor: AdminArcticPalette.frostWhite.withValues(alpha: 0.9),
        );
      case AdminUserStatStateKind.active:
        return _UserStatConfig(
          fullLabel: 'Active $plural',
          shortLabel: 'Active',
          icon: AppIcons.checkCircle,
          accentColor: AdminArcticPalette.success,
          valueColor: AdminArcticPalette.success,
          iconBackgroundColor: const Color(0xFFDCFCE7),
          waveColor: AdminArcticPalette.frostWhite.withValues(alpha: 0.85),
        );
      case AdminUserStatStateKind.disabled:
        return _UserStatConfig(
          fullLabel: 'Disabled $plural',
          shortLabel: 'Disabled',
          icon: AppIcons.block,
          accentColor: AdminArcticPalette.error,
          valueColor: AdminArcticPalette.error,
          iconBackgroundColor: const Color(0xFFFEE2E2),
          waveColor: AdminArcticPalette.frostWhite.withValues(alpha: 0.85),
        );
    }
  }
}

class _UserStatWavePainter extends CustomPainter {
  const _UserStatWavePainter({required this.waveColor});

  final Color waveColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final backPaint = Paint()
      ..color = waveColor
      ..style = PaintingStyle.fill;
    final backPath = Path()
      ..moveTo(w * 0.42, h)
      ..cubicTo(w * 0.56, h * 0.72, w * 0.78, h * 0.62, w, h * 0.25)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(backPath, backPaint);

    final accentPaint = Paint()
      ..color = AdminArcticPalette.iceBlue.withValues(alpha: 0.24)
      ..style = PaintingStyle.fill;
    final accentPath = Path()
      ..moveTo(w * 0.58, h)
      ..cubicTo(w * 0.72, h * 0.80, w * 0.88, h * 0.76, w, h * 0.48)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(accentPath, accentPaint);
  }

  @override
  bool shouldRepaint(covariant _UserStatWavePainter oldDelegate) =>
      oldDelegate.waveColor != waveColor;
}

class _UserStatIllustrationPainter extends CustomPainter {
  const _UserStatIllustrationPainter({required this.role, required this.kind});

  final AdminUserStatRole role;
  final AdminUserStatStateKind kind;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    switch (kind) {
      case AdminUserStatStateKind.total:
        if (role == AdminUserStatRole.teacher) {
          // Subtle classroom board + educator silhouette
          final boardPaint = Paint()
            ..color = AdminArcticPalette.iceBlue.withValues(alpha: 0.75)
            ..style = PaintingStyle.fill;
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(w * 0.42, h * 0.14, w * 0.52, h * 0.50),
              const Radius.circular(6),
            ),
            boardPaint,
          );
          _drawPerson(
            canvas,
            Offset(w * 0.34, h * 0.56),
            12.5,
            const Color(0xFF5DC0E6),
          );
        } else {
          _drawPerson(
            canvas,
            Offset(w * 0.24, h * 0.56),
            10.5,
            const Color(0xFF9EDBF2),
          );
          _drawPerson(
            canvas,
            Offset(w * 0.76, h * 0.56),
            10.5,
            const Color(0xFF9EDBF2),
          );
          _drawPerson(
            canvas,
            Offset(w * 0.50, h * 0.50),
            13.0,
            const Color(0xFF5DC0E6),
          );
        }
      case AdminUserStatStateKind.active:
        _drawPerson(
          canvas,
          Offset(w * 0.46, h * 0.50),
          13.0,
          const Color(0xFF6EE7B7),
        );
        final badgePos = Offset(w * 0.74, h * 0.70);
        canvas.drawCircle(badgePos, 9, Paint()..color = const Color(0xFF22C55E));
        final checkPaint = Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round;
        final p = Path()
          ..moveTo(badgePos.dx - 4, badgePos.dy + 0.5)
          ..lineTo(badgePos.dx - 1, badgePos.dy + 3.5)
          ..lineTo(badgePos.dx + 4.5, badgePos.dy - 3);
        canvas.drawPath(p, checkPaint);
      case AdminUserStatStateKind.disabled:
        _drawPerson(
          canvas,
          Offset(w * 0.28, h * 0.54),
          10.5,
          const Color(0xFFFCA5A5),
        );
        _drawPerson(
          canvas,
          Offset(w * 0.56, h * 0.48),
          12.5,
          const Color(0xFFF87171).withValues(alpha: 0.72),
        );
        final badgePos = Offset(w * 0.78, h * 0.70);
        canvas.drawCircle(badgePos, 9, Paint()..color = const Color(0xFFEF4444));
        final xPaint = Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(
          Offset(badgePos.dx - 3.5, badgePos.dy - 3.5),
          Offset(badgePos.dx + 3.5, badgePos.dy + 3.5),
          xPaint,
        );
        canvas.drawLine(
          Offset(badgePos.dx + 3.5, badgePos.dy - 3.5),
          Offset(badgePos.dx - 3.5, badgePos.dy + 3.5),
          xPaint,
        );
    }
  }

  void _drawPerson(Canvas canvas, Offset center, double scale, Color color) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    canvas.drawCircle(
      Offset(center.dx, center.dy - scale * 0.75),
      scale * 0.52,
      paint,
    );
    final torso = RRect.fromRectAndCorners(
      Rect.fromCenter(
        center: Offset(center.dx, center.dy + scale * 0.52),
        width: scale * 1.95,
        height: scale * 1.15,
      ),
      topLeft: Radius.circular(scale * 0.85),
      topRight: Radius.circular(scale * 0.85),
      bottomLeft: Radius.circular(scale * 0.28),
      bottomRight: Radius.circular(scale * 0.28),
    );
    canvas.drawRRect(torso, paint);
  }

  @override
  bool shouldRepaint(covariant _UserStatIllustrationPainter oldDelegate) =>
      oldDelegate.role != role || oldDelegate.kind != kind;
}
