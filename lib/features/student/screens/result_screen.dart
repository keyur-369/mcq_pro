import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mcq_test_app/core/navigation/app_router.dart';
import 'package:mcq_test_app/core/services/pdf_export_service.dart';
import 'package:mcq_test_app/core/services/supabase_service.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/core/widgets/cached_base64_image.dart';
import 'package:mcq_test_app/core/widgets/formula_text.dart';
import 'package:mcq_test_app/features/admin/screens/admin_dashboard.dart';
import 'package:mcq_test_app/features/student/navigation/student_web_navigation.dart';
import 'package:mcq_test_app/features/student/screens/student_dashboard.dart';
import 'package:mcq_test_app/features/student/widgets/result_report_components.dart';
import 'package:mcq_test_app/features/student/widgets/student_dashboard_components.dart';
import 'package:mcq_test_app/features/student/widgets/student_web_shell.dart';
import 'package:mcq_test_app/features/teacher/screens/teacher_dashboard.dart';
import 'package:mcq_test_app/models/app_user.dart';
import 'package:mcq_test_app/models/question.dart';
import 'package:mcq_test_app/models/test.dart';

class ResultScreen extends StatefulWidget {
  const ResultScreen({
    super.key,
    required this.score,
    required this.total,
    required this.questions,
    required this.selectedAnswers,
    this.test,
    this.studentName,
    this.rollNumber,
    this.isTeacher,
    this.embeddedInShell = false,
    this.onBackInShell,
    this.showSubmissionSuccess = false,
    this.studentInitialOverride,
    this.onBackToDashboardOverride,
  });

  final int score;
  final int total;
  final List<Question> questions;
  final Map<String, String> selectedAnswers;
  final Test? test;
  final String? studentName;
  final String? rollNumber;
  final bool? isTeacher;
  final bool embeddedInShell;
  final VoidCallback? onBackInShell;

  /// True only immediately following successful submission on [TestTakingScreen].
  final bool showSubmissionSuccess;

  @visibleForTesting
  final String? studentInitialOverride;

  @visibleForTesting
  final VoidCallback? onBackToDashboardOverride;

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  static const double _mobileMaxWidth = 600.0;
  static const double _maxContentWidth = 1100.0;

  bool _isDownloadingPdf = false;
  bool _isTeacher = false;
  bool _isNavigatingBack = false;
  AppUser? _currentUserProfile;

  @override
  void initState() {
    super.initState();
    if (widget.isTeacher != null) {
      _isTeacher = widget.isTeacher!;
    }
    _resolveUserRole();
  }

  Future<void> _resolveUserRole() async {
    try {
      final user = SupabaseService().currentUser;
      if (user != null) {
        final metaRole = user.userMetadata?['role']
            ?.toString()
            .toLowerCase()
            .trim();
        if (metaRole == 'teacher' || metaRole == 'admin') {
          if (mounted) setState(() => _isTeacher = true);
        }
        final profile = await SupabaseService().getUserProfile(user.id);
        if (profile != null && mounted) {
          setState(() {
            _currentUserProfile = profile;
            if (profile.isTeacher || profile.isAdmin) _isTeacher = true;
          });
        }
      }
    } catch (_) {}
  }

  String _resolvedStudentInitial() {
    final override = widget.studentInitialOverride?.trim() ?? '';
    if (override.isNotEmpty) return override[0].toUpperCase();
    final passedName = widget.studentName?.trim() ?? '';
    if (passedName.isNotEmpty) return passedName[0].toUpperCase();
    final profName = _currentUserProfile?.name?.trim() ?? '';
    if (profName.isNotEmpty) return profName[0].toUpperCase();
    try {
      final authName =
          SupabaseService().currentUser?.userMetadata?['name']
              ?.toString()
              .trim() ??
          '';
      if (authName.isNotEmpty) return authName[0].toUpperCase();
    } catch (_) {}
    return 'S';
  }

  int _computeIncorrectCount() {
    if (widget.questions.isEmpty ||
        (widget.selectedAnswers.isEmpty && widget.score > 0)) {
      return math.max(0, widget.total - widget.score);
    }
    int incorrect = 0;
    for (final q in widget.questions) {
      final ans = (widget.selectedAnswers[q.id] ?? '').trim().toUpperCase();
      final correct = q.correctAnswer.trim().toUpperCase();
      if (ans.isNotEmpty && ans != correct) {
        incorrect++;
      }
    }
    return incorrect;
  }

  int _computeUnansweredCount() {
    if (widget.questions.isEmpty ||
        (widget.selectedAnswers.isEmpty && widget.score > 0)) {
      return 0;
    }
    int unanswered = 0;
    for (final q in widget.questions) {
      final ans = (widget.selectedAnswers[q.id] ?? '').trim();
      if (ans.isEmpty) {
        unanswered++;
      }
    }
    return unanswered;
  }

  Future<void> _downloadSolutionsPdf() async {
    setState(() => _isDownloadingPdf = true);
    try {
      final supabase = SupabaseService();
      final user = supabase.currentUser;

      String name = widget.studentName ?? 'Student';
      String rollNo = widget.rollNumber ?? 'N/A';

      if (user != null &&
          (widget.studentName == null || widget.rollNumber == null)) {
        final profile = await supabase.getUserProfile(user.id);
        if (profile != null && profile.isStudent) {
          name = profile.name ?? profile.email;
          rollNo = profile.rollNo ?? 'N/A';
        }
      }

      final fallbackTest =
          widget.test ??
          Test(
            teacherId: '',
            studentClass: '11',
            medium: 'English',
            subject: 'General Assessment',
            topic: 'Test Solutions',
            level: 'Boards',
            duration: 30,
            status: TestStatus.published,
          );

      final filePath = await PdfExportService.generateAndSaveSolutionPdf(
        test: fallbackTest,
        questions: widget.questions,
        selectedAnswers: widget.selectedAnswers,
        score: widget.score,
        total: widget.total,
        studentName: name,
        rollNumber: rollNo,
      );

      if (mounted) {
        final tokens = ResultThemeTokens.resolve(context);
        if (filePath != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Solution report saved: $filePath'),
              backgroundColor: tokens.correctGreen,
              behavior: SnackBarBehavior.floating,
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Download was cancelled')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        final tokens = ResultThemeTokens.resolve(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('PDF generation failed: $e'),
            backgroundColor: tokens.incorrectRed,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isDownloadingPdf = false);
    }
  }

  Future<void> _handleBackToDashboard() async {
    if (_isNavigatingBack) return;
    setState(() => _isNavigatingBack = true);

    if (widget.onBackToDashboardOverride != null) {
      widget.onBackToDashboardOverride!.call();
      return;
    }

    bool isTeacher = widget.isTeacher ?? _isTeacher;
    bool isAdmin = false;
    AppUser? profile = _currentUserProfile;

    if (!isTeacher) {
      try {
        final user = SupabaseService().currentUser;
        if (user != null) {
          final metaRole = user.userMetadata?['role']
              ?.toString()
              .toLowerCase()
              .trim();
          if (metaRole == 'teacher') {
            isTeacher = true;
          } else if (metaRole == 'admin') {
            isAdmin = true;
          } else {
            profile ??= await SupabaseService().getUserProfile(user.id);
            if (profile != null) {
              if (profile.isTeacher) {
                isTeacher = true;
              } else if (profile.isAdmin) {
                isAdmin = true;
              }
            }
          }
        }
      } catch (_) {}
    }

    if (!mounted) return;

    if (widget.onBackInShell != null) {
      final nav = AppNavigationScope.read(context);
      if (nav != null) {
        nav.navigateStudent(const StudentWebLocation.dashboard());
      } else {
        widget.onBackInShell!.call();
      }
      return;
    }

    if (isTeacher) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          settings: const RouteSettings(name: '/teacher'),
          builder: (_) => TeacherDashboard(user: profile),
        ),
        (route) => false,
      );
    } else if (isAdmin) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          settings: const RouteSettings(name: '/admin'),
          builder: (_) => const AdminDashboard(),
        ),
        (route) => false,
      );
    } else {
      final coordinator = AppNavigationScope.read(context);
      final initialLoc = coordinator?.enterStudent(profile);
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          settings: RouteSettings(
            name: initialLoc?.path ?? '/student/dashboard',
          ),
          builder: (_) => StudentDashboard(
            user: profile,
            initialLocation: initialLoc,
          ),
        ),
        (route) => false,
      );
    }
  }

  void _handleHeaderBack(bool isEmbedded) {
    if (_isNavigatingBack) return;
    if (widget.onBackInShell != null) {
      widget.onBackInShell!.call();
      return;
    }
    if (isEmbedded) {
      AppNavigationScope.read(
        context,
      )?.navigateDestination(StudentWebDestination.performance);
      return;
    }
    if (Navigator.canPop(context)) {
      _isNavigatingBack = true;
      Navigator.pop(context);
      return;
    }
    _handleBackToDashboard();
  }

  @override
  Widget build(BuildContext context) {
    final percentage = widget.total == 0
        ? 0.0
        : (widget.score / widget.total) * 100.0;
    final tokens = ResultThemeTokens.resolve(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isEmbedded =
        widget.embeddedInShell || StudentWebShellScope.maybeOf(context) != null;

    Widget wrapBackground(Widget child) {
      if (isDark) {
        return ColoredBox(color: tokens.lightBlueBg, child: child);
      }
      return StudentArcticBackground(child: child);
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final viewportWidth = MediaQuery.sizeOf(context).width;
        final isMobile = isEmbedded
            ? viewportWidth < _mobileMaxWidth
            : constraints.maxWidth < _mobileMaxWidth;

        final header = ResultReportHeader(
          isMobile: isMobile,
          embeddedInShell: isEmbedded,
          studentInitial: _resolvedStudentInitial(),
          maxWidth: _maxContentWidth,
          onBack: () => _handleHeaderBack(isEmbedded),
        );

        final bodyContent = _buildReportBodyContent(
          tokens: tokens,
          percentage: percentage,
          isMobile: isMobile,
          isEmbedded: isEmbedded,
        );

        if (isEmbedded && !isMobile) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              header,
              const SizedBox(height: 16),
              Expanded(
                child: Scrollbar(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.only(bottom: 28),
                    child: bodyContent,
                  ),
                ),
              ),
            ],
          );
        }

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light,
          child: Scaffold(
            backgroundColor: tokens.lightBlueBg,
            body: wrapBackground(
              Column(
                children: [
                  header,
                  Expanded(
                    child: Scrollbar(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.fromLTRB(
                          isMobile ? 16 : 24,
                          isMobile ? 16 : 18,
                          isMobile ? 16 : 24,
                          24,
                        ),
                        child: SafeArea(
                          top: false,
                          bottom: isMobile,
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

  Widget _buildReportBodyContent({
    required ResultThemeTokens tokens,
    required double percentage,
    required bool isMobile,
    required bool isEmbedded,
  }) {
    final incorrectCount = _computeIncorrectCount();
    final unansweredCount = _computeUnansweredCount();
    final roundedAccuracy = percentage.round().clamp(0, 100);
    final effectiveIsTeacher = widget.isTeacher ?? _isTeacher;
    final sectionGap = isMobile ? 14.0 : 18.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.showSubmissionSuccess && !effectiveIsTeacher) ...[
          ResultSubmissionBanner(isMobile: isMobile),
          SizedBox(height: sectionGap),
        ],
        ResultScoreOverviewCard(
          score: widget.score,
          total: widget.total,
          percentage: percentage,
          isMobile: isMobile,
          isTeacher: effectiveIsTeacher,
          studentName: widget.studentName,
          test: widget.test,
        ),
        SizedBox(height: sectionGap),
        ResultStatsGrid(
          totalQuestions: widget.total,
          correctAnswers: widget.score,
          incorrectAnswers: incorrectCount,
          accuracyPercent: roundedAccuracy,
          isMobile: isMobile,
          unansweredCount: unansweredCount,
        ),
        SizedBox(height: sectionGap + 4),
        if (effectiveIsTeacher) ...[
          SizedBox(
            width: isMobile ? double.infinity : null,
            child: Center(
              child: SizedBox(
                width: isMobile ? double.infinity : 290,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _isDownloadingPdf ? null : _downloadSolutionsPdf,
                  icon: _isDownloadingPdf
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2.5,
                          ),
                        )
                      : const Icon(AppIcons.pdf, size: 20),
                  label: Text(
                    _isDownloadingPdf
                        ? 'Generating PDF...'
                        : 'Download Test with Solutions',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14.5,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: tokens.darkNavy,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        ResultBackToDashboardButton(
          isMobile: isMobile,
          isNavigating: _isNavigatingBack,
          onPressed: _handleBackToDashboard,
        ),
        if (widget.questions.isNotEmpty) ...[
          const SizedBox(height: 28),
          Row(
            children: [
              Text(
                'Review Questions',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: tokens.primaryText,
                  fontFamilyFallback: StudentArcticPalette.fontFallback,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: tokens.infoBlueBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: tokens.infoBlueBorder),
                ),
                child: Text(
                  '${widget.questions.length} Qs',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: tokens.primaryTeal,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: widget.questions.length,
            separatorBuilder: (_, _) => const SizedBox(height: 14),
            itemBuilder: (context, index) => _buildQuestionReview(
              tokens: tokens,
              question: widget.questions[index],
              questionNumber: index + 1,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildQuestionReview({
    required ResultThemeTokens tokens,
    required Question question,
    required int questionNumber,
  }) {
    final userAnswer = widget.selectedAnswers[question.id]?.trim().toUpperCase();
    final correctAnswer = question.correctAnswer.trim().toUpperCase();
    final isUnanswered = userAnswer == null || userAnswer.isEmpty;
    final isCorrect = !isUnanswered && userAnswer == correctAnswer;

    final Color statusColor = isCorrect
        ? tokens.correctGreen
        : (isUnanswered ? StudentArcticPalette.warningAmberText : tokens.incorrectRed);
    final Color statusBg = isCorrect
        ? tokens.correctBg
        : (isUnanswered ? StudentArcticPalette.warningBackground : tokens.incorrectBg);
    final String statusText = isCorrect
        ? 'Correct'
        : (isUnanswered ? 'Unanswered' : 'Incorrect');
    final IconData statusIcon = isCorrect
        ? AppIcons.checkCircle
        : (isUnanswered ? AppIcons.removeCircle : AppIcons.cancel);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: tokens.border),
        boxShadow: tokens.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: tokens.infoBlueBg,
                  shape: BoxShape.circle,
                  border: Border.all(color: tokens.infoBlueBorder),
                ),
                child: Text(
                  '$questionNumber',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                    color: tokens.primaryTeal,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: statusBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(statusIcon, color: statusColor, size: 13),
                    const SizedBox(width: 5),
                    Text(
                      statusText,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          FormulaText(
            question.questionText,
            style: TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w600,
              color: tokens.primaryText,
              height: 1.45,
              fontFamilyFallback: StudentArcticPalette.fontFallback,
            ),
          ),
          if (question.imageUrl != null && question.imageUrl!.trim().isNotEmpty)
            _buildQuestionImage(question.imageUrl!, tokens: tokens),
          const SizedBox(height: 16),
          _buildOptionRow(
            tokens,
            'A',
            question.optionA,
            question.correctAnswer,
            userAnswer,
          ),
          const SizedBox(height: 8),
          _buildOptionRow(
            tokens,
            'B',
            question.optionB,
            question.correctAnswer,
            userAnswer,
          ),
          const SizedBox(height: 8),
          _buildOptionRow(
            tokens,
            'C',
            question.optionC,
            question.correctAnswer,
            userAnswer,
          ),
          const SizedBox(height: 8),
          _buildOptionRow(
            tokens,
            'D',
            question.optionD,
            question.correctAnswer,
            userAnswer,
          ),
          if (question.explanation.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: tokens.infoBlueBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: tokens.infoBlueBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        AppIcons.lightbulb,
                        color: tokens.primaryTeal,
                        size: 18,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Explanation & Solution',
                        style: TextStyle(
                          color: tokens.primaryTeal,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  FormulaText(
                    question.explanation,
                    style: TextStyle(
                      color: tokens.secondaryText,
                      height: 1.5,
                      fontSize: 13.5,
                      fontFamilyFallback: StudentArcticPalette.fontFallback,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildOptionRow(
    ResultThemeTokens tokens,
    String key,
    String text,
    String correct,
    String? user,
  ) {
    final normKey = key.trim().toUpperCase();
    final isCorrect = normKey == correct.trim().toUpperCase();
    final isSelected = normKey == (user ?? '').trim().toUpperCase();

    Color bgColor = tokens.softBlueSurface;
    Color borderColor = tokens.border;
    Color textColor = tokens.secondaryText;
    IconData? icon;

    if (isCorrect) {
      bgColor = tokens.correctBg;
      borderColor = tokens.correctGreen;
      textColor = tokens.correctGreen;
      icon = AppIcons.checkCircle;
    } else if (isSelected) {
      bgColor = tokens.incorrectBg;
      borderColor = tokens.incorrectRed;
      textColor = tokens.incorrectRed;
      icon = AppIcons.cancel;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: borderColor,
          width: (isCorrect || isSelected) ? 1.4 : 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: textColor.withValues(
                alpha: (isCorrect || isSelected) ? 0.12 : 0.06,
              ),
              shape: BoxShape.circle,
            ),
            child: Text(
              key,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: textColor,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FormulaText(
              text,
              style: TextStyle(
                color: textColor,
                fontSize: 13.5,
                fontWeight: (isCorrect || isSelected)
                    ? FontWeight.w700
                    : FontWeight.w500,
                fontFamilyFallback: StudentArcticPalette.fontFallback,
              ),
            ),
          ),
          if (icon != null) ...[
            const SizedBox(width: 8),
            Icon(icon, color: textColor, size: 17),
          ],
        ],
      ),
    );
  }

  Widget _buildQuestionImage(
    String imageSource, {
    required ResultThemeTokens tokens,
  }) {
    Widget imgWidget;
    final trimmed = imageSource.trim();
    if (trimmed.startsWith('data:image') ||
        (trimmed.length > 50 &&
            !trimmed.contains(' ') &&
            !trimmed.startsWith('http://') &&
            !trimmed.startsWith('https://'))) {
      if (CachedBase64Image.decodeAndCache(trimmed) == null) {
        return const SizedBox.shrink();
      }
      imgWidget = CachedBase64Image(
        key: ValueKey(trimmed.hashCode),
        source: trimmed,
        fit: BoxFit.contain,
      );
    } else if (trimmed.startsWith('http://') ||
        trimmed.startsWith('https://')) {
      imgWidget = CachedNetworkImage(
        imageUrl: trimmed,
        fit: BoxFit.contain,
        placeholder: (_, _) => Center(
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: tokens.primaryTeal,
          ),
        ),
        errorWidget: (_, _, _) => Icon(
          AppIcons.brokenImage,
          color: tokens.secondaryText,
        ),
      );
    } else {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.only(top: 12),
      constraints: const BoxConstraints(maxHeight: 200),
      width: double.infinity,
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: tokens.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Center(child: imgWidget),
    );
  }
}
