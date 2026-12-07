import 'package:flutter/material.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';

/// Compact horizontal header for Tablet and Desktop Admin Console views.
class AdminDesktopHeader extends StatelessWidget {
  const AdminDesktopHeader({
    super.key,
    required this.isSidebarCollapsed,
    required this.isLoading,
    required this.spinController,
    required this.onToggleSidebar,
    required this.onAddTeacher,
    required this.onRefresh,
    required this.onSignOut,
    this.horizontalPadding = AdminArcticPalette.screenPaddingDesktop,
  });

  final bool isSidebarCollapsed;
  final bool isLoading;
  final Animation<double> spinController;
  final VoidCallback onToggleSidebar;
  final VoidCallback onAddTeacher;
  final VoidCallback onRefresh;
  final VoidCallback onSignOut;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      left: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AdminBreakpoints.desktopContentMax,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final innerWidth =
                      constraints.maxWidth - (horizontalPadding * 2);
                  final compactHeader = innerWidth < 500;

                  final titleBlock = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Admin Console',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: compactHeader ? 19 : 22,
                          fontWeight: FontWeight.w800,
                          color: AdminArcticPalette.textPrimary,
                          letterSpacing: -0.4,
                          height: 1.15,
                          fontFamilyFallback: AdminArcticPalette.fontFallback,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Manage users, tests, materials and platform activity',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AdminArcticPalette.textSecondary,
                          fontFamilyFallback: AdminArcticPalette.fontFallback,
                        ),
                      ),
                    ],
                  );

                  final refreshBtn = _HeaderSquareIconButton(
                    tooltip: 'Refresh All Data',
                    onPressed: isLoading ? null : onRefresh,
                    iconWidget: RotationTransition(
                      turns: spinController,
                      child: const Icon(
                        AppIcons.refresh,
                        size: 19,
                        color: AdminArcticPalette.textPrimary,
                      ),
                    ),
                  );

                  final logoutBtn = _HeaderSquareIconButton(
                    icon: AppIcons.logout,
                    tooltip: 'Sign Out',
                    onPressed: onSignOut,
                  );

                  final toggleBtn = _HeaderSquareIconButton(
                    icon: isSidebarCollapsed
                        ? Icons.menu_rounded
                        : Icons.menu_open_rounded,
                    tooltip: isSidebarCollapsed
                        ? 'Expand sidebar'
                        : 'Collapse sidebar',
                    onPressed: onToggleSidebar,
                    transparentStyle: true,
                  );

                  if (compactHeader) {
                    return Padding(
                      padding: EdgeInsets.fromLTRB(
                        horizontalPadding,
                        14,
                        horizontalPadding,
                        10,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              toggleBtn,
                              const SizedBox(width: 10),
                              Expanded(child: titleBlock),
                              const SizedBox(width: 8),
                              refreshBtn,
                              const SizedBox(width: 8),
                              logoutBtn,
                            ],
                          ),
                          const SizedBox(height: 10),
                          Align(
                            alignment: Alignment.centerRight,
                            child: _AddTeacherButton(onPressed: onAddTeacher),
                          ),
                        ],
                      ),
                    );
                  }

                  return Padding(
                    padding: EdgeInsets.fromLTRB(
                      horizontalPadding,
                      16,
                      horizontalPadding,
                      12,
                    ),
                    child: Row(
                      children: [
                        toggleBtn,
                        const SizedBox(width: 12),
                        Expanded(child: titleBlock),
                        const SizedBox(width: 12),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _AddTeacherButton(onPressed: onAddTeacher),
                            const SizedBox(width: 10),
                            refreshBtn,
                            const SizedBox(width: 10),
                            logoutBtn,
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
              if (isLoading)
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    0,
                    horizontalPadding,
                    6,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: const LinearProgressIndicator(
                      minHeight: 3,
                      backgroundColor: AdminArcticPalette.frostWhite,
                      valueColor: AlwaysStoppedAnimation(
                        AdminArcticPalette.oceanBlue,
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

class _AddTeacherButton extends StatefulWidget {
  const _AddTeacherButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  State<_AddTeacherButton> createState() => _AddTeacherButtonState();
}

class _AddTeacherButtonState extends State<_AddTeacherButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Material(
        color: _hovered
            ? AdminArcticPalette.deepArctic
            : AdminArcticPalette.oceanBlue,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: widget.onPressed,
          borderRadius: BorderRadius.circular(12),
          mouseCursor: SystemMouseCursors.click,
          child: const SizedBox(
            height: 40,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(AppIcons.personAdd, size: 17, color: Colors.white),
                  SizedBox(width: 8),
                  Text(
                    'Add Teacher',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      fontFamilyFallback: AdminArcticPalette.fontFallback,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HeaderSquareIconButton extends StatefulWidget {
  const _HeaderSquareIconButton({
    this.icon,
    this.iconWidget,
    required this.tooltip,
    required this.onPressed,
    this.transparentStyle = false,
  });

  final IconData? icon;
  final Widget? iconWidget;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool transparentStyle;

  @override
  State<_HeaderSquareIconButton> createState() =>
      _HeaderSquareIconButtonState();
}

class _HeaderSquareIconButtonState extends State<_HeaderSquareIconButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final bg = widget.transparentStyle
        ? (_hovered
              ? AdminArcticPalette.iceBlue.withValues(alpha: 0.45)
              : Colors.transparent)
        : (_hovered
              ? AdminArcticPalette.frostWhite
              : AdminArcticPalette.cardSurface);

    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: Material(
          color: bg,
          borderRadius: BorderRadius.circular(11),
          child: InkWell(
            onTap: widget.onPressed,
            borderRadius: BorderRadius.circular(11),
            mouseCursor: widget.onPressed != null
                ? SystemMouseCursors.click
                : MouseCursor.defer,
            child: Container(
              width: 40,
              height: 40,
              decoration: widget.transparentStyle
                  ? null
                  : BoxDecoration(
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(color: AdminArcticPalette.cardBorder),
                      boxShadow: AdminArcticPalette.cardShadow,
                    ),
              alignment: Alignment.center,
              child:
                  widget.iconWidget ??
                  Icon(
                    widget.icon,
                    size: 20,
                    color: AdminArcticPalette.textPrimary,
                  ),
            ),
          ),
        ),
      ),
    );
  }
}
