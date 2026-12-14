import 'package:flutter/material.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/features/auth/widgets/login_arctic_components.dart';
import 'package:mcq_test_app/features/student/widgets/student_dashboard_components.dart';
import 'package:mcq_test_app/features/teacher/theme/teacher_arctic_palette.dart';

/// Exposes active [TeacherWebShell] presence to embedded sub-views so nested
/// pages do not duplicate the top bar or sidebar.
class TeacherWebShellScope extends InheritedWidget {
  const TeacherWebShellScope({
    super.key,
    required this.activeDestination,
    required this.onSelectDestination,
    required super.child,
  });

  final TeacherWebDestination activeDestination;
  final ValueChanged<TeacherWebDestination> onSelectDestination;

  static TeacherWebShellScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<TeacherWebShellScope>();
  }

  @override
  bool updateShouldNotify(covariant TeacherWebShellScope oldWidget) {
    return activeDestination != oldWidget.activeDestination;
  }
}

/// Shared page shell for Desktop/Tablet Teacher Console views (`>= 600px`) with
/// dark navy top bar, collapsible sidebar, and Arctic wave background.
/// Below `600px`, renders [child] directly for native mobile presentation.
class TeacherWebShell extends StatefulWidget {
  const TeacherWebShell({
    super.key,
    required this.teacherName,
    required this.teacherInitials,
    required this.activeDestination,
    required this.unreadMessagesCount,
    required this.onSelectDestination,
    required this.onLogout,
    required this.child,
    this.subtitle,
    this.maxContentWidth = TeacherArcticPalette.wideContentMax,
  });

  final String teacherName;
  final String teacherInitials;
  final TeacherWebDestination activeDestination;
  final int unreadMessagesCount;
  final ValueChanged<TeacherWebDestination> onSelectDestination;
  final VoidCallback onLogout;
  final Widget child;
  final String? subtitle;
  final double maxContentWidth;

  @override
  State<TeacherWebShell> createState() => _TeacherWebShellState();
}

class _TeacherWebShellState extends State<TeacherWebShell> {
  bool _tabletCollapsed = true;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final isMobile = width < TeacherArcticPalette.mobileMaxWidth;
        if (isMobile) {
          return widget.child;
        }

        final isDesktop = width >= TeacherArcticPalette.desktopMinWidth;
        final isTablet = !isDesktop;
        final contentPad = isDesktop ? 22.0 : 16.0;

        return Scaffold(
          backgroundColor: TeacherArcticPalette.pageBackground,
          body: StudentArcticBackground(
            child: Column(
              children: [
                _TeacherTopAppBar(
                  isDesktop: isDesktop,
                  maxWidth: widget.maxContentWidth,
                  teacherInitials: widget.teacherInitials,
                  unreadMessagesCount: widget.unreadMessagesCount,
                  onToggleTabletSidebar: isTablet
                      ? () =>
                            setState(() => _tabletCollapsed = !_tabletCollapsed)
                      : null,
                  onOpenMessages: () => widget.onSelectDestination(
                    TeacherWebDestination.messages,
                  ),
                  onOpenProfile: () => widget.onSelectDestination(
                    TeacherWebDestination.profile,
                  ),
                  onLogout: widget.onLogout,
                ),
                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: widget.maxContentWidth,
                      ),
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          contentPad,
                          16,
                          contentPad,
                          0,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(bottom: 18),
                              child: TeacherDesktopSidebar(
                                teacherName: widget.teacherName,
                                initials: widget.teacherInitials,
                                subtitle: widget.subtitle,
                                selectedDestination: widget.activeDestination,
                                unreadMessagesCount: widget.unreadMessagesCount,
                                collapsed: isTablet && _tabletCollapsed,
                                onSelectDestination: widget.onSelectDestination,
                                onLogout: widget.onLogout,
                              ),
                            ),
                            SizedBox(width: isDesktop ? 22 : 14),
                            Expanded(
                              child: TeacherWebShellScope(
                                activeDestination: widget.activeDestination,
                                onSelectDestination: widget.onSelectDestination,
                                child: ClipRect(child: widget.child),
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
      },
    );
  }
}

class _TeacherTopAppBar extends StatelessWidget {
  const _TeacherTopAppBar({
    required this.isDesktop,
    required this.maxWidth,
    required this.teacherInitials,
    required this.unreadMessagesCount,
    required this.onToggleTabletSidebar,
    required this.onOpenMessages,
    required this.onOpenProfile,
    required this.onLogout,
  });

  final bool isDesktop;
  final double maxWidth;
  final String teacherInitials;
  final int unreadMessagesCount;
  final VoidCallback? onToggleTabletSidebar;
  final VoidCallback onOpenMessages;
  final VoidCallback onOpenProfile;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            TeacherArcticPalette.primaryNavy,
            TeacherArcticPalette.primaryBlue,
            Color(0xFF0E4A65),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: TeacherArcticPalette.primaryNavy.withValues(alpha: 0.16),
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
              height: 62,
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: isDesktop ? 24 : 16,
                ),
                child: Row(
                  children: [
                    if (onToggleTabletSidebar != null) ...[
                      IconButton(
                        key: const ValueKey('teacher_shell_tablet_menu'),
                        onPressed: onToggleTabletSidebar,
                        tooltip: 'Toggle Navigation Menu',
                        color: Colors.white,
                        icon: const Icon(Icons.menu_rounded, size: 22),
                      ),
                      const SizedBox(width: 4),
                    ],
                    const McqProArcticLogo(size: 34, onDark: true),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Row(
                        children: [
                          const Text(
                            'MCQ Pro',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.2,
                              fontFamilyFallback:
                                  TeacherArcticPalette.fontFallback,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.2),
                                ),
                              ),
                              child: const Text(
                                'Teacher Console',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: TeacherArcticPalette.lightCyan,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Tooltip(
                      message: 'Class & Student Chat',
                      child: Material(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(11),
                        child: InkWell(
                          key: const ValueKey('teacher_header_chat_btn'),
                          onTap: onOpenMessages,
                          borderRadius: BorderRadius.circular(11),
                          mouseCursor: SystemMouseCursors.click,
                          child: SizedBox(
                            width: 38,
                            height: 38,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                const Icon(
                                  AppIcons.chatOutline,
                                  color: Colors.white,
                                  size: 19,
                                ),
                                if (unreadMessagesCount > 0)
                                  Positioned(
                                    top: 6,
                                    right: 6,
                                    child: Container(
                                      width: 8,
                                      height: 8,
                                      decoration: const BoxDecoration(
                                        color: TeacherArcticPalette.cyanAccent,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Tooltip(
                      message: 'Faculty Profile',
                      child: InkWell(
                        key: const ValueKey('teacher_header_profile_btn'),
                        onTap: onOpenProfile,
                        borderRadius: BorderRadius.circular(999),
                        mouseCursor: SystemMouseCursors.click,
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: TeacherArcticPalette.cyanAccent,
                              width: 1.5,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            teacherInitials,
                            style: const TextStyle(
                              color: TeacherArcticPalette.primaryNavy,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Tooltip(
                      message: 'Sign Out',
                      child: Material(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(11),
                        child: InkWell(
                          key: const ValueKey('teacher_header_logout_btn'),
                          onTap: onLogout,
                          borderRadius: BorderRadius.circular(11),
                          mouseCursor: SystemMouseCursors.click,
                          child: const SizedBox(
                            width: 38,
                            height: 38,
                            child: Icon(
                              AppIcons.logout,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                        ),
                      ),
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

/// Persistent collapsible left navigation sidebar for the Teacher Console.
class TeacherDesktopSidebar extends StatelessWidget {
  const TeacherDesktopSidebar({
    super.key,
    required this.teacherName,
    required this.initials,
    required this.selectedDestination,
    required this.unreadMessagesCount,
    required this.onSelectDestination,
    required this.onLogout,
    this.subtitle,
    this.collapsed = false,
  });

  final String teacherName;
  final String initials;
  final String? subtitle;
  final TeacherWebDestination selectedDestination;
  final int unreadMessagesCount;
  final ValueChanged<TeacherWebDestination> onSelectDestination;
  final VoidCallback onLogout;
  final bool collapsed;

  @override
  Widget build(BuildContext context) {
    final targetWidth = collapsed ? 76.0 : 246.0;

    return AnimatedContainer(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      width: targetWidth,
      decoration: BoxDecoration(
        color: TeacherArcticPalette.cardBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: TeacherArcticPalette.cardBorder),
        boxShadow: TeacherArcticPalette.cardShadow,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(17.5),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final expanded = constraints.maxWidth >= 170;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Dark navy faculty summary banner at top
                Container(
                  padding: EdgeInsets.all(expanded ? 14 : 10),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        TeacherArcticPalette.primaryNavy,
                        TeacherArcticPalette.primaryBlue,
                      ],
                    ),
                  ),
                  child: expanded
                      ? Row(
                          children: [
                            CircleAvatar(
                              radius: 19,
                              backgroundColor: Colors.white,
                              child: Text(
                                initials,
                                style: const TextStyle(
                                  color: TeacherArcticPalette.primaryNavy,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13.5,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    teacherName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      fontFamilyFallback:
                                          TeacherArcticPalette.fontFallback,
                                    ),
                                  ),
                                  Text(
                                    (subtitle != null &&
                                            subtitle!.trim().isNotEmpty)
                                        ? subtitle!
                                        : 'Authorized Faculty',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: TeacherArcticPalette.lightCyan
                                          .withValues(alpha: 0.9),
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        )
                      : Center(
                          child: CircleAvatar(
                            radius: 18,
                            backgroundColor: Colors.white,
                            child: Text(
                              initials,
                              style: const TextStyle(
                                color: TeacherArcticPalette.primaryNavy,
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ),
                ),

                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      expanded ? 10 : 8,
                      12,
                      expanded ? 10 : 8,
                      12,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (expanded)
                          const _SidebarGroupHeader('ASSESSMENTS'),
                        _TeacherSidebarTile(
                          icon: AppIcons.home,
                          label: 'Dashboard',
                          expanded: expanded,
                          selected:
                              selectedDestination ==
                              TeacherWebDestination.dashboard,
                          onTap: () => onSelectDestination(
                            TeacherWebDestination.dashboard,
                          ),
                        ),
                        _TeacherSidebarTile(
                          icon: AppIcons.addCircleOutline,
                          label: 'Create Test',
                          expanded: expanded,
                          selected:
                              selectedDestination ==
                              TeacherWebDestination.createTest,
                          onTap: () => onSelectDestination(
                            TeacherWebDestination.createTest,
                          ),
                        ),
                        _TeacherSidebarTile(
                          icon: AppIcons.rocketLaunch,
                          label: 'Published Tests',
                          expanded: expanded,
                          selected:
                              selectedDestination ==
                              TeacherWebDestination.publishedTests,
                          onTap: () => onSelectDestination(
                            TeacherWebDestination.publishedTests,
                          ),
                        ),
                        _TeacherSidebarTile(
                          icon: AppIcons.editDocument,
                          label: 'Draft Tests',
                          expanded: expanded,
                          selected:
                              selectedDestination ==
                              TeacherWebDestination.draftTests,
                          onTap: () => onSelectDestination(
                            TeacherWebDestination.draftTests,
                          ),
                        ),
                        _TeacherSidebarTile(
                          icon: AppIcons.cloudSync,
                          label: 'Archived Tests',
                          expanded: expanded,
                          selected:
                              selectedDestination ==
                              TeacherWebDestination.archivedTests,
                          onTap: () => onSelectDestination(
                            TeacherWebDestination.archivedTests,
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Divider(
                            height: 1,
                            color: TeacherArcticPalette.rowDivider,
                          ),
                        ),
                        if (expanded)
                          const _SidebarGroupHeader('STUDENTS & CONTENT'),
                        _TeacherSidebarTile(
                          icon: AppIcons.peopleAlt,
                          label: 'My Students',
                          expanded: expanded,
                          selected:
                              selectedDestination ==
                              TeacherWebDestination.students,
                          onTap: () => onSelectDestination(
                            TeacherWebDestination.students,
                          ),
                        ),
                        _TeacherSidebarTile(
                          icon: AppIcons.analytics,
                          label: 'Analytics',
                          expanded: expanded,
                          selected:
                              selectedDestination ==
                              TeacherWebDestination.analytics,
                          onTap: () => onSelectDestination(
                            TeacherWebDestination.analytics,
                          ),
                        ),
                        _TeacherSidebarTile(
                          icon: AppIcons.menuBook,
                          label: 'Study Materials',
                          expanded: expanded,
                          selected:
                              selectedDestination ==
                              TeacherWebDestination.materials,
                          onTap: () => onSelectDestination(
                            TeacherWebDestination.materials,
                          ),
                        ),
                        _TeacherSidebarTile(
                          icon: AppIcons.chatOutline,
                          label: 'Class Chat',
                          expanded: expanded,
                          badgeCount: unreadMessagesCount,
                          selected:
                              selectedDestination ==
                              TeacherWebDestination.messages,
                          onTap: () => onSelectDestination(
                            TeacherWebDestination.messages,
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Divider(
                            height: 1,
                            color: TeacherArcticPalette.rowDivider,
                          ),
                        ),
                        if (expanded) const _SidebarGroupHeader('ACCOUNT'),
                        _TeacherSidebarTile(
                          icon: AppIcons.personOutline,
                          label: 'Faculty Profile',
                          expanded: expanded,
                          selected:
                              selectedDestination ==
                              TeacherWebDestination.profile,
                          onTap: () => onSelectDestination(
                            TeacherWebDestination.profile,
                          ),
                        ),
                        _TeacherSidebarTile(
                          icon: AppIcons.logout,
                          label: 'Sign Out',
                          expanded: expanded,
                          destructive: true,
                          selected: false,
                          onTap: onLogout,
                        ),
                      ],
                    ),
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

class _SidebarGroupHeader extends StatelessWidget {
  const _SidebarGroupHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 4, 10, 6),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.7,
          color: TeacherArcticPalette.secondaryText,
        ),
      ),
    );
  }
}

class _TeacherSidebarTile extends StatefulWidget {
  const _TeacherSidebarTile({
    required this.icon,
    required this.label,
    required this.expanded,
    required this.selected,
    required this.onTap,
    this.badgeCount = 0,
    this.destructive = false,
  });

  final IconData icon;
  final String label;
  final bool expanded;
  final bool selected;
  final VoidCallback onTap;
  final int badgeCount;
  final bool destructive;

  @override
  State<_TeacherSidebarTile> createState() => _TeacherSidebarTileState();
}

class _TeacherSidebarTileState extends State<_TeacherSidebarTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final fg = widget.destructive
        ? TeacherArcticPalette.errorRed
        : (widget.selected
              ? TeacherArcticPalette.primaryNavy
              : TeacherArcticPalette.primaryText);
    final iconColor = widget.destructive
        ? TeacherArcticPalette.errorRed
        : (widget.selected
              ? TeacherArcticPalette.primaryTeal
              : TeacherArcticPalette.primaryBlue);
    final bg = widget.selected
        ? TeacherArcticPalette.selectedBg
        : (_hovered
              ? (widget.destructive
                    ? TeacherArcticPalette.errorBg
                    : TeacherArcticPalette.rowHover)
              : Colors.transparent);

    final tile = MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(11),
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(11),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            constraints: const BoxConstraints(minHeight: 42),
            padding: EdgeInsets.symmetric(
              horizontal: widget.expanded ? 11 : 0,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(11),
            ),
            child: widget.expanded
                ? Row(
                    children: [
                      Icon(widget.icon, size: 18, color: iconColor),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          widget.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: widget.selected
                                ? FontWeight.w800
                                : FontWeight.w600,
                            color: fg,
                            fontFamilyFallback:
                                TeacherArcticPalette.fontFallback,
                          ),
                        ),
                      ),
                      if (widget.badgeCount > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: TeacherArcticPalette.tealAccent,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            widget.badgeCount > 99
                                ? '99+'
                                : '${widget.badgeCount}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                    ],
                  )
                : Center(child: Icon(widget.icon, size: 19, color: iconColor)),
          ),
        ),
      ),
    );

    if (!widget.expanded) {
      return Tooltip(message: widget.label, child: tile);
    }
    return tile;
  }
}

/// Consistent section header bar with teal vertical accent indicator.
class TeacherSectionHeader extends StatelessWidget {
  const TeacherSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 4,
          height: 20,
          decoration: BoxDecoration(
            color: TeacherArcticPalette.tealAccent,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: TeacherArcticPalette.primaryText,
                  letterSpacing: -0.2,
                  fontFamilyFallback: TeacherArcticPalette.fontFallback,
                ),
              ),
              if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
                const SizedBox(height: 1),
                Text(
                  subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: TeacherArcticPalette.secondaryText,
                    fontFamilyFallback: TeacherArcticPalette.fontFallback,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: 8), trailing!],
      ],
    );
  }
}

/// Consistent Arctic Ice screen scaffold for standalone Teacher routes on BOTH
/// Mobile (`< 600px`: compact dark navy AppBar with `SafeArea`) and Desktop Web
/// (`>= 600px`: dark navy brand top bar + inline back subheader, OR transparent
/// inline workspace when embedded inside [TeacherWebShell]).
class TeacherPageScaffold extends StatelessWidget {
  const TeacherPageScaffold({
    super.key,
    required this.title,
    required this.body,
    this.subtitle,
    this.headerIcon,
    this.actions = const [],
    this.floatingActionButton,
    this.bottomNavigationBar,
    this.maxContentWidth = TeacherArcticPalette.wideContentMax,
    this.onBack,
    this.onRefresh,
  });

  final String title;
  final String? subtitle;
  final IconData? headerIcon;
  final List<Widget> actions;
  final Widget? floatingActionButton;
  final Widget? bottomNavigationBar;
  final double maxContentWidth;
  final VoidCallback? onBack;
  final VoidCallback? onRefresh;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    final isEmbedded = TeacherWebShellScope.maybeOf(context) != null;

    return LayoutBuilder(
      builder: (context, constraints) {
        final viewportWidth = MediaQuery.sizeOf(context).width;
        final isMobile = isEmbedded
            ? viewportWidth < TeacherArcticPalette.mobileMaxWidth
            : constraints.maxWidth < TeacherArcticPalette.mobileMaxWidth;

        if (isEmbedded && !isMobile) {
          return Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildInlineSubHeader(context, showBack: onBack != null),
                  const SizedBox(height: 14),
                  Expanded(child: body),
                ],
              ),
              if (floatingActionButton != null)
                Positioned(
                  right: 16,
                  bottom: 16,
                  child: floatingActionButton!,
                ),
            ],
          );
        }

        if (isMobile) {
          return Scaffold(
            backgroundColor: TeacherArcticPalette.pageBackground,
            floatingActionButton: floatingActionButton,
            bottomNavigationBar: bottomNavigationBar,
            body: StudentArcticBackground(
              child: Column(
                children: [
                  _buildMobileAppBar(context),
                  Expanded(child: body),
                ],
              ),
            ),
          );
        }

        return Scaffold(
          backgroundColor: TeacherArcticPalette.pageBackground,
          floatingActionButton: floatingActionButton,
          bottomNavigationBar: bottomNavigationBar,
          body: StudentArcticBackground(
            child: Column(
              children: [
                _buildStandaloneTopBar(context),
                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: maxContentWidth),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildInlineSubHeader(context, showBack: true),
                            const SizedBox(height: 14),
                            Expanded(child: body),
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
      },
    );
  }

  Widget _buildMobileAppBar(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            TeacherArcticPalette.primaryNavy,
            TeacherArcticPalette.primaryBlue,
            Color(0xFF0E4A65),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: TeacherArcticPalette.primaryNavy.withValues(alpha: 0.16),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 4, 10, 8),
          child: Row(
            children: [
              IconButton(
                onPressed: onBack ?? () => Navigator.maybePop(context),
                tooltip: 'Back',
                icon: const Icon(
                  AppIcons.arrowBack,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                        fontFamilyFallback: TeacherArcticPalette.fontFallback,
                      ),
                    ),
                    if (subtitle != null && subtitle!.trim().isNotEmpty)
                      Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: TeacherArcticPalette.lightCyan,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                  ],
                ),
              ),
              if (onRefresh != null)
                IconButton(
                  onPressed: onRefresh,
                  tooltip: 'Refresh',
                  icon: const Icon(
                    AppIcons.refresh,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ...actions,
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStandaloneTopBar(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            TeacherArcticPalette.primaryNavy,
            TeacherArcticPalette.primaryBlue,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: TeacherArcticPalette.primaryNavy.withValues(alpha: 0.14),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxContentWidth),
            child: SizedBox(
              height: 58,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Row(
                  children: [
                    const McqProArcticLogo(size: 32, onDark: true),
                    const SizedBox(width: 10),
                    const Text(
                      'MCQ Pro',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 17.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'Teacher Console',
                        style: TextStyle(
                          color: TeacherArcticPalette.lightCyan,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (onRefresh != null)
                      IconButton(
                        onPressed: onRefresh,
                        tooltip: 'Refresh',
                        icon: const Icon(
                          AppIcons.refresh,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ...actions,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInlineSubHeader(
    BuildContext context, {
    required bool showBack,
  }) {
    return Row(
      children: [
        if (showBack) ...[
          Material(
            color: TeacherArcticPalette.cardBackground,
            borderRadius: BorderRadius.circular(11),
            child: InkWell(
              onTap: onBack ?? () => Navigator.maybePop(context),
              borderRadius: BorderRadius.circular(11),
              mouseCursor: SystemMouseCursors.click,
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: TeacherArcticPalette.cardBorder),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  AppIcons.arrowBack,
                  size: 18,
                  color: TeacherArcticPalette.primaryBlue,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
        ],
        if (headerIcon != null) ...[
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: TeacherArcticPalette.lightCyan,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: TeacherArcticPalette.cardBorder),
            ),
            alignment: Alignment.center,
            child: Icon(
              headerIcon,
              size: 20,
              color: TeacherArcticPalette.primaryTeal,
            ),
          ),
          const SizedBox(width: 12),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  color: TeacherArcticPalette.primaryText,
                  letterSpacing: -0.3,
                  fontFamilyFallback: TeacherArcticPalette.fontFallback,
                ),
              ),
              if (subtitle != null && subtitle!.trim().isNotEmpty)
                Text(
                  subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: TeacherArcticPalette.secondaryText,
                  ),
                ),
            ],
          ),
        ),
        if (TeacherWebShellScope.maybeOf(context) != null) ...[
          if (onRefresh != null)
            OutlinedButton.icon(
              onPressed: onRefresh,
              style: OutlinedButton.styleFrom(
                foregroundColor: TeacherArcticPalette.primaryBlue,
                backgroundColor: TeacherArcticPalette.cardBackground,
                side: const BorderSide(color: TeacherArcticPalette.cardBorder),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(11),
                ),
              ),
              icon: const Icon(AppIcons.refresh, size: 17),
              label: const Text(
                'Refresh',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          for (final action in actions) ...[
            const SizedBox(width: 8),
            action,
          ],
        ],
      ],
    );
  }
}

/// Compact white Arctic Ice statistic card displaying an outline icon, numeric
/// value, and clear concise label.
class TeacherStatCard extends StatelessWidget {
  const TeacherStatCard({
    super.key,
    required this.icon,
    required this.value,
    required this.label,
    required this.accentColor,
    this.backgroundColor,
    this.compact = false,
  });

  final IconData icon;
  final String value;
  final String label;
  final Color accentColor;
  final Color? backgroundColor;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 12 : 16,
        vertical: compact ? 12 : 14,
      ),
      decoration: BoxDecoration(
        color: backgroundColor ?? TeacherArcticPalette.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: TeacherArcticPalette.cardBorder),
        boxShadow: TeacherArcticPalette.cardShadow,
      ),
      child: Row(
        children: [
          Container(
            width: compact ? 36 : 42,
            height: compact ? 36 : 42,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.11),
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: accentColor.withValues(alpha: 0.22)),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: compact ? 18 : 20, color: accentColor),
          ),
          SizedBox(width: compact ? 10 : 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: compact ? 19 : 22,
                    fontWeight: FontWeight.w800,
                    color: TeacherArcticPalette.primaryText,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: compact ? 11.5 : 12.5,
                    fontWeight: FontWeight.w600,
                    color: TeacherArcticPalette.secondaryText,
                    fontFamilyFallback: TeacherArcticPalette.fontFallback,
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

/// Interactive Arctic Ice status chip (`Live`, `Scheduled`, `Draft`, `Active`, etc.).
class TeacherStatusBadge extends StatelessWidget {
  const TeacherStatusBadge({
    super.key,
    required this.label,
    required this.foreground,
    required this.background,
    this.borderColor,
    this.icon,
  });

  final String label;
  final Color foreground;
  final Color background;
  final Color? borderColor;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: borderColor ?? foreground.withValues(alpha: 0.28),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: foreground),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: foreground,
                fontFamilyFallback: TeacherArcticPalette.fontFallback,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Clean Arctic Ice selectable filter/option chip with hover & keyboard cursor.
class TeacherChoiceChip extends StatelessWidget {
  const TeacherChoiceChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.accentColor,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    final activeColor = accentColor ?? TeacherArcticPalette.primaryTeal;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(11),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(11),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
            decoration: BoxDecoration(
              color: selected
                  ? activeColor
                  : TeacherArcticPalette.cardBackground,
              borderRadius: BorderRadius.circular(11),
              border: Border.all(
                color: selected ? activeColor : TeacherArcticPalette.cardBorder,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(
                    icon,
                    size: 15,
                    color: selected ? Colors.white : activeColor,
                  ),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: selected
                        ? Colors.white
                        : TeacherArcticPalette.primaryText,
                    fontFamilyFallback: TeacherArcticPalette.fontFallback,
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

/// Empty/Error state panel consistent across Teacher screens.
class TeacherEmptyStatePanel extends StatelessWidget {
  const TeacherEmptyStatePanel({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.isError = false,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final accent = isError
        ? TeacherArcticPalette.errorRed
        : TeacherArcticPalette.tealAccent;
    final bgAccent = isError
        ? TeacherArcticPalette.errorBg
        : TeacherArcticPalette.lightCyan;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: TeacherArcticPalette.cardBackground,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isError
                  ? TeacherArcticPalette.errorBorder
                  : TeacherArcticPalette.cardBorder,
            ),
            boxShadow: TeacherArcticPalette.cardShadow,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: bgAccent,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 28, color: accent),
              ),
              const SizedBox(height: 14),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 17.5,
                  fontWeight: FontWeight.w800,
                  color: TeacherArcticPalette.primaryText,
                  fontFamilyFallback: TeacherArcticPalette.fontFallback,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: TeacherArcticPalette.secondaryText,
                  height: 1.45,
                  fontFamilyFallback: TeacherArcticPalette.fontFallback,
                ),
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: 18),
                ElevatedButton(
                  onPressed: onAction,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isError
                        ? TeacherArcticPalette.errorRed
                        : TeacherArcticPalette.primaryBlue,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 11,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    actionLabel!,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Centered compact Arctic Ice confirmation dialog (replaces oversized orange modals).
class TeacherConfirmDialog extends StatelessWidget {
  const TeacherConfirmDialog({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    required this.confirmLabel,
    this.cancelLabel = 'Cancel',
    this.destructive = false,
  });

  final IconData icon;
  final String title;
  final String message;
  final String confirmLabel;
  final String cancelLabel;
  final bool destructive;

  static Future<bool> show(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String message,
    required String confirmLabel,
    String cancelLabel = 'Cancel',
    bool destructive = false,
  }) async {
    final res = await showDialog<bool>(
      context: context,
      barrierColor: TeacherArcticPalette.primaryNavy.withValues(alpha: 0.45),
      builder: (_) => TeacherConfirmDialog(
        icon: icon,
        title: title,
        message: message,
        confirmLabel: confirmLabel,
        cancelLabel: cancelLabel,
        destructive: destructive,
      ),
    );
    return res == true;
  }

  @override
  Widget build(BuildContext context) {
    final accent = destructive
        ? TeacherArcticPalette.errorRed
        : TeacherArcticPalette.primaryTeal;
    final badgeBg = destructive
        ? TeacherArcticPalette.errorBg
        : TeacherArcticPalette.lightCyan;

    return Dialog(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: TeacherArcticPalette.cardBackground,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: TeacherArcticPalette.cardBorder),
            boxShadow: TeacherArcticPalette.dialogShadow,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: Icon(icon, color: accent, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: TeacherArcticPalette.primaryText,
                        fontFamilyFallback: TeacherArcticPalette.fontFallback,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                message,
                style: const TextStyle(
                  fontSize: 14,
                  color: TeacherArcticPalette.secondaryText,
                  height: 1.45,
                  fontFamilyFallback: TeacherArcticPalette.fontFallback,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context, false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: TeacherArcticPalette.primaryText,
                        side: const BorderSide(
                          color: TeacherArcticPalette.cardBorder,
                        ),
                        minimumSize: const Size(0, 44),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        cancelLabel,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context, true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: accent,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        minimumSize: const Size(0, 44),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        confirmLabel,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Consistent Arctic Ice Date & Time picker dialog themed cleanly for scheduling
/// tests on both Web Desktop and Mobile without losing native validation rules.
Future<DateTime?> showTeacherArcticDatePicker(
  BuildContext context, {
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
  String? helpText,
}) {
  final arcticTheme = Theme.of(context).copyWith(
    colorScheme: const ColorScheme.light(
      primary: TeacherArcticPalette.primaryTeal,
      onPrimary: Colors.white,
      surface: Colors.white,
      onSurface: TeacherArcticPalette.primaryText,
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      headerBackgroundColor: TeacherArcticPalette.primaryNavy,
      headerForegroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: TeacherArcticPalette.cardBorder),
      ),
    ),
  );
  return showDatePicker(
    context: context,
    initialDate: initialDate,
    firstDate: firstDate,
    lastDate: lastDate,
    helpText: helpText,
    builder: (ctx, child) => Theme(data: arcticTheme, child: child!),
  );
}

Future<TimeOfDay?> showTeacherArcticTimePicker(
  BuildContext context, {
  required TimeOfDay initialTime,
  String? helpText,
}) {
  final arcticTheme = Theme.of(context).copyWith(
    colorScheme: const ColorScheme.light(
      primary: TeacherArcticPalette.primaryTeal,
      onPrimary: Colors.white,
      surface: Colors.white,
      onSurface: TeacherArcticPalette.primaryText,
    ),
    timePickerTheme: TimePickerThemeData(
      backgroundColor: Colors.white,
      hourMinuteColor: TeacherArcticPalette.lightCyan,
      hourMinuteTextColor: TeacherArcticPalette.primaryNavy,
      dialHandColor: TeacherArcticPalette.primaryTeal,
      dialBackgroundColor: TeacherArcticPalette.softSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: TeacherArcticPalette.cardBorder),
      ),
    ),
  );
  return showTimePicker(
    context: context,
    initialTime: initialTime,
    helpText: helpText,
    builder: (ctx, child) => Theme(data: arcticTheme, child: child!),
  );
}

/// Consistent Arctic Ice floating toast notification helper.
void showTeacherToast(
  BuildContext context,
  String message, {
  bool isError = false,
  bool isSuccess = false,
  Duration duration = const Duration(seconds: 3),
}) {
  final bg = isError
      ? TeacherArcticPalette.errorRed
      : (isSuccess
            ? TeacherArcticPalette.successGreen
            : TeacherArcticPalette.primaryBlue);
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        backgroundColor: bg,
        behavior: SnackBarBehavior.floating,
        duration: duration,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
}
