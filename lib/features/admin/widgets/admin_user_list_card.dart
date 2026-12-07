import 'package:flutter/material.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_arctic_card.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_user_avatar.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_user_badges.dart';

/// Unified Arctic Ice list card shared between [StudentListCard] and [TeacherListCard]
/// with rounded-square avatar, status chip, 3-dot action menu, wrap badges, and wave art.
class AdminUserListCard extends StatelessWidget {
  const AdminUserListCard({
    super.key,
    required this.displayName,
    required this.email,
    required this.fallbackInitial,
    required this.isActive,
    required this.actionMenu,
    this.badges = const [],
    this.onTap,
    this.nameMaxLines = 1,
    this.emailMaxLines = 1,
  });

  final String displayName;
  final String email;
  final String fallbackInitial;
  final bool isActive;
  final Widget actionMenu;
  final List<Widget> badges;
  final VoidCallback? onTap;
  final int nameMaxLines;
  final int emailMaxLines;

  @override
  Widget build(BuildContext context) {
    return AdminArcticCard(
      radius: 16,
      color: AdminArcticPalette.cardSurface,
      borderColor: AdminArcticPalette.iceBlue,
      padding: EdgeInsets.zero,
      onTap: onTap,
      backgroundDecoration: const RepaintBoundary(
        child: CustomPaint(painter: _UserCardWavePainter()),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isCompact = constraints.maxWidth < 340;
          final avatarSize = isCompact ? 42.0 : 48.0;
          final avatarRadius = isCompact ? 12.0 : 14.0;
          final showDivider = !isCompact;
          final dividerHeight = badges.isEmpty ? 42.0 : 52.0;
          final actionReserve = isCompact ? 40.0 : 42.0;

          final emailRow = Padding(
            padding: EdgeInsets.only(right: badges.isEmpty ? actionReserve : 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Icon(
                  AppIcons.mailOutline,
                  size: 14,
                  color: AdminArcticPalette.oceanBlue,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    email,
                    maxLines: emailMaxLines,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: AdminArcticPalette.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          );

          return Padding(
            padding: EdgeInsets.symmetric(
              horizontal: isCompact ? 12 : 16,
              vertical: isCompact ? 11 : 13,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                AdminUserAvatar(
                  name: displayName,
                  fallbackInitial: fallbackInitial,
                  isActive: isActive,
                  size: avatarSize,
                  borderRadius: avatarRadius,
                ),
                if (showDivider) ...[
                  const SizedBox(width: 12),
                  Container(
                    width: 1,
                    height: dividerHeight,
                    color: AdminArcticPalette.cardBorder.withValues(alpha: 0.7),
                  ),
                  const SizedBox(width: 12),
                ] else
                  const SizedBox(width: 10),
                Expanded(
                  child: Stack(
                    children: [
                      ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 34),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Row 1: Name + Status pill (height sized to content, not 34px menu)
                            Padding(
                              padding: EdgeInsets.only(right: actionReserve),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Expanded(
                                    child: Text(
                                      displayName,
                                      maxLines: nameMaxLines,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: isCompact ? 15 : 16,
                                        fontWeight: FontWeight.w800,
                                        color: AdminArcticPalette.deepArctic,
                                        letterSpacing: -0.2,
                                        height: 1.2,
                                        fontFamilyFallback:
                                            AdminArcticPalette.fontFallback,
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: isCompact ? 6 : 8),
                                  AdminUserStatusBadge(
                                    isActive: isActive,
                                    compact: true,
                                  ),
                                ],
                              ),
                            ),

                            if (badges.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Padding(
                                padding: EdgeInsets.only(right: actionReserve),
                                child: Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: badges,
                                ),
                              ),
                              const SizedBox(height: 6),
                            ] else
                              const SizedBox(height: 4),

                            emailRow,
                          ],
                        ),
                      ),
                      Positioned(top: 0, right: 0, child: actionMenu),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _UserCardWavePainter extends CustomPainter {
  const _UserCardWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final backWave = Paint()
      ..color = AdminArcticPalette.frostWhite.withValues(alpha: 0.9)
      ..style = PaintingStyle.fill;
    final backPath = Path()
      ..moveTo(w * 0.58, h)
      ..cubicTo(w * 0.68, h * 0.68, w * 0.84, h * 0.78, w, h * 0.42)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(backPath, backWave);

    final frontWave = Paint()
      ..color = AdminArcticPalette.iceBlue.withValues(alpha: 0.42)
      ..style = PaintingStyle.fill;
    final frontPath = Path()
      ..moveTo(w * 0.68, h)
      ..cubicTo(w * 0.78, h * 0.76, w * 0.89, h * 0.84, w, h * 0.58)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(frontPath, frontWave);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
