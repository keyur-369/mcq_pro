import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mcq_test_app/features/student/navigation/student_web_navigation.dart';
import 'package:mcq_test_app/features/student/widgets/student_dashboard_components.dart';

/// Exposes active Student Web Shell presence to child routes/views so
/// embedded screens avoid duplicating top bars or sidebars.
class StudentWebShellScope extends InheritedWidget {
  const StudentWebShellScope({
    super.key,
    required this.activeDestination,
    required this.onSelectDestination,
    required this.onLogout,
    required super.child,
  });

  final StudentWebDestination activeDestination;
  final ValueChanged<StudentWebDestination> onSelectDestination;
  final VoidCallback onLogout;

  static StudentWebShellScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<StudentWebShellScope>();
  }

  @override
  bool updateShouldNotify(covariant StudentWebShellScope oldWidget) {
    return activeDestination != oldWidget.activeDestination;
  }
}

/// Shared persistent student web shell with fixed dark navy top bar,
/// collapsible tablet / persistent desktop left sidebar, and expandable
/// right content area (`>= 600px`). Below `600px`, renders [child] directly
/// so mobile screens keep their native layout and floating bottom navigation.
class StudentWebShell extends StatefulWidget {
  const StudentWebShell({
    super.key,
    required this.studentName,
    required this.studentInitial,
    required this.standardClass,
    required this.division,
    required this.activeDestination,
    required this.upcomingCount,
    required this.unreadCount,
    required this.onSelectDestination,
    required this.onOpenNotifications,
    required this.onLogout,
    required this.child,
    this.maxContentWidth = 1440,
  });

  final String studentName;
  final String studentInitial;
  final String standardClass;
  final String division;
  final StudentWebDestination activeDestination;
  final int upcomingCount;
  final int unreadCount;
  final ValueChanged<StudentWebDestination> onSelectDestination;
  final VoidCallback onOpenNotifications;
  final VoidCallback onLogout;
  final Widget child;
  final double maxContentWidth;

  @override
  State<StudentWebShell> createState() => _StudentWebShellState();
}

class _StudentWebShellState extends State<StudentWebShell> {
  static const double _mobileMaxWidth = 600.0;
  static const double _desktopMinWidth = 1024.0;

  bool _tabletCollapsed = true;

  StudentNavSection _toLegacyNavSection(StudentWebDestination dest) {
    switch (dest) {
      case StudentWebDestination.dashboard:
        return StudentNavSection.home;
      case StudentWebDestination.tests:
        return StudentNavSection.tests;
      case StudentWebDestination.materials:
        return StudentNavSection.materials;
      case StudentWebDestination.messages:
        return StudentNavSection.messages;
      case StudentWebDestination.performance:
        return StudentNavSection.home;
      case StudentWebDestination.profile:
        return StudentNavSection.profile;
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final isMobile = width < _mobileMaxWidth;
        if (isMobile) {
          return widget.child;
        }

        final isDesktop = width >= _desktopMinWidth;
        final isTablet = !isDesktop;
        final contentPad = isDesktop ? 22.0 : 16.0;

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light,
          child: Scaffold(
            backgroundColor: StudentArcticPalette.pageBackground,
            body: StudentArcticBackground(
              child: Column(
                children: [
                  StudentDashboardHeader(
                    isMobile: false,
                    isDesktop: isDesktop,
                    maxWidth: widget.maxContentWidth,
                    activeSection: _toLegacyNavSection(
                      widget.activeDestination,
                    ),
                    studentInitial: widget.studentInitial,
                    upcomingCount: widget.upcomingCount,
                    unreadCount: widget.unreadCount,
                    onSelectSection: (_) {},
                    onOpenNotifications: widget.onOpenNotifications,
                    onOpenProfile: () => widget.onSelectDestination(
                      StudentWebDestination.profile,
                    ),
                    onToggleTabletSidebar: isTablet
                        ? () => setState(
                            () => _tabletCollapsed = !_tabletCollapsed,
                          )
                        : null,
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
                                padding: const EdgeInsets.only(bottom: 20),
                                child: StudentDesktopSidebar(
                                  studentName: widget.studentName,
                                  initial: widget.studentInitial,
                                  standardClass: widget.standardClass,
                                  division: widget.division,
                                  selectedDestination: widget.activeDestination,
                                  unreadCount: widget.unreadCount,
                                  collapsed: isTablet && _tabletCollapsed,
                                  onSelectDestination:
                                      widget.onSelectDestination,
                                  onLogout: widget.onLogout,
                                ),
                              ),
                              SizedBox(width: isDesktop ? 22 : 14),
                              Expanded(
                                child: StudentWebShellScope(
                                  activeDestination: widget.activeDestination,
                                  onSelectDestination:
                                      widget.onSelectDestination,
                                  onLogout: widget.onLogout,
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
          ),
        );
      },
    );
  }
}
