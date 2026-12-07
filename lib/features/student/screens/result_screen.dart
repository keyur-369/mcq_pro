import 'dart:convert';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:mcq_test_app/core/constants/app_colors.dart';
import 'package:mcq_test_app/core/services/pdf_export_service.dart';
import 'package:mcq_test_app/core/services/supabase_service.dart';
import 'package:mcq_test_app/core/widgets/animated_page.dart';
import 'package:mcq_test_app/core/widgets/app_card.dart';
import 'package:mcq_test_app/core/widgets/app_gradient_background.dart';
import 'package:mcq_test_app/core/widgets/app_section_title.dart';
import 'package:mcq_test_app/core/widgets/formula_text.dart';
import 'package:mcq_test_app/models/app_user.dart';
import 'package:mcq_test_app/models/question.dart';
import 'package:mcq_test_app/models/test.dart';
import 'package:mcq_test_app/features/student/screens/student_dashboard.dart';
import 'package:mcq_test_app/features/teacher/screens/teacher_dashboard.dart';
import 'package:mcq_test_app/features/admin/screens/admin_dashboard.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/core/widgets/app_lottie.dart';

class ResultScreen extends StatefulWidget {
  final int score;
  final int total;
  final List<Question> questions;
  final Map<String, String> selectedAnswers;
  final Test? test;
  final String? studentName;
  final String? rollNumber;
  final bool? isTeacher;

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
  });

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  bool _isDownloadingPdf = false;
  bool _isTeacher = false;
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

  void _downloadSolutionsPdf() async {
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
        if (filePath != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('🎉 Solution report saved: $filePath'),
              backgroundColor: AppColors.success,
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('PDF generation failed: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isDownloadingPdf = false);
    }
  }

  Future<void> _handleBackToDashboard() async {
    bool isTeacher = widget.isTeacher ?? _isTeacher;
    bool isAdmin = false;
    AppUser? profile = _currentUserProfile;

    if (!isTeacher) {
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
          try {
            profile ??= await SupabaseService().getUserProfile(user.id);
            if (profile != null) {
              if (profile.isTeacher) {
                isTeacher = true;
              } else if (profile.isAdmin) {
                isAdmin = true;
              }
            }
          } catch (_) {}
        }
      }
    }

    if (!mounted) return;

    if (isTeacher) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => TeacherDashboard(user: profile)),
        (route) => false,
      );
    } else if (isAdmin) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const AdminDashboard()),
        (route) => false,
      );
    } else {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => StudentDashboard(user: profile)),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final percentage = widget.total == 0
        ? 0.0
        : (widget.score / widget.total) * 100;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Performance Report'),
        automaticallyImplyLeading: false,
        leading: Navigator.canPop(context)
            ? IconButton(
                icon: const Icon(AppIcons.backChevron),
                onPressed: () => Navigator.pop(context),
              )
            : null,
      ),
      body: AppGradientBackground(
        child: SafeArea(
          child: AnimatedPage(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              children: [
                _buildScoreOverview(context, percentage),
                const SizedBox(height: 20),
                _buildAnalysisSummary(),
                const SizedBox(height: 24),

                if (_isTeacher) ...[
                  // Download Test with Solutions Button (teachers/admins only)
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: _isDownloadingPdf
                          ? null
                          : _downloadSolutionsPdf,
                      icon: _isDownloadingPdf
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2.5,
                              ),
                            )
                          : const Icon(AppIcons.pdf, size: 22),
                      label: Text(
                        _isDownloadingPdf
                            ? 'Generating PDF...'
                            : 'Download Test with Solutions',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 4,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],

                // Back to Dashboard Button
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: OutlinedButton.icon(
                    onPressed: _handleBackToDashboard,
                    icon: const Icon(AppIcons.home, size: 20),
                    label: const Text(
                      'Back to Dashboard',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ),
                if (_isTeacher) ...[
                  const SizedBox(height: 36),

                  // Questions Review Header (teachers/admins only — hidden from students)
                  Row(
                    children: [
                      const AppSectionTitle(title: 'Review Questions'),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${widget.questions.length} Qs',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: widget.questions.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 16),
                    itemBuilder: (context, index) {
                      return _buildQuestionReview(
                        context,
                        widget.questions[index],
                        index + 1,
                      );
                    },
                  ),
                ],
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildScoreOverview(BuildContext context, double percentage) {
    final remark = percentage >= 80
        ? 'Exceptional Work!'
        : (percentage >= 50 ? 'Good Effort!' : 'Keep Practicing!');
    final remarkIcon = percentage >= 80
        ? AppIcons.trophy
        : (percentage >= 50 ? AppIcons.thumbUp : AppIcons.trendingUp);

    return Container(
      padding: const EdgeInsets.fromLTRB(28, 30, 28, 28),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: AppColors.primaryGradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.35),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(remarkIcon, color: Colors.white, size: 22),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        remark,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  (_isTeacher || widget.isTeacher == true)
                      ? (widget.studentName != null &&
                                widget.studentName!.trim().isNotEmpty
                            ? '${widget.studentName} answered ${widget.score} out of ${widget.total} questions correctly.'
                            : 'Student correctly answered ${widget.score} out of ${widget.total} questions.')
                      : 'You correctly answered ${widget.score} out of ${widget.total} questions.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 20),
          SizedBox(
            width: 136,
            height: 136,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Behind the ring, and only when the result is worth marking.
                // Sized past the ring so the rings can expand beyond it.
                if (percentage >= 80)
                  AppLottie(
                    name: 'celebrate',
                    fallbackIcon: AppIcons.trophy,
                    size: 136,
                    tone: Colors.white,
                    semanticLabel: 'Well done',
                  ),
                SizedBox(
                  width: 100,
                  height: 100,
                  child: CircularProgressIndicator(
                    value: widget.total == 0 ? 0 : widget.score / widget.total,
                    strokeWidth: 9,
                    strokeCap: StrokeCap.round,
                    backgroundColor: Colors.white.withValues(alpha: 0.2),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      Colors.white,
                    ),
                  ),
                ),
                Text(
                  '${widget.score}/${widget.total}',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnalysisSummary() {
    return Row(
      children: [
        Expanded(
          child: _statTile(
            icon: AppIcons.checkCircle,
            color: AppColors.success,
            value: '${widget.score}',
            label: 'Correct',
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: _statTile(
            icon: AppIcons.cancel,
            color: AppColors.error,
            value: '${widget.total - widget.score}',
            label: 'Wrong',
          ),
        ),
      ],
    );
  }

  Widget _statTile({
    required IconData icon,
    required Color color,
    required String value,
    required String label,
  }) {
    return AppCard(
      color: color.withValues(alpha: 0.05),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionReview(
    BuildContext context,
    Question question,
    int questionNumber,
  ) {
    final userAnswer = widget.selectedAnswers[question.id];
    final isCorrect = userAnswer == question.correctAnswer;
    final isUnanswered = userAnswer == null || userAnswer.isEmpty;

    Color statusColor = isCorrect
        ? AppColors.success
        : (isUnanswered ? AppColors.warning : AppColors.error);
    String statusText = isCorrect
        ? 'Correct'
        : (isUnanswered ? 'Unanswered' : 'Incorrect');
    IconData statusIcon = isCorrect
        ? AppIcons.checkCircle
        : (isUnanswered ? AppIcons.removeCircle : AppIcons.cancel);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '$questionNumber',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                    color: AppColors.primary,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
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
            style: const TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
              height: 1.45,
            ),
          ),
          if (question.imageUrl != null && question.imageUrl!.trim().isNotEmpty)
            _buildQuestionImage(question.imageUrl!),
          const SizedBox(height: 18),
          _buildOptionRow(
            'A',
            question.optionA,
            question.correctAnswer,
            userAnswer,
          ),
          const SizedBox(height: 8),
          _buildOptionRow(
            'B',
            question.optionB,
            question.correctAnswer,
            userAnswer,
          ),
          const SizedBox(height: 8),
          _buildOptionRow(
            'C',
            question.optionC,
            question.correctAnswer,
            userAnswer,
          ),
          const SizedBox(height: 8),
          _buildOptionRow(
            'D',
            question.optionD,
            question.correctAnswer,
            userAnswer,
          ),
          if (question.explanation.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.2),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        AppIcons.lightbulb,
                        color: AppColors.primary,
                        size: 18,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Explanation & Solution',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  FormulaText(
                    question.explanation,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      height: 1.5,
                      fontSize: 13.5,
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
    String key,
    String text,
    String correct,
    String? user,
  ) {
    final isCorrect = key == correct;
    final isSelected = key == user;

    Color bgColor = AppColors.background;
    Color borderColor = AppColors.border;
    Color textColor = AppColors.textSecondary;
    IconData? icon;

    if (isCorrect) {
      bgColor = AppColors.success.withValues(alpha: 0.05);
      borderColor = AppColors.success;
      textColor = AppColors.success;
      icon = AppIcons.checkCircle;
    } else if (isSelected) {
      bgColor = AppColors.error.withValues(alpha: 0.05);
      borderColor = AppColors.error;
      textColor = AppColors.error;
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

  Widget _buildQuestionImage(String imageSource) {
    Widget imgWidget;
    final trimmed = imageSource.trim();
    if (trimmed.startsWith('data:image')) {
      final commaIdx = trimmed.indexOf(',');
      final b64 = commaIdx != -1 ? trimmed.substring(commaIdx + 1) : trimmed;
      try {
        final bytes = base64Decode(b64.replaceAll(RegExp(r'\s+'), ''));
        imgWidget = Image.memory(bytes, fit: BoxFit.contain);
      } catch (e) {
        return const SizedBox.shrink();
      }
    } else if (trimmed.startsWith('http://') ||
        trimmed.startsWith('https://')) {
      imgWidget = CachedNetworkImage(
        imageUrl: trimmed,
        fit: BoxFit.contain,
        placeholder: (_, __) =>
            const Center(child: CircularProgressIndicator(strokeWidth: 2)),
        errorWidget: (_, __, ___) =>
            const Icon(AppIcons.brokenImage, color: AppColors.textMuted),
      );
    } else if (trimmed.length > 50 && !trimmed.contains(' ')) {
      try {
        final bytes = base64Decode(trimmed);
        imgWidget = Image.memory(bytes, fit: BoxFit.contain);
      } catch (_) {
        return const SizedBox.shrink();
      }
    } else {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.only(top: 12),
      constraints: const BoxConstraints(maxHeight: 200),
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Center(child: imgWidget),
    );
  }
}
