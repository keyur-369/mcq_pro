import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mcq_test_app/core/navigation/app_router.dart';
import 'package:mcq_test_app/core/services/supabase_service.dart';
import 'package:mcq_test_app/core/services/test_progress_service.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/core/widgets/test_schedule_dialog.dart';
import 'package:mcq_test_app/features/auth/screens/login_screen.dart';
import 'package:mcq_test_app/features/chat/screens/chat_screen.dart';
import 'package:mcq_test_app/features/student/navigation/student_web_navigation.dart';
import 'package:mcq_test_app/features/student/screens/history_screen.dart';
import 'package:mcq_test_app/features/student/screens/result_screen.dart';
import 'package:mcq_test_app/features/student/screens/student_chat_list_screen.dart';
import 'package:mcq_test_app/features/student/screens/student_materials_screen.dart';
import 'package:mcq_test_app/features/student/screens/student_profile_screen.dart';
import 'package:mcq_test_app/features/student/screens/test_taking_screen.dart';
import 'package:mcq_test_app/features/student/student_progress_summary.dart';
import 'package:mcq_test_app/features/student/widgets/student_dashboard_components.dart';
import 'package:mcq_test_app/features/student/widgets/student_tests_notifications_views.dart';
import 'package:mcq_test_app/features/student/widgets/student_web_shell.dart';
import 'package:mcq_test_app/features/student/widgets/test_instructions_dialog.dart';
import 'package:mcq_test_app/models/app_user.dart';
import 'package:mcq_test_app/models/assigned_teacher.dart';
import 'package:mcq_test_app/models/chat_conversation.dart';
import 'package:mcq_test_app/models/test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class StudentDashboard extends StatefulWidget {
  const StudentDashboard({
    super.key,
    this.user,
    this.initialLocation,
    this.loadDashboardOverride,
    this.joinTestByCodeOverride,
  });

  final AppUser? user;
  final StudentWebLocation? initialLocation;

  /// Optional data loader used by offline widget tests.
  @visibleForTesting
  final Future<StudentDashboardSnapshot> Function()? loadDashboardOverride;

  /// Optional test-code join handler used by offline widget tests.
  @visibleForTesting
  final Future<bool> Function(BuildContext context, String code)?
  joinTestByCodeOverride;

  @override
  State<StudentDashboard> createState() => _StudentDashboardState();
}

class _StudentDashboardState extends State<StudentDashboard>
    with SingleTickerProviderStateMixin {
  static const double _mobileMaxWidth = 600.0;
  static const double _desktopMinWidth = 1024.0;
  static const double _maxContentWidth = 1440.0;

  final TextEditingController _testIdController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final SupabaseService _supabase = SupabaseService();

  late final AnimationController _entranceController;
  late final Animation<double> _entranceFade;
  late final Animation<Offset> _entranceSlide;

  bool _entranceStarted = false;
  late StudentWebLocation _location;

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

  User? get _safeCurrentAuth {
    if (widget.loadDashboardOverride != null) return null;
    try {
      return _supabase.currentUser;
    } catch (_) {
      return null;
    }
  }

  @override
  void initState() {
    super.initState();

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    );
    _entranceFade = CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOutCubic,
    );
    _entranceSlide = Tween<Offset>(
      begin: const Offset(0, 0.015),
      end: Offset.zero,
    ).animate(_entranceFade);
    _location = widget.initialLocation ?? const StudentWebLocation.dashboard();

    // 1. Immediately hydrate student profile synchronously so UI renders on frame 1.
    _user = widget.user;
    final currentAuth = _safeCurrentAuth;
    if (_user == null && currentAuth != null) {
      _user = _supabase.getFallbackUserProfileFromAuth(currentAuth);
    }

    // 2. Fetch dashboard history, chat, and realtime subscriptions.
    _loadDashboardData();
    if (widget.loadDashboardOverride == null) {
      _setupChatRealtime();
      _setupSessionRealtime();
      _setupTestsRealtime();
      _startScheduleTimer();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_entranceStarted) {
      _entranceStarted = true;
      if (MediaQuery.disableAnimationsOf(context)) {
        _entranceController.value = 1.0;
      } else {
        _entranceController.forward();
      }
    }
    final coordinator = AppNavigationScope.maybeOf(context);
    if (coordinator != null && coordinator.stage == AppStage.student) {
      if (_location != coordinator.studentLocation) {
        _location = coordinator.studentLocation;
      }
    }
  }

  void _navigateWebLocation(StudentWebLocation next) {
    if (_location != next) {
      setState(() => _location = next);
    }
    AppNavigationScope.read(context)?.navigateStudent(next);
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _scrollController.dispose();
    _chatRealtime?.unsubscribe();
    _sessionRealtime?.unsubscribe();
    _testsRealtime?.unsubscribe();
    _scheduleCheckTimer?.cancel();
    _testIdController.dispose();
    super.dispose();
  }

  void _setupSessionRealtime() {
    final uid = _safeCurrentAuth?.id ?? _user?.id;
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
              'Scheduled test "${first.subject}: ${first.topic}" is now LIVE!',
            ),
            backgroundColor: StudentArcticPalette.successGreen,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 5),
          ),
        );
        _refreshUpcomingTests(notifyNew: false);
      } else {
        setState(() {});
      }
    });
  }

  Future<void> _refreshUpcomingTests({bool notifyNew = false}) async {
    if (widget.loadDashboardOverride != null) {
      await _loadDashboardData(showLoading: false);
      return;
    }

    final p = _user ?? widget.user;
    if (p == null) return;
    try {
      final available = await _supabase.getAvailableTests(
        studentClass: p.studentClass ?? '11',
        division: p.division ?? 'A',
        medium: p.medium ?? 'English',
        studentGroup: p.studentGroup,
      );
      final upcoming = List<Test>.from(available)
        ..sort((a, b) {
          if (a.isScheduledInFuture != b.isScheduledInFuture) {
            return a.isScheduledInFuture ? 1 : -1;
          }
          if (a.scheduledAt != null && b.scheduledAt != null) {
            return a.scheduledAt!.compareTo(b.scheduledAt!);
          }
          return (b.createdAt ?? DateTime(2000)).compareTo(
            a.createdAt ?? DateTime(2000),
          );
        });

      if (!mounted) return;
      if (notifyNew && _initialUpcomingLoaded) {
        final newlyScheduled = upcoming
            .where((t) => !_knownUpcomingIds.contains(t.id))
            .toList();
        if (newlyScheduled.isNotEmpty) {
          final t = newlyScheduled.first;
          final whenNote = t.scheduledAt != null
              ? ' at ${TestScheduleHelper.formatDateTime(t.scheduledAt!)}'
              : ' (Available Now)';
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'New test available: ${t.subject} (${t.topic})$whenNote',
              ),
              backgroundColor: StudentArcticPalette.primaryBlue,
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
    AppNavigationScope.read(context)?.enterLogin();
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
        backgroundColor: StudentArcticPalette.errorRed,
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

  Future<void> _loadDashboardData({bool showLoading = true}) async {
    if (showLoading && mounted) {
      setState(() {
        _isHistoryLoading = true;
        _isChatLoading = true;
        _errorMessage = null;
      });
    }

    try {
      if (widget.loadDashboardOverride != null) {
        final snapshot = await widget.loadDashboardOverride!();
        if (!mounted) return;
        setState(() {
          _user = snapshot.profile ?? _user ?? widget.user;
          _recentAttempts = snapshot.history;
          _upcomingTests = snapshot.upcomingTests;
          _assignedTeachers = snapshot.assignedTeachers;
          _chatConversations = snapshot.conversations;
          _unreadChatCount = snapshot.conversations.fold(
            0,
            (sum, c) => sum + c.unreadCount,
          );
          _isHistoryLoading = false;
          _isChatLoading = false;
          _errorMessage = null;
        });
        return;
      }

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

      List<Test> upcoming = [];
      try {
        final available = await _supabase.getAvailableTests(
          studentClass: profile.studentClass ?? '11',
          division: profile.division ?? 'A',
          medium: profile.medium ?? 'English',
          studentGroup: profile.studentGroup,
        );
        upcoming = List<Test>.from(available)
          ..sort((a, b) {
            if (a.isScheduledInFuture != b.isScheduledInFuture) {
              return a.isScheduledInFuture ? 1 : -1;
            }
            if (a.scheduledAt != null && b.scheduledAt != null) {
              return a.scheduledAt!.compareTo(b.scheduledAt!);
            }
            return (b.createdAt ?? DateTime(2000)).compareTo(
              a.createdAt ?? DateTime(2000),
            );
          });
        _knownUpcomingIds
          ..clear()
          ..addAll(upcoming.map((t) => t.id));
        _initialUpcomingLoaded = true;
      } catch (_) {}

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
        if (!_checkedPendingResume) {
          _checkedPendingResume = true;
          _checkAndPromptResumeTest(currentUser.id);
        }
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

  Future<({String? error, Test? test})> _validateJoinTestCode({
    required String code,
    required String studentClass,
    required String studentDivision,
  }) async {
    if (_isJoiningById) {
      return (error: 'Verification already in progress...', test: null);
    }
    final enteredCode = code.trim();
    if (enteredCode.isEmpty) {
      return (error: 'Please enter test code', test: null);
    }

    if (widget.joinTestByCodeOverride != null) {
      setState(() => _isJoiningById = true);
      try {
        final ok = await widget.joinTestByCodeOverride!(context, enteredCode);
        if (!mounted) return (error: null, test: null);
        if (ok) {
          _testIdController.clear();
          return (error: null, test: null);
        }
        return (error: 'Unable to join test with this code', test: null);
      } finally {
        if (mounted) setState(() => _isJoiningById = false);
      }
    }

    setState(() => _isJoiningById = true);
    try {
      final test = await _supabase.getPublishedTestByCode(enteredCode);
      if (!mounted) return (error: null, test: null);

      if (test == null) {
        return (error: 'Invalid test code or test is not published', test: null);
      }

      final testDigit = RegExp(r'\d+').firstMatch(test.studentClass)?.group(0);
      final studentDigit = RegExp(r'\d+').firstMatch(studentClass)?.group(0);
      final isClassMatch = (testDigit != null && studentDigit != null)
          ? (testDigit == studentDigit)
          : (test.studentClass.trim().toLowerCase() ==
                studentClass.trim().toLowerCase());

      if (!isClassMatch) {
        return (
          error:
              'This test is for Std ${test.studentClass}, but you are in Std $studentClass',
          test: null,
        );
      }

      final testDiv = test.division?.trim().toUpperCase() ?? '';
      final studentDivClean = studentDivision.trim().toUpperCase();
      if (testDiv.isNotEmpty && testDiv != 'ALL' && testDiv != 'BOTH') {
        final allowedDivs = testDiv
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toSet();
        if (studentDivClean.isNotEmpty && !allowedDivs.contains(studentDivClean)) {
          return (
            error:
                'This test is for Division $testDiv, but you are in Division $studentDivision',
            test: null,
          );
        }
      }

      if (test.isScheduledInFuture) {
        return (
          error:
              'This test is scheduled for ${test.scheduledAt!.toLocal().toString().substring(0, 16)}. You can start it then.',
          test: null,
        );
      }

      final alreadyAttempted = await _supabase.hasAttemptedTest(test.id);
      if (!mounted) return (error: null, test: null);
      if (alreadyAttempted) {
        return (error: 'You have already submitted this test.', test: null);
      }

      return (error: null, test: test);
    } catch (e) {
      return (error: 'Unable to join test: $e', test: null);
    } finally {
      if (mounted) setState(() => _isJoiningById = false);
    }
  }

  bool _checkedPendingResume = false;

  Future<void> _checkAndPromptResumeTest(String studentId) async {
    final pending =
        await TestProgressService.findLatestProgressForStudent(studentId);
    if (pending == null || !mounted) return;

    final alreadyAttempted = await _supabase.hasAttemptedTest(pending.testId);
    if (alreadyAttempted) {
      await TestProgressService.clearProgress(
        studentId: studentId,
        testId: pending.testId,
      );
      return;
    }

    final test = await _supabase.getTestById(pending.testId);
    if (test == null || test.isScheduledInFuture || !mounted) return;

    final mins = pending.remainingSeconds ~/ 60;
    final secs = pending.remainingSeconds % 60;
    final timeLeft =
        '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';

    final shouldResume = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Resume Incomplete Test?'),
        content: Text(
          'Your test "${pending.testTitle}" was interrupted at Question ${pending.currentQuestionIndex + 1} '
          '(${pending.selectedAnswers.length} answered, $timeLeft remaining).\n\n'
          'Would you like to continue from where you left off?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Discard'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Resume Test'),
          ),
        ],
      ),
    );

    if (!mounted) return;
    if (shouldResume == true) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => TestTakingScreen(test: test)),
      );
      if (mounted) {
        _loadDashboardData(showLoading: false);
      }
    } else {
      await TestProgressService.clearProgress(
        studentId: studentId,
        testId: pending.testId,
      );
    }
  }

  Future<void> _confirmAndStartTest(Test test) async {
    final uid = _supabase.currentUser?.id ?? '';
    final existingProgress = uid.isNotEmpty
        ? await TestProgressService.loadProgress(
            studentId: uid,
            testId: test.id,
          )
        : null;
    if (!mounted) return;

    if (existingProgress == null) {
      final shouldStart = await TestInstructionsDialog.show(context, test);
      if (!shouldStart || !mounted) return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => TestTakingScreen(test: test)),
    );

    _testIdController.clear();
    if (mounted) {
      _loadDashboardData(showLoading: false);
    }
  }

  Future<void> _openJoinTestDialog({
    required String studentClass,
    required String studentDivision,
  }) async {
    Test? validatedTest;

    final confirmed = await JoinTestDialog.show(
      context: context,
      controller: _testIdController,
      onJoin: (code) async {
        final result = await _validateJoinTestCode(
          code: code,
          studentClass: studentClass,
          studentDivision: studentDivision,
        );
        validatedTest = result.test;
        return result.error;
      },
    );

    if (!confirmed || validatedTest == null || !mounted) return;
    await _confirmAndStartTest(validatedTest!);
  }

  Future<void> _handleUpcomingTestTap(Test test) async {
    if (!test.isScheduledInFuture) {
      await _confirmAndStartTest(test);
      return;
    }
    final when = test.scheduledAt != null
        ? TestScheduleHelper.formatDateTime(test.scheduledAt!)
        : 'Upcoming';
    final countdown = test.scheduledAt != null
        ? _formatCountdown(test.scheduledAt!)
        : '';
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: StudentArcticPalette.cardBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: StudentArcticPalette.cardBorder),
        ),
        title: Text(
          (test.title != null && test.title!.isNotEmpty)
              ? '${test.subject}: ${test.title}'
              : '${test.subject}: ${test.topic}',
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: StudentArcticPalette.primaryText,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (countdown.isNotEmpty)
              Text(
                countdown,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: StudentArcticPalette.tealAccent,
                ),
              ),
            const SizedBox(height: 4),
            Text(
              'Scheduled: $when\nDuration: ${test.duration} mins${test.testCode != null ? '\nCode: ${test.testCode}' : ''}',
              style: const TextStyle(
                fontSize: 13,
                color: StudentArcticPalette.secondaryText,
                height: 1.45,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'OK',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleWebShellLogout() async {
    try {
      await _supabase.logout();
    } catch (_) {}
    if (!mounted) return;
    AppNavigationScope.read(context)?.enterLogin();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good Morning';
    if (h < 17) return 'Good Afternoon';
    return 'Good Evening';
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

  void _showUpcomingTestsSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: StudentArcticPalette.cardBackground,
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
                  color: StudentArcticPalette.cardBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Icon(
                  AppIcons.campaign,
                  color: StudentArcticPalette.primaryBlue,
                  size: 22,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Scheduled & Upcoming Tests',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: StudentArcticPalette.primaryText,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    _refreshUpcomingTests(notifyNew: false);
                  },
                  icon: const Icon(
                    AppIcons.refresh,
                    size: 20,
                    color: StudentArcticPalette.primaryBlue,
                  ),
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
                      color: StudentArcticPalette.secondaryText,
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
                        color: StudentArcticPalette.softBlue,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: StudentArcticPalette.cardBorder,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: StudentArcticPalette.lightCyan,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              AppIcons.schedule,
                              color: StudentArcticPalette.tealAccent,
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
                                    color: StudentArcticPalette.primaryText,
                                    fontFamilyFallback:
                                        StudentArcticPalette.fontFallback,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '$countdown \u2022 $when',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: StudentArcticPalette.tealAccent,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${t.duration} mins${t.testCode != null ? " \u2022 Code: ${t.testCode}" : ""}',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: StudentArcticPalette.secondaryText,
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

  StudentProgressSummary get _progress =>
      StudentProgressSummary.fromAttempts(_recentAttempts);

  /// Only derives percentage when valid positive denominator metadata exists
  /// across every attempt in [_recentAttempts].
  int? _computeValidAveragePercent(List<Map<String, dynamic>> attempts) {
    if (attempts.isEmpty) return null;
    final pcts = <double>[];
    for (final att in attempts) {
      final score = double.tryParse(att['score']?.toString() ?? '');
      final rawTests = att['tests'];
      Map<String, dynamic>? testMap;
      if (rawTests is Map<String, dynamic>) {
        testMap = rawTests;
      } else if (rawTests is List &&
          rawTests.isNotEmpty &&
          rawTests.first is Map<String, dynamic>) {
        testMap = rawTests.first as Map<String, dynamic>;
      }
      final rawTotal =
          att['total_questions'] ??
          att['max_score'] ??
          att['total_marks'] ??
          testMap?['total_questions'] ??
          testMap?['max_score'];
      final total = double.tryParse(rawTotal?.toString() ?? '');
      if (score == null || total == null || total <= 0) {
        return null;
      }
      pcts.add((score / total * 100.0).clamp(0.0, 100.0));
    }
    if (pcts.isEmpty) return null;
    final mean = pcts.reduce((a, b) => a + b) / pcts.length;
    return mean.round();
  }

  void _openStudyMaterials({
    required String studentClass,
    required String studentDivision,
    required String studentMedium,
    required String rawStudentGroup,
    required String? studentId,
    required String institution,
  }) {
    final cleanName = (_user?.name ?? '').trim();
    final studentName = cleanName.isNotEmpty ? cleanName : 'Student';
    final studentInitial = studentName[0].toUpperCase();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StudentMaterialsScreen(
          standard: studentClass,
          medium: studentMedium,
          division: studentDivision,
          studentGroup: rawStudentGroup,
          studentId: studentId,
          institution: institution,
          academicYear: _user?.academicYear,
          studentName: studentName,
          studentInitial: studentInitial,
          unreadCount: _unreadChatCount,
          onOpenTests: () => _openJoinTestDialog(
            studentClass: studentClass,
            studentDivision: studentDivision,
          ),
          onOpenNotifications: _showUpcomingTestsSheet,
        ),
      ),
    );
  }

  void _openChatList({
    VoidCallback? onOpenTests,
    VoidCallback? onOpenMaterials,
  }) {
    final profile = _user ?? widget.user;
    final cleanName = (profile?.name ?? '').trim();
    final studentName = cleanName.isNotEmpty ? cleanName : 'Student';
    final studentInitial = studentName[0].toUpperCase();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StudentChatListScreen(
          studentName: studentName,
          studentInitial: studentInitial,
          studentProfile: profile,
          onOpenTests: onOpenTests,
          onOpenMaterials: onOpenMaterials,
          onOpenNotifications: _showUpcomingTestsSheet,
        ),
      ),
    ).then((_) => _loadDashboardData(showLoading: false));
  }

  void _openHistoryScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const HistoryScreen()),
    );
  }

  Future<void> _openResultPreview(
    BuildContext context, {
    required String attemptId,
    required String testId,
    required int score,
    Test? test,
    bool embedInShell = false,
  }) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: CircularProgressIndicator(
          color: StudentArcticPalette.primaryBlue,
        ),
      ),
    );

    try {
      final questions = await _supabase.getTestQuestions(testId);
      final selectedAnswers = await _supabase.getAttemptAnswers(attemptId);

      if (!context.mounted) return;
      Navigator.pop(context);
      if (embedInShell) {
        _navigateWebLocation(
          StudentWebLocation.performance(
            resultTarget: StudentResultTarget(
              score: score,
              total: questions.length,
              questions: questions,
              selectedAnswers: selectedAnswers,
              test: test,
              studentName: _user?.name,
              rollNumber: _user?.rollNo,
            ),
          ),
        );
        return;
      }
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
          backgroundColor: StudentArcticPalette.errorRed,
        ),
      );
    }
  }

  void _handleAttemptTap(
    Map<String, dynamic> attempt, {
    bool embedInShell = false,
  }) {
    final rawTests = attempt['tests'];
    Map<String, dynamic>? testData;
    if (rawTests is Map<String, dynamic>) {
      testData = rawTests;
    } else if (rawTests is List &&
        rawTests.isNotEmpty &&
        rawTests.first is Map<String, dynamic>) {
      testData = rawTests.first as Map<String, dynamic>;
    }
    final attemptId = attempt['id']?.toString() ?? '';
    final testId = testData?['id']?.toString() ?? '';
    final parsedScore = int.tryParse(attempt['score']?.toString() ?? '') ?? 0;

    if (attemptId.isEmpty || testId.isEmpty) {
      if (embedInShell) {
        _navigateWebLocation(const StudentWebLocation.performance());
      } else {
        _openHistoryScreen();
      }
      return;
    }

    _openResultPreview(
      context,
      attemptId: attemptId,
      testId: testId,
      score: parsedScore,
      test: testData != null ? Test.fromMap(testData) : null,
      embedInShell: embedInShell,
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = _safeCurrentAuth;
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

    final firstName = name.trim().split(RegExp(r'\s+')).first;
    final initial = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : 'S';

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
              'Not Assigned');

    final rawGroup = (user?.studentGroup != null &&
            user!.studentGroup!.trim().isNotEmpty)
        ? user.studentGroup!.trim()
        : (currentUser?.userMetadata?['student_group']?.toString().trim() ??
              '');
    final materialsGroupParam = rawGroup.isNotEmpty ? rawGroup : 'all';
    final displayGroup = rawGroup.isNotEmpty ? rawGroup : 'General';
    final studentId = user?.id.isNotEmpty == true ? user!.id : currentUser?.id;

    void openProfileScreen() {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => StudentProfileScreen(
            studentProfile: user,
            name: name,
            initial: initial,
            email: (user?.email ?? currentUser?.email ?? '').trim(),
            institution: studentInst,
            standardClass: studentClass,
            division: studentDiv,
            medium: studentMedium,
            rollNo: studentRoll,
            streamGroup: displayGroup,
            academicYear: user?.academicYear,
            isActive: user?.isActive ?? true,
            upcomingCount: _upcomingTests.length,
            unreadCount: _unreadChatCount,
            onOpenTests: () => _openJoinTestDialog(
              studentClass: studentClass,
              studentDivision: studentDiv,
            ),
            onOpenMaterials: () => _openStudyMaterials(
              studentClass: studentClass,
              studentDivision: studentDiv,
              studentMedium: studentMedium,
              rawStudentGroup: materialsGroupParam,
              studentId: studentId,
              institution: studentInst,
            ),
            onOpenMessages: () => _openChatList(
              onOpenTests: () => _openJoinTestDialog(
                studentClass: studentClass,
                studentDivision: studentDiv,
              ),
              onOpenMaterials: () => _openStudyMaterials(
                studentClass: studentClass,
                studentDivision: studentDiv,
                studentMedium: studentMedium,
                rawStudentGroup: materialsGroupParam,
                studentId: studentId,
                institution: studentInst,
              ),
            ),
            onOpenNotifications: _showUpcomingTestsSheet,
          ),
        ),
      );
    }

    void handleNavAction(StudentNavSection section) {
      switch (section) {
        case StudentNavSection.home:
          if (_scrollController.hasClients) {
            _scrollController.animateTo(
              0,
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOut,
            );
          }
          break;
        case StudentNavSection.tests:
          _openJoinTestDialog(
            studentClass: studentClass,
            studentDivision: studentDiv,
          );
          break;
        case StudentNavSection.materials:
          _openStudyMaterials(
            studentClass: studentClass,
            studentDivision: studentDiv,
            studentMedium: studentMedium,
            rawStudentGroup: materialsGroupParam,
            studentId: studentId,
            institution: studentInst,
          );
          break;
        case StudentNavSection.messages:
          _openChatList(
            onOpenTests: () => _openJoinTestDialog(
              studentClass: studentClass,
              studentDivision: studentDiv,
            ),
            onOpenMaterials: () => _openStudyMaterials(
              studentClass: studentClass,
              studentDivision: studentDiv,
              studentMedium: studentMedium,
              rawStudentGroup: materialsGroupParam,
              studentId: studentId,
              institution: studentInst,
            ),
          );
          break;
        case StudentNavSection.profile:
          openProfileScreen();
          break;
      }
    }

    void handleShellDestination(StudentWebDestination destination) {
      switch (destination) {
        case StudentWebDestination.dashboard:
          if (_location.destination == StudentWebDestination.dashboard &&
              !_location.showNotifications &&
              _scrollController.hasClients) {
            _scrollController.animateTo(
              0,
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOut,
            );
          }
          _navigateWebLocation(const StudentWebLocation.dashboard());
          break;
        case StudentWebDestination.tests:
          _navigateWebLocation(const StudentWebLocation.tests());
          break;
        case StudentWebDestination.materials:
          _navigateWebLocation(const StudentWebLocation.materials());
          break;
        case StudentWebDestination.messages:
          _navigateWebLocation(const StudentWebLocation.messages());
          break;
        case StudentWebDestination.performance:
          _navigateWebLocation(const StudentWebLocation.performance());
          break;
        case StudentWebDestination.profile:
          _navigateWebLocation(const StudentWebLocation.profile());
          break;
      }
    }

    Widget buildShellWorkspace({
      required double paneWidth,
      required bool isDesktop,
    }) {
      if (_location.showNotifications) {
        return StudentNotificationsView(
          upcomingTests: _upcomingTests,
          unreadMessagesCount: _unreadChatCount,
          onBackToDashboard: () =>
              _navigateWebLocation(const StudentWebLocation.dashboard()),
          onOpenMessages: () =>
              _navigateWebLocation(const StudentWebLocation.messages()),
          onTapUpcomingTest: _handleUpcomingTestTap,
          formatCountdown: _formatCountdown,
        );
      }

      switch (_location.destination) {
        case StudentWebDestination.dashboard:
          return FadeTransition(
            opacity: _entranceFade,
            child: SlideTransition(
              position: _entranceSlide,
              child: _buildMainScrollArea(
                width: paneWidth,
                isMobile: false,
                isDesktop: isDesktop,
                firstName: firstName,
                studentClass: studentClass,
                studentDiv: studentDiv,
                studentMedium: studentMedium,
                studentRoll: studentRoll,
                studentInst: studentInst,
                displayGroup: displayGroup,
                materialsGroupParam: materialsGroupParam,
                studentId: studentId,
              ),
            ),
          );
        case StudentWebDestination.tests:
          return StudentTestsView(
            studentClass: studentClass,
            studentDivision: studentDiv,
            upcomingTests: _upcomingTests,
            onJoinCode: (code) async {
              final result = await _validateJoinTestCode(
                code: code,
                studentClass: studentClass,
                studentDivision: studentDiv,
              );
              if (result.error != null) return result.error;
              if (result.test != null && mounted) {
                await _confirmAndStartTest(result.test!);
              }
              return null;
            },
            onTapUpcomingTest: _handleUpcomingTestTap,
            onRefreshUpcoming: () => _refreshUpcomingTests(notifyNew: false),
            formatCountdown: _formatCountdown,
          );
        case StudentWebDestination.materials:
          return StudentMaterialsScreen(
            embeddedInShell: true,
            standard: studentClass,
            medium: studentMedium,
            division: studentDiv,
            studentGroup: materialsGroupParam,
            studentId: studentId,
            institution: studentInst,
            academicYear: user?.academicYear,
            studentName: name,
            studentInitial: initial,
            unreadCount: _unreadChatCount,
          );
        case StudentWebDestination.messages:
          final target = _location.chatTarget;
          if (target != null) {
            return ChatScreen(
              key: ValueKey(
                'shell_chat_${target.teacherId}_${target.conversationId ?? ""}',
              ),
              embeddedInShell: true,
              onBackInShell: () {
                _navigateWebLocation(const StudentWebLocation.messages());
                _loadDashboardData(showLoading: false);
              },
              conversationId: target.conversationId,
              teacherId: target.teacherId,
              studentId: target.studentId.isNotEmpty
                  ? target.studentId
                  : (studentId ?? ''),
              otherUserName: target.teacherName,
              otherUserRole: 'teacher',
              otherUserSubtitle: target.subtitle,
              otherUserEmail: target.teacherEmail,
              studentName: name,
              studentInitial: initial,
              studentProfile: user,
              enableRealtime: widget.loadDashboardOverride == null,
            );
          }
          return StudentChatListScreen(
            embeddedInShell: true,
            studentName: name,
            studentInitial: initial,
            studentProfile: user,
            enableRealtime: widget.loadDashboardOverride == null,
            initialStudentId: studentId,
            onOpenTeacherChat: (target) => _navigateWebLocation(
              StudentWebLocation.messages(chatTarget: target),
            ),
          );
        case StudentWebDestination.performance:
          final res = _location.resultTarget;
          if (res != null) {
            return ResultScreen(
              key: ValueKey(
                'shell_result_${res.test?.id ?? "none"}_${res.score}',
              ),
              embeddedInShell: true,
              onBackInShell: () =>
                  _navigateWebLocation(const StudentWebLocation.performance()),
              score: res.score,
              total: res.total,
              questions: res.questions,
              selectedAnswers: res.selectedAnswers,
              test: res.test,
              studentName: res.studentName ?? name,
              rollNumber: res.rollNumber ?? studentRoll,
              isTeacher: false,
            );
          }
          return HistoryScreen(
            embeddedInShell: true,
            progressSummary: _progress,
            onOpenResult: (target) => _navigateWebLocation(
              StudentWebLocation.performance(resultTarget: target),
            ),
          );
        case StudentWebDestination.profile:
          return StudentProfileScreen(
            embeddedInShell: true,
            studentProfile: user,
            name: name,
            initial: initial,
            email: (user?.email ?? currentUser?.email ?? '').trim(),
            institution: studentInst,
            standardClass: studentClass,
            division: studentDiv,
            medium: studentMedium,
            rollNo: studentRoll,
            streamGroup: displayGroup,
            academicYear: user?.academicYear,
            isActive: user?.isActive ?? true,
            upcomingCount: _upcomingTests.length,
            unreadCount: _unreadChatCount,
          );
      }
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final isMobile = width < _mobileMaxWidth;
        final isDesktop = width >= _desktopMinWidth;

        if (!isMobile) {
          return StudentWebShell(
            studentName: name,
            studentInitial: initial,
            standardClass: studentClass,
            division: studentDiv,
            activeDestination: _location.destination,
            upcomingCount: _upcomingTests.length,
            unreadCount: _unreadChatCount,
            onSelectDestination: handleShellDestination,
            onOpenNotifications: () =>
                _navigateWebLocation(const StudentWebLocation.notifications()),
            onLogout: _handleWebShellLogout,
            maxContentWidth: _maxContentWidth,
            child: LayoutBuilder(
              builder: (context, paneConstraints) => buildShellWorkspace(
                paneWidth: paneConstraints.maxWidth,
                isDesktop: isDesktop,
              ),
            ),
          );
        }

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light,
          child: Scaffold(
            backgroundColor: StudentArcticPalette.pageBackground,
            extendBody: true,
            bottomNavigationBar: StudentBottomNavigation(
              selected: StudentNavSection.home,
              unreadCount: _unreadChatCount,
              onSelect: handleNavAction,
            ),
            body: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    StudentArcticPalette.primaryNavy,
                    StudentArcticPalette.primaryBlue,
                    Color(0xFF0E4A65),
                  ],
                ),
              ),
              child: Stack(
                children: [
                  const Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: 118,
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _MobileAppBarWavePainter(),
                      ),
                    ),
                  ),
                  Column(
                    children: [
                      StudentDashboardHeader(
                        isMobile: true,
                        isDesktop: false,
                        maxWidth: _maxContentWidth,
                        activeSection: StudentNavSection.home,
                        studentInitial: initial,
                        upcomingCount: _upcomingTests.length,
                        unreadCount: _unreadChatCount,
                        onSelectSection: handleNavAction,
                        onOpenNotifications: _showUpcomingTestsSheet,
                        onOpenProfile: openProfileScreen,
                      ),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(22),
                          ),
                          child: StudentArcticBackground(
                            child: FadeTransition(
                              opacity: _entranceFade,
                              child: SlideTransition(
                                position: _entranceSlide,
                                child: _buildMainScrollArea(
                                  width: width,
                                  isMobile: true,
                                  isDesktop: false,
                                  firstName: firstName,
                                  studentClass: studentClass,
                                  studentDiv: studentDiv,
                                  studentMedium: studentMedium,
                                  studentRoll: studentRoll,
                                  studentInst: studentInst,
                                  displayGroup: displayGroup,
                                  materialsGroupParam: materialsGroupParam,
                                  studentId: studentId,
                                ),
                              ),
                            ),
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
      },
    );
  }

  Widget _buildMainScrollArea({
    required double width,
    required bool isMobile,
    required bool isDesktop,
    required String firstName,
    required String studentClass,
    required String studentDiv,
    required String studentMedium,
    required String studentRoll,
    required String studentInst,
    required String displayGroup,
    required String materialsGroupParam,
    required String? studentId,
  }) {
    final stats = _progress;
    final avgPct = _computeValidAveragePercent(_recentAttempts);
    final avgDisplay = avgPct != null ? '$avgPct%' : '${stats.avg}';

    final gap = isMobile ? 12.0 : 16.0;
    final hPad = isMobile ? 16.0 : 0.0;
    final effectivePaneWidth = isMobile ? (width - hPad * 2) : width;

    void handleConversationTap(ChatConversation conv) {
      if (!isMobile) {
        final matchingTeacher = _assignedTeachers.where(
          (t) => t.teacherId == conv.teacherId,
        );
        final subtitle = matchingTeacher.isNotEmpty
            ? matchingTeacher.first.subjectsText
            : conv.displaySubtitle;
        _navigateWebLocation(
          StudentWebLocation.messages(
            chatTarget: StudentChatTarget(
              conversationId: conv.id,
              teacherId: conv.teacherId,
              studentId: conv.studentId.isNotEmpty
                  ? conv.studentId
                  : (studentId ?? ''),
              teacherName: conv.otherUserName,
              subtitle: subtitle,
              teacherEmail: conv.otherUserEmail,
            ),
          ),
        );
        return;
      }
      _openConversation(conv);
    }

    void handleTeacherTap(AssignedTeacher t) {
      if (!isMobile) {
        String? convId;
        for (final c in _chatConversations) {
          if (c.teacherId == t.teacherId && c.id.isNotEmpty) {
            convId = c.id;
            break;
          }
        }
        _navigateWebLocation(
          StudentWebLocation.messages(
            chatTarget: StudentChatTarget(
              conversationId: convId,
              teacherId: t.teacherId,
              studentId: studentId ?? '',
              teacherName: t.name,
              subtitle: t.subjectsText,
              teacherEmail: t.email,
            ),
          ),
        );
        return;
      }
      _openTeacherChat(
        teacher: t,
        studentId: studentId ?? '',
      );
    }

    final recentActivity = StudentRecentActivity(
      attempts: _recentAttempts,
      summary: stats,
      isLoading: _isHistoryLoading,
      maxItems: isMobile ? 3 : 4,
      onViewAll: isMobile
          ? _openHistoryScreen
          : () => _navigateWebLocation(
              const StudentWebLocation.performance(),
            ),
      onTapAttempt: (attempt) =>
          _handleAttemptTap(attempt, embedInShell: !isMobile),
    );

    final chatPreview = StudentTeacherChatPreview(
      conversations: _chatConversations,
      assignedTeachers: _assignedTeachers,
      isLoading: _isChatLoading,
      unreadCount: _unreadChatCount,
      onViewAll: isMobile
          ? _openChatList
          : () => _navigateWebLocation(
              const StudentWebLocation.messages(),
            ),
      onTapConversation: handleConversationTap,
      onTapTeacher: handleTeacherTap,
    );

    return RefreshIndicator(
      onRefresh: () => _loadDashboardData(showLoading: false),
      color: StudentArcticPalette.primaryBlue,
      child: Scrollbar(
        controller: _scrollController,
        child: SingleChildScrollView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          padding: EdgeInsets.fromLTRB(
            hPad,
            isMobile ? 14 : 0,
            hPad,
            isMobile ? 104 : 28,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_errorMessage != null) ...[
                _buildErrorBanner(),
                SizedBox(height: gap),
              ],

              if (_upcomingTests.isNotEmpty) ...[
                StudentUpcomingTestBanner(
                  nextTest: _upcomingTests.first,
                  totalUpcoming: _upcomingTests.length,
                  countdownText: _upcomingTests.first.scheduledAt != null
                      ? _formatCountdown(_upcomingTests.first.scheduledAt!)
                      : '',
                  formattedTime: _upcomingTests.first.scheduledAt != null
                      ? TestScheduleHelper.formatDateTime(
                          _upcomingTests.first.scheduledAt!,
                        )
                      : '',
                  onTap: isMobile
                      ? _showUpcomingTestsSheet
                      : () => _navigateWebLocation(
                          const StudentWebLocation.tests(),
                        ),
                ),
                SizedBox(height: gap),
              ],

              // Welcome Banner
              StudentWelcomeBanner(
                greeting: _greeting(),
                firstName: firstName,
                isMobile: isMobile,
              ),
              SizedBox(height: gap),

              // Academic Info Cards
              if (isMobile)
                _buildMobileAcademicRow(
                  effectiveWidth: effectivePaneWidth,
                  rollNo: studentRoll,
                  studentClass: studentClass,
                  division: studentDiv,
                )
              else
                _buildWideAcademicGrid(
                  effectiveWidth: effectivePaneWidth,
                  rollNo: studentRoll,
                  institution: studentInst,
                  medium: studentMedium,
                  streamGroup: displayGroup,
                ),
              SizedBox(height: gap),

              // Performance & Quick Stats
              if (isMobile)
                StudentPerformanceCard(
                  summary: stats,
                  averagePercentage: avgPct,
                  isLoading: _isHistoryLoading,
                  includeQuickStats: true,
                )
              else if (effectivePaneWidth >= 680)
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        flex: 11,
                        child: StudentPerformanceCard(
                          summary: stats,
                          averagePercentage: avgPct,
                          isLoading: _isHistoryLoading,
                          includeQuickStats: false,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        flex: 9,
                        child: StudentQuickStats(
                          papersCount: stats.papers,
                          averageValue: avgDisplay,
                          bestScore: stats.best,
                          isLoading: _isHistoryLoading,
                          embedded: false,
                        ),
                      ),
                    ],
                  ),
                )
              else ...[
                StudentPerformanceCard(
                  summary: stats,
                  averagePercentage: avgPct,
                  isLoading: _isHistoryLoading,
                  includeQuickStats: false,
                ),
                SizedBox(height: gap),
                StudentQuickStats(
                  papersCount: stats.papers,
                  averageValue: avgDisplay,
                  bestScore: stats.best,
                  isLoading: _isHistoryLoading,
                  embedded: false,
                ),
              ],
              SizedBox(height: gap),

              // Quick Actions (`Join a Test`, `Study Materials`)
              _buildQuickActionsRow(
                effectiveWidth: effectivePaneWidth,
                isMobile: isMobile,
                studentClass: studentClass,
                studentDiv: studentDiv,
                studentMedium: studentMedium,
                materialsGroupParam: materialsGroupParam,
                studentId: studentId,
                studentInst: studentInst,
              ),
              SizedBox(height: gap),

              // Recent Activity & Chat with Teacher
              if (isDesktop || (!isMobile && effectivePaneWidth >= 700))
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: recentActivity),
                    const SizedBox(width: 14),
                    Expanded(child: chatPreview),
                  ],
                )
              else ...[
                recentActivity,
                SizedBox(height: gap),
                chatPreview,
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMobileAcademicRow({
    required double effectiveWidth,
    required String rollNo,
    required String studentClass,
    required String division,
  }) {
    final cards = [
      StudentAcademicInfoCard(
        icon: AppIcons.badgeOutline,
        label: 'Roll No.',
        value: rollNo,
        compact: true,
      ),
      StudentAcademicInfoCard(
        icon: AppIcons.institutionOutline,
        label: 'Std',
        value: studentClass,
        compact: true,
      ),
      StudentAcademicInfoCard(
        icon: AppIcons.groupsOutline,
        label: 'Div',
        value: division,
        compact: true,
      ),
    ];

    if (effectiveWidth < 270) {
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final card in cards)
            SizedBox(width: (effectiveWidth - 8) / 2, child: card),
        ],
      );
    }

    return Row(
      children: [
        Expanded(child: cards[0]),
        const SizedBox(width: 8),
        Expanded(child: cards[1]),
        const SizedBox(width: 8),
        Expanded(child: cards[2]),
      ],
    );
  }

  Widget _buildWideAcademicGrid({
    required double effectiveWidth,
    required String rollNo,
    required String institution,
    required String medium,
    required String streamGroup,
  }) {
    final cards = [
      StudentAcademicInfoCard(
        icon: AppIcons.badgeOutline,
        label: 'Roll No.',
        value: rollNo,
      ),
      StudentAcademicInfoCard(
        icon: AppIcons.institutionOutline,
        label: 'Institution',
        value: institution,
      ),
      StudentAcademicInfoCard(
        icon: AppIcons.translate,
        label: 'Medium',
        value: medium,
      ),
      StudentAcademicInfoCard(
        icon: AppIcons.scienceOutline,
        label: 'Stream / Group',
        value: streamGroup,
      ),
    ];

    if (effectiveWidth >= 680) {
      return Row(
        children: [
          for (int i = 0; i < cards.length; i++) ...[
            if (i > 0) const SizedBox(width: 12),
            Expanded(child: cards[i]),
          ],
        ],
      );
    }

    return Column(
      children: [
        Row(
          children: [
            Expanded(child: cards[0]),
            const SizedBox(width: 12),
            Expanded(child: cards[1]),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: cards[2]),
            const SizedBox(width: 12),
            Expanded(child: cards[3]),
          ],
        ),
      ],
    );
  }

  Widget _buildQuickActionsRow({
    required double effectiveWidth,
    required bool isMobile,
    required String studentClass,
    required String studentDiv,
    required String studentMedium,
    required String materialsGroupParam,
    required String? studentId,
    required String studentInst,
  }) {
    final joinCard = StudentQuickActionCard(
      icon: AppIcons.vpnKey,
      title: 'Join a Test',
      subtitle: 'Enter the code shared by your teacher',
      compact: isMobile,
      onTap: isMobile
          ? () => _openJoinTestDialog(
              studentClass: studentClass,
              studentDivision: studentDiv,
            )
          : () => _navigateWebLocation(const StudentWebLocation.tests()),
    );

    final materialsCard = StudentQuickActionCard(
      icon: AppIcons.videoLibrary,
      title: 'Study Materials',
      subtitle: 'Videos, notes and reference content',
      compact: isMobile,
      onTap: isMobile
          ? () => _openStudyMaterials(
              studentClass: studentClass,
              studentDivision: studentDiv,
              studentMedium: studentMedium,
              rawStudentGroup: materialsGroupParam,
              studentId: studentId,
              institution: studentInst,
            )
          : () => _navigateWebLocation(const StudentWebLocation.materials()),
    );

    if (effectiveWidth < 310) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          joinCard,
          const SizedBox(height: 10),
          materialsCard,
        ],
      );
    }

    return Row(
      children: [
        Expanded(child: joinCard),
        SizedBox(width: isMobile ? 10 : 14),
        Expanded(child: materialsCard),
      ],
    );
  }

  void _openConversation(ChatConversation conv) {
    final profile = _user ?? widget.user;
    final cleanName = (profile?.name ?? '').trim();
    final studentName = cleanName.isNotEmpty ? cleanName : 'Student';
    final studentInitial = studentName[0].toUpperCase();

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
          studentName: studentName,
          studentInitial: studentInitial,
          studentProfile: profile,
        ),
      ),
    ).then((_) => _loadDashboardData(showLoading: false));
  }

  void _openTeacherChat({
    required AssignedTeacher teacher,
    required String studentId,
  }) {
    final profile = _user ?? widget.user;
    final cleanName = (profile?.name ?? '').trim();
    final studentName = cleanName.isNotEmpty ? cleanName : 'Student';
    final studentInitial = studentName[0].toUpperCase();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatScreen(
          teacherId: teacher.teacherId,
          studentId: studentId,
          otherUserName: teacher.name,
          otherUserRole: 'teacher',
          otherUserSubtitle: teacher.subjectsText,
          otherUserEmail: teacher.email,
          studentName: studentName,
          studentInitial: studentInitial,
          studentProfile: profile,
        ),
      ),
    ).then((_) => _loadDashboardData(showLoading: false));
  }

  Widget _buildErrorBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: StudentArcticPalette.errorBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: StudentArcticPalette.errorRed.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            AppIcons.infoOutline,
            color: StudentArcticPalette.errorRed,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _errorMessage ?? '',
              style: const TextStyle(
                color: StudentArcticPalette.errorRed,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(
              AppIcons.refresh,
              size: 18,
              color: StudentArcticPalette.errorRed,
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
}

class _MobileAppBarWavePainter extends CustomPainter {
  const _MobileAppBarWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final sweep = Paint()
      ..color = Colors.white.withValues(alpha: 0.06)
      ..style = PaintingStyle.fill;
    final p1 = Path()
      ..moveTo(w * 0.42, 0)
      ..cubicTo(w * 0.62, h * 0.48, w * 0.82, h * 0.14, w, h * 0.56)
      ..lineTo(w, 0)
      ..close();
    canvas.drawPath(p1, sweep);

    final glow = Paint()
      ..color = StudentArcticPalette.cyanAccent.withValues(alpha: 0.08)
      ..style = PaintingStyle.fill;
    final p2 = Path()
      ..moveTo(0, h)
      ..quadraticBezierTo(w * 0.24, h * 0.54, w * 0.52, h)
      ..close();
    canvas.drawPath(p2, glow);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
