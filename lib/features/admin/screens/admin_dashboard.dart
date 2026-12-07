import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mcq_test_app/core/services/supabase_service.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/features/admin/screens/admin_create_teacher_screen.dart';
import 'package:mcq_test_app/features/admin/screens/admin_gemini_keys_screen.dart';
import 'package:mcq_test_app/features/admin/screens/admin_institutions_screen.dart';
import 'package:mcq_test_app/features/admin/screens/admin_materials_screen.dart';
import 'package:mcq_test_app/features/admin/screens/admin_password_vault_screen.dart';
import 'package:mcq_test_app/features/admin/tabs/admin_analytics_tab.dart';
// import 'package:mcq_test_app/features/admin/tabs/admin_audit_tab.dart'; // TODO: Enable in the future
// import 'package:mcq_test_app/features/admin/tabs/admin_backups_tab.dart'; // TODO: Enable in the future
import 'package:mcq_test_app/features/admin/tabs/admin_students_tab.dart';
import 'package:mcq_test_app/features/admin/tabs/admin_teachers_tab.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_theme.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_arctic_background.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_arctic_header.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_desktop_header.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_desktop_sidebar.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_segmented_tab_bar.dart';
import 'package:mcq_test_app/features/auth/screens/login_screen.dart';
import 'package:mcq_test_app/models/app_user.dart';
import 'package:mcq_test_app/models/test_backup.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard>
    with TickerProviderStateMixin {
  late TabController _tabController;
  late AnimationController _spinController;
  final _supabase = SupabaseService();

  /// Preserves mobile TabBarView state across mobile layout updates.
  final GlobalKey _tabBarViewKey = GlobalKey();
  final ValueNotifier<int> _selectedTabNotifier = ValueNotifier<int>(0);
  bool _isMobileViewport = true;
  List<Widget>? _cachedWideTabChildren;

  /// Null means follow responsive default (expanded on desktop, compact on tablet).
  bool? _userCollapsedSidebar;

  List<AppUser> _teachers = [];
  String? _teachersError;
  List<AppUser> _students = [];
  String? _studentsError;
  // Kept until AdminBackupsTab is re-enabled.
  // ignore: unused_field
  List<TestBackup> _backups = [];
  Map<String, dynamic> _stats = {
    'totalStudents': 0,
    'activeTeachers': 0,
    'publishedTests': 0,
    'totalAttempts': 0,
    'averageScore': 0.0,
    'performanceByGroup': <Map<String, dynamic>>[],
  };
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(_handleTabChanged);
    _spinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _loadDashboardData();
  }

  void _handleTabChanged() {
    if (!mounted) return;
    if (_selectedTabNotifier.value != _tabController.index) {
      _selectedTabNotifier.value = _tabController.index;
    }
    if (_isMobileViewport && !_tabController.indexIsChanging) {
      setState(() {});
    }
  }

  void _invalidateWideTabCache() {
    _cachedWideTabChildren = null;
  }

  @override
  void dispose() {
    _tabController.removeListener(_handleTabChanged);
    _tabController.dispose();
    _selectedTabNotifier.dispose();
    _spinController.dispose();
    super.dispose();
  }

  // ───────────────────────── Logic (unchanged) ─────────────────────────

  Future<void> _loadDashboardData() async {
    _invalidateWideTabCache();
    setState(() => _isLoading = true);
    _spinController.repeat();

    List<AppUser> teachers = [];
    String? teacherError;
    List<AppUser> students = [];
    String? studentError;
    List<TestBackup> backups = [];
    int studentCount = 0;
    int testCount = 0;
    int attemptCount = 0;
    double avgScore = 0.0;
    Map<String, dynamic> perfAnalytics = {};

    // 1. Load Teachers
    try {
      teachers = await _supabase.getAllTeachers();
      debugPrint('🔍 [ADMIN DASHBOARD] Loaded teachers: ${teachers.length}');
    } catch (e, stack) {
      teacherError = e.toString();
      debugPrint('❌ [ADMIN DASHBOARD] Error loading teachers: $e\n$stack');
    }

    // 2. Load Students
    try {
      students = await _supabase.getAllStudents();
      studentCount = students.length;
      debugPrint('🔍 [ADMIN DASHBOARD] Loaded students: ${students.length}');
    } catch (e, stack) {
      studentError = e.toString();
      debugPrint('❌ [ADMIN DASHBOARD] Error loading students: $e\n$stack');
    }

    // 3. Load Google Drive Backups
    try {
      backups = await _supabase.getTestBackups();
    } catch (e) {
      debugPrint('Error loading backups: $e');
    }

    // 4. Load Published Tests Count
    try {
      final testsRes = await _supabase.supabase
          .from('tests')
          .select('id')
          .eq('status', 'published');
      testCount = (testsRes as List).length;
    } catch (e) {
      debugPrint('Error loading tests count: $e');
    }

    // 5. Load Total Attempts, Real Average Percentage & Standard/Medium Breakdown
    try {
      perfAnalytics = await _supabase.getAdminPerformanceAnalytics(
        cachedStudents: students,
      );
      attemptCount = perfAnalytics['totalAttempts'] as int? ?? 0;
      avgScore = (perfAnalytics['averageScore'] as num?)?.toDouble() ?? 0.0;
    } catch (e) {
      debugPrint('Error loading performance analytics: $e');
    }

    if (mounted) {
      _spinController.stop();
      _spinController.reset();
      _invalidateWideTabCache();
      setState(() {
        _teachers = teachers;
        _teachersError = teacherError;
        _students = students;
        _studentsError = studentError;
        _backups = backups;
        _stats = {
          'totalStudents': studentCount,
          'activeTeachers': teachers.where((t) => t.isActive).length,
          'publishedTests': testCount,
          'totalAttempts': attemptCount,
          'averageScore': double.parse(avgScore.toStringAsFixed(1)),
          'performanceByGroup': perfAnalytics['performanceByGroup'] ?? [],
        };
        _isLoading = false;
      });
    }
  }

  void _navigateToAddTeacher() async {
    final created = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AdminCreateTeacherScreen()),
    );
    if (created == true) {
      _loadDashboardData();
    }
  }

  void _openPasswordVault() async {
    final selectedTab = await Navigator.push<int>(
      context,
      MaterialPageRoute(builder: (_) => const AdminPasswordVaultScreen()),
    );
    if (mounted && selectedTab != null) {
      _selectTab(selectedTab);
    }
  }

  void _openMaterials() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AdminMaterialsScreen()),
    );
  }

  void _openGeminiKeys() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AdminGeminiKeysScreen()),
    );
  }

  void _openInstitutions() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AdminInstitutionsScreen()),
    );
  }

  void _selectTab(int index) {
    if (_tabController.index == index) return;
    if (_isMobileViewport) {
      _tabController.animateTo(index);
    } else {
      _tabController.index = index;
    }
  }

  void _signOut() async {
    final nav = Navigator.of(context);
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AdminArcticThemeScope(
        child: AlertDialog(
          backgroundColor: AdminArcticPalette.cardSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: AdminArcticPalette.cardBorder),
          ),
          title: const Text(
            'Sign Out',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AdminArcticPalette.textPrimary,
            ),
          ),
          content: const Text(
            'Are you sure you want to log out of the admin panel?',
            style: TextStyle(
              fontSize: 14,
              color: AdminArcticPalette.textSecondary,
              height: 1.4,
            ),
          ),
          actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          actions: [
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AdminArcticPalette.error,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const Text('Log Out'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    if (confirm == true) {
      await _supabase.logout();
      if (mounted) {
        nav.pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (_) => false,
        );
      }
    }
  }

  // ───────────────────────── Responsive UI ─────────────────────────

  List<Widget> _buildTabChildren() {
    return [
      AdminAnalyticsTab(
        key: const PageStorageKey<String>('admin_analytics_tab'),
        stats: _stats,
        onRefresh: _loadDashboardData,
        onSelectTab: _selectTab,
      ),
      AdminTeachersTab(
        key: const PageStorageKey<String>('admin_teachers_tab'),
        teachers: _teachers,
        isLoading: _isLoading,
        errorMessage: _teachersError,
        onRefresh: _loadDashboardData,
        onAddTeacher: _navigateToAddTeacher,
      ),
      AdminStudentsTab(
        key: const PageStorageKey<String>('admin_students_tab'),
        students: _students,
        isLoading: _isLoading,
        errorMessage: _studentsError,
        onRefresh: _loadDashboardData,
      ),
    ];
  }

  List<Widget> get _wideTabChildren =>
      _cachedWideTabChildren ??= _buildTabChildren();

  Widget _buildSharedTabBarView({required bool enableSwipe}) {
    return TabBarView(
      key: _tabBarViewKey,
      controller: _tabController,
      physics: enableSwipe
          ? const BouncingScrollPhysics()
          : const NeverScrollableScrollPhysics(),
      children: _buildTabChildren(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AdminArcticThemeScope(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final isMobile = AdminBreakpoints.isMobile(width);
          _isMobileViewport = isMobile;
          final isDesktop = AdminBreakpoints.isDesktop(width);
          final effectiveCollapsed = _userCollapsedSidebar ?? !isDesktop;

          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: isMobile
                ? SystemUiOverlayStyle.light
                : SystemUiOverlayStyle.dark,
            child: Scaffold(
              backgroundColor: AdminArcticPalette.pageBackgroundTop,
              body: isMobile
                  ? _buildMobileBody()
                  : _buildWideBody(
                      isDesktop: isDesktop,
                      sidebarCollapsed: effectiveCollapsed,
                    ),
              floatingActionButton: isMobile
                  ? ValueListenableBuilder<int>(
                      valueListenable: _selectedTabNotifier,
                      builder: (context, selectedIndex, _) => AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        switchInCurve: Curves.easeOutBack,
                        transitionBuilder: (child, anim) => ScaleTransition(
                          scale: anim,
                          child: FadeTransition(opacity: anim, child: child),
                        ),
                        child: selectedIndex == 1
                            ? FloatingActionButton.extended(
                                key: const ValueKey('fab-add-teacher'),
                                onPressed: _navigateToAddTeacher,
                                icon: const Icon(AppIcons.personAdd),
                                label: const Text('Add Teacher'),
                                backgroundColor: AdminArcticPalette.oceanBlue,
                                foregroundColor: Colors.white,
                              )
                            : const SizedBox.shrink(key: ValueKey('fab-none')),
                      ),
                    )
                  : null,
            ),
          );
        },
      ),
    );
  }

  Widget _buildMobileBody() {
    return Column(
      children: [
        AdminArcticHeader(
          isLoading: _isLoading,
          spinController: _spinController,
          onRefresh: _loadDashboardData,
          onSignOut: _signOut,
          onAddTeacher: _navigateToAddTeacher,
          onOpenPasswordVault: _openPasswordVault,
          onOpenGeminiKeys: _openGeminiKeys,
          onOpenInstitutions: _openInstitutions,
        ),
        Expanded(
          child: AdminArcticBackground(
            child: Column(
              children: [
                AdminSegmentedTabBar(controller: _tabController),
                Expanded(child: _buildSharedTabBarView(enableSwipe: true)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWideBody({
    required bool isDesktop,
    required bool sidebarCollapsed,
  }) {
    final tabChildren = _wideTabChildren;
    return Row(
      children: [
        ValueListenableBuilder<int>(
          valueListenable: _selectedTabNotifier,
          builder: (context, selectedIndex, _) {
            return AdminDesktopSidebar(
              selectedTabIndex: selectedIndex,
              collapsed: sidebarCollapsed,
              onSelectTab: _selectTab,
              onOpenPasswordVault: _openPasswordVault,
              onOpenMaterials: _openMaterials,
              onOpenGeminiKeys: _openGeminiKeys,
              onOpenInstitutions: _openInstitutions,
            );
          },
        ),
        Expanded(
          child: AdminArcticBackground(
            constrainContent: false,
            showHeaderWaves: true,
            child: Column(
              children: [
                AdminDesktopHeader(
                  isSidebarCollapsed: sidebarCollapsed,
                  isLoading: _isLoading,
                  spinController: _spinController,
                  horizontalPadding: isDesktop
                      ? AdminArcticPalette.screenPaddingDesktop
                      : AdminArcticPalette.screenPaddingMobile,
                  onToggleSidebar: () {
                    setState(() {
                      _userCollapsedSidebar = !sidebarCollapsed;
                    });
                  },
                  onAddTeacher: _navigateToAddTeacher,
                  onRefresh: _loadDashboardData,
                  onSignOut: _signOut,
                ),
                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: AdminBreakpoints.desktopContentMax,
                      ),
                      child: ValueListenableBuilder<int>(
                        valueListenable: _selectedTabNotifier,
                        builder: (context, selectedIndex, _) {
                          return _WideTabHost(
                            selectedIndex: selectedIndex,
                            tabChildren: tabChildren,
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Lazily mounts wide/web tabs on first visit and keeps each isolated inside
/// a [RepaintBoundary] so switching tabs is instantaneous with no slide lag.
class _WideTabHost extends StatefulWidget {
  const _WideTabHost({
    required this.selectedIndex,
    required this.tabChildren,
  });

  final int selectedIndex;
  final List<Widget> tabChildren;

  @override
  State<_WideTabHost> createState() => _WideTabHostState();
}

class _WideTabHostState extends State<_WideTabHost> {
  late List<bool> _activated;

  @override
  void initState() {
    super.initState();
    _activated = List<bool>.generate(
      widget.tabChildren.length,
      (i) => i == widget.selectedIndex,
    );
  }

  @override
  void didUpdateWidget(_WideTabHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.tabChildren.length != _activated.length) {
      _activated = List<bool>.generate(
        widget.tabChildren.length,
        (i) =>
            (i < _activated.length && _activated[i]) ||
            i == widget.selectedIndex,
      );
    } else if (widget.selectedIndex >= 0 &&
        widget.selectedIndex < _activated.length) {
      _activated[widget.selectedIndex] = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    return IndexedStack(
      index: widget.selectedIndex,
      children: [
        for (int i = 0; i < widget.tabChildren.length; i++)
          RepaintBoundary(
            child: _activated[i]
                ? widget.tabChildren[i]
                : const SizedBox.shrink(),
          ),
      ],
    );
  }
}
