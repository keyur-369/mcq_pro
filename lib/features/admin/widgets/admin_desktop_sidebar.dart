import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';

/// Collapsible Deep Arctic (#0B2A3D) sidebar for Tablet and Desktop layouts.
class AdminDesktopSidebar extends StatelessWidget {
  const AdminDesktopSidebar({
    super.key,
    required this.selectedTabIndex,
    required this.collapsed,
    required this.onSelectTab,
    required this.onOpenPasswordVault,
    required this.onOpenMaterials,
    required this.onOpenGeminiKeys,
    this.onOpenInstitutions,
    this.selectedSecondaryIndex,
  });

  final int selectedTabIndex;
  final int? selectedSecondaryIndex;
  final bool collapsed;
  final ValueChanged<int> onSelectTab;
  final VoidCallback onOpenPasswordVault;
  final VoidCallback onOpenMaterials;
  final VoidCallback onOpenGeminiKeys;
  final VoidCallback? onOpenInstitutions;

  static const double expandedWidth = 248.0;
  static const double collapsedWidth = 78.0;

  @override
  Widget build(BuildContext context) {
    final targetWidth = collapsed ? collapsedWidth : expandedWidth;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      width: targetWidth,
      decoration: BoxDecoration(
        color: AdminArcticPalette.deepArctic,
        boxShadow: [
          BoxShadow(
            color: AdminArcticPalette.deepArctic.withValues(alpha: 0.16),
            blurRadius: 16,
            offset: const Offset(2, 0),
          ),
        ],
      ),
      child: SafeArea(
        right: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final showExpandedText = constraints.maxWidth >= 180;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Branding block
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    showExpandedText ? 18 : 12,
                    18,
                    showExpandedText ? 16 : 12,
                    18,
                  ),
                  child: showExpandedText
                      ? Row(
                          children: [
                            _BrandLogoBox(),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text(
                                    'MCQ Pro',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 18,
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
                                      color: AdminArcticPalette.iceBlue
                                          .withValues(alpha: 0.85),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      fontFamilyFallback:
                                          AdminArcticPalette.fontFallback,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        )
                      : Center(child: _BrandLogoBox()),
                ),

                // Primary navigation
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Column(
                    children: [
                      _SidebarNavItem(
                        icon: AppIcons.analytics,
                        label: 'Analytics',
                        selected: selectedTabIndex == 0,
                        showLabel: showExpandedText,
                        onTap: () => onSelectTab(0),
                      ),
                      const SizedBox(height: 6),
                      _SidebarNavItem(
                        icon: AppIcons.peopleAlt,
                        label: 'Teachers',
                        selected: selectedTabIndex == 1,
                        showLabel: showExpandedText,
                        onTap: () => onSelectTab(1),
                      ),
                      const SizedBox(height: 6),
                      _SidebarNavItem(
                        icon: AppIcons.school,
                        label: 'Students',
                        selected: selectedTabIndex == 2,
                        showLabel: showExpandedText,
                        onTap: () => onSelectTab(2),
                      ),
                    ],
                  ),
                ),

                // Subtle divider between navigation groups
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: showExpandedText ? 18 : 16,
                    vertical: 16,
                  ),
                  child: Divider(
                    height: 1,
                    thickness: 1,
                    color: Colors.white.withValues(alpha: 0.14),
                  ),
                ),

                // Secondary navigation
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Column(
                    children: [
                      _SidebarNavItem(
                        icon: AppIcons.vpnKey,
                        label: 'Password Vault',
                        selected: selectedSecondaryIndex == 0,
                        showLabel: showExpandedText,
                        onTap: onOpenPasswordVault,
                      ),
                      const SizedBox(height: 6),
                      _SidebarNavItem(
                        icon: AppIcons.menuBook,
                        label: 'Study Materials',
                        selected: selectedSecondaryIndex == 1,
                        showLabel: showExpandedText,
                        onTap: onOpenMaterials,
                      ),
                      const SizedBox(height: 6),
                      _SidebarNavItem(
                        icon: AppIcons.autoAwesome,
                        label: 'Gemini Keys',
                        selected: selectedSecondaryIndex == 2,
                        showLabel: showExpandedText,
                        onTap: onOpenGeminiKeys,
                      ),
                      if (onOpenInstitutions != null) ...[
                        const SizedBox(height: 6),
                        _SidebarNavItem(
                          icon: AppIcons.institution,
                          label: 'Institutes',
                          selected: selectedSecondaryIndex == 3,
                          showLabel: showExpandedText,
                          onTap: onOpenInstitutions!,
                        ),
                      ],
                    ],
                  ),
                ),

                // Bottom educational illustration (shown when expanded & height allows)
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, area) {
                      if (!showExpandedText || area.maxHeight < 120) {
                        return const SizedBox.shrink();
                      }
                      final artHeight = math.min(136.0, area.maxHeight - 12);
                      return Align(
                        alignment: Alignment.bottomCenter,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(18, 6, 18, 16),
                          child: SizedBox(
                            width: 176,
                            height: artHeight,
                            child: const CustomPaint(
                              painter: _SidebarEducationIllustrationPainter(),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _BrandLogoBox extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AdminArcticPalette.arcticBlue.withValues(alpha: 0.85),
            AdminArcticPalette.oceanBlue,
          ],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AdminArcticPalette.glacierBlue.withValues(alpha: 0.45),
          width: 1,
        ),
      ),
      alignment: Alignment.center,
      child: const Icon(AppIcons.school, color: Colors.white, size: 22),
    );
  }
}

class _SidebarNavItem extends StatefulWidget {
  const _SidebarNavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.showLabel,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final bool showLabel;
  final VoidCallback onTap;

  @override
  State<_SidebarNavItem> createState() => _SidebarNavItemState();
}

class _SidebarNavItemState extends State<_SidebarNavItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final bgColor = widget.selected
        ? AdminArcticPalette.iceBlue
        : _hovered
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.transparent;

    final fgColor = widget.selected
        ? AdminArcticPalette.deepArctic
        : Colors.white.withValues(alpha: _hovered ? 1.0 : 0.88);

    final tile = Semantics(
      selected: widget.selected,
      button: true,
      label: widget.label,
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(12),
            mouseCursor: SystemMouseCursors.click,
            hoverColor: Colors.transparent,
            splashColor: AdminArcticPalette.glacierBlue.withValues(alpha: 0.25),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOutCubic,
              height: 44,
              padding: EdgeInsets.symmetric(
                horizontal: widget.showLabel ? 14 : 0,
              ),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: widget.showLabel
                  ? Row(
                      children: [
                        Icon(widget.icon, size: 19, color: fgColor),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            widget.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: fgColor,
                              fontSize: 13.5,
                              fontWeight: widget.selected
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                              fontFamilyFallback:
                                  AdminArcticPalette.fontFallback,
                            ),
                          ),
                        ),
                      ],
                    )
                  : Center(
                      child: Icon(widget.icon, size: 20, color: fgColor),
                    ),
            ),
          ),
        ),
      ),
    );

    if (!widget.showLabel) {
      return Tooltip(message: widget.label, child: tile);
    }
    return tile;
  }
}

/// Lightweight vector artwork of stacked books, graduation cap, and leaves
/// matching Image 2's sidebar bottom decoration.
class _SidebarEducationIllustrationPainter extends CustomPainter {
  const _SidebarEducationIllustrationPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Subtle botanical leaf sprigs on the left
    final leafPaint = Paint()
      ..color = AdminArcticPalette.oceanBlue.withValues(alpha: 0.85)
      ..style = PaintingStyle.fill;
    final stemPaint = Paint()
      ..color = AdminArcticPalette.arcticBlue.withValues(alpha: 0.65)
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

    drawLeaf(Offset(w * 0.12, h * 0.68), -0.9, 18);
    drawLeaf(Offset(w * 0.10, h * 0.54), -1.1, 16);
    drawLeaf(Offset(w * 0.11, h * 0.42), -1.35, 14);
    drawLeaf(Offset(w * 0.14, h * 0.59), -2.2, 14);

    // Bottom book (slightly wider)
    final bottomCover = Paint()..color = AdminArcticPalette.oceanBlue;
    final bottomPages = Paint()..color = AdminArcticPalette.iceBlue;
    final bottomBook = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.12, h * 0.72, w * 0.76, h * 0.18),
      const Radius.circular(6),
    );
    canvas.drawRRect(bottomBook, bottomCover);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.22, h * 0.745, w * 0.63, h * 0.13),
        const Radius.circular(4),
      ),
      bottomPages,
    );
    // Page lines
    final pageLine = Paint()
      ..color = AdminArcticPalette.glacierBlue.withValues(alpha: 0.7)
      ..strokeWidth = 1.4;
    canvas.drawLine(
      Offset(w * 0.26, h * 0.79),
      Offset(w * 0.80, h * 0.79),
      pageLine,
    );
    canvas.drawLine(
      Offset(w * 0.26, h * 0.83),
      Offset(w * 0.80, h * 0.83),
      pageLine,
    );

    // Top book
    final topCover = Paint()..color = AdminArcticPalette.arcticBlue;
    final topPages = Paint()..color = AdminArcticPalette.frostWhite;
    final topBook = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.18, h * 0.54, w * 0.68, h * 0.16),
      const Radius.circular(6),
    );
    canvas.drawRRect(topBook, topCover);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.27, h * 0.565, w * 0.56, h * 0.11),
        const Radius.circular(4),
      ),
      topPages,
    );
    canvas.drawLine(
      Offset(w * 0.30, h * 0.62),
      Offset(w * 0.79, h * 0.62),
      pageLine,
    );

    // Graduation cap crown
    final capBase = Paint()..color = AdminArcticPalette.oceanBlue;
    final capCrownPath = Path()
      ..moveTo(w * 0.33, h * 0.38)
      ..lineTo(w * 0.33, h * 0.51)
      ..quadraticBezierTo(w * 0.51, h * 0.57, w * 0.69, h * 0.51)
      ..lineTo(w * 0.69, h * 0.38)
      ..close();
    canvas.drawPath(capCrownPath, capBase);

    // Mortarboard diamond top
    final mortarTop = Paint()..color = AdminArcticPalette.glacierBlue;
    final mortarEdge = Paint()
      ..color = AdminArcticPalette.iceBlue.withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    final diamond = Path()
      ..moveTo(w * 0.51, h * 0.14)
      ..lineTo(w * 0.86, h * 0.31)
      ..lineTo(w * 0.51, h * 0.45)
      ..lineTo(w * 0.16, h * 0.31)
      ..close();
    canvas.drawPath(diamond, mortarTop);
    canvas.drawPath(diamond, mortarEdge);

    // Tassel cord & drop
    final tasselPaint = Paint()
      ..color = AdminArcticPalette.iceBlue
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(
      Offset(w * 0.51, h * 0.30),
      3.5,
      Paint()..color = AdminArcticPalette.frostWhite,
    );
    final tasselCord = Path()
      ..moveTo(w * 0.51, h * 0.30)
      ..lineTo(w * 0.73, h * 0.37)
      ..lineTo(w * 0.73, h * 0.52);
    canvas.drawPath(tasselCord, tasselPaint);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.705, h * 0.50, 5.5, 11),
        const Radius.circular(3),
      ),
      Paint()..color = AdminArcticPalette.iceBlue,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
