import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mcq_test_app/core/providers/api_key_provider.dart';
import 'package:mcq_test_app/core/services/supabase_service.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/core/widgets/test_schedule_dialog.dart';
import 'package:mcq_test_app/features/auth/screens/login_screen.dart';
import 'package:mcq_test_app/features/chat/screens/chat_screen.dart';
import 'package:mcq_test_app/features/student/widgets/student_dashboard_components.dart';
import 'package:mcq_test_app/features/teacher/screens/create_test_screen.dart';
import 'package:mcq_test_app/features/teacher/screens/teacher_materials_screen.dart';
import 'package:mcq_test_app/features/teacher/screens/teacher_messages_screen.dart';
import 'package:mcq_test_app/features/teacher/screens/teacher_profile_screen.dart';
import 'package:mcq_test_app/features/teacher/screens/teacher_results_screen.dart';
import 'package:mcq_test_app/features/teacher/screens/teacher_students_screen.dart';
import 'package:mcq_test_app/features/teacher/screens/teacher_tests_screen.dart';
import 'package:mcq_test_app/features/teacher/theme/teacher_arctic_palette.dart';
import 'package:mcq_test_app/features/teacher/widgets/broadcast_message_modal.dart';
import 'package:mcq_test_app/features/teacher/widgets/teacher_arctic_components.dart';
import 'package:mcq_test_app/models/api_key.dart';
import 'package:mcq_test_app/models/app_user.dart';
import 'package:mcq_test_app/models/chat_conversation.dart';
import 'package:mcq_test_app/models/teacher_assignment.dart';
import 'package:mcq_test_app/models/test_backup.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Teacher Home Workspace in the unified Arctic Ice design system.
///
/// - On Desktop/Tablet Web (`>= 600px`), renders inside [TeacherWebShell] with
///   persistent dark navy top bar & left navigation sidebar supporting seamless
///   in-shell module switching (`Dashboard`, `Published`, `Drafts`, `Archived`,
///   `Students`, `Analytics`, `Study Materials`, `Messages`, `Profile`).
/// - On Mobile (`< 600px`), renders a dedicated scrollable Arctic Ice home
///   dashboard with compact AppBar, Welcome card, 3-metric overview row, AI Key
///   selector, Quick Actions, Student Messages preview, and Drive Backups card.
class TeacherDashboard extends ConsumerStatefulWidget {
  final AppUser? user;
  final bool skipInitialLoad;
  final List<TeacherAssignment>? initialAssignments;
  final List<TestBackup>? initialBackups;
  final List<ChatConversation>? initialConversations;
  final TeacherWebDestination initialDestination;

  const TeacherDashboard({
    super.key,
    this.user,
    this.skipInitialLoad = false,
    this.initialAssignments,
    this.initialBackups,
    this.initialConversations,
    this.initialDestination = TeacherWebDestination.dashboard,
  });

  @override
  ConsumerState<TeacherDashboard> createState() => _TeacherDashboardState();
}

class _TeacherDashboardState extends ConsumerState<TeacherDashboard> {
  List<TeacherAssignment> _assignments = [];
  List<TestBackup> _backups = [];
  List<ChatConversation> _conversations = [];
  bool _isLoadingScope = true;
  bool _isLoadingConversations = true;
  int _unreadCount = 0;
  String _teacherName = 'Teacher';
  RealtimeChannel? _realtimeSubscription;

  late TeacherWebDestination _activeDestination;
  String _backupFilter = 'all';
  String _backupQuery = '';
  final TextEditingController _backupSearchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _activeDestination = widget.initialDestination;

    if (widget.user?.name != null && widget.user!.name!.trim().isNotEmpty) {
      _teacherName = widget.user!.name!.trim();
    } else if (!widget.skipInitialLoad) {
      final curUser = SupabaseService().currentUser;
      _teacherName =
          curUser?.userMetadata?['name']?.toString() ??
          curUser?.email?.split('@').first ??
          'Teacher';
    }

    if (widget.skipInitialLoad) {
      _assignments = widget.initialAssignments ?? const [];
      _backups = widget.initialBackups ?? const [];
      _conversations = widget.initialConversations ?? const [];
      _unreadCount = _conversations.fold(0, (sum, c) => sum + c.unreadCount);
      _isLoadingScope = false;
      _isLoadingConversations = false;
    } else {
      _loadTeacherData();
      _setupRealtime();
    }
  }

  @override
  void dispose() {
    _realtimeSubscription?.unsubscribe();
    _backupSearchCtrl.dispose();
    super.dispose();
  }

  void _setupRealtime() {
    _realtimeSubscription?.unsubscribe();
    _realtimeSubscription = SupabaseService().subscribeToUserConversations(
      onUpdate: () {
        if (!mounted) return;
        SupabaseService()
            .getUserConversations()
            .then((list) {
              if (mounted) {
                setState(() {
                  _conversations = list;
                  _unreadCount = list.fold(0, (sum, c) => sum + c.unreadCount);
                });
              }
            })
            .catchError((_) {});
      },
    );
  }

  Future<void> _loadTeacherData() async {
    if (widget.skipInitialLoad) return;
    final user = SupabaseService().currentUser;
    if (user != null) {
      try {
        final profile = await SupabaseService().getUserProfile(user.id);
        final assignments = await SupabaseService().getTeacherAssignments(
          user.id,
        );
        final backups = await SupabaseService().getTestBackups();
        final convs = await SupabaseService().getUserConversations();

        if (mounted) {
          setState(() {
            if (profile?.name != null && profile!.name!.trim().isNotEmpty) {
              _teacherName = profile.name!.trim();
            }
            _assignments = assignments;
            _backups = backups;
            _conversations = convs;
            _unreadCount = convs.fold(0, (sum, c) => sum + c.unreadCount);
            _isLoadingScope = false;
            _isLoadingConversations = false;
          });
        }
      } catch (_) {
        if (mounted) {
          setState(() {
            _isLoadingScope = false;
            _isLoadingConversations = false;
          });
        }
      }
    } else {
      if (mounted) {
        setState(() {
          _isLoadingScope = false;
          _isLoadingConversations = false;
        });
      }
    }
  }

  Future<void> _confirmAndLogout() async {
    final confirmed = await TeacherConfirmDialog.show(
      context,
      icon: AppIcons.logout,
      title: 'Log Out',
      message: 'Are you sure you want to log out of your faculty session?',
      confirmLabel: 'Log Out',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    await _logout();
  }

  Future<void> _logout() async {
    await SupabaseService().logout();
    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Navigation helpers
  // ---------------------------------------------------------------------------
  bool get _isShellLayout =>
      MediaQuery.sizeOf(context).width >= TeacherArcticPalette.mobileMaxWidth;

  void _selectOrPushDestination(TeacherWebDestination destination) {
    if (destination == TeacherWebDestination.createTest) {
      _openCreateTest();
      return;
    }
    if (_isShellLayout) {
      setState(() => _activeDestination = destination);
      return;
    }
    switch (destination) {
      case TeacherWebDestination.dashboard:
        break;
      case TeacherWebDestination.createTest:
        _openCreateTest();
        break;
      case TeacherWebDestination.publishedTests:
        _openTests('published');
        break;
      case TeacherWebDestination.draftTests:
        _openTests('draft');
        break;
      case TeacherWebDestination.archivedTests:
        _showBackupStatusModal(context);
        break;
      case TeacherWebDestination.students:
        _openStudents();
        break;
      case TeacherWebDestination.analytics:
        _openResults();
        break;
      case TeacherWebDestination.materials:
        _openMaterials();
        break;
      case TeacherWebDestination.messages:
        _openMessages();
        break;
      case TeacherWebDestination.profile:
        _openProfile();
        break;
    }
  }

  void _openMessages() {
    if (_isShellLayout) {
      setState(() => _activeDestination = TeacherWebDestination.messages);
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const TeacherMessagesScreen()),
    ).then((_) => _loadTeacherData());
  }

  void _openProfile() {
    if (_isShellLayout) {
      setState(() => _activeDestination = TeacherWebDestination.profile);
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TeacherProfileScreen(initialUser: widget.user),
      ),
    ).then((_) => _loadTeacherData());
  }

  void _openCreateTest() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CreateTestScreen()),
    ).then((_) => _loadTeacherData());
  }

  void _openStudents() {
    if (_isShellLayout) {
      setState(() => _activeDestination = TeacherWebDestination.students);
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const TeacherStudentsScreen()),
    );
  }

  void _openTests(String status) {
    if (_isShellLayout) {
      setState(() {
        _activeDestination = status == 'draft'
            ? TeacherWebDestination.draftTests
            : TeacherWebDestination.publishedTests;
      });
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => TeacherTestsScreen(status: status)),
    );
  }

  void _openResults() {
    if (_isShellLayout) {
      setState(() => _activeDestination = TeacherWebDestination.analytics);
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const TeacherResultsScreen()),
    );
  }

  void _openMaterials() {
    if (_isShellLayout) {
      setState(() => _activeDestination = TeacherWebDestination.materials);
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const TeacherMaterialsScreen()),
    );
  }

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  String get _initials {
    final parts = _teacherName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'T';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  int get _subjectCount => _assignments.map((a) => a.subject).toSet().length;

  int get _classCount =>
      _assignments.map((a) => '${a.standard}-${a.division}').toSet().length;

  int get _completedBackupCount =>
      _backups.where((b) => b.status == 'completed').length;

  int get _failedBackupCount =>
      _backups.where((b) => b.status == 'failed').length;

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    final apiKeysAsync = ref.watch(apiKeysProvider);
    final selectedKey = ref.watch(selectedApiKeyProvider);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile =
            constraints.maxWidth < TeacherArcticPalette.mobileMaxWidth;

        if (isMobile) {
          return _buildMobileScaffold(apiKeysAsync, selectedKey);
        }

        final scopeSubtitle = _isLoadingScope
            ? 'Loading classes...'
            : '$_subjectCount Subjects • $_classCount Classes';

        return TeacherWebShell(
          teacherName: _teacherName,
          teacherInitials: _initials,
          subtitle: scopeSubtitle,
          activeDestination: _activeDestination,
          unreadMessagesCount: _unreadCount,
          onSelectDestination: _selectOrPushDestination,
          onLogout: _confirmAndLogout,
          child: _buildDesktopDestinationBody(
            constraints.maxWidth,
            apiKeysAsync,
            selectedKey,
          ),
        );
      },
    );
  }

  Widget _buildDesktopDestinationBody(
    double width,
    AsyncValue<List<ApiKey>> apiKeysAsync,
    ApiKey? selectedKey,
  ) {
    switch (_activeDestination) {
      case TeacherWebDestination.dashboard:
        return _buildDesktopDashboardContent(width, apiKeysAsync, selectedKey);
      case TeacherWebDestination.publishedTests:
        return const TeacherTestsScreen(status: 'published');
      case TeacherWebDestination.draftTests:
        return const TeacherTestsScreen(status: 'draft');
      case TeacherWebDestination.archivedTests:
        return _buildArchivedBackupsWorkspace();
      case TeacherWebDestination.students:
        return const TeacherStudentsScreen();
      case TeacherWebDestination.analytics:
        return const TeacherResultsScreen();
      case TeacherWebDestination.materials:
        return const TeacherMaterialsScreen();
      case TeacherWebDestination.messages:
        return const TeacherMessagesScreen();
      case TeacherWebDestination.profile:
        return TeacherProfileScreen(initialUser: widget.user);
      case TeacherWebDestination.createTest:
        return _buildDesktopDashboardContent(width, apiKeysAsync, selectedKey);
    }
  }

  // ---------------------------------------------------------------------------
  // Desktop / Tablet Dashboard Overview
  // ---------------------------------------------------------------------------
  Widget _buildDesktopDashboardContent(
    double shellWidth,
    AsyncValue<List<ApiKey>> apiKeysAsync,
    ApiKey? selectedKey,
  ) {
    final isWideDesktop = shellWidth >= TeacherArcticPalette.desktopMinWidth;

    return RefreshIndicator(
      color: TeacherArcticPalette.primaryTeal,
      onRefresh: _loadTeacherData,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: TeacherArcticPalette.s32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildDesktopPageBar(),
            const SizedBox(height: TeacherArcticPalette.s16),
            _buildWelcomeBanner(isCompact: !isWideDesktop),
            const SizedBox(height: TeacherArcticPalette.s16),
            _buildStatsRow(compactMobile: false),
            const SizedBox(height: TeacherArcticPalette.s20),
            if (isWideDesktop)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 6,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildQuickActionsSection(crossAxisCount: 2),
                        const SizedBox(height: TeacherArcticPalette.s16),
                        _buildDriveBackupCard(context),
                      ],
                    ),
                  ),
                  const SizedBox(width: TeacherArcticPalette.s20),
                  Expanded(
                    flex: 4,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildApiKeySelector(apiKeysAsync, selectedKey),
                        const SizedBox(height: TeacherArcticPalette.s16),
                        _buildStudentMessagesSection(),
                      ],
                    ),
                  ),
                ],
              )
            else ...[
              _buildApiKeySelector(apiKeysAsync, selectedKey),
              const SizedBox(height: TeacherArcticPalette.s16),
              _buildQuickActionsSection(crossAxisCount: 2),
              const SizedBox(height: TeacherArcticPalette.s16),
              _buildStudentMessagesSection(),
              const SizedBox(height: TeacherArcticPalette.s16),
              _buildDriveBackupCard(context),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDesktopPageBar() {
    return Row(
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Teacher Overview',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: TeacherArcticPalette.primaryText,
                  letterSpacing: -0.3,
                  fontFamilyFallback: TeacherArcticPalette.fontFallback,
                ),
              ),
              SizedBox(height: 2),
              Text(
                'Create tests, coordinate student communication, and track Drive archives.',
                style: TextStyle(
                  fontSize: 13,
                  color: TeacherArcticPalette.secondaryText,
                  fontFamilyFallback: TeacherArcticPalette.fontFallback,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: TeacherArcticPalette.s12),
        OutlinedButton.icon(
          onPressed: _loadTeacherData,
          style: OutlinedButton.styleFrom(
            foregroundColor: TeacherArcticPalette.primaryBlue,
            backgroundColor: TeacherArcticPalette.cardBackground,
            side: const BorderSide(color: TeacherArcticPalette.cardBorder),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(11),
            ),
          ),
          icon: const Icon(AppIcons.refresh, size: 17),
          label: const Text(
            'Refresh',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
          ),
        ),
        const SizedBox(width: TeacherArcticPalette.s8),
        ElevatedButton.icon(
          onPressed: _openCreateTest,
          style: ElevatedButton.styleFrom(
            backgroundColor: TeacherArcticPalette.primaryTeal,
            foregroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(11),
            ),
          ),
          icon: const Icon(AppIcons.addCircle, size: 18),
          label: const Text(
            'Create Test',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Mobile Dashboard Scaffold (< 600px)
  // ---------------------------------------------------------------------------
  Widget _buildMobileScaffold(
    AsyncValue<List<ApiKey>> apiKeysAsync,
    ApiKey? selectedKey,
  ) {
    return Scaffold(
      backgroundColor: TeacherArcticPalette.pageBackground,
      body: StudentArcticBackground(
        child: Column(
          children: [
            _buildMobileAppBar(),
            Expanded(
              child: RefreshIndicator(
                color: TeacherArcticPalette.primaryTeal,
                onRefresh: _loadTeacherData,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildWelcomeBanner(isCompact: true),
                      const SizedBox(height: TeacherArcticPalette.s16),
                      _buildStatsRow(compactMobile: true),
                      const SizedBox(height: TeacherArcticPalette.s16),
                      _buildApiKeySelector(apiKeysAsync, selectedKey),
                      const SizedBox(height: TeacherArcticPalette.s16),
                      _buildQuickActionsSection(crossAxisCount: 2),
                      const SizedBox(height: TeacherArcticPalette.s16),
                      _buildStudentMessagesSection(),
                      const SizedBox(height: TeacherArcticPalette.s16),
                      _buildDriveBackupCard(context),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMobileAppBar() {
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
            color: TeacherArcticPalette.primaryNavy.withValues(alpha: 0.18),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 12, 12),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: TeacherArcticPalette.primaryTeal,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.2),
                  ),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  AppIcons.school,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'MCQ Pro',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                      ),
                    ),
                    Text(
                      _unreadCount > 0
                          ? '$_unreadCount unread message${_unreadCount > 1 ? "s" : ""}'
                          : 'Teacher Console',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: TeacherArcticPalette.lightCyan,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              _mobileHeaderChatButton(),
              const SizedBox(width: 6),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: _openProfile,
                  borderRadius: BorderRadius.circular(999),
                  child: CircleAvatar(
                    radius: 17,
                    backgroundColor: TeacherArcticPalette.lightCyan,
                    child: Text(
                      _initials,
                      style: const TextStyle(
                        color: TeacherArcticPalette.primaryNavy,
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ),
              ),
              IconButton(
                onPressed: _confirmAndLogout,
                tooltip: 'Log Out',
                icon: const Icon(
                  AppIcons.logout,
                  color: TeacherArcticPalette.lightCyan,
                  size: 20,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _mobileHeaderChatButton() {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        IconButton(
          onPressed: _openMessages,
          tooltip: 'Student Messages',
          icon: const Icon(AppIcons.chat, color: Colors.white, size: 21),
        ),
        if (_unreadCount > 0)
          Positioned(
            right: 6,
            top: 6,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
              decoration: BoxDecoration(
                color: TeacherArcticPalette.errorRed,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: TeacherArcticPalette.primaryNavy,
                  width: 1.2,
                ),
              ),
              child: Text(
                _unreadCount > 9 ? '9+' : '$_unreadCount',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Welcome Banner (Dark Navy-to-Teal Arctic Ice Card)
  // ---------------------------------------------------------------------------
  Widget _buildWelcomeBanner({required bool isCompact}) {
    return Container(
      padding: EdgeInsets.all(isCompact ? 18 : 22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            TeacherArcticPalette.primaryNavy,
            TeacherArcticPalette.primaryBlue,
            TeacherArcticPalette.primaryTeal,
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: TeacherArcticPalette.primaryNavy.withValues(alpha: 0.2),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -28,
            top: -32,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.06),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.22),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      AppIcons.autoAwesome,
                      size: 13,
                      color: TeacherArcticPalette.lightCyan,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        '$_greeting • Faculty Workspace',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _teacherName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: isCompact ? 21 : 24,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                            fontFamilyFallback:
                                TeacherArcticPalette.fontFallback,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Manage AI test generation, class assignments, and student progress.',
                          style: TextStyle(
                            color: TeacherArcticPalette.lightCyan.withValues(
                              alpha: 0.92,
                            ),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!isCompact) ...[
                    const SizedBox(width: 14),
                    Material(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        onTap: _openProfile,
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          width: 48,
                          height: 48,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.28),
                            ),
                          ),
                          child: Text(
                            _initials,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _bannerPill(
                    icon: AppIcons.menuBook,
                    label: '$_subjectCount Subjects',
                    onTap: _openProfile,
                  ),
                  _bannerPill(
                    icon: AppIcons.school,
                    label: '$_classCount Classes',
                    onTap: _openStudents,
                  ),
                  _bannerPill(
                    icon: AppIcons.cloudDone,
                    label: '$_completedBackupCount Backups',
                    onTap: () => _isShellLayout
                        ? _selectOrPushDestination(
                            TeacherWebDestination.archivedTests,
                          )
                        : _showBackupStatusModal(context),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _bannerPill({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: Colors.white.withValues(alpha: 0.24)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 13.5, color: TeacherArcticPalette.lightCyan),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Overview Stats Row (Subjects, Classes, Archived)
  // ---------------------------------------------------------------------------
  Widget _buildStatsRow({required bool compactMobile}) {
    final subjectValue = _isLoadingScope ? '–' : '$_subjectCount';
    final classValue = _isLoadingScope ? '–' : '$_classCount';
    final archivedValue = _isLoadingScope ? '–' : '$_completedBackupCount';

    if (compactMobile) {
      return Row(
        children: [
          Expanded(
            child: _mobileStatTile(
              icon: AppIcons.menuBook,
              value: subjectValue,
              label: 'Subjects',
              accentColor: TeacherArcticPalette.primaryTeal,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _mobileStatTile(
              icon: AppIcons.school,
              value: classValue,
              label: 'Classes',
              accentColor: TeacherArcticPalette.primaryBlue,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _mobileStatTile(
              icon: AppIcons.cloudDone,
              value: archivedValue,
              label: 'Archived',
              accentColor: _failedBackupCount > 0
                  ? TeacherArcticPalette.warningAmber
                  : TeacherArcticPalette.successGreen,
            ),
          ),
        ],
      );
    }

    return Row(
      children: [
        Expanded(
          child: TeacherStatCard(
            icon: AppIcons.menuBook,
            value: subjectValue,
            label: 'Subjects',
            accentColor: TeacherArcticPalette.primaryTeal,
          ),
        ),
        const SizedBox(width: TeacherArcticPalette.s12),
        Expanded(
          child: TeacherStatCard(
            icon: AppIcons.school,
            value: classValue,
            label: 'Classes',
            accentColor: TeacherArcticPalette.primaryBlue,
          ),
        ),
        const SizedBox(width: TeacherArcticPalette.s12),
        Expanded(
          child: TeacherStatCard(
            icon: AppIcons.cloudDone,
            value: archivedValue,
            label: 'Archived',
            accentColor: _failedBackupCount > 0
                ? TeacherArcticPalette.warningAmber
                : TeacherArcticPalette.successGreen,
          ),
        ),
      ],
    );
  }

  Widget _mobileStatTile({
    required IconData icon,
    required String value,
    required String label,
    required Color accentColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 11),
      decoration: BoxDecoration(
        color: TeacherArcticPalette.cardBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: TeacherArcticPalette.cardBorder),
        boxShadow: TeacherArcticPalette.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.11),
                  borderRadius: BorderRadius.circular(8),
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 15, color: accentColor),
              ),
              const Spacer(),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: TeacherArcticPalette.primaryText,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: TeacherArcticPalette.secondaryText,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // AI Configuration Selector (Strictly hides raw API secret keys)
  // ---------------------------------------------------------------------------
  Widget _buildApiKeySelector(
    AsyncValue<List<ApiKey>> apiKeysAsync,
    ApiKey? selectedKey,
  ) {
    return apiKeysAsync.when(
      data: (keys) {
        if (selectedKey == null && keys.isNotEmpty) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            final defaultKey = kIsWeb
                ? keys.firstWhere(
                    (k) => !k.key.trim().startsWith('sk-'),
                    orElse: () => keys.first,
                  )
                : keys.first;
            ref.read(selectedApiKeyProvider.notifier).state = defaultKey;
          });
        }

        final activeKey = selectedKey != null && keys.contains(selectedKey)
            ? selectedKey
            : (keys.isNotEmpty ? keys.first : null);

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: TeacherArcticPalette.cardBackground,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: TeacherArcticPalette.cardBorder),
            boxShadow: TeacherArcticPalette.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: TeacherArcticPalette.lightCyan,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: TeacherArcticPalette.cardBorder,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      AppIcons.vpnKey,
                      size: 18,
                      color: TeacherArcticPalette.primaryTeal,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'AI Configuration',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: TeacherArcticPalette.primaryText,
                          ),
                        ),
                        Text(
                          'Active Gemini credential for MCQ synthesis',
                          style: TextStyle(
                            fontSize: 12,
                            color: TeacherArcticPalette.secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (keys.isNotEmpty)
                    const TeacherStatusBadge(
                      label: 'Ready',
                      foreground: TeacherArcticPalette.successGreen,
                      background: TeacherArcticPalette.successBg,
                      borderColor: TeacherArcticPalette.successBorder,
                    ),
                ],
              ),
              const SizedBox(height: 12),
              if (keys.isEmpty)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: TeacherArcticPalette.errorBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: TeacherArcticPalette.errorBorder),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        size: 18,
                        color: TeacherArcticPalette.errorRed,
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'No AI keys available. Contact Admin to provision an AI key.',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: TeacherArcticPalette.errorRed,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else
                DropdownButtonFormField<ApiKey>(
                  key: ValueKey(activeKey?.id ?? 'none'),
                  initialValue: activeKey,
                  isExpanded: true,
                  icon: const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: TeacherArcticPalette.primaryBlue,
                  ),
                  decoration: TeacherArcticPalette.inputDecoration(
                    hintText: 'Select AI Provider Key',
                    labelText: 'AI Provider',
                    prefixIcon: AppIcons.autoAwesome,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 11,
                    ),
                  ),
                  items: keys
                      .map(
                        (k) => DropdownMenuItem<ApiKey>(
                          value: k,
                          child: Text(
                            k.name.isNotEmpty ? k.name : 'Authorized AI Key',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: TeacherArcticPalette.primaryText,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val != null) {
                      ref.read(selectedApiKeyProvider.notifier).state = val;
                    }
                  },
                ),
            ],
          ),
        );
      },
      loading: () => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: TeacherArcticPalette.cardBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: TeacherArcticPalette.cardBorder),
        ),
        child: const Row(
          children: [
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: TeacherArcticPalette.primaryTeal,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Loading AI configuration...',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: TeacherArcticPalette.secondaryText,
                ),
              ),
            ),
          ],
        ),
      ),
      error: (err, st) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: TeacherArcticPalette.errorBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: TeacherArcticPalette.errorBorder),
        ),
        child: const Text(
          'Unable to load AI configuration keys.',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: TeacherArcticPalette.errorRed,
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Quick Actions
  // ---------------------------------------------------------------------------
  Widget _buildQuickActionsSection({required int crossAxisCount}) {
    final actions = <_QuickActionItem>[
      _QuickActionItem(
        icon: AppIcons.groups,
        title: 'My Students',
        subtitle: 'Requests & roster',
        accent: TeacherArcticPalette.primaryBlue,
        onTap: _openStudents,
      ),
      _QuickActionItem(
        icon: AppIcons.assignmentDone,
        title: 'Published Tests',
        subtitle: 'Live & scheduled exams',
        accent: TeacherArcticPalette.primaryTeal,
        onTap: () => _openTests('published'),
      ),
      _QuickActionItem(
        icon: AppIcons.editNote,
        title: 'Draft Tests',
        subtitle: 'Continue test editing',
        accent: TeacherArcticPalette.secondaryBlue,
        onTap: () => _openTests('draft'),
      ),
      _QuickActionItem(
        icon: AppIcons.analytics,
        title: 'Analytics',
        subtitle: 'Student scores & PDFs',
        accent: TeacherArcticPalette.successGreen,
        onTap: _openResults,
      ),
      _QuickActionItem(
        icon: AppIcons.autoStories,
        title: 'Study Materials',
        subtitle: 'PDFs, videos & links',
        accent: TeacherArcticPalette.primaryTeal,
        onTap: _openMaterials,
      ),
      _QuickActionItem(
        icon: AppIcons.cloudDone,
        title: 'Archived Backups',
        subtitle: 'Drive test archives',
        accent: TeacherArcticPalette.primaryNavy,
        onTap: () =>
            _selectOrPushDestination(TeacherWebDestination.archivedTests),
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const TeacherSectionHeader(
          title: 'Quick Actions',
          subtitle: 'Manage tests, students, results, and materials',
        ),
        const SizedBox(height: TeacherArcticPalette.s12),
        _buildHeroCreateTestCard(),
        const SizedBox(height: TeacherArcticPalette.s12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: actions.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            mainAxisExtent: 108,
          ),
          itemBuilder: (context, index) => _buildActionTile(actions[index]),
        ),
      ],
    );
  }

  Widget _buildHeroCreateTestCard() {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: _openCreateTest,
        borderRadius: BorderRadius.circular(16),
        mouseCursor: SystemMouseCursors.click,
        child: Ink(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: TeacherArcticPalette.cardBackground,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: TeacherArcticPalette.primaryTeal.withValues(alpha: 0.35),
              width: 1.2,
            ),
            boxShadow: TeacherArcticPalette.cardShadow,
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      TeacherArcticPalette.primaryNavy,
                      TeacherArcticPalette.primaryTeal,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(13),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  AppIcons.autoAwesome,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Create New AI Test',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: TeacherArcticPalette.primaryText,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Synthesize Board, GUJCET, NEET, or JEE MCQs from Topic or PDF',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: TeacherArcticPalette.secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: TeacherArcticPalette.lightCyan,
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  AppIcons.arrowForward,
                  size: 16,
                  color: TeacherArcticPalette.primaryTeal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionTile(_QuickActionItem item) {
    return Material(
      color: TeacherArcticPalette.cardBackground,
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        onTap: item.onTap,
        borderRadius: BorderRadius.circular(15),
        mouseCursor: SystemMouseCursors.click,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: TeacherArcticPalette.cardBorder),
            boxShadow: TeacherArcticPalette.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: item.accent.withValues(alpha: 0.11),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: Icon(item.icon, size: 18, color: item.accent),
                  ),
                  const Spacer(),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: TeacherArcticPalette.secondaryText,
                  ),
                ],
              ),
              const Spacer(),
              Text(
                item.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: TeacherArcticPalette.primaryText,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                item.subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: TeacherArcticPalette.secondaryText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Student Messages Preview + Broadcast
  // ---------------------------------------------------------------------------
  Widget _buildStudentMessagesSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: TeacherArcticPalette.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: TeacherArcticPalette.cardBorder),
        boxShadow: TeacherArcticPalette.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 6,
            runSpacing: 6,
            children: [
              const Text(
                'Student Messages',
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  color: TeacherArcticPalette.primaryText,
                ),
              ),
              if (_unreadCount > 0)
                TeacherStatusBadge(
                  label: '$_unreadCount Unread',
                  foreground: TeacherArcticPalette.primaryTeal,
                  background: TeacherArcticPalette.lightCyan,
                ),
              TextButton.icon(
                onPressed: () => BroadcastMessageModal.show(context),
                style: TextButton.styleFrom(
                  foregroundColor: TeacherArcticPalette.primaryTeal,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  visualDensity: VisualDensity.compact,
                ),
                icon: const Icon(AppIcons.campaign, size: 15),
                label: const Text(
                  'Broadcast',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
              TextButton(
                onPressed: _openMessages,
                style: TextButton.styleFrom(
                  foregroundColor: TeacherArcticPalette.primaryBlue,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  visualDensity: VisualDensity.compact,
                ),
                child: const Text(
                  'Open',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (_isLoadingConversations)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: TeacherArcticPalette.primaryTeal,
                ),
              ),
            )
          else if (_conversations.isEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: TeacherArcticPalette.softSurface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: TeacherArcticPalette.cardBorder),
              ),
              child: Column(
                children: [
                  const Icon(
                    AppIcons.chatOutline,
                    size: 28,
                    color: TeacherArcticPalette.primaryTeal,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'No student conversations yet',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: TeacherArcticPalette.primaryText,
                    ),
                  ),
                  const SizedBox(height: 3),
                  const Text(
                    'Start a chat or broadcast an announcement to your class.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: TeacherArcticPalette.secondaryText,
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _openMessages,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: TeacherArcticPalette.primaryBlue,
                      side: const BorderSide(
                        color: TeacherArcticPalette.cardBorder,
                      ),
                    ),
                    icon: const Icon(AppIcons.chat, size: 15),
                    label: const Text('Open Class Chat'),
                  ),
                ],
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _conversations.take(3).length,
              separatorBuilder: (context, index) =>
                  const Divider(height: 14, color: TeacherArcticPalette.rowDivider),
              itemBuilder: (context, index) =>
                  _buildConversationTile(_conversations[index]),
            ),
        ],
      ),
    );
  }

  Widget _buildConversationTile(ChatConversation conv) {
    final hasUnread = conv.hasUnread;
    final currentUserId = widget.skipInitialLoad
        ? (widget.user?.id ?? '')
        : (SupabaseService().currentUser?.id ?? '');

    return InkWell(
      onTap: () {
        if (_isShellLayout) {
          _openMessages();
          return;
        }
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ChatScreen(
              conversationId: conv.id,
              teacherId: currentUserId,
              studentId: conv.studentId,
              otherUserName: conv.otherUserName,
              otherUserRole: 'student',
              otherUserSubtitle: conv.displaySubtitle,
              otherUserEmail: conv.otherUserEmail,
            ),
          ),
        ).then((_) => _loadTeacherData());
      },
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
        child: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: hasUnread
                  ? TeacherArcticPalette.primaryTeal
                  : TeacherArcticPalette.lightCyan,
              child: Text(
                conv.initials,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: hasUnread
                      ? Colors.white
                      : TeacherArcticPalette.primaryNavy,
                ),
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          conv.otherUserName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: TeacherArcticPalette.primaryText,
                          ),
                        ),
                      ),
                      if (conv.lastMessageAt != null)
                        Text(
                          conv.formattedLastMessageTime,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: TeacherArcticPalette.secondaryText,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    conv.displaySubtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: TeacherArcticPalette.primaryTeal,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          conv.cleanLastMessageText.isNotEmpty
                              ? conv.cleanLastMessageText
                              : 'Tap to message student',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: hasUnread
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: hasUnread
                                ? TeacherArcticPalette.primaryText
                                : TeacherArcticPalette.secondaryText,
                          ),
                        ),
                      ),
                      if (hasUnread) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: TeacherArcticPalette.primaryTeal,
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

  // ---------------------------------------------------------------------------
  // Drive Backup Status Card & Modal + Full-Page Archive Workspace
  // ---------------------------------------------------------------------------
  Widget _buildDriveBackupCard(BuildContext context) {
    final failedCount = _failedBackupCount;
    final completedCount = _completedBackupCount;
    final hasError = failedCount > 0;
    final accent = hasError
        ? TeacherArcticPalette.errorRed
        : TeacherArcticPalette.successGreen;

    return Material(
      color: TeacherArcticPalette.cardBackground,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: () => _showBackupStatusModal(context),
        borderRadius: BorderRadius.circular(16),
        mouseCursor: SystemMouseCursors.click,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: TeacherArcticPalette.cardBorder),
            boxShadow: TeacherArcticPalette.cardShadow,
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.11),
                  borderRadius: BorderRadius.circular(11),
                ),
                alignment: Alignment.center,
                child: Icon(
                  hasError ? AppIcons.cloudOff : AppIcons.cloudDone,
                  color: accent,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Google Drive Backup Status',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: TeacherArcticPalette.primaryText,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      hasError
                          ? '$failedCount failed backup(s) • Tap to review and retry'
                          : '$completedCount test PDFs synced cleanly to Drive',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: hasError
                            ? TeacherArcticPalette.errorRed
                            : TeacherArcticPalette.secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              TeacherStatusBadge(
                label: hasError ? 'Action' : 'Synced',
                foreground: accent,
                background: hasError
                    ? TeacherArcticPalette.errorBg
                    : TeacherArcticPalette.successBg,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildArchivedBackupsWorkspace() {
    final filtered = _backups.where((b) {
      if (_backupFilter == 'completed' && b.status != 'completed') return false;
      if (_backupFilter == 'failed' && b.status != 'failed') return false;
      if (_backupFilter == 'pending' &&
          b.status != 'pending' &&
          b.status != 'uploading') {
        return false;
      }
      if (_backupQuery.isNotEmpty) {
        final q = _backupQuery.toLowerCase();
        final nameMatch = (b.driveFileName ?? '').toLowerCase().contains(q);
        final codeMatch = (b.testCode ?? '').toLowerCase().contains(q);
        final idMatch = b.testId.toLowerCase().contains(q);
        if (!nameMatch && !codeMatch && !idMatch) return false;
      }
      return true;
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TeacherSectionHeader(
          title: 'Archived Tests & Drive Backups',
          subtitle:
              'Monitor automatic Google Drive synchronization and retry failed exports.',
          trailing: OutlinedButton.icon(
            onPressed: _loadTeacherData,
            style: OutlinedButton.styleFrom(
              foregroundColor: TeacherArcticPalette.primaryBlue,
              backgroundColor: TeacherArcticPalette.cardBackground,
              side: const BorderSide(color: TeacherArcticPalette.cardBorder),
            ),
            icon: const Icon(AppIcons.refresh, size: 17),
            label: const Text('Refresh'),
          ),
        ),
        const SizedBox(height: TeacherArcticPalette.s12),
        Row(
          children: [
            Expanded(
              child: TeacherStatCard(
                icon: AppIcons.collections,
                value: '${_backups.length}',
                label: 'Total Backups',
                accentColor: TeacherArcticPalette.primaryBlue,
                compact: true,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TeacherStatCard(
                icon: AppIcons.cloudDone,
                value: '$_completedBackupCount',
                label: 'Synced PDFs',
                accentColor: TeacherArcticPalette.successGreen,
                compact: true,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TeacherStatCard(
                icon: AppIcons.cloudOff,
                value: '$_failedBackupCount',
                label: 'Failed',
                accentColor: TeacherArcticPalette.errorRed,
                compact: true,
              ),
            ),
          ],
        ),
        const SizedBox(height: TeacherArcticPalette.s16),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: TeacherArcticPalette.cardBackground,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: TeacherArcticPalette.cardBorder),
          ),
          child: Wrap(
            spacing: 12,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 280,
                child: TextField(
                  controller: _backupSearchCtrl,
                  onChanged: (v) => setState(() => _backupQuery = v.trim()),
                  decoration: TeacherArcticPalette.inputDecoration(
                    hintText: 'Search backup file or test code...',
                    prefixIcon: AppIcons.search,
                  ),
                ),
              ),
              TeacherChoiceChip(
                label: 'All',
                selected: _backupFilter == 'all',
                onTap: () => setState(() => _backupFilter = 'all'),
              ),
              TeacherChoiceChip(
                label: 'Completed',
                selected: _backupFilter == 'completed',
                onTap: () => setState(() => _backupFilter = 'completed'),
                accentColor: TeacherArcticPalette.successGreen,
              ),
              TeacherChoiceChip(
                label: 'Pending',
                selected: _backupFilter == 'pending',
                onTap: () => setState(() => _backupFilter = 'pending'),
                accentColor: TeacherArcticPalette.warningAmber,
              ),
              TeacherChoiceChip(
                label: 'Failed',
                selected: _backupFilter == 'failed',
                onTap: () => setState(() => _backupFilter = 'failed'),
                accentColor: TeacherArcticPalette.errorRed,
              ),
            ],
          ),
        ),
        const SizedBox(height: TeacherArcticPalette.s16),
        Expanded(
          child: filtered.isEmpty
              ? const TeacherEmptyStatePanel(
                  icon: AppIcons.cloudDone,
                  title: 'No Backup Records Found',
                  message:
                      'Generated test PDFs will appear here once queued for Google Drive archiving.',
                )
              : ListView.separated(
                  padding: const EdgeInsets.only(bottom: 24),
                  itemCount: filtered.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 10),
                  itemBuilder: (context, index) => _buildBackupRecordTile(
                    filtered[index],
                    onRetried: _loadTeacherData,
                  ),
                ),
        ),
      ],
    );
  }

  void _showBackupStatusModal(BuildContext context) {
    showDialog<void>(
      context: context,
      barrierColor: TeacherArcticPalette.primaryNavy.withValues(alpha: 0.45),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 24,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 580, maxHeight: 560),
            child: Container(
              padding: const EdgeInsets.all(20),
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
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: TeacherArcticPalette.lightCyan,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          AppIcons.cloudDone,
                          color: TeacherArcticPalette.primaryTeal,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Google Drive Backup Logs',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: TeacherArcticPalette.primaryText,
                              ),
                            ),
                            Text(
                              'Review upload state or retry failed exports',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: TeacherArcticPalette.secondaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(
                          Icons.close_rounded,
                          color: TeacherArcticPalette.secondaryText,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (_backups.isEmpty)
                    const Expanded(
                      child: TeacherEmptyStatePanel(
                        icon: AppIcons.cloudDone,
                        title: 'No Backups Recorded',
                        message: 'Drive backups appear here after creating tests.',
                      ),
                    )
                  else
                    Expanded(
                      child: ListView.separated(
                        itemCount: _backups.length,
                        separatorBuilder: (context, index) => const SizedBox(height: 10),
                        itemBuilder: (context, index) => _buildBackupRecordTile(
                          _backups[index],
                          onRetried: () async {
                            await _loadTeacherData();
                            if (ctx.mounted) setModalState(() {});
                          },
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
  }

  Widget _buildBackupRecordTile(
    TestBackup b, {
    required Future<void> Function() onRetried,
  }) {
    final isFailed = b.status == 'failed';
    final isCompleted = b.status == 'completed';
    final accent = isCompleted
        ? TeacherArcticPalette.successGreen
        : (isFailed
              ? TeacherArcticPalette.errorRed
              : TeacherArcticPalette.warningAmber);
    final shortId = b.testId.length > 6 ? b.testId.substring(0, 6) : b.testId;
    final timestamp = b.completedAt ?? b.lastAttemptAt ?? b.createdAt;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: TeacherArcticPalette.cardBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: TeacherArcticPalette.cardBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.11),
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Icon(
              isCompleted
                  ? AppIcons.checkCircle
                  : (isFailed ? AppIcons.error : AppIcons.hourglass),
              size: 19,
              color: accent,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  b.driveFileName ?? 'Test Backup #$shortId',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: TeacherArcticPalette.primaryText,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    'Status: ${b.status.toUpperCase()}',
                    if (b.testCode != null && b.testCode!.isNotEmpty)
                      'Code: ${b.testCode}',
                    if (timestamp != null)
                      TestScheduleHelper.formatDateTime(timestamp),
                  ].join(' • '),
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: isFailed
                        ? TeacherArcticPalette.errorRed
                        : TeacherArcticPalette.secondaryText,
                  ),
                ),
                if (b.errorMessage != null && b.errorMessage!.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    b.errorMessage!,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: TeacherArcticPalette.errorRed,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (isFailed) ...[
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: () async {
                final success = await SupabaseService().retryBackup(
                  b.id,
                  'test',
                );
                if (mounted) {
                  showTeacherToast(
                    context,
                    success
                        ? 'Retry initiated'
                        : 'Retry failed. Please contact Admin.',
                    isSuccess: success,
                    isError: !success,
                  );
                }
                await onRetried();
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: TeacherArcticPalette.primaryTeal,
                side: const BorderSide(color: TeacherArcticPalette.cardBorder),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
              ),
              icon: const Icon(AppIcons.refresh, size: 15),
              label: const Text(
                'Retry',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _QuickActionItem {
  const _QuickActionItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color accent;
  final VoidCallback onTap;
}
