import 'package:flutter/material.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_theme.dart';

/// Arctic Ice confirmation dialog shown when signing out of the Admin Console.
class AdminSignOutDialog extends StatelessWidget {
  const AdminSignOutDialog({super.key});

  /// Shows the confirmation modal and returns `true` if the admin confirms sign out.
  static Future<bool> show(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      barrierColor: AdminArcticPalette.deepArctic.withValues(alpha: 0.45),
      builder: (_) => const AdminArcticThemeScope(
        child: AdminSignOutDialog(),
      ),
    );
    return result == true;
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Container(
          decoration: BoxDecoration(
            color: AdminArcticPalette.cardSurface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AdminArcticPalette.cardBorder),
            boxShadow: AdminArcticPalette.panelShadow,
          ),
          clipBehavior: Clip.antiAlias,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Compact dark Arctic wave header
                DecoratedBox(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AdminArcticPalette.deepArctic,
                        AdminArcticPalette.oceanBlue,
                        Color(0xFF0E4A65),
                      ],
                    ),
                  ),
                  child: Stack(
                    children: [
                      const Positioned.fill(
                        child: IgnorePointer(
                          child: CustomPaint(
                            painter: _SignOutHeaderWavePainter(),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 14, 10, 14),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.22),
                                ),
                              ),
                              alignment: Alignment.center,
                              child: const Icon(
                                AppIcons.logout,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Sign Out',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.2,
                                      height: 1.15,
                                      fontFamilyFallback:
                                          AdminArcticPalette.fontFallback,
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'Admin Console Session',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: AdminArcticPalette.iceBlue,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      fontFamilyFallback:
                                          AdminArcticPalette.fontFallback,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              onPressed: () => Navigator.pop(context, false),
                              tooltip: 'Close',
                              icon: Icon(
                                AppIcons.close,
                                size: 19,
                                color: Colors.white.withValues(alpha: 0.8),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Body confirmation & actions
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 18, 22, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Are you sure you want to log out of the admin panel?',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: AdminArcticPalette.textPrimary,
                          height: 1.45,
                          fontFamilyFallback: AdminArcticPalette.fontFallback,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AdminArcticPalette.innerPanelSurface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AdminArcticPalette.innerPanelBorder,
                          ),
                        ),
                        child: const Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: EdgeInsets.only(top: 1),
                              child: Icon(
                                AppIcons.security,
                                size: 16,
                                color: AdminArcticPalette.oceanBlue,
                              ),
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'You will need administrator credentials to sign back in.',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: AdminArcticPalette.textSecondary,
                                  height: 1.35,
                                  fontFamilyFallback:
                                      AdminArcticPalette.fontFallback,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: 44,
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor:
                                      AdminArcticPalette.textPrimary,
                                  backgroundColor:
                                      AdminArcticPalette.cardSurface,
                                  side: const BorderSide(
                                    color: AdminArcticPalette.cardBorder,
                                    width: 1.2,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                onPressed: () => Navigator.pop(context, false),
                                child: const Text(
                                  'Cancel',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: SizedBox(
                              height: 44,
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AdminArcticPalette.error,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shadowColor: Colors.transparent,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                onPressed: () => Navigator.pop(context, true),
                                icon: const Icon(AppIcons.logout, size: 17),
                                label: const Text(
                                  'Log Out',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SignOutHeaderWavePainter extends CustomPainter {
  const _SignOutHeaderWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final primaryWave = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..style = PaintingStyle.fill;
    final path = Path()
      ..moveTo(w * 0.48, 0)
      ..cubicTo(w * 0.66, h * 0.55, w * 0.84, h * 0.16, w, h * 0.72)
      ..lineTo(w, 0)
      ..close();
    canvas.drawPath(path, primaryWave);

    final subtleWave = Paint()
      ..color = AdminArcticPalette.iceBlue.withValues(alpha: 0.09)
      ..style = PaintingStyle.fill;
    final path2 = Path()
      ..moveTo(0, h)
      ..quadraticBezierTo(w * 0.25, h * 0.65, w * 0.55, h)
      ..close();
    canvas.drawPath(path2, subtleWave);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
