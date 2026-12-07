import 'dart:async';
import 'dart:ui' show FontFeature;
import 'package:flutter/material.dart';
import 'package:mcq_test_app/core/constants/app_colors.dart';
import 'package:mcq_test_app/core/services/supabase_service.dart';
import 'package:mcq_test_app/core/widgets/app_gradient_background.dart';
import 'package:mcq_test_app/core/widgets/app_empty_state.dart';
import 'package:mcq_test_app/core/widgets/glass_card.dart';
import 'package:mcq_test_app/core/widgets/test_schedule_dialog.dart';
import 'package:mcq_test_app/features/auth/screens/login_screen.dart';
import 'package:mcq_test_app/features/chat/screens/chat_screen.dart';
import 'package:mcq_test_app/features/student/screens/history_screen.dart';
import 'package:mcq_test_app/features/student/screens/student_materials_screen.dart';
import 'package:mcq_test_app/features/student/screens/result_screen.dart';
import 'package:mcq_test_app/features/student/screens/student_chat_list_screen.dart';
import 'package:mcq_test_app/features/student/screens/test_taking_screen.dart';
import 'package:mcq_test_app/features/student/widgets/test_instructions_dialog.dart';
import 'package:mcq_test_app/features/student/student_progress_summary.dart';
import 'package:mcq_test_app/models/app_user.dart';
import 'package:mcq_test_app/models/assigned_teacher.dart';
import 'package:mcq_test_app/models/chat_conversation.dart';
import 'package:mcq_test_app/models/test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mcq_test_app/core/theme/app_text_styles.dart';
import 'package:mcq_test_app/core/theme/app_tokens.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';

/// Reusable liquid-glass surface (blur + translucent gradient + bright rim).
class StudentDashboard extends StatefulWidget {
  final AppUser? user;
  const StudentDashboard({super.key, this.user});

  @override
  State<StudentDashboard> createState() => _StudentDashboardState();
}

class _StudentDashboardState extends State<StudentDashboard> {
  final TextEditingController _testIdController = TextEditingController();
  final SupabaseService _supabase = SupabaseService();

  AppUser? _user;
  List<Map<String, dynamic>> _recentAttempts = [];
  bool _isHistoryLoading = true;
  bool _isJoiningById = false;
  String? _errorMessage;

  List<AssignedTeacher> _assignedTeachers = [];
  List<ChatConversation> _chatConversations = [];
  bool _isChatLoading = true;
  int _unreadChatCount = 0;
  RealtimeChannel? _chatRealtime;
  RealtimeChannel? _sessionRealtime;
  RealtimeChannel? _testsRealtime;
  Timer? _scheduleCheckTimer;
  List<Test> _upcomingTests = [];
  final Set<String> _knownUpcomingIds = {};
  bool _initialUpcomingLoaded = false;
  bool _forcedLogoutHandled = false;

  @override
  void initState() {
    super.initState();
    // 1. Immediately hydrate student profile synchronously so UI renders on frame 1
    _user = widget.user;
    final currentAuth = _supabase.currentUser;
    if (_user == null && currentAuth != null) {
      _user = _supabase.getFallbackUserProfileFromAuth(currentAuth);
    }
    // 2. Fetch recent history and chat in background
    _loadDashboardData();
    _setupChatRealtime();
    _setupSessionRealtime();
    _setupTestsRealtime();
    _startScheduleTimer();
  }

  @override
  void dispose() {
    _chatRealtime?.unsubscribe();
    _sessionRealtime?.unsubscribe();
    _testsRealtime?.unsubscribe();
    _scheduleCheckTimer?.cancel();
    _testIdController.dispose();
    super.dispose();
  }

  void _setupSessionRealtime() {
    final uid = _supabase.currentUser?.id ?? _user?.id;
    if (uid == null || uid.isEmpty) return;
    _sessionRealtime?.unsubscribe();
    _sessionRealtime = _supabase.subscribeToUserSession(
      uid,
      onTokenChanged: (remoteToken) {
        final localToken = _supabase.currentSessionToken;
        if (localToken != null &&
            remoteToken != null &&
            remoteToken.isNotEmpty &&
            remoteToken != localToken) {
          _handleForcedLogout();
        }
      },
    );
  }

  void _setupTestsRealtime() {
    _testsRealtime?.unsubscribe();
    final channel = _supabase.supabase.channel('student_upcoming_tests');
    channel
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'tests',
          callback: (_) {
            if (mounted) _refreshUpcomingTests(notifyNew: true);
          },
        )
        .subscribe();
    _testsRealtime = channel;
  }

  void _startScheduleTimer() {
    _scheduleCheckTimer?.cancel();
    _scheduleCheckTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (!mounted || _upcomingTests.isEmpty) return;
      final nowLive = _upcomingTests
          .where((t) => !t.isScheduledInFuture)
          .toList();
      if (nowLive.isNotEmpty) {
        final first = nowLive.first;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '🔔 Scheduled test "${first.subject}: ${first.topic}" is now LIVE!',
            ),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 5),
          ),
        );
        _refreshUpcomingTests(notifyNew: false);
      } else {
        setState(() {}); // refresh countdown text
      }
    });
  }

  Future<void> _refreshUpcomingTests({bool notifyNew = false}) async {
    final p = _user ?? widget.user;
    if (p == null) return;
    try {
      final available = await _supabase.getAvailableTests(
        studentClass: p.studentClass ?? '11',
        division: p.division ?? 'A',
        medium: p.medium ?? 'English',
        studentGroup: p.studentGroup,
      );
      final upcoming =
          available.where((t) => t.isScheduledInFuture).toList()
            ..sort((a, b) => a.scheduledAt!.compareTo(b.scheduledAt!));

      if (!mounted) return;
      if (notifyNew && _initialUpcomingLoaded) {
        final newlyScheduled = upcoming
            .where((t) => !_knownUpcomingIds.contains(t.id))
            .toList();
        if (newlyScheduled.isNotEmpty) {
          final t = newlyScheduled.first;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '📅 New test scheduled: ${t.subject} (${t.topic}) at ${TestScheduleHelper.formatDateTime(t.scheduledAt!)}',
              ),
              backgroundColor: AppColors.secondary,
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 5),
              action: SnackBarAction(
                label: 'View',
                textColor: Colors.white,
                onPressed: _showUpcomingTestsSheet,
              ),
            ),
          );
        }
      }
      _knownUpcomingIds
        ..clear()
        ..addAll(upcoming.map((t) => t.id));
      _initialUpcomingLoaded = true;
      setState(() => _upcomingTests = upcoming);
    } catch (_) {}
  }

  Future<void> _handleForcedLogout() async {
    if (_forcedLogoutHandled || !mounted) return;
    _forcedLogoutHandled = true;
    await _supabase.logout();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Logged out: your account was signed in on another device.',
        ),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: 5),
      ),
    );
  }

  void _setupChatRealtime() {
    _chatRealtime?.unsubscribe();
    _chatRealtime = _supabase.subscribeToUserConversations(
      onUpdate: () {
        if (!mounted) return;
        _supabase
            .getUserConversations()
            .then((conversations) {
              if (mounted) {
                setState(() {
                  _chatConversations = conversations;
                  _unreadChatCount = conversations.fold(
                    0,
                    (sum, c) => sum + c.unreadCount,
                  );
                });
              }
            })
            .catchError((_) {});
      },
    );
  }

  // ───────────────────────── LOGIC (unchanged) ─────────────────────────

  Future<void> _loadDashboardData({bool showLoading = true}) async {
    if (showLoading && mounted) {
      setState(() {
        _isHistoryLoading = true;
        _isChatLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final currentUser = _supabase.currentUser;
      if (currentUser == null) {
        if (mounted) {
          setState(() {
            _isHistoryLoading = false;
            _isChatLoading = false;
            _errorMessage = 'User session expired. Please log in again.';
          });
        }
        return;
      }

      // Single-device check: if another device logged in, force logout here
      final sessionOk = await _supabase.isCurrentSessionValid(currentUser.id);
      if (!sessionOk) {
        await _handleForcedLogout();
        return;
      }

      AppUser? profile = _user ?? widget.user;
      if (profile == null) {
        profile = await _supabase.getUserProfile(currentUser.id);
        profile ??= _supabase.getFallbackUserProfileFromAuth(currentUser);
      } else {
        _supabase
            .getUserProfile(currentUser.id)
            .then((p) {
              if (p != null && mounted) {
                setState(() => _user = p);
              }
            })
            .catchError((_) {});
      }

      _supabase.ensureStudentEnrollment(profile).catchError((_) {});

      final history = await _supabase.getStudentHistory();

      // Load upcoming scheduled tests for notification badge & banner
      List<Test> upcoming = [];
      try {
        final available = await _supabase.getAvailableTests(
          studentClass: profile.studentClass ?? '11',
          division: profile.division ?? 'A',
          medium: profile.medium ?? 'English',
          studentGroup: profile.studentGroup,
        );
        upcoming = available.where((t) => t.isScheduledInFuture).toList()
          ..sort((a, b) => a.scheduledAt!.compareTo(b.scheduledAt!));
        _knownUpcomingIds
          ..clear()
          ..addAll(upcoming.map((t) => t.id));
        _initialUpcomingLoaded = true;
      } catch (_) {}

      // Load assigned teachers and chat conversations
      List<AssignedTeacher> teachers = [];
      List<ChatConversation> conversations = [];
      try {
        final tRes = await _supabase.getAssignedTeachersForCurrentStudent();
        final cRes = await _supabase.getUserConversations();
        teachers = tRes;
        conversations = cRes;
      } catch (chatErr) {
        debugPrint('Error loading student chat data: $chatErr');
      }

      if (mounted) {
        setState(() {
          _user = profile;
          _recentAttempts = history;
          _upcomingTests = upcoming;
          _assignedTeachers = teachers;
          _chatConversations = conversations;
          _unreadChatCount = conversations.fold(
            0,
            (sum, c) => sum + c.unreadCount,
          );
          _isHistoryLoading = false;
          _isChatLoading = false;
          _errorMessage = null;
        });
      }
    } catch (e) {
      debugPrint('Error loading student dashboard: $e');
      if (mounted) {
        setState(() {
          _isHistoryLoading = false;
          _isChatLoading = false;
          _errorMessage = 'Could not load data: $e';
        });
      }
    }
  }

  Future<void> _joinTestById({
    required BuildContext context,
    required String studentClass,
    required String studentDivision,
  }) async {
    final enteredCode = _testIdController.text.trim();
    if (enteredCode.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please enter test code')));
      return;
    }

    setState(() => _isJoiningById = true);

    try {
      final test = await _supabase.getPublishedTestByCode(enteredCode);
      if (!mounted) return;

      if (test == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Invalid test code or test is not published'),
          ),
        );
        return;
      }

      final testDigit = RegExp(r'\d+').firstMatch(test.studentClass)?.group(0);
      final studentDigit = RegExp(r'\d+').firstMatch(studentClass)?.group(0);
      final isClassMatch = (testDigit != null && studentDigit != null)
          ? (testDigit == studentDigit)
          : (test.studentClass.trim().toLowerCase() ==
                studentClass.trim().toLowerCase());

      if (!isClassMatch) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'This test is for Std ${test.studentClass}, but you are in Std $studentClass',
            ),
          ),
        );
        return;
      }

      final testDiv = test.division?.trim().toUpperCase() ?? '';
      final studentDivClean = studentDivision.trim().toUpperCase();
      if (testDiv.isNotEmpty && testDiv != 'ALL' && testDiv != 'BOTH') {
        final allowedDivs = testDiv
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toSet();
        if (studentDivClean.isNotEmpty &&
            !allowedDivs.contains(studentDivClean)) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'This test is for Division $testDiv, but you are in Division $studentDivision',
              ),
            ),
          );
          return;
        }
      }

      if (test.isScheduledInFuture) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '⏳ This test is scheduled for ${test.scheduledAt!.toLocal().toString().substring(0, 16)}. You can start it then.',
            ),
            backgroundColor: AppColors.secondary,
          ),
        );
        return;
      }

      final alreadyAttempted = await _supabase.hasAttemptedTest(test.id);
      if (!mounted) return;
      if (alreadyAttempted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('You have already submitted this test.'),
          ),
        );
        return;
      }

      final shouldStart = await TestInstructionsDialog.show(context, test);
      if (!shouldStart || !mounted) return;

      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => TestTakingScreen(test: test)),
      );

      _testIdController.clear();
      if (mounted) {
        _loadDashboardData(showLoading: false);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to join test: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isJoiningById = false);
    }
  }

  Future<void> _logout() async {
    await _supabase.logout();
    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  Future<void> _confirmForgotPasswordReset() async {
    final email = _user?.email ?? _supabase.currentUser?.email ?? '';
    if (email.trim().isEmpty) return;

    bool isResetting = false;
    String? errorMsg;

    final didReset = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: const Row(
              children: [
                Icon(AppIcons.vpnKey, color: AppColors.primary, size: 22),
                SizedBox(width: 8),
                Text(
                  'Reset Password?',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your password for $email will be reset to 123456 and you will be redirected to the Login screen. Log in with 123456 to create your new password.',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
                if (errorMsg != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    errorMsg!,
                    style: const TextStyle(
                      color: AppColors.error,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: isResetting ? null : () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: isResetting
                    ? null
                    : () async {
                        setDialogState(() {
                          isResetting = true;
                          errorMsg = null;
                        });
                        try {
                          await _supabase.forgotStudentPassword(email);
                          if (ctx.mounted) Navigator.pop(ctx, true);
                        } catch (e) {
                          if (ctx.mounted) {
                            setDialogState(() {
                              isResetting = false;
                              errorMsg = e.toString();
                            });
                          }
                        }
                      },
                child: isResetting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Reset to 123456'),
              ),
            ],
          );
        },
      ),
    );

    if (didReset == true && mounted) {
      await _supabase.logout();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Password reset to 123456! Please log in with 123456 to create a new password.',
          ),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 5),
        ),
      );
    }
  }

  // ───────────────────────── UI ─────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AppGradientBackground(child: SafeArea(child: _buildBodyContent())),
    );
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  Widget _buildBodyContent() {
    final currentUser = _supabase.currentUser;
    final user = _user;

    String name = 'Student';
    final profileName = user?.name?.trim();
    if (profileName != null && profileName.isNotEmpty) {
      name = profileName;
    } else {
      final metaName = currentUser?.userMetadata?['name']?.toString().trim();
      if (metaName != null && metaName.isNotEmpty) {
        name = metaName;
      } else {
        final email = (user?.email ?? currentUser?.email ?? '').trim();
        if (email.contains('@')) {
          name = email.split('@').first;
        } else if (email.isNotEmpty) {
          name = email;
        }
      }
    }

    final userClass = user?.studentClass?.trim();
    final studentClass = (userClass != null && userClass.isNotEmpty)
        ? userClass
        : (currentUser?.userMetadata?['class']?.toString() ?? '11');

    final userDiv = user?.division?.trim();
    final studentDiv = (userDiv != null && userDiv.isNotEmpty)
        ? userDiv
        : (currentUser?.userMetadata?['division']?.toString() ?? 'A');

    final userMed = user?.medium?.trim();
    final studentMedium = (userMed != null && userMed.isNotEmpty)
        ? userMed
        : (currentUser?.userMetadata?['medium']?.toString() ?? 'English');

    final userRoll = user?.rollNo?.trim();
    final studentRoll = (userRoll != null && userRoll.isNotEmpty)
        ? userRoll
        : (currentUser?.userMetadata?['roll_no']?.toString() ?? 'Allocated');

    final userInst = user?.institution?.trim();
    final studentInst = (userInst != null && userInst.isNotEmpty)
        ? userInst
        : (currentUser?.userMetadata?['institution']?.toString() ??
              'Sharda Mandir');

    return RefreshIndicator(
      onRefresh: () => _loadDashboardData(showLoading: false),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        children: [
          _buildHeader(
            name,
            className: studentClass,
            division: studentDiv,
            medium: studentMedium,
            rollNo: studentRoll,
            institution: studentInst,
          ),
          const SizedBox(height: 16),

          if (_errorMessage != null) ...[
            _buildErrorBanner(),
            const SizedBox(height: 16),
          ],

          _buildProgressHero(),
          const SizedBox(height: 12),

          _buildStatsRow(),
          const SizedBox(height: 16),

          _buildJoinWithTestIdCard(
            context: context,
            studentClass: studentClass,
            studentDivision: studentDiv,
          ),
          const SizedBox(height: 14),

          _buildStudyMaterialsCard(
            context: context,
            studentClass: studentClass,
            studentDivision: studentDiv,
            studentMedium: studentMedium,
            studentGroup:
                (user?.studentGroup != null && user!.studentGroup!.isNotEmpty)
                ? user.studentGroup!
                : (currentUser?.userMetadata?['student_group']?.toString() ??
                      'all'),
            studentId: currentUser?.id,
            institution: studentInst,
          ),
          const SizedBox(height: 20),

          _buildChatWithTeacherSection(),
          const SizedBox(height: 22),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Recent Activity', style: AppTextStyles.sectionTitle),
              TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const HistoryScreen()),
                  );
                },
                child: const Text('View All'),
              ),
            ],
          ),
          const SizedBox(height: 6),

          if (_isHistoryLoading)
            _buildLoadingCard()
          else if (_recentAttempts.isEmpty)
            _buildEmptyCard()
          else
            Column(
              children: [
                for (int i = 0; i < _recentAttempts.take(5).length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  _buildAttemptCard(_recentAttempts[i]),
                ],
              ],
            ),
        ],
      ),
    );
  }

  // ── Header ──
  Widget _buildHeader(
    String name, {
    required String className,
    required String division,
    required String medium,
    required String rollNo,
    required String institution,
  }) {
    final cleanName = name.trim().isNotEmpty ? name.trim() : 'Student';
    final initial = cleanName[0].toUpperCase();
    final cleanClass = className.trim().isNotEmpty ? className.trim() : '11';
    final cleanDiv = division.trim().isNotEmpty ? division.trim() : 'A';
    final cleanMedium = medium.trim().isNotEmpty ? medium.trim() : 'English';
    final cleanRoll = rollNo.trim().isNotEmpty ? rollNo.trim() : 'Allocated';
    final cleanInst = institution.trim().isNotEmpty
        ? institution.trim()
        : 'Sharda Mandir';

    void showProfile() {
      showModalBottomSheet(
        context: context,
        backgroundColor: Colors.transparent,
        builder: (_) => Padding(
          padding: const EdgeInsets.all(16),
          child: GlassCard(
            radius: 26,
            blur: 24,
            padding: const EdgeInsets.fromLTRB(22, 20, 22, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _avatar(initial, 26),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        cleanName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                _profileRow(AppIcons.school, 'Institution', cleanInst),
                _profileRow(
                  AppIcons.classRoom,
                  'Class',
                  'Std $cleanClass-$cleanDiv',
                ),
                _profileRow(AppIcons.translate, 'Medium', cleanMedium),
                _profileRow(AppIcons.badge, 'Roll No', cleanRoll),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      _confirmForgotPasswordReset();
                    },
                    icon: const Icon(AppIcons.vpnKey, size: 18),
                    label: const Text(
                      'Forgot Password?',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.primary),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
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

    return Column(
      children: [
        // Top glass bar
        GlassCard(
          radius: 26,
          padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
          child: Row(
            children: [
              _avatar(initial, 22),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'MCQ Pro',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 1),
                    Text(
                      'Student Console',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              _topNotificationButton(),
              const SizedBox(width: 8),
              _topChatButton(),
              const SizedBox(width: 8),
              _topIconButton(AppIcons.person, showProfile),
              const SizedBox(width: 8),
              _topIconButton(AppIcons.logout, _logout),
            ],
          ),
        ),
        if (_upcomingTests.isNotEmpty) ...[
          const SizedBox(height: 12),
          _buildUpcomingNotificationBanner(_upcomingTests.first),
        ],
        const SizedBox(height: 16),

        // Hero card
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.primary.withValues(alpha: 0.85),
                AppColors.primary,
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.30),
                blurRadius: 24,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: Stack(
              children: [
                Positioned(
                  top: -40,
                  right: -34,
                  child: Container(
                    width: 150,
                    height: 150,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.10),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.18),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: -44,
                  right: 40,
                  child: Container(
                    width: 110,
                    height: 110,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.08),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.14),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 22,
                  right: 28,
                  child: Icon(
                    AppIcons.autoAwesome,
                    size: 42,
                    color: Colors.white.withValues(alpha: 0.55),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 28,
                              backgroundColor: Colors.white,
                              child: Text(
                                initial,
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontSize: 24,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${_greeting()} 👋',
                                    style: TextStyle(
                                      color: Colors.white.withValues(
                                        alpha: 0.85,
                                      ),
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    cleanName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 23,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  _heroChip(AppIcons.school, cleanInst),
                                  _heroChip(
                                    AppIcons.classRoom,
                                    'Std $cleanClass-$cleanDiv',
                                  ),
                                  _heroChip(AppIcons.translate, cleanMedium),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Column(
                                children: [
                                  const Text(
                                    'ROLL NO',
                                    style: TextStyle(
                                      fontSize: 8.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.8,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  Text(
                                    cleanRoll,
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w900,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _heroChip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.white),
          const SizedBox(width: 5),
          Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _avatar(String initial, double radius) {
    return Container(
      width: radius * 2,
      height: radius * 2,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary.withValues(alpha: 0.8), AppColors.primary],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.30),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: TextStyle(
          color: Colors.white,
          fontSize: radius * 0.9,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _topIconButton(IconData icon, VoidCallback onTap) {
    return GlassCard(
      radius: 16,
      blur: 12,
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: SizedBox(
        width: 44,
        height: 44,
        child: Icon(icon, color: AppColors.primary, size: 21),
      ),
    );
  }

  Widget _topNotificationButton() {
    return GlassCard(
      radius: 16,
      blur: 12,
      padding: EdgeInsets.zero,
      onTap: _showUpcomingTestsSheet,
      child: SizedBox(
        width: 44,
        height: 44,
        child: Stack(
          alignment: Alignment.center,
          children: [
            const Icon(AppIcons.campaign, color: AppColors.primary, size: 20),
            if (_upcomingTests.isNotEmpty)
              Positioned(
                top: 5,
                right: 5,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 2,
                  ),
                  decoration: const BoxDecoration(
                    color: AppColors.secondary,
                    shape: BoxShape.circle,
                  ),
                  constraints: const BoxConstraints(
                    minWidth: 17,
                    minHeight: 17,
                  ),
                  child: Center(
                    child: Text(
                      _upcomingTests.length > 9
                          ? '9+'
                          : '${_upcomingTests.length}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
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

  String _formatCountdown(DateTime target) {
    final diff = target.difference(DateTime.now());
    if (diff.isNegative) return 'Live now';
    if (diff.inDays >= 1) {
      final hrs = diff.inHours % 24;
      return hrs > 0
          ? 'Starts in ${diff.inDays}d ${hrs}h'
          : 'Starts in ${diff.inDays}d';
    }
    if (diff.inHours >= 1) {
      final mins = diff.inMinutes % 60;
      return mins > 0
          ? 'Starts in ${diff.inHours}h ${mins}m'
          : 'Starts in ${diff.inHours}h';
    }
    final mins = diff.inMinutes.clamp(1, 59);
    return 'Starts in $mins min${mins == 1 ? '' : 's'}';
  }

  Widget _buildUpcomingNotificationBanner(Test nextTest) {
    final title = (nextTest.title != null && nextTest.title!.isNotEmpty)
        ? '${nextTest.subject}: ${nextTest.title}'
        : '${nextTest.subject}: ${nextTest.topic}';
    final timeStr = nextTest.scheduledAt != null
        ? TestScheduleHelper.formatDateTime(nextTest.scheduledAt!)
        : '';
    final countdown = nextTest.scheduledAt != null
        ? _formatCountdown(nextTest.scheduledAt!)
        : '';

    return GlassCard(
      radius: 20,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onTap: _showUpcomingTestsSheet,
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.secondary.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              AppIcons.schedule,
              color: AppColors.secondary,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _upcomingTests.length > 1
                      ? 'Upcoming Scheduled Test (+${_upcomingTests.length - 1} more)'
                      : 'Upcoming Scheduled Test',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: AppColors.secondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (timeStr.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    '$countdown • $timeStr',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const Icon(
            AppIcons.forwardChevron,
            size: 16,
            color: AppColors.textSecondary,
          ),
        ],
      ),
    );
  }

  void _showUpcomingTestsSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Icon(AppIcons.campaign, color: AppColors.primary, size: 22),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Scheduled & Upcoming Tests',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    _refreshUpcomingTests(notifyNew: false);
                  },
                  icon: const Icon(AppIcons.refresh, size: 20),
                  tooltip: 'Refresh',
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_upcomingTests.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 28),
                child: Center(
                  child: Text(
                    'No upcoming scheduled tests right now.',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 14,
                    ),
                  ),
                ),
              )
            else
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(ctx).size.height * 0.55,
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: _upcomingTests.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final t = _upcomingTests[i];
                    final label = (t.title != null && t.title!.isNotEmpty)
                        ? '${t.subject}: ${t.title}'
                        : '${t.subject}: ${t.topic}';
                    final when = t.scheduledAt != null
                        ? TestScheduleHelper.formatDateTime(t.scheduledAt!)
                        : '';
                    final countdown = t.scheduledAt != null
                        ? _formatCountdown(t.scheduledAt!)
                        : '';

                    return Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: AppColors.secondary.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              AppIcons.schedule,
                              color: AppColors.secondary,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  label,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '$countdown • $when',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.secondary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${t.duration} mins${t.testCode != null ? " • Code: ${t.testCode}" : ""}',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _topChatButton() {
    return GlassCard(
      radius: 16,
      blur: 12,
      padding: EdgeInsets.zero,
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const StudentChatListScreen()),
        ).then((_) => _loadDashboardData(showLoading: false));
      },
      child: SizedBox(
        width: 44,
        height: 44,
        child: Stack(
          alignment: Alignment.center,
          children: [
            const Icon(AppIcons.chat, color: AppColors.primary, size: 20),
            if (_unreadChatCount > 0)
              Positioned(
                top: 5,
                right: 5,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 2,
                  ),
                  decoration: const BoxDecoration(
                    color: AppColors.secondary,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    _unreadChatCount > 9 ? '9+' : '$_unreadChatCount',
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

  Widget _buildChatWithTeacherSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    AppIcons.chat,
                    size: 16,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 8),
                const Text(
                  'Chat with Teacher',
                  style: AppTextStyles.sectionTitle,
                ),
                if (_unreadChatCount > 0) ...[
                  const SizedBox(width: 8),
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
                      '$_unreadChatCount new',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            TextButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const StudentChatListScreen(),
                  ),
                ).then((_) => _loadDashboardData(showLoading: false));
              },
              child: const Text('View All'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (_isChatLoading)
          _buildLoadingCard()
        else if (_assignedTeachers.isEmpty)
          GlassCard(
            radius: 18,
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    AppIcons.infoOutline,
                    color: AppColors.warning,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'No teachers are currently assigned to your account.',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          )
        else ...[
          // Horizontal list of assigned teachers
          SizedBox(
            height: 106,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _assignedTeachers.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final teacher = _assignedTeachers[index];
                return _buildTeacherBubble(teacher);
              },
            ),
          ),
          if (_chatConversations.isNotEmpty) ...[
            const SizedBox(height: 12),
            Column(
              children: [
                for (int i = 0; i < _chatConversations.take(3).length; i++) ...[
                  if (i > 0) const SizedBox(height: 8),
                  _buildDashboardConversationTile(_chatConversations[i]),
                ],
              ],
            ),
          ],
        ],
      ],
    );
  }

  Widget _buildTeacherBubble(AssignedTeacher teacher) {
    final currentUserId = _supabase.currentUser?.id ?? '';
    return GlassCard(
      radius: 18,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ChatScreen(
              teacherId: teacher.teacherId,
              studentId: currentUserId,
              otherUserName: teacher.name,
              otherUserRole: 'teacher',
              otherUserSubtitle: teacher.subjectsText,
              otherUserEmail: teacher.email,
            ),
          ),
        ).then((_) => _loadDashboardData(showLoading: false));
      },
      child: SizedBox(
        width: 108,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 19,
              backgroundColor: AppColors.primarySoft,
              child: Text(
                teacher.initials,
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              teacher.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              teacher.subjectsText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: AppColors.primaryDark,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDashboardConversationTile(ChatConversation conv) {
    final hasUnread = conv.hasUnread;
    return GlassCard(
      radius: 16,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ChatScreen(
              conversationId: conv.id,
              teacherId: conv.teacherId,
              studentId: conv.studentId,
              otherUserName: conv.otherUserName,
              otherUserRole: 'teacher',
              otherUserSubtitle: conv.displaySubtitle,
              otherUserEmail: conv.otherUserEmail,
            ),
          ),
        ).then((_) => _loadDashboardData(showLoading: false));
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
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        conv.lastMessageText ?? 'Tap to view conversation',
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

  Widget _profileRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Text(label, style: AppTextStyles.supporting),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Stats ──
  StudentProgressSummary get _progress =>
      StudentProgressSummary.fromAttempts(_recentAttempts);

  /// The one card that answers "how am I doing?".
  ///
  /// The design for this screen called for a percentage ring. There is no
  /// honest percentage available: nothing on an attempt or a Test says how
  /// many questions the paper had, so a ring would be drawn against an
  /// invented denominator. This shows the average instead, with a bar
  /// measuring it against the student's own best — two real numbers on the
  /// same scale — so the comparison means something.
  Widget _buildProgressHero() {
    final stats = _progress;
    final hasPapers = stats.hasPapers;
    final headline = stats.headline;
    final supporting = stats.supporting;

    return Container(
      padding: const EdgeInsets.all(AppSpace.lg),
      decoration: BoxDecoration(
        color: AppColors.secondary,
        borderRadius: AppRadius.lgAll,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (hasPapers) ...[
                Text(
                  '${stats.avg}',
                  style: const TextStyle(
                    fontSize: 44,
                    fontWeight: FontWeight.w800,
                    height: 0.95,
                    color: Colors.white,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (hasPapers)
                      const Padding(
                        padding: EdgeInsets.only(top: 2, bottom: 4),
                        child: Text(
                          'Average score',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.4,
                            color: Color(0xFFBFEADD),
                          ),
                        ),
                      ),
                    Text(
                      headline,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        height: 1.25,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (hasPapers && stats.best > 0) ...[
            const SizedBox(height: AppSpace.lg),
            // Average as a share of the student's own best.
            TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: stats.avgShareOfBest),
              duration: const Duration(milliseconds: 750),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) => ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.sm),
                child: LinearProgressIndicator(
                  value: value,
                  minHeight: 10,
                  backgroundColor: Colors.white.withValues(alpha: 0.22),
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppColors.accent,
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: AppSpace.md),
          Text(
            supporting,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              height: 1.45,
              color: Color(0xFFBFEADD),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRow() {
    final stats = _progress;
    final total = stats.papers;
    final best = stats.best;
    final avg = stats.avg;

    return Row(
      children: [
        Expanded(child: _statTile('$total', 'Papers')),
        const SizedBox(width: 10),
        Expanded(child: _statTile('$avg', 'Average')),
        const SizedBox(width: 10),
        Expanded(child: _statTile('$best', 'Best')),
      ],
    );
  }

  /// A number and its label, nothing else.
  ///
  /// These tiles used to lead with an icon above a smaller number. The icon
  /// was decoration — three different glyphs that each said "a statistic" —
  /// so dropping it lets the number carry the tile, which is what the reader
  /// came for.
  Widget _statTile(String value, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.lgAll,
      ),
      child: Column(
        children: [
          Text(
            _isHistoryLoading ? '–' : value,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              height: 1,
              color: AppColors.textPrimary,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 5),
          Text(
            label,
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

  Widget _buildStudyMaterialsCard({
    required BuildContext context,
    required String studentClass,
    required String studentDivision,
    required String studentMedium,
    required String studentGroup,
    String? studentId,
    String? institution,
  }) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => StudentMaterialsScreen(
                standard: studentClass,
                medium: studentMedium,
                division: studentDivision,
                studentGroup: studentGroup,
                studentId: studentId,
                institution: institution,
              ),
            ),
          );
        },
        borderRadius: BorderRadius.circular(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.secondary.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.secondary.withValues(alpha: 0.35),
                ),
              ),
              child: const Icon(
                AppIcons.videoLibrary,
                color: AppColors.secondary,
                size: 26,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Study Materials ',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.red.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              AppIcons.playCircleFill,
                              color: Colors.red,
                              size: 10,
                            ),
                            SizedBox(width: 2),
                            Text(
                              'Videos',
                              style: TextStyle(
                                color: Colors.red,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  // const Text(
                  //   'Drive notes, PDFs & YouTube lectures shared by teachers',
                  //   style: TextStyle(
                  //     fontSize: 12,
                  //     color: AppColors.textSecondary,
                  //   ),
                  // ),
                ],
              ),
            ),
            const Icon(
              AppIcons.forwardChevron,
              size: 16,
              color: AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }

  // ── Join card ──
  Widget _buildJoinWithTestIdCard({
    required BuildContext context,
    required String studentClass,
    required String studentDivision,
  }) {
    return GlassCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  AppIcons.vpnKey,
                  color: AppColors.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Join a Test', style: AppTextStyles.cardTitle),
                    SizedBox(height: 2),
                    Text(
                      'Enter the code shared by your teacher',
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _testIdController,
                  textCapitalization: TextCapitalization.none,
                  autocorrect: false,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.5,
                  ),
                  decoration: InputDecoration(
                    hintText: 'e.g. ab12cd',
                    hintStyle: const TextStyle(
                      fontWeight: FontWeight.normal,
                      letterSpacing: 0,
                      color: AppColors.textMuted,
                    ),
                    filled: true,
                    fillColor: Colors.white.withValues(alpha: 0.55),
                    prefixIcon: const Icon(
                      AppIcons.pin,
                      size: 20,
                      color: AppColors.textMuted,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: Colors.white.withValues(alpha: 0.8),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(
                        color: AppColors.primary,
                        width: 1.6,
                      ),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onSubmitted: (_) {
                    if (!_isJoiningById) {
                      _joinTestById(
                        context: context,
                        studentClass: studentClass,
                        studentDivision: studentDivision,
                      );
                    }
                  },
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 88,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(88, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _isJoiningById
                      ? null
                      : () => _joinTestById(
                          context: context,
                          studentClass: studentClass,
                          studentDivision: studentDivision,
                        ),
                  child: _isJoiningById
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Join',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── States ──
  Widget _buildErrorBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(AppIcons.infoOutline, color: AppColors.error, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _errorMessage ?? '',
              style: const TextStyle(
                color: AppColors.error,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(
              AppIcons.refresh,
              size: 18,
              color: AppColors.error,
            ),
            onPressed: () => _loadDashboardData(showLoading: true),
            tooltip: 'Retry',
            constraints: const BoxConstraints(),
            padding: EdgeInsets.zero,
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingCard() {
    // Shaped like the attempt rows that are about to arrive, so the list does
    // not jump when they load.
    return const AppListSkeleton(rows: 3, rowHeight: 72);
  }

  Widget _buildEmptyCard() {
    return const GlassCard(
      padding: EdgeInsets.zero,
      child: AppEmptyState(
        compact: true,
        icon: AppIcons.assignmentOutline,
        title: 'No tests attempted yet',
        message: 'Enter a test code from your teacher above to start.',
      ),
    );
  }

  Widget _buildAttemptCard(Map<String, dynamic> attempt) {
    Map<String, dynamic>? testData;
    final rawTests = attempt['tests'];
    if (rawTests is Map<String, dynamic>) {
      testData = rawTests;
    } else if (rawTests is List &&
        rawTests.isNotEmpty &&
        rawTests.first is Map<String, dynamic>) {
      testData = rawTests.first as Map<String, dynamic>;
    }

    final subject = (testData?['subject'] ?? 'Unknown').toString();
    final topic = (testData?['topic'] ?? 'Untitled').toString();
    final score = attempt['score']?.toString() ?? '0';

    final attemptId = attempt['id']?.toString() ?? '';
    final testId = testData?['id']?.toString() ?? '';
    final parsedScore = int.tryParse(score) ?? 0;

    final standing = _progress.standingFor(parsedScore);
    final scoreTone = standing.tone;
    final scoreNote = standing.note;

    return GlassCard(
      radius: 18,
      padding: const EdgeInsets.all(14),
      onTap: (attemptId.isEmpty || testId.isEmpty)
          ? null
          : () => _openResultPreview(
              context,
              attemptId: attemptId,
              testId: testId,
              score: parsedScore,
              test: testData != null ? Test.fromMap(testData) : null,
            ),
      child: Row(
        children: [
          // The score leads the row. It used to sit on the right as a "12 pts"
          // pill while a clipboard icon took this position and said nothing
          // the row did not already say.
          //
          // The tint compares the score to the student's own average, which is
          // a real comparison on one scale. There is no percentage here, and
          // no fixed pass mark, because nothing on the record says how many
          // questions the paper had.
          Container(
            width: 46,
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: scoreTone.withValues(alpha: 0.14),
              borderRadius: AppRadius.mdAll,
            ),
            child: Text(
              '$parsedScore',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 17,
                color: scoreTone,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$subject: $topic',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(scoreNote, style: AppTextStyles.captionMid),
              ],
            ),
          ),
          const Icon(AppIcons.chevronRight, color: AppColors.textMuted),
        ],
      ),
    );
  }

  Future<void> _openResultPreview(
    BuildContext context, {
    required String attemptId,
    required String testId,
    required int score,
    Test? test,
  }) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final questions = await _supabase.getTestQuestions(testId);
      final selectedAnswers = await _supabase.getAttemptAnswers(attemptId);

      if (!context.mounted) return;
      Navigator.pop(context);
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ResultScreen(
            score: score,
            total: questions.length,
            questions: questions,
            selectedAnswers: selectedAnswers,
            test: test,
          ),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to load test details: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }
}
