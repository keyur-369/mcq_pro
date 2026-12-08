import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';
import 'package:mcq_test_app/features/auth/widgets/login_arctic_components.dart';
import 'package:mcq_test_app/features/student/navigation/student_web_navigation.dart';
import 'package:mcq_test_app/features/student/student_progress_summary.dart';
import 'package:mcq_test_app/models/app_user.dart';
import 'package:mcq_test_app/models/assigned_teacher.dart';
import 'package:mcq_test_app/models/chat_conversation.dart';
import 'package:mcq_test_app/models/test.dart';

/// Arctic Ice palette constants scoped to the redesigned Student Dashboard.
class StudentArcticPalette {
  StudentArcticPalette._();

  static const Color primaryNavy = Color(0xFF0C3448);
  static const Color primaryBlue = Color(0xFF0E506D);
  static const Color tealAccent = Color(0xFF087F9C);
  static const Color cyanAccent = Color(0xFF58BEDB);
  static const Color lightCyan = Color(0xFFDDF3FA);
  static const Color softBlue = Color(0xFFEAF7FC);
  static const Color pageBackground = Color(0xFFEDF8FC);
  static const Color cardBackground = Color(0xFFFFFFFF);
  static const Color cardBorder = Color(0xFFCDE3EB);
  static const Color rowDivider = Color(0xFFE6F2F6);
  static const Color rowHover = Color(0xFFF4FAFD);
  static const Color primaryText = Color(0xFF102B3F);
  static const Color secondaryText = Color(0xFF607D8B);
  static const Color successGreen = Color(0xFF16A34A);
  static const Color successBackground = Color(0xFFE7F7ED);
  static const Color warningAmber = Color(0xFFF59E0B);
  static const Color warningAmberText = Color(0xFFD97706);
  static const Color warningBackground = Color(0xFFFFF7E6);
  static const Color errorRed = Color(0xFFDC2626);
  static const Color errorBackground = Color(0xFFFEECEC);

  static const List<String> fontFallback = AdminArcticPalette.fontFallback;

  static List<BoxShadow> get cardShadow => [
    BoxShadow(
      color: primaryNavy.withValues(alpha: 0.045),
      blurRadius: 12,
      offset: const Offset(0, 3),
    ),
  ];
}

enum StudentNavSection { home, tests, materials, messages, profile }

/// Subtle Arctic page background with crisp bottom translucent waves.
class StudentArcticBackground extends StatelessWidget {
  const StudentArcticBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: [0.0, 0.55, 1.0],
          colors: [
            StudentArcticPalette.pageBackground,
            Color(0xFFF4FAFD),
            StudentArcticPalette.lightCyan,
          ],
        ),
      ),
      child: Stack(
        children: [
          const Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(painter: _StudentBgWavesPainter()),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _StudentBgWavesPainter extends CustomPainter {
  const _StudentBgWavesPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final upperMist = Paint()
      ..color = Colors.white.withValues(alpha: 0.45)
      ..style = PaintingStyle.fill;
    final pTop = Path()
      ..moveTo(w * 0.28, 0)
      ..quadraticBezierTo(w * 0.65, h * 0.14, w, h * 0.06)
      ..lineTo(w, 0)
      ..close();
    canvas.drawPath(pTop, upperMist);

    final bottomWave = Paint()
      ..color = StudentArcticPalette.cyanAccent.withValues(alpha: 0.14)
      ..style = PaintingStyle.fill;
    final pBottom = Path()
      ..moveTo(0, h * 0.84)
      ..cubicTo(w * 0.30, h * 0.78, w * 0.68, h * 0.90, w, h * 0.82)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(pBottom, bottomWave);

    final frostWave = Paint()
      ..color = Colors.white.withValues(alpha: 0.50)
      ..style = PaintingStyle.fill;
    final pFrost = Path()
      ..moveTo(0, h * 0.91)
      ..cubicTo(w * 0.36, h * 0.96, w * 0.72, h * 0.86, w, h * 0.92)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(pFrost, frostWave);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Top navigation header for Desktop (`>= 1024px`), Tablet (`600-1023px`),
/// and compact dark navy app bar for Mobile (`< 600px`).
class StudentDashboardHeader extends StatelessWidget {
  const StudentDashboardHeader({
    super.key,
    required this.isMobile,
    required this.isDesktop,
    required this.activeSection,
    required this.studentInitial,
    required this.upcomingCount,
    required this.unreadCount,
    required this.onSelectSection,
    required this.onOpenNotifications,
    required this.onOpenProfile,
    this.onOpenMobileMenu,
    this.onToggleTabletSidebar,
    this.maxWidth = 1440,
  });

  final bool isMobile;
  final bool isDesktop;
  final StudentNavSection activeSection;
  final String studentInitial;
  final int upcomingCount;
  final int unreadCount;
  final ValueChanged<StudentNavSection> onSelectSection;
  final VoidCallback onOpenNotifications;
  final VoidCallback onOpenProfile;
  final VoidCallback? onOpenMobileMenu;
  final VoidCallback? onToggleTabletSidebar;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    if (isMobile) {
      return SafeArea(
        bottom: false,
        child: SizedBox(
          height: 56,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                _HeaderProfileAvatar(
                  initial: studentInitial,
                  size: 36,
                  showTooltip: false,
                  onTap: onOpenProfile,
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'MCQ Pro',
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 19.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                      fontFamilyFallback: StudentArcticPalette.fontFallback,
                    ),
                  ),
                ),
                _HeaderNotificationBell(
                  count: upcomingCount,
                  bareIcon: true,
                  showTooltip: false,
                  onTap: onOpenNotifications,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            StudentArcticPalette.primaryNavy,
            StudentArcticPalette.primaryBlue,
            Color(0xFF0C4864),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: StudentArcticPalette.primaryNavy.withValues(alpha: 0.14),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: SizedBox(
              height: 66,
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: isDesktop ? 24 : 16,
                ),
                child: Row(
                  children: [
                    if (!isDesktop && onToggleTabletSidebar != null) ...[
                      IconButton(
                        key: const ValueKey('web_shell_tablet_menu'),
                        onPressed: onToggleTabletSidebar,
                        tooltip: 'Toggle Navigation Menu',
                        color: Colors.white,
                        icon: const Icon(Icons.menu_rounded, size: 22),
                      ),
                      const SizedBox(width: 4),
                    ],
                    const McqProArcticLogo(size: 36, onDark: true),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'MCQ Pro',
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                          fontFamilyFallback: StudentArcticPalette.fontFallback,
                        ),
                      ),
                    ),
                    _HeaderNotificationBell(
                      count: upcomingCount,
                      onTap: onOpenNotifications,
                    ),
                    const SizedBox(width: 10),
                    _HeaderProfileAvatar(
                      initial: studentInitial,
                      size: 36,
                      selected: activeSection == StudentNavSection.profile,
                      onTap: onOpenProfile,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}


class _HeaderNotificationBell extends StatelessWidget {
  const _HeaderNotificationBell({
    required this.count,
    required this.onTap,
    this.bareIcon = false,
    this.showTooltip = true,
  });

  final int count;
  final VoidCallback onTap;
  final bool bareIcon;
  final bool showTooltip;

  @override
  Widget build(BuildContext context) {
    final bell = SizedBox(
      width: 38,
      height: 38,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(
            Icons.notifications_none_rounded,
            color: Colors.white,
            size: bareIcon ? 23 : 20,
          ),
          if (count > 0)
            Positioned(
              top: 6,
              right: bareIcon ? 7 : 6,
              child: Container(
                width: bareIcon ? 9 : 8,
                height: bareIcon ? 9 : 8,
                decoration: BoxDecoration(
                  color: StudentArcticPalette.errorRed,
                  shape: BoxShape.circle,
                  border: bareIcon
                      ? Border.all(
                          color: StudentArcticPalette.primaryBlue,
                          width: 1.4,
                        )
                      : null,
                ),
              ),
            ),
        ],
      ),
    );

    final widget = Material(
      color: bareIcon
          ? Colors.transparent
          : Colors.white.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(bareIcon ? 999 : 11),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(bareIcon ? 999 : 11),
        mouseCursor: SystemMouseCursors.click,
        child: bell,
      ),
    );

    return showTooltip
        ? Tooltip(message: 'Scheduled & Upcoming Tests', child: widget)
        : widget;
  }
}

class _HeaderProfileAvatar extends StatelessWidget {
  const _HeaderProfileAvatar({
    required this.initial,
    required this.size,
    required this.onTap,
    this.showTooltip = true,
    this.selected = false,
  });

  final String initial;
  final double size;
  final VoidCallback onTap;
  final bool showTooltip;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final avatar = InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      mouseCursor: SystemMouseCursors.click,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: selected ? StudentArcticPalette.lightCyan : Colors.white,
          shape: BoxShape.circle,
          border: Border.all(
            color: selected
                ? StudentArcticPalette.cyanAccent
                : StudentArcticPalette.lightCyan,
            width: selected ? 2.4 : 1.5,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          initial,
          style: TextStyle(
            color: StudentArcticPalette.primaryNavy,
            fontSize: size * 0.44,
            fontWeight: FontWeight.w800,
            fontFamilyFallback: StudentArcticPalette.fontFallback,
          ),
        ),
      ),
    );

    return showTooltip
        ? Tooltip(message: 'Profile & Account', child: avatar)
        : avatar;
  }
}

/// Persistent Desktop/Tablet left sidebar (~248px expanded, or 76px collapsed).
class StudentDesktopSidebar extends StatelessWidget {
  const StudentDesktopSidebar({
    super.key,
    required this.studentName,
    required this.initial,
    required this.standardClass,
    required this.division,
    this.selectedItem = 0,
    this.selectedDestination,
    required this.unreadCount,
    this.onSelect,
    this.onSelectDestination,
    this.onLogout,
    this.collapsed = false,
  });

  final String studentName;
  final String initial;
  final String standardClass;
  final String division;
  final int selectedItem; // Legacy fallback index: 0..5
  final StudentWebDestination? selectedDestination;
  final int unreadCount;
  final ValueChanged<int>? onSelect;
  final ValueChanged<StudentWebDestination>? onSelectDestination;
  final VoidCallback? onLogout;
  final bool collapsed;

  StudentWebDestination get _resolvedDestination {
    if (selectedDestination != null) return selectedDestination!;
    switch (selectedItem) {
      case 1:
        return StudentWebDestination.tests;
      case 2:
        return StudentWebDestination.materials;
      case 3:
        return StudentWebDestination.messages;
      case 4:
        return StudentWebDestination.performance;
      case 5:
        return StudentWebDestination.profile;
      case 0:
      default:
        return StudentWebDestination.dashboard;
    }
  }

  void _handleDestinationTap(StudentWebDestination destination, int index) {
    if (onSelectDestination != null) {
      onSelectDestination!(destination);
    } else {
      onSelect?.call(index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = collapsed ? 76.0 : 248.0;
    final active = _resolvedDestination;

    return Container(
      width: width,
      decoration: BoxDecoration(
        color: StudentArcticPalette.cardBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: StudentArcticPalette.cardBorder),
        boxShadow: StudentArcticPalette.cardShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 76,
            child: IgnorePointer(
              child: CustomPaint(painter: _SidebarBottomWavePainter()),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.max,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Dark navy student profile card at top
              Container(
                margin: EdgeInsets.all(collapsed ? 8 : 12),
                padding: EdgeInsets.symmetric(
                  horizontal: collapsed ? 6 : 14,
                  vertical: collapsed ? 12 : 16,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      StudentArcticPalette.primaryNavy,
                      StudentArcticPalette.primaryBlue,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: collapsed ? 40 : 48,
                      height: collapsed ? 40 : 48,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        initial,
                        style: TextStyle(
                          color: StudentArcticPalette.primaryNavy,
                          fontSize: collapsed ? 17 : 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (!collapsed) ...[
                      const SizedBox(height: 10),
                      Text(
                        studentName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          fontFamilyFallback: StudentArcticPalette.fontFallback,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Std $standardClass \u2022 Div $division',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: StudentArcticPalette.lightCyan,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(10, 4, 10, 56),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (!collapsed)
                        const Padding(
                          padding: EdgeInsets.fromLTRB(10, 4, 10, 6),
                          child: Text(
                            'LEARNING',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.85,
                              color: StudentArcticPalette.secondaryText,
                            ),
                          ),
                        ),
                      _SidebarMenuRow(
                        icon: AppIcons.home,
                        label: 'Dashboard',
                        selected: active == StudentWebDestination.dashboard,
                        collapsed: collapsed,
                        onTap: () => _handleDestinationTap(
                          StudentWebDestination.dashboard,
                          0,
                        ),
                      ),
                      const SizedBox(height: 4),
                      _SidebarMenuRow(
                        icon: AppIcons.assignmentDone,
                        label: 'Tests',
                        selected: active == StudentWebDestination.tests,
                        collapsed: collapsed,
                        onTap: () => _handleDestinationTap(
                          StudentWebDestination.tests,
                          1,
                        ),
                      ),
                      const SizedBox(height: 4),
                      _SidebarMenuRow(
                        icon: AppIcons.menuBook,
                        label: 'Study Materials',
                        selected: active == StudentWebDestination.materials,
                        collapsed: collapsed,
                        onTap: () => _handleDestinationTap(
                          StudentWebDestination.materials,
                          2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      _SidebarMenuRow(
                        icon: AppIcons.chatOutline,
                        label: 'Messages',
                        badgeCount: unreadCount,
                        selected: active == StudentWebDestination.messages,
                        collapsed: collapsed,
                        onTap: () => _handleDestinationTap(
                          StudentWebDestination.messages,
                          3,
                        ),
                      ),
                      const SizedBox(height: 4),
                      _SidebarMenuRow(
                        icon: AppIcons.analytics,
                        label: 'My Performance',
                        selected: active == StudentWebDestination.performance,
                        collapsed: collapsed,
                        onTap: () => _handleDestinationTap(
                          StudentWebDestination.performance,
                          4,
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 10,
                        ),
                        child: Divider(
                          height: 1,
                          color: StudentArcticPalette.rowDivider,
                        ),
                      ),
                      if (!collapsed)
                        const Padding(
                          padding: EdgeInsets.fromLTRB(10, 0, 10, 6),
                          child: Text(
                            'ACCOUNT',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.85,
                              color: StudentArcticPalette.secondaryText,
                            ),
                          ),
                        ),
                      _SidebarMenuRow(
                        icon: AppIcons.personOutline,
                        label: 'My Profile',
                        selected: active == StudentWebDestination.profile,
                        collapsed: collapsed,
                        onTap: () => _handleDestinationTap(
                          StudentWebDestination.profile,
                          5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      _SidebarMenuRow(
                        icon: AppIcons.logout,
                        label: 'Log Out',
                        selected: false,
                        destructive: true,
                        collapsed: collapsed,
                        onTap: () => onLogout?.call(),
                      ),
                    ],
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

class _SidebarMenuRow extends StatefulWidget {
  const _SidebarMenuRow({
    required this.icon,
    required this.label,
    required this.selected,
    required this.collapsed,
    required this.onTap,
    this.badgeCount = 0,
    this.destructive = false,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final bool collapsed;
  final VoidCallback onTap;
  final int badgeCount;
  final bool destructive;

  @override
  State<_SidebarMenuRow> createState() => _SidebarMenuRowState();
}

class _SidebarMenuRowState extends State<_SidebarMenuRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final bg = widget.selected
        ? StudentArcticPalette.lightCyan
        : _hovered
        ? (widget.destructive
              ? StudentArcticPalette.errorBackground.withValues(alpha: 0.72)
              : StudentArcticPalette.softBlue)
        : Colors.transparent;

    final fg = widget.destructive
        ? StudentArcticPalette.errorRed
        : (widget.selected
              ? StudentArcticPalette.primaryNavy
              : StudentArcticPalette.primaryText);

    final row = MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(11),
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(11),
          mouseCursor: SystemMouseCursors.click,
          child: SizedBox(
            height: 44,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: widget.collapsed ? 0 : 12,
              ),
              child: widget.collapsed
                  ? Stack(
                      alignment: Alignment.center,
                      children: [
                        Icon(widget.icon, size: 19, color: fg),
                        if (widget.badgeCount > 0)
                          Positioned(
                            top: 8,
                            right: 16,
                            child: Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: StudentArcticPalette.tealAccent,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                      ],
                    )
                  : Row(
                      children: [
                        Icon(widget.icon, size: 18, color: fg),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Text(
                            widget.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: widget.selected
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                              color: fg,
                              fontFamilyFallback:
                                  StudentArcticPalette.fontFallback,
                            ),
                          ),
                        ),
                        if (widget.badgeCount > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: StudentArcticPalette.tealAccent,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${widget.badgeCount}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );

    return widget.collapsed
        ? Tooltip(message: widget.label, child: row)
        : row;
  }
}

class _SidebarBottomWavePainter extends CustomPainter {
  const _SidebarBottomWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final back = Paint()
      ..color = StudentArcticPalette.lightCyan.withValues(alpha: 0.72)
      ..style = PaintingStyle.fill;
    final p1 = Path()
      ..moveTo(0, h * 0.35)
      ..cubicTo(w * 0.32, 0, w * 0.68, h * 0.68, w, h * 0.25)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(p1, back);

    final front = Paint()
      ..color = StudentArcticPalette.cyanAccent.withValues(alpha: 0.26)
      ..style = PaintingStyle.fill;
    final p2 = Path()
      ..moveTo(0, h * 0.65)
      ..cubicTo(w * 0.38, h * 0.90, w * 0.74, h * 0.42, w, h * 0.68)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(p2, front);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Welcome banner featuring greeting, student first name, and Arctic books/cap art.
class StudentWelcomeBanner extends StatelessWidget {
  const StudentWelcomeBanner({
    super.key,
    required this.greeting,
    required this.firstName,
    this.isMobile = false,
  });

  final String greeting;
  final String firstName;
  final bool isMobile;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(minHeight: isMobile ? 114 : 106),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            Color(0xFFDFF4FC),
            StudentArcticPalette.lightCyan,
            Color(0xFFC5ECFA),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: StudentArcticPalette.cardBorder),
        boxShadow: StudentArcticPalette.cardShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          const Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _WelcomeBannerWavePainter()),
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: isMobile ? 16 : 22,
              vertical: isMobile ? 14 : 16,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '$greeting, $firstName \u{1F44B}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: isMobile ? 19 : 23,
                          fontWeight: FontWeight.w800,
                          color: StudentArcticPalette.primaryNavy,
                          letterSpacing: -0.3,
                          height: 1.2,
                          fontFamilyFallback: StudentArcticPalette.fontFallback,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        "Keep practicing, you're getting better every day!",
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: isMobile ? 12.5 : 13.5,
                          fontWeight: FontWeight.w600,
                          color: StudentArcticPalette.primaryBlue,
                          height: 1.35,
                          fontFamilyFallback: StudentArcticPalette.fontFallback,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: isMobile ? 74 : 108,
                  height: isMobile ? 62 : 84,
                  child: const RepaintBoundary(
                    child: CustomPaint(painter: _WelcomeBooksCapPainter()),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WelcomeBannerWavePainter extends CustomPainter {
  const _WelcomeBannerWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final p1 = Paint()
      ..color = Colors.white.withValues(alpha: 0.42)
      ..style = PaintingStyle.fill;
    final path = Path()
      ..moveTo(w * 0.48, h)
      ..cubicTo(w * 0.62, h * 0.45, w * 0.84, h * 0.72, w, h * 0.18)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(path, p1);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _WelcomeBooksCapPainter extends CustomPainter {
  const _WelcomeBooksCapPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Bottom stacked book
    final book1Rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.08, h * 0.68, w * 0.84, h * 0.22),
      Radius.circular(h * 0.06),
    );
    canvas.drawRRect(
      book1Rect,
      Paint()..color = StudentArcticPalette.primaryBlue,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.14, h * 0.72, w * 0.66, h * 0.14),
        Radius.circular(h * 0.04),
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.9),
    );

    // Top stacked book
    final book2Rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.14, h * 0.46, w * 0.74, h * 0.20),
      Radius.circular(h * 0.06),
    );
    canvas.drawRRect(
      book2Rect,
      Paint()..color = StudentArcticPalette.tealAccent,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.20, h * 0.50, w * 0.58, h * 0.12),
        Radius.circular(h * 0.04),
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.9),
    );

    // Graduation cap crown & diamond mortarboard
    final basePath = Path()
      ..moveTo(w * 0.30, h * 0.28)
      ..lineTo(w * 0.30, h * 0.42)
      ..quadraticBezierTo(w * 0.50, h * 0.49, w * 0.70, h * 0.42)
      ..lineTo(w * 0.70, h * 0.28)
      ..close();
    canvas.drawPath(
      basePath,
      Paint()..color = StudentArcticPalette.primaryBlue,
    );

    final boardPath = Path()
      ..moveTo(w * 0.50, h * 0.08)
      ..lineTo(w * 0.90, h * 0.24)
      ..lineTo(w * 0.50, h * 0.38)
      ..lineTo(w * 0.10, h * 0.24)
      ..close();
    canvas.drawPath(
      boardPath,
      Paint()..color = StudentArcticPalette.tealAccent,
    );

    // Tassel cord
    final tasselPaint = Paint()
      ..color = StudentArcticPalette.cyanAccent
      ..strokeWidth = math.max(1.8, w * 0.024)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(w * 0.84, h * 0.25),
      Offset(w * 0.84, h * 0.48),
      tasselPaint,
    );
    canvas.drawCircle(
      Offset(w * 0.84, h * 0.50),
      math.max(2.2, w * 0.035),
      Paint()..color = StudentArcticPalette.cyanAccent,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Compact academic chip/card displaying an icon, small label, and dynamic value.
class StudentAcademicInfoCard extends StatelessWidget {
  const StudentAcademicInfoCard({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.compact = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final safeVal = value.trim().isEmpty ? '-' : value.trim();

    return Tooltip(
      message: '$label: $safeVal',
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 10 : 14,
          vertical: compact ? 10 : 12,
        ),
        decoration: BoxDecoration(
          color: StudentArcticPalette.cardBackground,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: StudentArcticPalette.cardBorder),
          boxShadow: StudentArcticPalette.cardShadow,
        ),
        child: compact
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Icon(
                        icon,
                        size: 14,
                        color: StudentArcticPalette.tealAccent,
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            label,
                            maxLines: 1,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: StudentArcticPalette.secondaryText,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    safeVal,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: StudentArcticPalette.primaryText,
                      fontFamilyFallback: StudentArcticPalette.fontFallback,
                    ),
                  ),
                ],
              )
            : Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: StudentArcticPalette.lightCyan.withValues(
                        alpha: 0.72,
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      icon,
                      size: 18,
                      color: StudentArcticPalette.primaryBlue,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: StudentArcticPalette.secondaryText,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          safeVal,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: StudentArcticPalette.primaryText,
                            fontFamilyFallback:
                                StudentArcticPalette.fontFallback,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// Three compact statistic tiles (`Papers`, `Average`, `Best`), reusable standalone
/// on Desktop/Tablet or embedded inside [StudentPerformanceCard] on Mobile.
class StudentQuickStats extends StatelessWidget {
  const StudentQuickStats({
    super.key,
    required this.papersCount,
    required this.averageValue,
    required this.bestScore,
    required this.isLoading,
    this.embedded = false,
  });

  final int papersCount;
  final String averageValue;
  final int bestScore;
  final bool isLoading;
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final row = Row(
      children: [
        Expanded(
          child: _QuickStatTile(
            icon: AppIcons.description,
            value: isLoading ? '-' : '$papersCount',
            label: 'Papers',
            bgColor: StudentArcticPalette.softBlue,
            borderColor: StudentArcticPalette.cardBorder,
            iconColor: StudentArcticPalette.primaryBlue,
            compact: embedded,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _QuickStatTile(
            icon: Icons.track_changes_rounded,
            value: isLoading ? '-' : averageValue,
            label: 'Average',
            bgColor: StudentArcticPalette.softBlue,
            borderColor: StudentArcticPalette.cardBorder,
            iconColor: StudentArcticPalette.tealAccent,
            compact: embedded,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _QuickStatTile(
            icon: AppIcons.trophy,
            value: isLoading ? '-' : '$bestScore',
            label: 'Best',
            bgColor: StudentArcticPalette.warningBackground,
            borderColor: const Color(0xFFF6DEB0),
            iconColor: StudentArcticPalette.warningAmber,
            compact: embedded,
          ),
        ),
      ],
    );

    if (embedded) return row;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: StudentArcticPalette.cardBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: StudentArcticPalette.cardBorder),
        boxShadow: StudentArcticPalette.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Row(
            children: [
              Icon(
                AppIcons.category,
                size: 18,
                color: StudentArcticPalette.primaryBlue,
              ),
              SizedBox(width: 8),
              Text(
                'Quick Stats',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: StudentArcticPalette.primaryText,
                  fontFamilyFallback: StudentArcticPalette.fontFallback,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          row,
        ],
      ),
    );
  }
}

class _QuickStatTile extends StatelessWidget {
  const _QuickStatTile({
    required this.icon,
    required this.value,
    required this.label,
    required this.bgColor,
    required this.borderColor,
    required this.iconColor,
    required this.compact,
  });

  final IconData icon;
  final String value;
  final String label;
  final Color bgColor;
  final Color borderColor;
  final Color iconColor;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 10 : 14,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: borderColor.withValues(alpha: 0.7)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: compact ? 18 : 21, color: iconColor),
          SizedBox(height: compact ? 6 : 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              maxLines: 1,
              style: TextStyle(
                fontSize: compact ? 19 : 23,
                fontWeight: FontWeight.w800,
                color: StudentArcticPalette.primaryText,
                height: 1.05,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: TextStyle(
                fontSize: compact ? 11.5 : 12.5,
                fontWeight: FontWeight.w600,
                color: StudentArcticPalette.secondaryText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Performance card showing the circular score indicator, motivational headline,
/// progress comparison against personal best, and optional embedded mobile quick stats.
class StudentPerformanceCard extends StatelessWidget {
  const StudentPerformanceCard({
    super.key,
    required this.summary,
    this.averagePercentage,
    required this.isLoading,
    this.includeQuickStats = false,
  });

  final StudentProgressSummary summary;

  /// Only non-null when valid max-score metadata is present for all attempts.
  final int? averagePercentage;
  final bool isLoading;
  final bool includeQuickStats;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final ringValue = averagePercentage != null
        ? (averagePercentage! / 100.0).clamp(0.0, 1.0)
        : summary.avgShareOfBest;
    final avgLabel = averagePercentage != null
        ? '$averagePercentage%'
        : '${summary.avg}';
    final ringCaption = averagePercentage != null
        ? 'Average Score'
        : (summary.hasPapers ? 'Avg Score' : 'No Papers');

    return Container(
      padding: EdgeInsets.all(includeQuickStats ? 15 : 18),
      decoration: BoxDecoration(
        color: StudentArcticPalette.cardBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: StudentArcticPalette.cardBorder),
        boxShadow: StudentArcticPalette.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Row(
            children: [
              Icon(
                AppIcons.analytics,
                size: 18,
                color: StudentArcticPalette.primaryBlue,
              ),
              SizedBox(width: 8),
              Text(
                'Your Performance',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: StudentArcticPalette.primaryText,
                  fontFamilyFallback: StudentArcticPalette.fontFallback,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: isLoading ? 0 : ringValue),
                duration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 300),
                curve: Curves.easeOutCubic,
                builder: (context, animVal, _) {
                  final size = includeQuickStats ? 92.0 : 104.0;
                  return SizedBox(
                    width: size,
                    height: size,
                    child: CustomPaint(
                      painter: _PerformanceRingPainter(
                        progress: animVal,
                        activeColor: summary.hasPapers
                            ? StudentArcticPalette.tealAccent
                            : StudentArcticPalette.cyanAccent,
                        trackColor: StudentArcticPalette.lightCyan,
                      ),
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  isLoading ? '-' : avgLabel,
                                  style: TextStyle(
                                    fontSize: includeQuickStats ? 22 : 25,
                                    fontWeight: FontWeight.w800,
                                    color: StudentArcticPalette.primaryNavy,
                                    height: 1.0,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 2),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  ringCaption,
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    color: StudentArcticPalette.secondaryText,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      summary.headline,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: includeQuickStats ? 14.5 : 15.5,
                        fontWeight: FontWeight.w800,
                        color: StudentArcticPalette.primaryText,
                        height: 1.25,
                        fontFamilyFallback: StudentArcticPalette.fontFallback,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      summary.supporting,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: StudentArcticPalette.secondaryText,
                        height: 1.35,
                        fontFamilyFallback: StudentArcticPalette.fontFallback,
                      ),
                    ),
                    if (summary.hasPapers && summary.best > 0) ...[
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: TweenAnimationBuilder<double>(
                          tween: Tween<double>(
                            begin: 0,
                            end: isLoading ? 0 : ringValue,
                          ),
                          duration: reduceMotion
                              ? Duration.zero
                              : const Duration(milliseconds: 300),
                          curve: Curves.easeOutCubic,
                          builder: (context, barVal, _) =>
                              LinearProgressIndicator(
                                value: barVal,
                                minHeight: 8,
                                backgroundColor: StudentArcticPalette.lightCyan,
                                valueColor:
                                    const AlwaysStoppedAnimation<Color>(
                                      StudentArcticPalette.tealAccent,
                                    ),
                              ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (includeQuickStats) ...[
            const SizedBox(height: 14),
            StudentQuickStats(
              papersCount: summary.papers,
              averageValue: avgLabel,
              bestScore: summary.best,
              isLoading: isLoading,
              embedded: true,
            ),
          ],
        ],
      ),
    );
  }
}

class _PerformanceRingPainter extends CustomPainter {
  const _PerformanceRingPainter({
    required this.progress,
    required this.activeColor,
    required this.trackColor,
  });

  final double progress;
  final Color activeColor;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.105;
    final center = size.center(Offset.zero);
    final radius = (size.width - stroke) / 2;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );

    final sweep = progress.clamp(0.0, 1.0) * 2 * math.pi;
    if (sweep > 0.01) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        sweep,
        false,
        Paint()
          ..color = activeColor
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = stroke,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PerformanceRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.activeColor != activeColor ||
      oldDelegate.trackColor != trackColor;
}

/// Interactive Arctic action card for `Join a Test` and `Study Materials`.
class StudentQuickActionCard extends StatefulWidget {
  const StudentQuickActionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.compact = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool compact;

  @override
  State<StudentQuickActionCard> createState() => _StudentQuickActionCardState();
}

class _StudentQuickActionCardState extends State<StudentQuickActionCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        decoration: BoxDecoration(
          color: _hovered
              ? StudentArcticPalette.softBlue
              : StudentArcticPalette.cardBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: _hovered
                ? StudentArcticPalette.tealAccent.withValues(alpha: 0.45)
                : StudentArcticPalette.cardBorder,
          ),
          boxShadow: StudentArcticPalette.cardShadow,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(16),
            mouseCursor: SystemMouseCursors.click,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: widget.compact ? 12 : 16,
                vertical: widget.compact ? 12 : 14,
              ),
              child: Row(
                children: [
                  Container(
                    width: widget.compact ? 36 : 44,
                    height: widget.compact ? 36 : 44,
                    decoration: BoxDecoration(
                      color: StudentArcticPalette.lightCyan,
                      borderRadius: BorderRadius.circular(
                        widget.compact ? 10 : 12,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      widget.icon,
                      size: widget.compact ? 18 : 22,
                      color: StudentArcticPalette.tealAccent,
                    ),
                  ),
                  SizedBox(width: widget.compact ? 10 : 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          widget.title,
                          maxLines: widget.compact ? 2 : 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: widget.compact ? 13 : 15,
                            fontWeight: FontWeight.w700,
                            color: StudentArcticPalette.primaryText,
                            height: 1.2,
                            fontFamilyFallback:
                                StudentArcticPalette.fontFallback,
                          ),
                        ),
                        if (!widget.compact && widget.subtitle.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            widget.subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: StudentArcticPalette.secondaryText,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  if (widget.compact)
                    const Icon(
                      AppIcons.chevronRight,
                      size: 18,
                      color: StudentArcticPalette.secondaryText,
                    )
                  else
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: StudentArcticPalette.lightCyan.withValues(
                          alpha: 0.72,
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        AppIcons.arrowForward,
                        size: 15,
                        color: StudentArcticPalette.primaryBlue,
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

/// Recent Activity preview panel displaying recent attempts with semantic tones.
class StudentRecentActivity extends StatelessWidget {
  const StudentRecentActivity({
    super.key,
    required this.attempts,
    required this.summary,
    required this.isLoading,
    required this.maxItems,
    required this.onViewAll,
    required this.onTapAttempt,
  });

  final List<Map<String, dynamic>> attempts;
  final StudentProgressSummary summary;
  final bool isLoading;
  final int maxItems;
  final VoidCallback onViewAll;
  final void Function(Map<String, dynamic> attempt) onTapAttempt;

  ({Color fg, Color bg}) _toneStyle(ScoreStanding standing) {
    switch (standing) {
      case ScoreStanding.personalBest:
        return (
          fg: StudentArcticPalette.warningAmberText,
          bg: StudentArcticPalette.warningBackground,
        );
      case ScoreStanding.aboveAverage:
        return (
          fg: StudentArcticPalette.successGreen,
          bg: StudentArcticPalette.successBackground,
        );
      case ScoreStanding.belowAverage:
        return (
          fg: StudentArcticPalette.errorRed,
          bg: StudentArcticPalette.errorBackground,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final visible = attempts.take(maxItems).toList();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: StudentArcticPalette.cardBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: StudentArcticPalette.cardBorder),
        boxShadow: StudentArcticPalette.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(
                AppIcons.schedule,
                size: 18,
                color: StudentArcticPalette.primaryBlue,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Recent Activity',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: StudentArcticPalette.primaryText,
                    fontFamilyFallback: StudentArcticPalette.fontFallback,
                  ),
                ),
              ),
              TextButton(
                onPressed: onViewAll,
                style: TextButton.styleFrom(
                  foregroundColor: StudentArcticPalette.tealAccent,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  minimumSize: const Size(44, 34),
                ),
                child: const Text(
                  'View All',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (isLoading)
            const _PanelSkeletonRows(count: 3)
          else if (visible.isEmpty)
            const _CompactPanelEmptyState(
              icon: AppIcons.assignmentOutline,
              title: 'No tests attempted yet',
              subtitle:
                  'Join a test using the code from your teacher to get started.',
            )
          else
            Column(
              children: [
                for (int i = 0; i < visible.length; i++) ...[
                  if (i > 0)
                    const Divider(
                      height: 1,
                      thickness: 1,
                      color: StudentArcticPalette.rowDivider,
                    ),
                  _buildAttemptRow(visible[i]),
                ],
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildAttemptRow(Map<String, dynamic> attempt) {
    Map<String, dynamic>? testData;
    final rawTests = attempt['tests'];
    if (rawTests is Map<String, dynamic>) {
      testData = rawTests;
    } else if (rawTests is List &&
        rawTests.isNotEmpty &&
        rawTests.first is Map<String, dynamic>) {
      testData = rawTests.first as Map<String, dynamic>;
    }

    final subject = (testData?['subject'] ?? 'Test').toString();
    final topic = (testData?['topic'] ?? 'Untitled').toString();
    final score = int.tryParse(attempt['score']?.toString() ?? '') ?? 0;
    final standing = summary.standingFor(score);
    final colors = _toneStyle(standing);

    return InkWell(
      onTap: () => onTapAttempt(attempt),
      borderRadius: BorderRadius.circular(10),
      mouseCursor: SystemMouseCursors.click,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: colors.bg,
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: Text(
                '$score',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: colors.fg,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$subject: $topic',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: StudentArcticPalette.primaryText,
                      fontFamilyFallback: StudentArcticPalette.fontFallback,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    standing.note,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: StudentArcticPalette.secondaryText,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              AppIcons.chevronRight,
              size: 18,
              color: StudentArcticPalette.secondaryText,
            ),
          ],
        ),
      ),
    );
  }
}

/// Teacher Chat preview panel combining live conversations and assigned teachers.
class StudentTeacherChatPreview extends StatelessWidget {
  const StudentTeacherChatPreview({
    super.key,
    required this.conversations,
    required this.assignedTeachers,
    required this.isLoading,
    required this.unreadCount,
    required this.onViewAll,
    required this.onTapConversation,
    required this.onTapTeacher,
  });

  final List<ChatConversation> conversations;
  final List<AssignedTeacher> assignedTeachers;
  final bool isLoading;
  final int unreadCount;
  final VoidCallback onViewAll;
  final ValueChanged<ChatConversation> onTapConversation;
  final ValueChanged<AssignedTeacher> onTapTeacher;

  @override
  Widget build(BuildContext context) {
    final convTeacherIds = conversations.map((c) => c.teacherId).toSet();
    final extraTeachers = assignedTeachers
        .where((t) => !convTeacherIds.contains(t.teacherId))
        .toList();

    final entries = <Widget>[];
    for (final conv in conversations.take(3)) {
      entries.add(_conversationRow(conv));
    }
    if (entries.length < 3) {
      for (final teacher in extraTeachers.take(3 - entries.length)) {
        entries.add(_teacherRow(teacher));
      }
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: StudentArcticPalette.cardBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: StudentArcticPalette.cardBorder),
        boxShadow: StudentArcticPalette.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(
                AppIcons.chatOutline,
                size: 18,
                color: StudentArcticPalette.primaryBlue,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Row(
                  children: [
                    const Flexible(
                      child: Text(
                        'Chat with Teacher',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: StudentArcticPalette.primaryText,
                          fontFamilyFallback: StudentArcticPalette.fontFallback,
                        ),
                      ),
                    ),
                    if (unreadCount > 0) ...[
                      const SizedBox(width: 7),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: StudentArcticPalette.tealAccent,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '$unreadCount new',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              TextButton(
                onPressed: onViewAll,
                style: TextButton.styleFrom(
                  foregroundColor: StudentArcticPalette.tealAccent,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  minimumSize: const Size(44, 34),
                ),
                child: const Text(
                  'View All',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (isLoading)
            const _PanelSkeletonRows(count: 3)
          else if (entries.isEmpty)
            const _CompactPanelEmptyState(
              icon: AppIcons.chatOutline,
              title: 'No teacher conversations yet',
              subtitle:
                  'Your assigned teachers will appear here when connected.',
            )
          else
            Column(
              children: [
                for (int i = 0; i < entries.length; i++) ...[
                  if (i > 0)
                    const Divider(
                      height: 1,
                      thickness: 1,
                      color: StudentArcticPalette.rowDivider,
                    ),
                  entries[i],
                ],
              ],
            ),
        ],
      ),
    );
  }

  Widget _conversationRow(ChatConversation conv) {
    final preview = conv.cleanLastMessageText.isNotEmpty
        ? conv.cleanLastMessageText
        : 'Tap to view conversation';

    return InkWell(
      onTap: () => onTapConversation(conv),
      borderRadius: BorderRadius.circular(10),
      mouseCursor: SystemMouseCursors.click,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Row(
          children: [
            _TeacherCircleAvatar(initials: conv.initials),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          conv.otherUserName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: conv.hasUnread
                                ? FontWeight.w800
                                : FontWeight.w700,
                            color: StudentArcticPalette.primaryText,
                            fontFamilyFallback:
                                StudentArcticPalette.fontFallback,
                          ),
                        ),
                      ),
                      if (conv.formattedLastMessageTime.isNotEmpty) ...[
                        const SizedBox(width: 6),
                        Text(
                          conv.formattedLastMessageTime,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: conv.hasUnread
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: conv.hasUnread
                                ? StudentArcticPalette.tealAccent
                                : StudentArcticPalette.secondaryText,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          preview,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: conv.hasUnread
                                ? FontWeight.w600
                                : FontWeight.w500,
                            color: conv.hasUnread
                                ? StudentArcticPalette.primaryText
                                : StudentArcticPalette.secondaryText,
                            fontFamilyFallback:
                                StudentArcticPalette.fontFallback,
                          ),
                        ),
                      ),
                      if (conv.hasUnread) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: StudentArcticPalette.primaryBlue,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${conv.unreadCount}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _teacherRow(AssignedTeacher teacher) {
    return InkWell(
      onTap: () => onTapTeacher(teacher),
      borderRadius: BorderRadius.circular(10),
      mouseCursor: SystemMouseCursors.click,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Row(
          children: [
            _TeacherCircleAvatar(initials: teacher.initials),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    teacher.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: StudentArcticPalette.primaryText,
                      fontFamilyFallback: StudentArcticPalette.fontFallback,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    teacher.subjectsText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: StudentArcticPalette.secondaryText,
                      fontFamilyFallback: StudentArcticPalette.fontFallback,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              AppIcons.chevronRight,
              size: 18,
              color: StudentArcticPalette.secondaryText,
            ),
          ],
        ),
      ),
    );
  }
}

class _TeacherCircleAvatar extends StatelessWidget {
  const _TeacherCircleAvatar({required this.initials});

  final String initials;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      decoration: const BoxDecoration(
        color: StudentArcticPalette.softBlue,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        initials,
        style: const TextStyle(
          color: StudentArcticPalette.primaryBlue,
          fontSize: 13,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _PanelSkeletonRows extends StatelessWidget {
  const _PanelSkeletonRows({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (int i = 0; i < count; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: StudentArcticPalette.lightCyan.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 13,
                      width: 150,
                      decoration: BoxDecoration(
                        color: StudentArcticPalette.lightCyan,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      height: 10,
                      width: 96,
                      decoration: BoxDecoration(
                        color: StudentArcticPalette.softBlue,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _CompactPanelEmptyState extends StatelessWidget {
  const _CompactPanelEmptyState({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              color: StudentArcticPalette.lightCyan,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(
              icon,
              size: 21,
              color: StudentArcticPalette.primaryBlue,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: StudentArcticPalette.primaryText,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: StudentArcticPalette.secondaryText,
            ),
          ),
        ],
      ),
    );
  }
}

/// Floating 5-item bottom navigation dock for Mobile (`< 600px`).
class StudentBottomNavigation extends StatelessWidget {
  const StudentBottomNavigation({
    super.key,
    required this.selected,
    required this.unreadCount,
    required this.onSelect,
  });

  final StudentNavSection selected;
  final int unreadCount;
  final ValueChanged<StudentNavSection> onSelect;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    final items = [
      (section: StudentNavSection.home, icon: AppIcons.home, label: 'Home'),
      (
        section: StudentNavSection.tests,
        icon: AppIcons.assignmentDone,
        label: 'Tests',
      ),
      (
        section: StudentNavSection.materials,
        icon: AppIcons.menuBook,
        label: 'Materials',
      ),
      (
        section: StudentNavSection.messages,
        icon: AppIcons.chatOutline,
        label: 'Messages',
      ),
      (
        section: StudentNavSection.profile,
        icon: AppIcons.personOutline,
        label: 'Profile',
      ),
    ];

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(14, 0, 14, 12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 6),
        decoration: BoxDecoration(
          color: StudentArcticPalette.cardBackground.withValues(alpha: 0.96),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: StudentArcticPalette.cardBorder,
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: StudentArcticPalette.primaryNavy.withValues(alpha: 0.14),
              blurRadius: 22,
              offset: const Offset(0, 8),
            ),
            BoxShadow(
              color: StudentArcticPalette.tealAccent.withValues(alpha: 0.08),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            for (final item in items)
              Expanded(
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(18),
                  child: InkWell(
                    onTap: () => onSelect(item.section),
                    borderRadius: BorderRadius.circular(18),
                    child: AnimatedContainer(
                      duration: reduceMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 180),
                      curve: Curves.easeOutCubic,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        gradient: selected == item.section
                            ? const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  StudentArcticPalette.primaryNavy,
                                  StudentArcticPalette.primaryBlue,
                                ],
                              )
                            : null,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Icon(
                                item.icon,
                                size: 20,
                                color: selected == item.section
                                    ? Colors.white
                                    : StudentArcticPalette.secondaryText,
                              ),
                              if (item.section == StudentNavSection.messages &&
                                  unreadCount > 0)
                                Positioned(
                                  top: -4,
                                  right: -8,
                                  child: Container(
                                    constraints: const BoxConstraints(
                                      minWidth: 15,
                                      minHeight: 15,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: StudentArcticPalette.errorRed,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 1.2,
                                      ),
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      unreadCount > 99
                                          ? '99+'
                                          : '$unreadCount',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 8.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              item.label,
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: selected == item.section
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                                color: selected == item.section
                                    ? Colors.white
                                    : StudentArcticPalette.secondaryText,
                                fontFamilyFallback:
                                    StudentArcticPalette.fontFallback,
                              ),
                            ),
                          ),
                        ],
                      ),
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

/// Arctic Ice Join a Test dialog (Desktop modal / Mobile keyboard-safe sheet).
class JoinTestDialog extends StatefulWidget {
  const JoinTestDialog({
    super.key,
    required this.controller,
    required this.onJoin,
    required this.isMobileSheet,
  });

  final TextEditingController controller;

  /// Returns `null` when test join/validation succeeds, or an error message to show inline.
  final Future<String?> Function(String code) onJoin;
  final bool isMobileSheet;

  static Future<bool> show({
    required BuildContext context,
    required TextEditingController controller,
    required Future<String?> Function(String code) onJoin,
  }) async {
    final isMobile = MediaQuery.sizeOf(context).width < 600.0;

    if (isMobile) {
      final ok = await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
        builder: (ctx) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
          child: JoinTestDialog(
            controller: controller,
            onJoin: onJoin,
            isMobileSheet: true,
          ),
        ),
      );
      return ok == true;
    }

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: StudentArcticPalette.cardBackground,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: StudentArcticPalette.cardBorder),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: JoinTestDialog(
            controller: controller,
            onJoin: onJoin,
            isMobileSheet: false,
          ),
        ),
      ),
    );
    return ok == true;
  }

  @override
  State<JoinTestDialog> createState() => _JoinTestDialogState();
}

class _JoinTestDialogState extends State<JoinTestDialog> {
  bool _submitting = false;
  String? _inlineError;

  Future<void> _submit() async {
    if (_submitting) return;
    final code = widget.controller.text.trim();
    if (code.isEmpty) {
      setState(() => _inlineError = 'Please enter test code');
      return;
    }

    setState(() {
      _submitting = true;
      _inlineError = null;
    });

    final errorMessage = await widget.onJoin(code);
    if (!mounted) return;
    if (errorMessage == null) {
      Navigator.pop(context, true);
      return;
    }
    setState(() {
      _submitting = false;
      _inlineError = errorMessage;
    });
  }

  @override
  Widget build(BuildContext context) {
    final body = SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        widget.isMobileSheet ? 14 : 20,
        20,
        20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.isMobileSheet) ...[
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: StudentArcticPalette.cardBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: StudentArcticPalette.lightCyan,
                  borderRadius: BorderRadius.circular(11),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  AppIcons.vpnKey,
                  color: StudentArcticPalette.primaryBlue,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Join a Test',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: StudentArcticPalette.primaryText,
                      ),
                    ),
                    Text(
                      'Enter the code shared by your teacher',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: StudentArcticPalette.secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: _submitting ? null : () => Navigator.pop(context),
                icon: const Icon(
                  AppIcons.close,
                  size: 19,
                  color: StudentArcticPalette.secondaryText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: widget.controller,
            enabled: !_submitting,
            autofocus: true,
            textCapitalization: TextCapitalization.none,
            autocorrect: false,
            onChanged: (_) {
              if (_inlineError != null) setState(() => _inlineError = null);
            },
            onSubmitted: (_) => _submit(),
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              letterSpacing: 1.4,
              color: StudentArcticPalette.primaryText,
            ),
            decoration: InputDecoration(
              hintText: 'e.g. ab12cd',
              errorText: _inlineError,
              prefixIcon: const Icon(
                AppIcons.pin,
                size: 19,
                color: StudentArcticPalette.primaryBlue,
              ),
              filled: true,
              fillColor: const Color(0xFFF5FAFC),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 14,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: StudentArcticPalette.cardBorder,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: StudentArcticPalette.primaryBlue,
                  width: 1.5,
                ),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: StudentArcticPalette.errorRed,
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 46,
                  child: OutlinedButton(
                    onPressed: _submitting
                        ? null
                        : () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: StudentArcticPalette.primaryText,
                      side: const BorderSide(
                        color: StudentArcticPalette.cardBorder,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('Cancel'),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 46,
                  child: ElevatedButton(
                    onPressed: _submitting ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: StudentArcticPalette.primaryBlue,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _submitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Join Test',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    if (!widget.isMobileSheet) return body;

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: StudentArcticPalette.cardBackground,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: body,
    );
  }
}

/// Arctic-styled student upcoming scheduled test notice banner.
class StudentUpcomingTestBanner extends StatelessWidget {
  const StudentUpcomingTestBanner({
    super.key,
    required this.nextTest,
    required this.totalUpcoming,
    required this.countdownText,
    required this.formattedTime,
    required this.onTap,
  });

  final Test nextTest;
  final int totalUpcoming;
  final String countdownText;
  final String formattedTime;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final title = (nextTest.title != null && nextTest.title!.isNotEmpty)
        ? '${nextTest.subject}: ${nextTest.title}'
        : '${nextTest.subject}: ${nextTest.topic}';

    return Container(
      decoration: BoxDecoration(
        color: StudentArcticPalette.cardBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: StudentArcticPalette.tealAccent.withValues(alpha: 0.35),
        ),
        boxShadow: StudentArcticPalette.cardShadow,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          mouseCursor: SystemMouseCursors.click,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: StudentArcticPalette.lightCyan,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    AppIcons.schedule,
                    color: StudentArcticPalette.tealAccent,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        totalUpcoming > 1
                            ? 'Upcoming Scheduled Test (+${totalUpcoming - 1} more)'
                            : 'Upcoming Scheduled Test',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: StudentArcticPalette.tealAccent,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: StudentArcticPalette.primaryText,
                          fontFamilyFallback: StudentArcticPalette.fontFallback,
                        ),
                      ),
                      if (formattedTime.isNotEmpty)
                        Text(
                          '$countdownText \u2022 $formattedTime',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: StudentArcticPalette.secondaryText,
                          ),
                        ),
                    ],
                  ),
                ),
                const Icon(
                  AppIcons.chevronRight,
                  size: 18,
                  color: StudentArcticPalette.secondaryText,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Snapshot model used by optional widget-test overrides without Supabase.
class StudentDashboardSnapshot {
  const StudentDashboardSnapshot({
    this.profile,
    this.history = const [],
    this.upcomingTests = const [],
    this.assignedTeachers = const [],
    this.conversations = const [],
  });

  final AppUser? profile;
  final List<Map<String, dynamic>> history;
  final List<Test> upcomingTests;
  final List<AssignedTeacher> assignedTeachers;
  final List<ChatConversation> conversations;
}
