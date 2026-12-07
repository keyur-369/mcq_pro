import 'dart:ui' show FontFeature;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mcq_test_app/core/constants/app_colors.dart';
import 'package:mcq_test_app/core/providers/api_key_provider.dart';
import 'package:mcq_test_app/core/services/supabase_service.dart';
import 'package:mcq_test_app/core/widgets/animated_page.dart';
import 'package:mcq_test_app/core/widgets/app_gradient_background.dart';
import 'package:mcq_test_app/core/widgets/glass_card.dart';
import 'package:mcq_test_app/features/auth/screens/login_screen.dart';
import 'package:mcq_test_app/features/chat/screens/chat_screen.dart';
import 'package:mcq_test_app/features/teacher/screens/create_test_screen.dart';
import 'package:mcq_test_app/features/teacher/screens/teacher_materials_screen.dart';
import 'package:mcq_test_app/features/teacher/screens/teacher_messages_screen.dart';
import 'package:mcq_test_app/features/teacher/screens/teacher_profile_screen.dart';
import 'package:mcq_test_app/features/teacher/screens/teacher_results_screen.dart';
import 'package:mcq_test_app/features/teacher/screens/teacher_students_screen.dart';
import 'package:mcq_test_app/features/teacher/screens/teacher_tests_screen.dart';
import 'package:mcq_test_app/features/teacher/widgets/broadcast_message_modal.dart';
import 'package:mcq_test_app/models/api_key.dart';
import 'package:mcq_test_app/models/app_user.dart';
import 'package:mcq_test_app/models/chat_conversation.dart';
import 'package:mcq_test_app/models/teacher_assignment.dart';
import 'package:mcq_test_app/models/test_backup.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mcq_test_app/core/theme/app_text_styles.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/core/theme/app_tokens.dart';
import 'package:mcq_test_app/core/widgets/app_content_width.dart';

/// ---------------------------------------------------------------------------
/// Liquid glass primitive
/// Layers (bottom -> top):
///  1. soft tinted drop shadow
///  2. rim light (gradient border: bright top-left, faint bottom-right)
///  3. backdrop blur + translucent gradient fill
///  4. soft inner glow in the bottom-right corner
///  5. specular sheen along the top edge
/// ---------------------------------------------------------------------------
class TeacherDashboard extends ConsumerStatefulWidget {
  final AppUser? user;
  const TeacherDashboard({super.key, this.user});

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

  @override
  void initState() {
    super.initState();
    if (widget.user?.name != null && widget.user!.name!.trim().isNotEmpty) {
      _teacherName = widget.user!.name!.trim();
    } else {
      final curUser = SupabaseService().currentUser;
      _teacherName =
          curUser?.userMetadata?['name']?.toString() ??
          curUser?.email?.split('@').first ??
          'Teacher';
    }
    _loadTeacherData();
    _setupRealtime();
  }

  @override
  void dispose() {
    _realtimeSubscription?.unsubscribe();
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
  void _openMessages() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const TeacherMessagesScreen()),
    ).then((_) => _loadTeacherData());
  }

  void _openProfile() {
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
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const TeacherStudentsScreen()),
    );
  }

  void _openTests(String status) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => TeacherTestsScreen(status: status)),
    );
  }

  void _openResults() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const TeacherResultsScreen()),
    );
  }

  void _openMaterials() {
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

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    final apiKeysAsync = ref.watch(apiKeysProvider);
    final selectedKey = ref.watch(selectedApiKeyProvider);

    return Scaffold(
      body: AppGradientBackground(
        child: Stack(
          children: [
            SafeArea(
              child: Column(
                children: [
                  _buildHeader(),
                  Expanded(
                    child: AnimatedPage(
                      child: RefreshIndicator(
                        onRefresh: _loadTeacherData,
                        color: AppColors.primary,
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                          children: [
                            _buildWelcomeBanner(),
                            const SizedBox(height: 12),
                            _buildStatsRow(),
                            const SizedBox(height: 18),
                            _buildSectionHeader(
                              title: 'AI Configuration',
                              subtitle: selectedKey == null
                                  ? 'No active AI key selected'
                                  : 'Active key: ${selectedKey.name}',
                            ),
                            const SizedBox(height: 10),
                            _buildApiKeySelector(
                              context,
                              ref,
                              apiKeysAsync,
                              selectedKey,
                            ),
                            const SizedBox(height: 18),
                            _buildSectionHeader(
                              title: 'Quick Actions',
                              subtitle: 'Create, manage and analyze tests',
                            ),
                            const SizedBox(height: 12),
                            _buildQuickActions(),
                            const SizedBox(height: 18),
                            _buildSectionHeaderWithAction(
                              title: 'Student Messages',
                              subtitle: _unreadCount > 0
                                  ? '$_unreadCount unread student message${_unreadCount > 1 ? "s" : ""}'
                                  : 'Private student questions & inquiries',
                              secondaryActionText: 'Broadcast',
                              onSecondaryAction: () =>
                                  BroadcastMessageModal.show(context),
                              actionText: 'View All',
                              onAction: _openMessages,
                            ),
                            const SizedBox(height: 10),
                            _buildStudentMessagesSection(),
                            const SizedBox(height: 18),
                            _buildSectionHeader(
                              title: 'Cloud Backup',
                              subtitle: 'Google Drive archive of your tests',
                            ),
                            const SizedBox(height: 10),
                            _buildDriveBackupCard(context),
                          ],
                        ),
                      ),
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

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
      child: GlassCard(
        radius: 20,
        blur: 20,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Row(
          children: [
            // Avatar -> opens faculty profile
            GestureDetector(
              onTap: _openProfile,
              child: Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: AppColors.primaryGradient,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.8),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.35),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Text(
                  _initials,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'MCQ Pro',
                    style: TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.3,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 1),
                  const Text(
                    'Teacher Console',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            _headerChatButton(),
            const SizedBox(width: 6),
            _headerIconButton(
              icon: AppIcons.person,
              tooltip: 'Faculty Profile',
              color: AppColors.primary,
              onTap: _openProfile,
            ),
            const SizedBox(width: 6),
            _headerIconButton(
              icon: AppIcons.logout,
              tooltip: 'Logout',
              color: AppColors.textPrimary,
              onTap: _logout,
            ),
          ],
        ),
      ),
    );
  }

  Widget _headerChatButton() {
    return Tooltip(
      message: 'Student Messages',
      child: GlassCard(
        radius: 12,
        blur: 12,
        padding: const EdgeInsets.all(7),
        onTap: _openMessages,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            const Icon(AppIcons.chat, size: 18, color: AppColors.primary),
            if (_unreadCount > 0)
              Positioned(
                top: -4,
                right: -4,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 1.5,
                  ),
                  decoration: const BoxDecoration(
                    color: AppColors.secondary,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    _unreadCount > 9 ? '9+' : '$_unreadCount',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 8,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _headerIconButton({
    required IconData icon,
    required String tooltip,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: GlassCard(
        radius: 12,
        blur: 12,
        padding: const EdgeInsets.all(7),
        onTap: onTap,
        child: Icon(icon, size: 18, color: color),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Welcome banner
  // ---------------------------------------------------------------------------
  Widget _buildWelcomeBanner() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: AppColors.primaryGradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.32),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          children: [
            Positioned(right: -24, top: -24, child: _glassOrb(110, 0.28, 0.04)),
            Positioned(
              right: 32,
              bottom: -20,
              child: _glassOrb(70, 0.20, 0.02),
            ),
            Positioned(
              left: -18,
              bottom: -28,
              child: _glassOrb(80, 0.14, 0.02),
            ),
            Positioned(
              right: 16,
              top: 14,
              child: Icon(
                AppIcons.autoAwesome,
                color: Colors.white.withValues(alpha: 0.45),
                size: 36,
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: 50,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.white.withValues(alpha: 0.22),
                        Colors.white.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$_greeting,',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Padding(
                    padding: const EdgeInsets.only(right: 50),
                    child: Text(
                      _teacherName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Create and manage AI-powered MCQ tests',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _bannerPill(
                        icon: AppIcons.personOutline,
                        label: 'Faculty Profile',
                        onTap: _openProfile,
                      ),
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

  Widget _bannerPill({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool strong = false,
  }) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Material(
        color: Colors.white.withValues(alpha: strong ? 0.30 : 0.20),
        child: InkWell(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: Colors.white.withValues(alpha: strong ? 0.65 : 0.45),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 14, color: Colors.white),
                const SizedBox(width: 5),
                Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _glassOrb(double size, double a, double b) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: a),
            Colors.white.withValues(alpha: b),
          ],
        ),
        border: Border.all(color: Colors.white.withValues(alpha: 0.32)),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Stats row
  // ---------------------------------------------------------------------------
  Widget _buildStatsRow() {
    final subjects = _assignments.map((a) => a.subject).toSet().length;
    final classes = _assignments
        .map((a) => '${a.standard}-${a.division}')
        .toSet()
        .length;
    final archived = _backups.where((b) => b.status == 'completed').length;

    return Row(
      children: [
        Expanded(
          child: _statTile(
            _isLoadingScope ? '–' : '$subjects',
            'Subjects',
            AppColors.primary,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _statTile(
            _isLoadingScope ? '–' : '$classes',
            'Classes',
            AppColors.secondary,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _statTile(
            _isLoadingScope ? '–' : '$archived',
            'Archived',
            AppColors.success,
          ),
        ),
      ],
    );
  }

  /// A metric tile: the number, in its metric's colour, over a label.
  ///
  /// These were tinted glass panels with a 16px icon above an 18px number and
  /// a 10.5px label. At that size the icon was unreadable decoration and the
  /// label was below comfortable reading size, so the number — the only thing
  /// a teacher is scanning for — was the smallest-feeling element on the card.
  /// The colour still separates the three metrics; the icon was doing nothing
  /// the colour and label were not already doing.
  Widget _statTile(String value, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.lgAll,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: color,
              height: 1,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 5),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _iconBadge(IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white.withValues(alpha: 0.75)),
      ),
      child: Icon(icon, color: color, size: 16),
    );
  }

  // ---------------------------------------------------------------------------
  // Section header
  // ---------------------------------------------------------------------------
  Widget _buildSectionHeader({
    required String title,
    required String subtitle,
  }) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [AppColors.primary, AppColors.primaryLight],
            ),
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.30),
                blurRadius: 6,
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSectionHeaderWithAction({
    required String title,
    required String subtitle,
    required String actionText,
    required VoidCallback onAction,
    String? secondaryActionText,
    VoidCallback? onSecondaryAction,
  }) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [AppColors.primary, AppColors.primaryLight],
            ),
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.30),
                blurRadius: 6,
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        if (secondaryActionText != null && onSecondaryAction != null) ...[
          TextButton.icon(
            onPressed: onSecondaryAction,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            icon: const Icon(
              AppIcons.campaign,
              size: 14,
              color: AppColors.primary,
            ),
            label: Text(
              secondaryActionText,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(width: 4),
        ],
        TextButton(
          onPressed: onAction,
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Text(
            actionText,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStudentMessagesSection() {
    if (_isLoadingConversations) {
      return const GlassCard(
        radius: 18,
        padding: EdgeInsets.all(20),
        child: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    if (_conversations.isEmpty) {
      return GlassCard(
        radius: 18,
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                AppIcons.chatOutline,
                color: AppColors.primary,
                size: 22,
              ),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'No student messages yet',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Conversations with your authorized students will appear here.',
                    style: AppTextStyles.caption,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            TextButton(onPressed: _openMessages, child: const Text('Open')),
          ],
        ),
      );
    }

    return Column(
      children: [
        for (int i = 0; i < _conversations.take(3).length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          _buildConversationTile(_conversations[i]),
        ],
      ],
    );
  }

  Widget _buildConversationTile(ChatConversation conv) {
    final hasUnread = conv.hasUnread;
    final currentUserId = SupabaseService().currentUser?.id ?? '';

    return GlassCard(
      radius: 16,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      onTap: () {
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
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: AppColors.primarySoft,
            child: Text(
              conv.initials,
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w800,
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(width: 12),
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
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: hasUnread
                              ? FontWeight.w900
                              : FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    if (conv.lastMessageAt != null)
                      Text(
                        conv.formattedLastMessageTime,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: hasUnread
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: hasUnread
                              ? AppColors.primary
                              : AppColors.textMuted,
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
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.primaryDark,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        conv.lastMessageText ?? 'Tap to chat with student',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: hasUnread
                              ? AppColors.textPrimary
                              : AppColors.textSecondary,
                          fontWeight: hasUnread
                              ? FontWeight.w700
                              : FontWeight.w400,
                        ),
                      ),
                    ),
                    if (hasUnread)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(10),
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
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Quick actions: one wide hero tile + 2x2 grid
  // ---------------------------------------------------------------------------
  Widget _buildQuickActions() {
    return Column(
      children: [
        _buildWideActionCard(
          title: 'Create Test',
          subtitle: 'Generate MCQs with AI in minutes',
          icon: AppIcons.addCircle,
          gradient: [AppColors.primary, AppColors.primaryLight],
          onTap: _openCreateTest,
        ),
        const SizedBox(height: 10),
        // The height is pinned, not derived from the width.
        //
        // This was `childAspectRatio: 1.30`, so every tile was as tall as half
        // the window divided by 1.3 — about 140px on a phone, but over 320px
        // on a desktop window, with the Spacer below stretching to fill it.
        // That is where the dead gap between the icon and the label came from.
        AppFixedHeightGrid(
          tileHeight: 118,
          spacing: 10,
          children: [
            _buildDashboardCard(
              title: 'My Students',
              subtitle: 'Directory & Roster',
              icon: AppIcons.peopleAlt,
              gradient: AppColors.primaryGradient,
              onTap: _openStudents,
            ),
            _buildDashboardCard(
              title: 'Published',
              subtitle: 'Live Tests',
              icon: AppIcons.rocketLaunch,
              gradient: const [AppColors.success, AppColors.secondary],
              onTap: () => _openTests('published'),
            ),
            _buildDashboardCard(
              title: 'Drafts',
              subtitle: 'In Progress',
              icon: AppIcons.editDocument,
              gradient: const [AppColors.secondary, AppColors.accent],
              onTap: () => _openTests('draft'),
            ),
            _buildDashboardCard(
              title: 'Analytics',
              subtitle: 'Student Performance',
              icon: AppIcons.analytics,
              gradient: const [AppColors.accent, AppColors.primaryLight],
              onTap: _openResults,
            ),
          ],
        ),
        const SizedBox(height: 10),
        _buildWideActionCard(
          title: 'Study Materials & Links',
          subtitle: 'Share Drive notes & YouTube video lectures',
          icon: AppIcons.videoLibrary,
          gradient: const [AppColors.secondary, AppColors.success],
          onTap: _openMaterials,
        ),
      ],
    );
  }

  Widget _gradientIcon(IconData icon, List<Color> gradient, double pad) {
    return Container(
      padding: EdgeInsets.all(pad),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.55)),
        // No coloured glow: a brand-tinted shadow under every badge is the
        // look that dated the rest of the app, and it was removed everywhere
        // else. This one was still here.
      ),
      child: Icon(icon, color: Colors.white, size: pad > 8 ? 18 : 16),
    );
  }

  Widget _arrowChip() {
    return Container(
      padding: const EdgeInsets.all(4.5),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: 0.45),
        border: Border.all(color: Colors.white.withValues(alpha: 0.7)),
      ),
      child: const Icon(
        AppIcons.arrowOutward,
        size: 11,
        color: AppColors.textPrimary,
      ),
    );
  }

  Widget _buildWideActionCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required List<Color> gradient,
    required VoidCallback onTap,
  }) {
    return GlassCard(
      onTap: onTap,
      tint: gradient.first,
      radius: 16,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Row(
        children: [
          _gradientIcon(icon, gradient, 9),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    letterSpacing: -0.2,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _arrowChip(),
        ],
      ),
    );
  }

  Widget _buildDashboardCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required List<Color> gradient,
    required VoidCallback onTap,
  }) {
    return GlassCard(
      onTap: onTap,
      tint: gradient.first,
      radius: 16,
      padding: const EdgeInsets.all(11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _gradientIcon(icon, gradient, 7),
              const Spacer(),
              _arrowChip(),
            ],
          ),
          const Spacer(),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 15,
              letterSpacing: -0.2,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Drive backup
  // ---------------------------------------------------------------------------
  Widget _buildDriveBackupCard(BuildContext context) {
    final failedCount = _backups.where((b) => b.status == 'failed').length;
    final completedCount = _backups
        .where((b) => b.status == 'completed')
        .length;
    final statusColor = failedCount > 0 ? AppColors.error : AppColors.success;

    return GlassCard(
      radius: 16,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      tint: failedCount > 0 ? AppColors.error : null,
      onTap: () => _showBackupStatusModal(context),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: statusColor.withValues(alpha: 0.3)),
            ),
            child: Icon(AppIcons.cloudSync, color: statusColor, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Google Drive Backup Status',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  failedCount > 0
                      ? '$failedCount failed backup(s) • Tap to review and retry'
                      : '$completedCount tests safely archived in Google Drive',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: failedCount > 0
                        ? AppColors.error
                        : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          const Icon(
            AppIcons.forwardChevron,
            size: 12,
            color: AppColors.textMuted,
          ),
        ],
      ),
    );
  }

  void _showBackupStatusModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      elevation: 0,
      isScrollControlled: true,
      builder: (ctx) {
        return ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.white.withValues(alpha: 0.74),
                  Colors.white.withValues(alpha: 0.50),
                ],
              ),
              border: Border(
                top: BorderSide(
                  color: Colors.white.withValues(alpha: 0.85),
                  width: 1.2,
                ),
              ),
            ),
            child: StatefulBuilder(
              builder: (ctx, setModalState) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppColors.textMuted.withValues(alpha: 0.5),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          const Icon(
                            AppIcons.addToDrive,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 10),
                          const Text(
                            'Drive Backup Archive',
                            style: AppTextStyles.screenTitle,
                          ),
                          const Spacer(),
                          IconButton(
                            onPressed: () => Navigator.pop(ctx),
                            icon: const Icon(AppIcons.close),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'All published tests and answer keys are archived in Google Drive under 7-day retention rules.',
                        style: AppTextStyles.caption,
                      ),
                      const SizedBox(height: 16),
                      if (_backups.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 24),
                          child: Center(
                            child: Text(
                              'No backup records found yet',
                              style: TextStyle(color: AppColors.textMuted),
                            ),
                          ),
                        )
                      else
                        Flexible(
                          child: ListView.separated(
                            shrinkWrap: true,
                            itemCount: _backups.length,
                            separatorBuilder: (_, __) => Divider(
                              height: 1,
                              color: Colors.white.withValues(alpha: 0.7),
                            ),
                            itemBuilder: (ctx, i) {
                              final b = _backups[i];
                              final isFailed = b.status == 'failed';
                              final isCompleted = b.status == 'completed';

                              return ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: Icon(
                                  isCompleted
                                      ? AppIcons.checkCircle
                                      : (isFailed
                                            ? AppIcons.error
                                            : AppIcons.hourglass),
                                  color: isCompleted
                                      ? AppColors.success
                                      : (isFailed
                                            ? AppColors.error
                                            : AppColors.secondary),
                                ),
                                title: Text(
                                  b.driveFileName ??
                                      'Test Backup #${b.testId.substring(0, 6)}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                subtitle: Text(
                                  'Status: ${b.status.toUpperCase()} ${b.errorMessage != null ? "• ${b.errorMessage}" : ""}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: isFailed
                                        ? AppColors.error
                                        : AppColors.textSecondary,
                                  ),
                                ),
                                trailing: isFailed
                                    ? TextButton.icon(
                                        onPressed: () async {
                                          final success =
                                              await SupabaseService()
                                                  .retryBackup(b.id, 'test');
                                          if (ctx.mounted) {
                                            ScaffoldMessenger.of(
                                              ctx,
                                            ).showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  success
                                                      ? 'Retry initiated'
                                                      : 'Retry failed. Please contact Admin.',
                                                ),
                                                backgroundColor: success
                                                    ? AppColors.success
                                                    : AppColors.error,
                                              ),
                                            );
                                            await _loadTeacherData();
                                            setModalState(() {});
                                          }
                                        },
                                        icon: const Icon(
                                          AppIcons.refresh,
                                          size: 14,
                                        ),
                                        label: const Text(
                                          'Retry',
                                          style: TextStyle(fontSize: 12),
                                        ),
                                      )
                                    : null,
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // AI key selector
  // ---------------------------------------------------------------------------
  Widget _buildApiKeySelector(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<List<ApiKey>> apiKeysAsync,
    ApiKey? selectedKey,
  ) {
    return apiKeysAsync.when(
      data: (keys) {
        if (selectedKey == null && keys.isNotEmpty) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            final defaultKey = kIsWeb
                ? keys.firstWhere(
                    (k) => !k.key.trim().startsWith('sk-'),
                    orElse: () => keys.first,
                  )
                : keys.first;
            ref.read(selectedApiKeyProvider.notifier).state = defaultKey;
          });
        }

        return GlassCard(
          radius: 16,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              _iconBadge(AppIcons.vpnKey, AppColors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: keys.isEmpty
                    ? const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'AI Provider',
                            style: TextStyle(
                              fontSize: 10.5,
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          SizedBox(height: 1),
                          Text(
                            'No keys configured by admin',
                            style: TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      )
                    : DropdownButtonHideUnderline(
                        child: DropdownButton<ApiKey>(
                          value:
                              (selectedKey != null &&
                                  keys.contains(selectedKey))
                              ? selectedKey
                              : keys.first,
                          isExpanded: true,
                          itemHeight: null,
                          borderRadius: BorderRadius.circular(16),
                          dropdownColor: Colors.white.withValues(alpha: 0.95),
                          icon: const Icon(AppIcons.arrowDropDown, size: 20),
                          items: keys.map((key) {
                            return DropdownMenuItem<ApiKey>(
                              value: key,
                              child: Text(
                                key.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              ref.read(selectedApiKeyProvider.notifier).state =
                                  val;
                            }
                          },
                        ),
                      ),
              ),
            ],
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, s) => const SizedBox.shrink(),
    );
  }
}
