import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mcq_test_app/core/services/supabase_service.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/core/theme/app_text_styles.dart';
import 'package:mcq_test_app/features/admin/screens/admin_edit_student_screen.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_theme.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_arctic_background.dart';
import 'package:mcq_test_app/features/admin/widgets/student_details_components.dart';
import 'package:mcq_test_app/features/admin/widgets/student_progress_chart.dart';
import 'package:mcq_test_app/features/student/screens/result_screen.dart';
import 'package:mcq_test_app/models/app_user.dart';
import 'package:mcq_test_app/models/test.dart';

class AdminStudentDetailsScreen extends StatefulWidget {
  final AppUser student;
  final ValueChanged<bool>? onStatusChanged;
  final VoidCallback? onResetPassword;

  /// Optional test seams used in offline widget tests without touching live Supabase.
  @visibleForTesting
  final Future<AppUser?> Function(String studentId)? studentLoaderOverride;
  @visibleForTesting
  final Future<List<Map<String, dynamic>>> Function(String studentId)?
  attemptsLoaderOverride;
  @visibleForTesting
  final Future<List<Test>> Function({
    required String studentClass,
    required String division,
    required String medium,
    String? studentGroup,
  })?
  eligibleTestsLoaderOverride;
  @visibleForTesting
  final Future<int> Function(String testId)? questionCountLoaderOverride;
  @visibleForTesting
  final Future<void> Function(String studentId, bool isActive)?
  statusUpdaterOverride;
  @visibleForTesting
  final Future<void> Function(String studentId, String newRollNo)?
  rollNumberUpdaterOverride;
  @visibleForTesting
  final Future<void> Function({
    required String userId,
    required String email,
    required String newPassword,
    required bool mustChangePassword,
  })?
  passwordResetterOverride;
  @visibleForTesting
  final Widget Function(AppUser student)? editScreenBuilderOverride;
  @visibleForTesting
  final ValueChanged<Map<String, dynamic>>? attemptReviewOverride;

  const AdminStudentDetailsScreen({
    super.key,
    required this.student,
    this.onStatusChanged,
    this.onResetPassword,
    this.studentLoaderOverride,
    this.attemptsLoaderOverride,
    this.eligibleTestsLoaderOverride,
    this.questionCountLoaderOverride,
    this.statusUpdaterOverride,
    this.rollNumberUpdaterOverride,
    this.passwordResetterOverride,
    this.editScreenBuilderOverride,
    this.attemptReviewOverride,
  });

  @override
  State<AdminStudentDetailsScreen> createState() =>
      _AdminStudentDetailsScreenState();
}

class _AdminStudentDetailsScreenState extends State<AdminStudentDetailsScreen>
    with SingleTickerProviderStateMixin {
  final SupabaseService _supabase = SupabaseService();
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _leftColumnKey = GlobalKey();
  final GlobalKey _rightColumnKey = GlobalKey();

  late AppUser _student;
  late TabController _tabController;

  bool _isLoading = true;
  String? _errorMessage;

  List<Map<String, dynamic>> _attempts = [];
  List<Test> _eligibleTests = [];
  List<Test> _pendingTests = [];
  List<ProgressPoint> _chartPoints = [];

  final Map<String, int> _testQuestionCounts = {};

  // Persisted UI state across scroll & resize
  int _activeTabIndex = _tabPending;
  bool _academicExpandedMobile = false;
  bool _performanceExpandedMobile = false;
  final Map<String, bool> _expandedSubjects = {};

  static const double _mobileMaxWidth = 600;
  static const double _desktopMinWidth = 1024;
  static const double _maxContentWidth = 1600;

  static const int _tabPending = 0;
  static const int _tabAttempted = 1;

  @override
  void initState() {
    super.initState();
    _student = widget.student;
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(_onTabChanged);
    _loadAllStudentData();
  }

  void _onTabChanged() {
    if (_tabController.index != _activeTabIndex && mounted) {
      setState(() => _activeTabIndex = _tabController.index);
    }
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // ═════════════════════════ LOGIC (preserved) ═════════════════════════

  Future<void> _loadAllStudentData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // 1. Fetch fresh student profile in case status or password changed
      final updatedProfile =
          await (widget.studentLoaderOverride?.call(_student.id) ??
              _supabase.getUserProfile(_student.id));
      if (updatedProfile != null && mounted) {
        _student = updatedProfile;
      }

      // 2. Fetch attempts
      final rawAttempts =
          await (widget.attemptsLoaderOverride?.call(_student.id) ??
              _supabase.getStudentAttemptsByStudentId(_student.id));

      // 3. Fetch eligible published tests for this student's class, div, medium, and group
      final eligible =
          await (widget.eligibleTestsLoaderOverride?.call(
                studentClass: _student.studentClass ?? '11',
                division: _student.division ?? '',
                medium: _student.medium ?? 'English',
                studentGroup: _student.studentGroup,
              ) ??
              _supabase.getEligiblePublishedTestsForStudentProfile(
                studentClass: _student.studentClass ?? '11',
                division: _student.division ?? '',
                medium: _student.medium ?? 'English',
                studentGroup: _student.studentGroup,
              ));

      // 4. Identify attempted test IDs
      final attemptedTestIds = <String>{};
      for (final att in rawAttempts) {
        final tId = att['test_id']?.toString() ?? '';
        if (tId.isNotEmpty) {
          attemptedTestIds.add(tId);
        }
      }

      // 5. Eligible tests that haven't been attempted yet (Pending Tests)
      final pending = eligible
          .where((t) => !attemptedTestIds.contains(t.id))
          .toList();

      // Fetch exact question count for each attempted test in parallel
      await Future.wait(
        attemptedTestIds.map((tId) async {
          try {
            if (widget.questionCountLoaderOverride != null) {
              _testQuestionCounts[tId] =
                  await widget.questionCountLoaderOverride!(tId);
            } else {
              final qs = await _supabase.getTestQuestions(tId);
              _testQuestionCounts[tId] = qs.length;
            }
          } catch (_) {}
        }),
      );

      // 6. Build chart data points
      final List<ProgressPoint> points = [];
      for (final att in rawAttempts) {
        final testData = att['tests'];
        final score = att['score'] is int
            ? att['score'] as int
            : int.tryParse(att['score']?.toString() ?? '') ?? 0;
        final submittedAtStr = att['submitted_at']?.toString();
        final submittedAt = submittedAtStr != null
            ? DateTime.tryParse(submittedAtStr) ?? DateTime.now()
            : DateTime.now();

        String testTitle = 'MCQ Test';
        String testSubject = 'General';
        String testId = att['test_id']?.toString() ?? '';

        if (testData is Map<String, dynamic>) {
          testTitle = testData['topic']?.toString() ?? testTitle;
          testSubject = testData['subject']?.toString() ?? testSubject;
          testId = testData['id']?.toString() ?? testId;
        }

        int totalQuestions = score > 0 ? score : 10;
        if (_testQuestionCounts.containsKey(testId)) {
          totalQuestions = _testQuestionCounts[testId]!;
        } else {
          totalQuestions = math.max(score, 20);
        }

        final double pct = totalQuestions > 0
            ? ((score / totalQuestions) * 100).clamp(0.0, 100.0)
            : 0.0;

        points.add(
          ProgressPoint(
            testId: testId,
            title: testTitle,
            subject: testSubject,
            score: score,
            totalQuestions: totalQuestions,
            percentage: pct,
            date: submittedAt,
          ),
        );
      }

      if (mounted) {
        setState(() {
          _attempts = rawAttempts;
          _eligibleTests = eligible;
          _pendingTests = pending;
          _chartPoints = points;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading student details: $e');
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _toggleStatus(bool newStatus) async {
    try {
      await (widget.statusUpdaterOverride?.call(_student.id, newStatus) ??
          _supabase.setStudentStatus(_student.id, newStatus));
      if (!mounted) return;
      setState(() {
        _student = _student.copyWith(isActive: newStatus);
      });
      widget.onStatusChanged?.call(newStatus);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              '${_student.name ?? _student.email} is now ${newStatus ? "Active" : "Disabled"}',
            ),
            backgroundColor: newStatus
                ? AdminArcticPalette.success
                : AdminArcticPalette.warning,
          ),
        );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text('Failed to update student status: $e'),
              backgroundColor: AdminArcticPalette.error,
            ),
          );
      }
    }
  }

  Future<void> _openEditStudentScreen() async {
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) =>
            widget.editScreenBuilderOverride?.call(_student) ??
            AdminEditStudentScreen(student: _student),
      ),
    );
    if (updated == true) {
      _loadAllStudentData();
    }
  }

  void _showResetPasswordDialog() {
    final passController = TextEditingController(text: '123456');
    showDialog<void>(
      context: context,
      builder: (ctx) => AdminArcticThemeScope(
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text('Reset Password: ${_student.name ?? _student.email}'),
          content: SingleChildScrollView(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Enter a temporary password. The student will be prompted to set a new password upon login:',
                    style: AppTextStyles.supporting,
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: passController,
                          decoration: const InputDecoration(
                            labelText: 'Temporary Password',
                            prefixIcon: Icon(AppIcons.lockOutline),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      IconButton(
                        icon: const Icon(
                          AppIcons.copy,
                          color: AdminArcticPalette.oceanBlue,
                        ),
                        tooltip: 'Copy',
                        onPressed: () {
                          Clipboard.setData(
                            ClipboardData(text: passController.text.trim()),
                          );
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Password copied to clipboard'),
                              duration: Duration(seconds: 2),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AdminArcticPalette.oceanBlue,
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                Navigator.pop(ctx);
                final newPass = passController.text.trim();
                try {
                  if (widget.passwordResetterOverride != null) {
                    await widget.passwordResetterOverride!(
                      userId: _student.id,
                      email: _student.email,
                      newPassword: newPass,
                      mustChangePassword: true,
                    );
                  } else {
                    await _supabase.adminSetUserPassword(
                      userId: _student.id,
                      email: _student.email,
                      newPassword: newPass,
                      mustChangePassword: true,
                    );
                  }
                  Clipboard.setData(
                    ClipboardData(
                      text:
                          'Email: ${_student.email}\nTemporary Password: $newPass',
                    ),
                  );
                  if (!mounted) return;
                  setState(() {
                    _student = _student.copyWith(mustChangePassword: true);
                  });

                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Password reset! Copied ${_student.email} credentials.',
                      ),
                      backgroundColor: AdminArcticPalette.success,
                      duration: const Duration(seconds: 4),
                    ),
                  );
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Error resetting password: $e'),
                        backgroundColor: AdminArcticPalette.error,
                      ),
                    );
                  }
                }
              },
              child: const Text('Reset & Copy'),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditRollNumberDialog() {
    final controller = TextEditingController(text: _student.rollNo ?? '');
    showDialog<void>(
      context: context,
      builder: (ctx) {
        bool isSaving = false;
        return AdminArcticThemeScope(
          child: StatefulBuilder(
            builder: (ctx, setDialogState) {
              return AlertDialog(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                title: const Row(
                  children: [
                    Icon(
                      AppIcons.badgeOutline,
                      color: AdminArcticPalette.oceanBlue,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Edit Roll Number',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                content: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Assign a unique roll number for ${_student.name ?? "this student"}:',
                        style: AppTextStyles.supporting,
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: controller,
                        keyboardType: TextInputType.text,
                        autofocus: true,
                        decoration: InputDecoration(
                          labelText: 'Roll Number',
                          hintText: 'e.g. 1, 2, 42',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: isSaving ? null : () => Navigator.pop(ctx),
                    child: const Text('Cancel'),
                  ),
                  ElevatedButton(
                    onPressed: isSaving
                        ? null
                        : () async {
                            final newRoll = controller.text.trim();
                            if (newRoll.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Roll number cannot be empty'),
                                  backgroundColor: AdminArcticPalette.error,
                                ),
                              );
                              return;
                            }
                            setDialogState(() => isSaving = true);
                            try {
                              await (widget.rollNumberUpdaterOverride?.call(
                                    _student.id,
                                    newRoll,
                                  ) ??
                                  _supabase.updateStudentRollNumber(
                                    _student.id,
                                    newRoll,
                                  ));
                              if (!ctx.mounted || !mounted) return;
                              setState(() {
                                _student = _student.copyWith(rollNo: newRoll);
                              });
                              Navigator.pop(ctx);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Roll number updated to #$newRoll',
                                  ),
                                  backgroundColor: AdminArcticPalette.success,
                                ),
                              );
                            } catch (e) {
                              if (mounted) {
                                setDialogState(() => isSaving = false);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Failed to update roll number: $e',
                                    ),
                                    backgroundColor: AdminArcticPalette.error,
                                  ),
                                );
                              }
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AdminArcticPalette.oceanBlue,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: isSaving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Save'),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Future<void> _openAttemptReview(Map<String, dynamic> attempt) async {
    if (widget.attemptReviewOverride != null) {
      widget.attemptReviewOverride!(attempt);
      return;
    }

    final attemptId = attempt['id']?.toString() ?? '';
    final testData = attempt['tests'];
    final testId =
        (testData is Map ? testData['id']?.toString() : null) ??
        attempt['test_id']?.toString() ??
        '';
    final score = (attempt['score'] is int)
        ? attempt['score'] as int
        : (int.tryParse(attempt['score']?.toString() ?? '') ?? 0);

    Test? testModel;
    if (testData is Map<String, dynamic>) {
      testModel = Test.fromMap(testData);
    }

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: Card(
          child: Padding(
            padding: EdgeInsets.all(24.0),
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
        ),
      ),
    );

    try {
      final questions = await _supabase.getTestQuestions(testId);
      final selectedAnswers = await _supabase.getAttemptAnswers(attemptId);

      if (!mounted) return;
      Navigator.pop(context);

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ResultScreen(
            score: score,
            total: questions.length,
            questions: questions,
            selectedAnswers: selectedAnswers,
            test: testModel,
            studentName: _student.name,
            rollNumber: _student.rollNo,
            isTeacher: true,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to load test questions: $e'),
          backgroundColor: AdminArcticPalette.error,
        ),
      );
    }
  }

  void _selectTestsTab(int index) {
    if (_activeTabIndex == index && _tabController.index == index) return;
    _tabController.animateTo(index);
    setState(() => _activeTabIndex = index);
  }

  bool _isSubjectExpanded(int tabIndex, String subject, int groupIndex) {
    final key = '$tabIndex::$subject';
    return _expandedSubjects[key] ?? (groupIndex == 0);
  }

  void _toggleSubjectExpanded(int tabIndex, String subject, int groupIndex) {
    final key = '$tabIndex::$subject';
    final current = _isSubjectExpanded(tabIndex, subject, groupIndex);
    setState(() {
      _expandedSubjects[key] = !current;
    });
  }

  // ═════════════════════════ UI SECTIONS ═════════════════════════

  Map<String, int> get _pendingBySubject {
    final Map<String, int> counts = {};
    for (final t in _pendingTests) {
      counts[t.subject] = (counts[t.subject] ?? 0) + 1;
    }
    return counts;
  }

  double _stickyLeftOffset(double viewportHeight) {
    if (!_scrollController.hasClients ||
        _scrollController.positions.length != 1) {
      return 0.0;
    }
    final leftBox =
        _leftColumnKey.currentContext?.findRenderObject() as RenderBox?;
    final rightBox =
        _rightColumnKey.currentContext?.findRenderObject() as RenderBox?;
    if (leftBox == null ||
        rightBox == null ||
        !leftBox.hasSize ||
        !rightBox.hasSize) {
      return 0.0;
    }
    final leftH = leftBox.size.height;
    final rightH = rightBox.size.height;
    if (viewportHeight < leftH + 40 || rightH <= leftH) {
      return 0.0;
    }
    final maxOffset = math.max(0.0, rightH - leftH);
    return _scrollController.offset.clamp(0.0, maxOffset).toDouble();
  }

  Widget _buildTestsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StudentTestSegmentedControl(
          selectedIndex: _activeTabIndex,
          pendingCount: _pendingTests.length,
          attemptedCount: _attempts.length,
          onSelectTab: _selectTestsTab,
        ),
        const SizedBox(height: 14),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: KeyedSubtree(
            key: ValueKey<int>(_activeTabIndex),
            child: _activeTabIndex == _tabPending
                ? _buildPendingTestsList()
                : _buildAttemptsList(),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyTestsCard({
    required IconData icon,
    required Color color,
    required String title,
    required String message,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
      decoration: BoxDecoration(
        color: AdminArcticPalette.cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AdminArcticPalette.cardBorder),
        boxShadow: AdminArcticPalette.cardShadow,
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 28, color: color),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppTextStyles.itemTitle,
          ),
          const SizedBox(height: 4),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTextStyles.supportingMid,
          ),
        ],
      ),
    );
  }

  Widget _buildPendingTestsList() {
    if (_pendingTests.isEmpty) {
      return _buildEmptyTestsCard(
        icon: AppIcons.doneAll,
        color: AdminArcticPalette.success,
        title: 'All eligible tests attempted!',
        message:
            'The student has attempted all published tests for their class and group.',
      );
    }

    final Map<String, List<Test>> grouped = {};
    for (final t in _pendingTests) {
      grouped.putIfAbsent(t.subject, () => []).add(t);
    }

    final entries = grouped.entries.toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (int g = 0; g < entries.length; g++) ...[
          ExpandableSubjectSection(
            subject: entries[g].key,
            countLabel: '${entries[g].value.length} pending',
            isExpanded: _isSubjectExpanded(_tabPending, entries[g].key, g),
            onToggle: () =>
                _toggleSubjectExpanded(_tabPending, entries[g].key, g),
            isPending: true,
            children: [
              for (int i = 0; i < entries[g].value.length; i++)
                StudentTestCard.pending(
                  key: ValueKey<String>(
                    'pending_${entries[g].value[i].id}_$i',
                  ),
                  test: entries[g].value[i],
                ),
            ],
          ),
          if (g < entries.length - 1) const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _buildAttemptsList() {
    if (_attempts.isEmpty) {
      return _buildEmptyTestsCard(
        icon: AppIcons.assignmentOutline,
        color: AdminArcticPalette.textMuted,
        title: 'No tests attempted yet',
        message:
            'Tests taken by this student will appear here with question review.',
      );
    }

    final Map<String, List<int>> groupedIndices = {};
    for (int i = 0; i < _attempts.length; i++) {
      final testData = _attempts[i]['tests'];
      final subject =
          (testData is Map<String, dynamic>
                  ? testData['subject']?.toString()
                  : null)
              ?.trim() ??
          'General';
      final normalized = subject.isEmpty ? 'General' : subject;
      groupedIndices.putIfAbsent(normalized, () => []).add(i);
    }

    final entries = groupedIndices.entries.toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (int g = 0; g < entries.length; g++) ...[
          ExpandableSubjectSection(
            subject: entries[g].key,
            countLabel: '${entries[g].value.length} attempted',
            isExpanded: _isSubjectExpanded(_tabAttempted, entries[g].key, g),
            onToggle: () =>
                _toggleSubjectExpanded(_tabAttempted, entries[g].key, g),
            isPending: false,
            children: [
              for (final idx in entries[g].value) _buildAttemptTestCard(idx),
            ],
          ),
          if (g < entries.length - 1) const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _buildAttemptTestCard(int index) {
    final att = _attempts[index];
    final testData = att['tests'];
    final score = (att['score'] is int)
        ? att['score'] as int
        : int.tryParse(att['score']?.toString() ?? '') ?? 0;
    final submittedAtStr = att['submitted_at']?.toString();
    final submittedAt = submittedAtStr != null
        ? DateTime.tryParse(submittedAtStr)
        : null;

    Test? parsedTest;
    String topic = 'MCQ Test';
    String subject = 'General';
    String studentClass = _student.studentClass ?? '11';

    if (testData is Map<String, dynamic>) {
      parsedTest = Test.fromMap(testData);
      topic = parsedTest.topic;
      subject = parsedTest.subject;
      studentClass = parsedTest.studentClass;
    }

    final hasPoint = index < _chartPoints.length;
    final double pct = hasPoint ? _chartPoints[index].percentage : 0;
    final int totalQ = hasPoint ? _chartPoints[index].totalQuestions : 0;
    final attemptKey = att['id']?.toString() ?? 'attempt_$index';

    return StudentTestCard.attempted(
      key: ValueKey<String>('attempt_${attemptKey}_$index'),
      test: parsedTest,
      subjectLabel: subject,
      standardLabel: studentClass,
      topic: topic,
      score: score,
      totalQuestions: totalQ,
      percentage: pct,
      submittedAt: submittedAt,
      onTap: () => _openAttemptReview(att),
    );
  }

  Widget _buildErrorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                AppIcons.errorOutline,
                size: 48,
                color: AdminArcticPalette.error,
              ),
              const SizedBox(height: 12),
              const Text(
                'Could not load student details',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              Text(
                '$_errorMessage',
                textAlign: TextAlign.center,
                style: AppTextStyles.caption,
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _loadAllStudentData,
                icon: const Icon(AppIcons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ═════════════════════════ BUILD ═════════════════════════

  @override
  Widget build(BuildContext context) {
    final displayName =
        (_student.name != null && _student.name!.trim().isNotEmpty)
        ? _student.name!.trim()
        : 'Student';

    return AdminArcticThemeScope(
      child: Scaffold(
        backgroundColor: AdminArcticPalette.pageBackgroundTop,
        appBar: AppBar(
          flexibleSpace: const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AdminArcticPalette.deepArctic,
                  AdminArcticPalette.oceanBlue,
                ],
              ),
            ),
          ),
          leading: IconButton(
            icon: const Icon(AppIcons.arrowBack),
            tooltip: 'Back',
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            onPressed: () => Navigator.maybePop(context),
          ),
          title: Text(
            displayName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          actions: [
            IconButton(
              icon: const Icon(AppIcons.edit),
              tooltip: 'Edit Student Data',
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              onPressed: _openEditStudentScreen,
            ),
            IconButton(
              icon: const Icon(AppIcons.refresh),
              tooltip: 'Refresh',
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              onPressed: _loadAllStudentData,
            ),
          ],
        ),
        body: AdminArcticBackground(
          constrainContent: false,
          child: SafeArea(
            top: false,
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: AdminArcticPalette.oceanBlue,
                    ),
                  )
                : _errorMessage != null
                ? _buildErrorView()
                : LayoutBuilder(
                    builder: (context, constraints) {
                      final width = constraints.maxWidth;
                      final height = constraints.maxHeight;
                      final isMobile = width < _mobileMaxWidth;
                      final isDesktop = width >= _desktopMinWidth;

                      final hPad = isMobile ? 16.0 : (isDesktop ? 24.0 : 20.0);
                      final vPad = isMobile ? 16.0 : 20.0;
                      final sectionGap = isMobile
                          ? 14.0
                          : (width >= 1200 ? 22.0 : 18.0);

                      final profileCard = StudentProfileCard(
                        student: _student,
                        isMobile: isMobile,
                        onEditRollNumber: _showEditRollNumberDialog,
                        onResetPassword: _showResetPasswordDialog,
                        onToggleStatus: () => _toggleStatus(!_student.isActive),
                        onEditStudent: _openEditStudentScreen,
                      );

                      final testAvailabilityCard = TestAvailabilityCard(
                        student: _student,
                        attemptedCount: _attempts.length,
                        pendingCount: _pendingTests.length,
                        eligibleCount: _eligibleTests.length,
                        pendingBySubject: _pendingBySubject,
                        onSelectPendingTab: () => _selectTestsTab(_tabPending),
                        onSelectAttemptedTab: () =>
                            _selectTestsTab(_tabAttempted),
                        isMobile: isMobile,
                      );

                      final academicCard = AcademicProfileCard(
                        student: _student,
                        onEditStudent: _openEditStudentScreen,
                        collapsible: isMobile,
                        isExpanded: !isMobile || _academicExpandedMobile,
                        onToggleExpanded: () {
                          setState(
                            () => _academicExpandedMobile =
                                !_academicExpandedMobile,
                          );
                        },
                        isMobile: isMobile,
                      );

                      final performanceCard = PerformanceTrendCard(
                        dataPoints: _chartPoints,
                        collapsible: isMobile,
                        isExpanded: !isMobile || _performanceExpandedMobile,
                        onToggleExpanded: () {
                          setState(
                            () => _performanceExpandedMobile =
                                !_performanceExpandedMobile,
                          );
                        },
                        isMobile: isMobile,
                      );

                      final testsSection = _buildTestsSection();

                      final Widget bodyContent;
                      if (isDesktop) {
                        final availableInnerWidth = math.min(
                          _maxContentWidth,
                          width - hPad * 2,
                        );
                        final leftColWidth = math.min(
                          math.max(availableInnerWidth * 0.30, 290.0),
                          420.0,
                        );
                        final colGap = width >= 1200 ? 22.0 : 18.0;

                        bodyContent = Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: leftColWidth,
                              child: AnimatedBuilder(
                                animation: _scrollController,
                                builder: (context, child) {
                                  final dy = _stickyLeftOffset(height);
                                  return Padding(
                                    padding: EdgeInsets.only(top: dy),
                                    child: child,
                                  );
                                },
                                child: Column(
                                  key: _leftColumnKey,
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    profileCard,
                                    SizedBox(height: sectionGap),
                                    academicCard,
                                  ],
                                ),
                              ),
                            ),
                            SizedBox(width: colGap),
                            Expanded(
                              child: Column(
                                key: _rightColumnKey,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  testAvailabilityCard,
                                  SizedBox(height: sectionGap),
                                  performanceCard,
                                  SizedBox(height: sectionGap),
                                  testsSection,
                                ],
                              ),
                            ),
                          ],
                        );
                      } else if (isMobile) {
                        // Mobile order:
                        // 1. Student Profile -> 2. Test Availability ->
                        // 3. Academic Profile -> 4. Performance Trend -> 5. Pending/Attempted Tests
                        bodyContent = Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            profileCard,
                            SizedBox(height: sectionGap),
                            testAvailabilityCard,
                            SizedBox(height: sectionGap),
                            academicCard,
                            SizedBox(height: sectionGap),
                            performanceCard,
                            SizedBox(height: sectionGap),
                            testsSection,
                          ],
                        );
                      } else {
                        // Tablet portrait (600-1023px)
                        bodyContent = Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            profileCard,
                            SizedBox(height: sectionGap),
                            testAvailabilityCard,
                            SizedBox(height: sectionGap),
                            academicCard,
                            SizedBox(height: sectionGap),
                            performanceCard,
                            SizedBox(height: sectionGap),
                            testsSection,
                          ],
                        );
                      }

                      return RefreshIndicator(
                        onRefresh: _loadAllStudentData,
                        color: AdminArcticPalette.oceanBlue,
                        child: Scrollbar(
                          controller: _scrollController,
                          child: SingleChildScrollView(
                            controller: _scrollController,
                            physics: const AlwaysScrollableScrollPhysics(
                              parent: BouncingScrollPhysics(),
                            ),
                            padding: EdgeInsets.fromLTRB(
                              hPad,
                              vPad,
                              hPad,
                              32,
                            ),
                            child: Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: _maxContentWidth,
                                ),
                                child: bodyContent,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ),
      ),
    );
  }
}
