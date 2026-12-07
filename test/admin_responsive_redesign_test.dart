import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mcq_test_app/core/theme/app_theme.dart';
import 'package:mcq_test_app/features/admin/tabs/admin_analytics_tab.dart';
import 'package:mcq_test_app/features/admin/tabs/admin_students_tab.dart';
import 'package:mcq_test_app/features/admin/tabs/admin_teachers_tab.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_theme.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_arctic_background.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_arctic_header.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_desktop_header.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_desktop_sidebar.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_segmented_tab_bar.dart';
import 'package:mcq_test_app/models/app_user.dart';

void main() {
  const sampleStats = <String, dynamic>{
    'totalStudents': 230,
    'activeTeachers': 11,
    'publishedTests': 47,
    'totalAttempts': 226,
    'averageScore': 36.0,
    'performanceByGroup': [
      {
        'standard': 'Std 12',
        'medium': 'English',
        'fraction': 0.19,
        'attemptsCount': 25,
      },
      {
        'standard': 'Std 12',
        'medium': 'Gujarati',
        'fraction': 0.40,
        'attemptsCount': 142,
      },
      {
        'standard': 'Std 11',
        'medium': 'English',
        'fraction': 0.50,
        'attemptsCount': 7,
      },
      {
        'standard': 'Std 11',
        'medium': 'Gujarati',
        'fraction': 0.35,
        'attemptsCount': 2,
      },
    ],
  };

  final sampleTeachers = <AppUser>[
    AppUser(
      id: 't1',
      role: 'teacher',
      email: 'prof.patel@school.org',
      name: 'Prof. Patel',
      institution: 'Sharda Mandir',
      academicYear: '2026-2027',
      isActive: true,
    ),
  ];

  final sampleStudents = <AppUser>[
    AppUser(
      id: 's1',
      role: 'student',
      email: 'aarav.shah@student.org',
      name: 'Aarav Shah',
      studentClass: '12',
      division: 'A',
      rollNo: '1',
      studentGroup: 'Biology',
      medium: 'Gujarati',
      institution: 'Sharda Mandir',
      academicYear: '2026-2027',
      isActive: true,
    ),
  ];

  Future<void> pumpViewport(
    WidgetTester tester,
    Size size,
    Widget child,
  ) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.adminArcticTheme, home: child),
    );
    await tester.pump(const Duration(milliseconds: 550));
  }

  group('Centralized Arctic Ice Theme & Extension', () {
    test('AdminArcticTheme configures ThemeExtension and Material 3 palette', () {
      final theme = AppTheme.adminArcticTheme;
      final tokens = theme.extension<AdminArcticTokens>();

      expect(tokens, isNotNull);
      expect(tokens!.sidebarBackground, AdminArcticPalette.deepArctic);
      expect(tokens.selectedSidebarBackground, AdminArcticPalette.iceBlue);
      expect(tokens.englishProgress, AdminArcticPalette.oceanBlue);
      expect(tokens.gujaratiProgress, AdminArcticPalette.arcticBlue);
      expect(tokens.progressTrack, AdminArcticPalette.frostWhite);
      expect(theme.colorScheme.primary, AdminArcticPalette.oceanBlue);
      expect(theme.colorScheme.secondary, AdminArcticPalette.arcticBlue);
    });
  });

  group('Responsive Admin Shell across Mobile, Tablet, and Desktop viewports', () {
    const viewports = <Size>[
      // Mobile
      Size(320, 640),
      Size(360, 800),
      Size(390, 844),
      Size(412, 915),
      Size(430, 932),
      // Tablet
      Size(600, 960),
      Size(768, 1024),
      Size(820, 1180),
      Size(1024, 768),
      Size(1180, 820),
      // Desktop
      Size(1280, 720),
      Size(1366, 768),
      Size(1440, 900),
      Size(1920, 1080),
      Size(2560, 1440),
    ];

    for (final size in viewports) {
      testWidgets(
        'renders Analytics cleanly with zero overflow at ${size.width.toInt()}x${size.height.toInt()}',
        (tester) async {
          await pumpViewport(
            tester,
            size,
            _TestResponsiveAdminShell(
              stats: sampleStats,
              teachers: sampleTeachers,
              students: sampleStudents,
            ),
          );

          expect(tester.takeException(), isNull);
          expect(find.text('Overview'), findsOneWidget);
          expect(find.text('Performance'), findsOneWidget);
          expect(find.text('User Passwords & Vault'), findsOneWidget);
          expect(find.text('Study Materials & Lectures'), findsOneWidget);
        },
      );
    }

    testWidgets('preserves active tab when resizing from mobile to desktop', (
      tester,
    ) async {
      await pumpViewport(
        tester,
        const Size(390, 844),
        _TestResponsiveAdminShell(
          stats: sampleStats,
          teachers: sampleTeachers,
          students: sampleStudents,
        ),
      );

      // Switch to Teachers tab on mobile
      await tester.tap(find.text('Teachers').first);
      await tester.pumpAndSettle();
      expect(find.text('Prof. Patel'), findsOneWidget);

      // Resize viewport to Desktop 1440x900
      tester.view.physicalSize = const Size(1440, 900);
      await tester.pumpAndSettle();

      // Teachers tab remains active and shows DataTable on desktop
      expect(find.byType(DataTable), findsOneWidget);
      expect(find.text('Prof. Patel'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'switches instantly between Teachers and Students on desktop web with 250 students',
      (tester) async {
        final largeStudents = List<AppUser>.generate(
          250,
          (i) => AppUser(
            id: 's_$i',
            role: 'student',
            email: 'student$i@school.org',
            name: 'Student ${i + 1}',
            studentClass: i.isEven ? '12' : '11',
            division: 'A',
            rollNo: '${i + 1}',
            medium: i.isEven ? 'English' : 'Gujarati',
            institution: 'Sharda Mandir',
            isActive: true,
          ),
        );

        await pumpViewport(
          tester,
          const Size(1440, 900),
          _TestResponsiveAdminShell(
            stats: sampleStats,
            teachers: sampleTeachers,
            students: largeStudents,
          ),
        );

        // Tap Teachers in sidebar — switches in a single frame
        await tester.tap(find.text('Teachers').first);
        await tester.pump();
        expect(find.text('Prof. Patel'), findsOneWidget);

        // Tap Students in sidebar — switches in a single frame with paginated table
        await tester.tap(find.text('Students').first);
        await tester.pump();
        expect(find.byType(DataTable), findsOneWidget);
        expect(find.text('Showing 1–25 of 250'), findsOneWidget);
        expect(find.text('Student 1'), findsOneWidget);
        expect(find.text('Student 26'), findsNothing);

        // Navigate to page 2
        await tester.ensureVisible(find.byTooltip('Next page'));
        await tester.tap(find.byTooltip('Next page'));
        await tester.pump();
        expect(find.text('Showing 26–50 of 250'), findsOneWidget);
        expect(find.text('Student 26'), findsOneWidget);

        // Switch back to Teachers immediately
        await tester.tap(find.text('Teachers').first);
        await tester.pump();
        expect(find.text('Prof. Patel'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}

class _TestResponsiveAdminShell extends StatefulWidget {
  const _TestResponsiveAdminShell({
    required this.stats,
    required this.teachers,
    required this.students,
  });

  final Map<String, dynamic> stats;
  final List<AppUser> teachers;
  final List<AppUser> students;

  @override
  State<_TestResponsiveAdminShell> createState() =>
      _TestResponsiveAdminShellState();
}

class _TestResponsiveAdminShellState extends State<_TestResponsiveAdminShell>
    with TickerProviderStateMixin {
  late TabController _tabController;
  late AnimationController _spinController;
  final GlobalKey _tabViewKey = GlobalKey();
  final ValueNotifier<int> _selectedTabNotifier = ValueNotifier<int>(0);
  bool _isMobile = true;
  bool? _userCollapsed;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(_onTabChanged);
    _spinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
  }

  void _onTabChanged() {
    if (_selectedTabNotifier.value != _tabController.index) {
      _selectedTabNotifier.value = _tabController.index;
    }
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    _selectedTabNotifier.dispose();
    _spinController.dispose();
    super.dispose();
  }

  void _selectTab(int i) {
    if (_tabController.index == i) return;
    if (_isMobile) {
      _tabController.animateTo(i);
    } else {
      _tabController.index = i;
    }
  }

  List<Widget> _buildChildren() => [
    AdminAnalyticsTab(
      key: const PageStorageKey('t_analytics'),
      stats: widget.stats,
      onRefresh: () async {},
      onSelectTab: _selectTab,
    ),
    AdminTeachersTab(
      key: const PageStorageKey('t_teachers'),
      teachers: widget.teachers,
      isLoading: false,
      onRefresh: () async {},
    ),
    AdminStudentsTab(
      key: const PageStorageKey('t_students'),
      students: widget.students,
      isLoading: false,
      onRefresh: () async {},
    ),
  ];

  Widget _buildTabBarView() {
    return TabBarView(
      key: _tabViewKey,
      controller: _tabController,
      physics: const BouncingScrollPhysics(),
      children: _buildChildren(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final isMobile = AdminBreakpoints.isMobile(width);
        _isMobile = isMobile;
        final isDesktop = AdminBreakpoints.isDesktop(width);
        final collapsed = _userCollapsed ?? !isDesktop;

        return Scaffold(
          backgroundColor: AdminArcticPalette.pageBackgroundTop,
          body: isMobile
              ? Column(
                  children: [
                    AdminArcticHeader(
                      isLoading: false,
                      spinController: _spinController,
                      onRefresh: () {},
                      onSignOut: () {},
                      onAddTeacher: () {},
                      onOpenPasswordVault: () {},
                      onOpenGeminiKeys: () {},
                    ),
                    Expanded(
                      child: AdminArcticBackground(
                        child: Column(
                          children: [
                            AdminSegmentedTabBar(controller: _tabController),
                            Expanded(child: _buildTabBarView()),
                          ],
                        ),
                      ),
                    ),
                  ],
                )
              : Row(
                  children: [
                    ValueListenableBuilder<int>(
                      valueListenable: _selectedTabNotifier,
                      builder: (context, selectedIndex, _) =>
                          AdminDesktopSidebar(
                        selectedTabIndex: selectedIndex,
                        collapsed: collapsed,
                        onSelectTab: _selectTab,
                        onOpenPasswordVault: () {},
                        onOpenMaterials: () {},
                        onOpenGeminiKeys: () {},
                      ),
                    ),
                    Expanded(
                      child: AdminArcticBackground(
                        constrainContent: false,
                        showHeaderWaves: true,
                        child: Column(
                          children: [
                            AdminDesktopHeader(
                              isSidebarCollapsed: collapsed,
                              isLoading: false,
                              spinController: _spinController,
                              onToggleSidebar: () {
                                setState(() => _userCollapsed = !collapsed);
                              },
                              onAddTeacher: () {},
                              onRefresh: () {},
                              onSignOut: () {},
                            ),
                            Expanded(
                              child: Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth:
                                        AdminBreakpoints.desktopContentMax,
                                  ),
                                  child: ValueListenableBuilder<int>(
                                    valueListenable: _selectedTabNotifier,
                                    builder: (context, selectedIndex, _) =>
                                        IndexedStack(
                                      index: selectedIndex,
                                      children: _buildChildren(),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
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
