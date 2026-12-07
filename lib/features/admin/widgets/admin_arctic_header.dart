import 'package:flutter/material.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/core/theme/app_tokens.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';

/// Dark-blue Arctic header with MCQ Pro branding, subtle wave decoration,
/// refresh/logout controls, and compact quick-action pills.
class AdminArcticHeader extends StatelessWidget {
  const AdminArcticHeader({
    super.key,
    required this.isLoading,
    required this.spinController,
    required this.onRefresh,
    required this.onSignOut,
    required this.onAddTeacher,
    required this.onOpenPasswordVault,
    required this.onOpenGeminiKeys,
    this.onOpenInstitutions,
  });

  final bool isLoading;
  final Animation<double> spinController;
  final VoidCallback onRefresh;
  final VoidCallback onSignOut;
  final VoidCallback onAddTeacher;
  final VoidCallback onOpenPasswordVault;
  final VoidCallback onOpenGeminiKeys;
  final VoidCallback? onOpenInstitutions;

  @override
  Widget build(BuildContext context) {
    const headerRadius = BorderRadius.vertical(bottom: Radius.circular(24));

    return Container(
      decoration: BoxDecoration(
        borderRadius: headerRadius,
        boxShadow: AdminArcticPalette.headerShadow,
      ),
      child: ClipRRect(
        borderRadius: headerRadius,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AdminArcticPalette.deepArctic,
                AdminArcticPalette.oceanBlue,
                Color(0xFF0E415E),
              ],
            ),
          ),
          child: Stack(
            children: [
              const Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(painter: _ArcticHeaderWavePainter()),
                ),
              ),
              SafeArea(
                bottom: false,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: AppBreakpoints.contentMax,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Top branding + actions row
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 10, 8, 0),
                          child: Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: AdminArcticPalette.arcticBlue
                                      .withValues(alpha: 0.42),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: AdminArcticPalette.iceBlue
                                        .withValues(alpha: 0.35),
                                    width: 1,
                                  ),
                                ),
                                child: const Icon(
                                  AppIcons.school,
                                  color: Colors.white,
                                  size: 22,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'MCQ Pro',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 19,
                                        fontWeight: FontWeight.w800,
                                        height: 1.1,
                                        fontFamilyFallback:
                                            AdminArcticPalette.fontFallback,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Admin Console',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: AdminArcticPalette.frostWhite
                                            .withValues(alpha: 0.85),
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w500,
                                        fontFamilyFallback:
                                            AdminArcticPalette.fontFallback,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Refresh All Data',
                                onPressed: isLoading ? null : onRefresh,
                                icon: RotationTransition(
                                  turns: spinController,
                                  child: const Icon(
                                    AppIcons.refresh,
                                    color: Colors.white,
                                    size: 22,
                                  ),
                                ),
                              ),
                              IconButton(
                                tooltip: 'Sign Out',
                                onPressed: onSignOut,
                                icon: const Icon(
                                  AppIcons.logout,
                                  color: Colors.white,
                                  size: 22,
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Compact quick-action buttons
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                          child: _QuickActionBar(
                            onAddTeacher: onAddTeacher,
                            onOpenPasswordVault: onOpenPasswordVault,
                            onOpenGeminiKeys: onOpenGeminiKeys,
                            onOpenInstitutions: onOpenInstitutions,
                          ),
                        ),

                        if (isLoading)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                minHeight: 3,
                                backgroundColor: Colors.white.withValues(
                                  alpha: 0.18,
                                ),
                                valueColor: const AlwaysStoppedAnimation(
                                  AdminArcticPalette.iceBlue,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickActionBar extends StatelessWidget {
  const _QuickActionBar({
    required this.onAddTeacher,
    required this.onOpenPasswordVault,
    required this.onOpenGeminiKeys,
    this.onOpenInstitutions,
  });

  final VoidCallback onAddTeacher;
  final VoidCallback onOpenPasswordVault;
  final VoidCallback onOpenGeminiKeys;
  final VoidCallback? onOpenInstitutions;

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(12.0);
    final hasInstitutions = onOpenInstitutions != null;

    return LayoutBuilder(
      builder: (context, constraints) {
        final fitsThreeInRow =
            !hasInstitutions &&
            constraints.maxWidth >= 320 &&
            textScale <= 15.0;
        final fitsFourInRow =
            hasInstitutions &&
            constraints.maxWidth >= 430 &&
            textScale <= 14.0;

        if (fitsFourInRow) {
          return Row(
            children: [
              Expanded(
                flex: 10,
                child: AdminHeaderQuickActionButton(
                  icon: AppIcons.personAdd,
                  label: 'Add Teacher',
                  onTap: onAddTeacher,
                  fitContent: true,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 12,
                child: AdminHeaderQuickActionButton(
                  icon: AppIcons.vpnKey,
                  label: 'Password Vault',
                  onTap: onOpenPasswordVault,
                  fitContent: true,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 10,
                child: AdminHeaderQuickActionButton(
                  icon: AppIcons.autoAwesome,
                  label: 'Gemini Keys',
                  onTap: onOpenGeminiKeys,
                  fitContent: true,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 9,
                child: AdminHeaderQuickActionButton(
                  icon: AppIcons.institution,
                  label: 'Institutes',
                  onTap: onOpenInstitutions!,
                  fitContent: true,
                ),
              ),
            ],
          );
        }

        if (fitsThreeInRow) {
          return Row(
            children: [
              Expanded(
                flex: 10,
                child: AdminHeaderQuickActionButton(
                  icon: AppIcons.personAdd,
                  label: 'Add Teacher',
                  onTap: onAddTeacher,
                  fitContent: true,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 12,
                child: AdminHeaderQuickActionButton(
                  icon: AppIcons.vpnKey,
                  label: 'Password Vault',
                  onTap: onOpenPasswordVault,
                  fitContent: true,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 10,
                child: AdminHeaderQuickActionButton(
                  icon: AppIcons.autoAwesome,
                  label: 'Gemini Keys',
                  onTap: onOpenGeminiKeys,
                  fitContent: true,
                ),
              ),
            ],
          );
        }

        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: [
              AdminHeaderQuickActionButton(
                icon: AppIcons.personAdd,
                label: 'Add Teacher',
                onTap: onAddTeacher,
              ),
              const SizedBox(width: 8),
              AdminHeaderQuickActionButton(
                icon: AppIcons.vpnKey,
                label: 'Password Vault',
                onTap: onOpenPasswordVault,
              ),
              const SizedBox(width: 8),
              AdminHeaderQuickActionButton(
                icon: AppIcons.autoAwesome,
                label: 'Gemini Keys',
                onTap: onOpenGeminiKeys,
              ),
              if (hasInstitutions) ...[
                const SizedBox(width: 8),
                AdminHeaderQuickActionButton(
                  icon: AppIcons.institution,
                  label: 'Institutes',
                  onTap: onOpenInstitutions!,
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// Compact ice-blue quick-action pill used in the Admin header.
class AdminHeaderQuickActionButton extends StatefulWidget {
  const AdminHeaderQuickActionButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.fitContent = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool fitContent;

  @override
  State<AdminHeaderQuickActionButton> createState() =>
      _AdminHeaderQuickActionButtonState();
}

class _AdminHeaderQuickActionButtonState
    extends State<AdminHeaderQuickActionButton> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final pillContent = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(widget.icon, size: 15, color: AdminArcticPalette.deepArctic),
        const SizedBox(width: 5),
        Text(
          widget.label,
          maxLines: 1,
          style: const TextStyle(
            color: AdminArcticPalette.deepArctic,
            fontSize: 12,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.1,
            fontFamilyFallback: AdminArcticPalette.fontFallback,
          ),
        ),
      ],
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _setPressed(true),
      onTapCancel: () => _setPressed(false),
      onTapUp: (_) => _setPressed(false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: widget.fitContent ? 8 : 12,
            vertical: 8.5,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                AdminArcticPalette.quickActionTop,
                AdminArcticPalette.quickActionBottom,
              ],
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.8),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: AdminArcticPalette.deepArctic.withValues(alpha: 0.18),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: widget.fitContent
              ? Center(
                  child: FittedBox(fit: BoxFit.scaleDown, child: pillContent),
                )
              : pillContent,
        ),
      ),
    );
  }
}

class _ArcticHeaderWavePainter extends CustomPainter {
  const _ArcticHeaderWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final wave1 = Paint()
      ..color = AdminArcticPalette.arcticBlue.withValues(alpha: 0.24)
      ..style = PaintingStyle.fill;
    final path1 = Path()
      ..moveTo(w * 0.28, 0)
      ..quadraticBezierTo(w * 0.56, h * 0.58, w, h * 0.26)
      ..lineTo(w, 0)
      ..close();
    canvas.drawPath(path1, wave1);

    final wave2 = Paint()
      ..color = AdminArcticPalette.glacierBlue.withValues(alpha: 0.14)
      ..style = PaintingStyle.fill;
    final path2 = Path()
      ..moveTo(0, h * 0.58)
      ..cubicTo(w * 0.34, h * 0.30, w * 0.68, h * 0.95, w, h * 0.54)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(path2, wave2);

    final wave3 = Paint()
      ..color = AdminArcticPalette.iceBlue.withValues(alpha: 0.08)
      ..style = PaintingStyle.fill;
    final path3 = Path()
      ..moveTo(w * 0.45, 0)
      ..cubicTo(w * 0.68, h * 0.32, w * 0.86, h * 0.18, w, h * 0.42)
      ..lineTo(w, 0)
      ..close();
    canvas.drawPath(path3, wave3);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
