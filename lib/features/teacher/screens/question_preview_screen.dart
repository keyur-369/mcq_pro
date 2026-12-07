import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mcq_test_app/core/constants/app_colors.dart';
import 'package:mcq_test_app/core/services/ai_generator_service.dart';
import 'package:mcq_test_app/core/services/reaction_diagram_service.dart';
import 'package:mcq_test_app/core/services/supabase_service.dart';
import 'package:mcq_test_app/core/services/pdf_export_service.dart';
import 'package:mcq_test_app/core/widgets/animated_page.dart';
import 'package:mcq_test_app/core/widgets/app_gradient_background.dart';
import 'package:mcq_test_app/core/widgets/formula_text.dart';
import 'package:mcq_test_app/core/widgets/test_schedule_dialog.dart';
import 'package:mcq_test_app/models/question.dart';
import 'package:mcq_test_app/models/test.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:mcq_test_app/core/theme/app_text_styles.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';

class QuestionPreviewScreen extends StatefulWidget {
  final Test test;
  final List<Question> questions;
  final List<Uint8List>? pdfPageImages;
  const QuestionPreviewScreen({
    super.key,
    required this.test,
    required this.questions,
    this.pdfPageImages,
  });

  @override
  State<QuestionPreviewScreen> createState() => _QuestionPreviewScreenState();
}

class _QuestionPreviewScreenState extends State<QuestionPreviewScreen>
    with TickerProviderStateMixin {
  late Test _test;
  late List<Question> _questions;
  bool _isLoading = false;
  bool _hasUnsavedChanges = false;

  // Currently selected question index for the master-detail review UI
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _test = widget.test;
    _questions = List.from(widget.questions);
    _selectedIndex = 0;
  }

  int get _safeSelectedIndex => _questions.isEmpty
      ? 0
      : _selectedIndex.clamp(0, _questions.length - 1);

  // ── Save ──────────────────────────────────────────────────────────────────

  void _saveTest(TestStatus status) async {
    if (_questions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cannot save or publish a test with 0 questions.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final supabase = SupabaseService();
      String testId;
      Test savedTest;

      if (_test.id.isNotEmpty) {
        testId = _test.id;
        final updatedTest = _test.copyWith(status: status);
        await supabase.updateTestDetails(updatedTest);
        await supabase.syncTestQuestions(testId, _questions);
        // Reload questions so newly inserted questions get their DB IDs
        final refreshedQuestions = await supabase.getTestQuestions(testId);
        if (refreshedQuestions.isNotEmpty) {
          _questions = refreshedQuestions;
          _selectedIndex = _safeSelectedIndex;
        }
        savedTest = updatedTest;
      } else {
        // Create as draft first so a failed question insert never leaves
        // an empty published test visible to students.
        final testToSave = Test(
          title: _test.title,
          teacherId: _test.teacherId,
          studentClass: _test.studentClass,
          division: _test.division,
          medium: _test.medium,
          subject: _test.subject,
          topic: _test.topic,
          level: _test.level,
          duration: _test.duration,
          testCode: _test.testCode,
          status: TestStatus.draft,
          shuffleQuestions: _test.shuffleQuestions,
        );
        testId = await supabase.createTest(testToSave);

        final finalQuestions = _questions
            .map(
              (q) => Question(
                testId: testId,
                questionText: q.questionText,
                imageUrl: q.imageUrl,
                optionA: q.optionA,
                optionB: q.optionB,
                optionC: q.optionC,
                optionD: q.optionD,
                correctAnswer: q.correctAnswer,
                explanation: q.explanation,
              ),
            )
            .toList();

        try {
          await supabase.saveQuestions(finalQuestions);
        } catch (e) {
          try {
            await supabase.supabase.from('tests').delete().eq('id', testId);
          } catch (_) {}
          rethrow;
        }

        if (status == TestStatus.published) {
          await supabase.updateTest(testId, TestStatus.published);
        }
        savedTest = testToSave.copyWith(id: testId, status: status);
      }

      if (mounted) {
        setState(() {
          _test = savedTest;
          _hasUnsavedChanges = false;
        });

        final wasAlreadyPublished =
            widget.test.id.isNotEmpty &&
            widget.test.status == TestStatus.published;

        if (status == TestStatus.published && !wasAlreadyPublished) {
          _showPublishSuccessDialog(savedTest);
        } else if (status == TestStatus.published && wasAlreadyPublished) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('✅ Test changes saved!'),
              backgroundColor: AppColors.success,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('📝 Saved as draft'),
              backgroundColor: AppColors.secondary,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          );
          if (widget.test.id.isNotEmpty) {
            Navigator.pop(context, true);
          } else {
            Navigator.popUntil(context, (route) => route.isFirst);
          }
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showPublishSuccessDialog(Test test) {
    final divStr =
        (test.division != null &&
            test.division!.isNotEmpty &&
            test.division!.toUpperCase() != 'ALL')
        ? '-${test.division}'
        : '';
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => _PostPublishShareDialog(
        test: test,
        divStr: divStr,
        onDone: () {
          Navigator.pop(dialogCtx);
          if (widget.test.id.isNotEmpty) {
            Navigator.pop(context, true);
          } else {
            Navigator.popUntil(context, (route) => route.isFirst);
          }
        },
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Review Questions'),
        leading: IconButton(
          icon: const Icon(AppIcons.backChevron, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (_questions.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    'Q ${_safeSelectedIndex + 1} / ${_questions.length}',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w800,
                      fontSize: 12.5,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: AppGradientBackground(
        child: Stack(
          children: [
            SafeArea(
              child: AnimatedPage(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final isWide = constraints.maxWidth >= 860;
                    final hPad = isWide ? 24.0 : 14.0;

                    if (_questions.isEmpty) {
                      return ListView(
                        padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 24),
                        children: [
                          _buildSummaryHeader(compact: !isWide),
                          const SizedBox(height: 14),
                          _buildMetaActionBar(),
                          const SizedBox(height: 24),
                          _buildEmptyQuestionsState(),
                        ],
                      );
                    }

                    final activeIndex = _safeSelectedIndex;

                    if (isWide) {
                      return Padding(
                        padding: EdgeInsets.fromLTRB(hPad, 10, hPad, 12),
                        child: Column(
                          children: [
                            _buildSummaryHeader(compact: true),
                            const SizedBox(height: 12),
                            Expanded(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  // LEFT PANE: Active Question + Options + Correct Answer Selector
                                  Expanded(
                                    flex: 7,
                                    child: _buildActiveQuestionPane(
                                      _questions[activeIndex],
                                      activeIndex,
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  // RIGHT PANE: All MCQ Questions List
                                  SizedBox(
                                    width: constraints.maxWidth >= 1150
                                        ? 360
                                        : 300,
                                    child: _buildQuestionListSidebar(
                                      activeIndex,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    // MOBILE / NARROW RESPONSIVE LAYOUT
                    return Padding(
                      padding: EdgeInsets.fromLTRB(hPad, 8, hPad, 8),
                      child: Column(
                        children: [
                          _buildSummaryHeader(compact: true),
                          const SizedBox(height: 10),
                          _buildMobileQuestionStrip(activeIndex),
                          const SizedBox(height: 10),
                          Expanded(
                            child: _buildActiveQuestionPane(
                              _questions[activeIndex],
                              activeIndex,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
            if (_isLoading) _buildLoadingOverlay(),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  Widget _buildMetaActionBar() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      alignment: WrapAlignment.spaceBetween,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            _metaChip(
              AppIcons.quiz,
              '${_questions.length} Questions',
              AppColors.primary,
            ),
            _metaChip(
              AppIcons.timer,
              '${_test.duration} min',
              AppColors.success,
            ),
          ],
        ),
        TextButton.icon(
          onPressed: () => _showQuestionEditorSheet(),
          icon: const Icon(
            AppIcons.addCircleOutline,
            size: 16,
            color: AppColors.primary,
          ),
          label: const Text(
            'Add Question',
            style: TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w800,
              fontSize: 13,
            ),
          ),
          style: TextButton.styleFrom(
            backgroundColor: AppColors.primary.withValues(alpha: 0.1),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
          ),
        ),
      ],
    );
  }

  Widget _metaChip(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w700,
              fontSize: 12.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyQuestionsState() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          const Icon(AppIcons.quiz, size: 40, color: AppColors.textMuted),
          const SizedBox(height: 12),
          const Text(
            'No questions in this test',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Add at least one question before saving or publishing.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () => _showQuestionEditorSheet(),
            icon: const Icon(AppIcons.add, size: 18),
            label: const Text('Add New Question'),
          ),
        ],
      ),
    );
  }

  // ── Summary header ────────────────────────────────────────────────────────

  Widget _buildSummaryHeader({bool compact = false}) {
    return Container(
      padding: EdgeInsets.all(compact ? 14 : 18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary, AppColors.primary.withValues(alpha: 0.8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          // Left: subject + topic
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        (_test.title != null && _test.title!.isNotEmpty)
                            ? _test.title!
                            : _test.subject,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 18,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _showEditTestDialog,
                      tooltip: 'Edit Test Details',
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      icon: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          AppIcons.edit,
                          color: Colors.white,
                          size: 16,
                        ),
                      ),
                    ),
                  ],
                ),
                if (_test.topic.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    (_test.title != null && _test.title!.isNotEmpty)
                        ? '${_test.subject}: ${_test.topic}'
                        : _test.topic,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.75),
                      fontSize: 13,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: 10),
                // Test code chip
                GestureDetector(
                  onTap: () {
                    if (_test.testCode != null) {
                      Clipboard.setData(
                        ClipboardData(text: _test.testCode!),
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: const Text('Test code copied!'),
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          duration: const Duration(seconds: 1),
                        ),
                      );
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.4),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          AppIcons.vpnKey,
                          color: Colors.white,
                          size: 14,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _test.testCode ?? 'N/A',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                            letterSpacing: 2,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(
                          AppIcons.copy,
                          color: Colors.white70,
                          size: 13,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),
          // Right: class + level badges
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _whiteBadge('Std ${_test.studentClass}'),
              const SizedBox(height: 6),
              _whiteBadge(_test.level.toUpperCase()),
              const SizedBox(height: 6),
              _whiteBadge(_test.medium.toUpperCase()),
            ],
          ),
        ],
      ),
    );
  }

  Widget _whiteBadge(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  // ── Left Pane: Active Question & Options Editor ───────────────────────────

  Widget _buildActiveQuestionPane(Question question, int index) {
    final correctLetter = question.correctAnswer; // 'A','B','C','D'
    final hasImage =
        question.imageUrl != null && question.imageUrl!.trim().isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Top toolbar: Q number, Prev/Next, Edit, Delete
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.05),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(20),
              ),
              border: const Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Question ${index + 1}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.success.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.success.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Text(
                    'Answer: $correctLetter',
                    style: const TextStyle(
                      color: AppColors.success,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: index > 0
                      ? () => setState(() => _selectedIndex = index - 1)
                      : null,
                  tooltip: 'Previous Question',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(AppIcons.backChevron, size: 18),
                ),
                IconButton(
                  onPressed: index < _questions.length - 1
                      ? () => setState(() => _selectedIndex = index + 1)
                      : null,
                  tooltip: 'Next Question',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.chevron_right_rounded, size: 22),
                ),
                const SizedBox(width: 4),
                IconButton(
                  onPressed: () => _showQuestionEditorSheet(index: index),
                  tooltip: 'Edit Question / Options',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(
                    AppIcons.edit,
                    size: 18,
                    color: AppColors.primary,
                  ),
                ),
                IconButton(
                  onPressed: () => _confirmDeleteQuestion(index),
                  tooltip: 'Delete Question',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(
                    AppIcons.deleteOutline,
                    size: 19,
                    color: AppColors.error,
                  ),
                ),
              ],
            ),
          ),

          // Scrollable question, diagram, correct answer selector, options
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FormulaText(
                    question.questionText,
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      height: 1.5,
                    ),
                  ),

                  if (hasImage) ...[
                    const SizedBox(height: 8),
                    _buildQuestionImage(question.imageUrl!),
                  ],

                  // Diagram action chips
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (hasImage ||
                          ReactionDiagramService.needsDiagram(
                            question.questionText,
                            question.explanation,
                          ))
                        TextButton.icon(
                          onPressed: () => _autoGenerateDiagram(index),
                          icon: const Icon(
                            AppIcons.autoAwesome,
                            size: 15,
                            color: Color(0xFF4F46E5),
                          ),
                          label: Text(
                            hasImage
                                ? 'Regenerate Diagram'
                                : 'Auto-Generate Diagram',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF4F46E5),
                            ),
                          ),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            visualDensity: VisualDensity.compact,
                            backgroundColor: const Color(0xFFEEF2FF),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                              side: const BorderSide(
                                color: Color(0xFFC7D2FE),
                                width: 0.8,
                              ),
                            ),
                          ),
                        ),
                      TextButton.icon(
                        onPressed: () => _pickImageForQuestion(index),
                        icon: Icon(
                          hasImage
                              ? AppIcons.photoLibrary
                              : AppIcons.uploadFile,
                          size: 15,
                          color: AppColors.textSecondary,
                        ),
                        label: Text(
                          hasImage ? 'Change Image' : 'Upload Image',
                          style: AppTextStyles.captionStrong,
                        ),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          visualDensity: VisualDensity.compact,
                          backgroundColor: Colors.grey.withValues(alpha: 0.08),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                      if (widget.pdfPageImages != null &&
                          widget.pdfPageImages!.isNotEmpty)
                        TextButton.icon(
                          onPressed: () => _cropFromPdfPage(index),
                          icon: const Icon(
                            AppIcons.image,
                            size: 15,
                            color: AppColors.primary,
                          ),
                          label: const Text(
                            'Crop from PDF',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            visualDensity: VisualDensity.compact,
                            backgroundColor:
                                AppColors.primary.withValues(alpha: 0.08),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                      if (hasImage)
                        IconButton(
                          icon: const Icon(
                            AppIcons.deleteOutline,
                            size: 18,
                            color: AppColors.error,
                          ),
                          onPressed: () {
                            setState(() {
                              _questions[index] = _questions[index].copyWith(
                                imageUrl: '',
                              );
                              _hasUnsavedChanges = true;
                            });
                          },
                          tooltip: 'Remove Diagram',
                          visualDensity: VisualDensity.compact,
                        ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Prominent Correct Answer Selector Banner
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.success.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.success.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      alignment: WrapAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            Icon(
                              AppIcons.checkCircle,
                              size: 18,
                              color: AppColors.success,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Select Correct Answer:',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                        Wrap(
                          spacing: 6,
                          children: ['A', 'B', 'C', 'D'].map((letter) {
                            final isSelected = correctLetter == letter;
                            return ChoiceChip(
                              showCheckmark: false,
                              label: Text(
                                letter,
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: isSelected
                                      ? Colors.white
                                      : AppColors.textPrimary,
                                ),
                              ),
                              selected: isSelected,
                              selectedColor: AppColors.success,
                              backgroundColor: Colors.white,
                              side: BorderSide(
                                color: isSelected
                                    ? AppColors.success
                                    : AppColors.border,
                              ),
                              visualDensity: VisualDensity.compact,
                              onSelected: (_) =>
                                  _setCorrectAnswer(index, letter),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Full Option Cards (also tappable to set correct answer)
                  _buildOption(
                    'A',
                    question.optionA,
                    correctLetter == 'A',
                    onTap: () => _setCorrectAnswer(index, 'A'),
                  ),
                  _buildOption(
                    'B',
                    question.optionB,
                    correctLetter == 'B',
                    onTap: () => _setCorrectAnswer(index, 'B'),
                  ),
                  _buildOption(
                    'C',
                    question.optionC,
                    correctLetter == 'C',
                    onTap: () => _setCorrectAnswer(index, 'C'),
                  ),
                  _buildOption(
                    'D',
                    question.optionD,
                    correctLetter == 'D',
                    onTap: () => _setCorrectAnswer(index, 'D'),
                  ),

                  if (question.explanation.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.amber.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.amber.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            AppIcons.lightbulb,
                            color: Colors.amber,
                            size: 16,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: FormulaText(
                              question.explanation,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.textSecondary,
                                height: 1.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Right Pane (Desktop/Tablet): All MCQ Questions List ───────────────────

  Widget _buildQuestionListSidebar(int activeIndex) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.05),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(20),
              ),
              border: const Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                const Icon(AppIcons.quiz, size: 17, color: AppColors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'All MCQs (${_questions.length})',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => _showQuestionEditorSheet(),
                  icon: const Icon(
                    AppIcons.addCircleOutline,
                    size: 15,
                    color: AppColors.primary,
                  ),
                  label: const Text(
                    'Add',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w800,
                      fontSize: 12.5,
                    ),
                  ),
                  style: TextButton.styleFrom(
                    backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    visualDensity: VisualDensity.compact,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.all(10),
              itemCount: _questions.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, i) {
                final q = _questions[i];
                final isSelected = i == activeIndex;
                final hasImg =
                    q.imageUrl != null && q.imageUrl!.trim().isNotEmpty;

                return InkWell(
                  onTap: () => setState(() => _selectedIndex = i),
                  borderRadius: BorderRadius.circular(14),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.primary.withValues(alpha: 0.08)
                          : AppColors.background,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isSelected
                            ? AppColors.primary
                            : AppColors.border,
                        width: isSelected ? 1.6 : 1,
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.primary
                                : AppColors.primary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${i + 1}',
                            style: TextStyle(
                              color: isSelected
                                  ? Colors.white
                                  : AppColors.primary,
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                q.questionText
                                    .replaceAll('\n', ' ')
                                    .replaceAll(r'$', ''),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: isSelected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: AppColors.textPrimary,
                                  height: 1.35,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.success.withValues(
                                        alpha: 0.12,
                                      ),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      'Ans: ${q.correctAnswer}',
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.success,
                                      ),
                                    ),
                                  ),
                                  if (hasImg) ...[
                                    const SizedBox(width: 6),
                                    const Icon(
                                      AppIcons.image,
                                      size: 13,
                                      color: AppColors.textMuted,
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
              },
            ),
          ),
        ],
      ),
    );
  }

  // ── Mobile Horizontal Question Strip + All-Questions Modal ────────────────

  Widget _buildMobileQuestionStrip(int activeIndex) {
    return SizedBox(
      height: 44,
      child: Row(
        children: [
          Expanded(
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _questions.length,
              separatorBuilder: (_, __) => const SizedBox(width: 6),
              itemBuilder: (context, i) {
                final q = _questions[i];
                final isSelected = i == activeIndex;
                return InkWell(
                  onTap: () => setState(() => _selectedIndex = i),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.primary : AppColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected
                            ? AppColors.primary
                            : AppColors.border,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        'Q${i + 1} · ${q.correctAnswer}',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: isSelected
                              ? Colors.white
                              : AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            onTap: () => _showAllQuestionsSheet(activeIndex),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(AppIcons.quiz, size: 15, color: AppColors.primary),
                  SizedBox(width: 4),
                  Text(
                    'All',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w800,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showAllQuestionsSheet(int activeIndex) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.72,
        minChildSize: 0.45,
        maxChildSize: 0.92,
        expand: false,
        builder: (_, scrollCtrl) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 14, 10),
              child: Row(
                children: [
                  Text(
                    'All MCQs (${_questions.length})',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _showQuestionEditorSheet();
                    },
                    icon: const Icon(AppIcons.addCircleOutline, size: 16),
                    label: const Text('Add Question'),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView.separated(
                controller: scrollCtrl,
                padding: const EdgeInsets.all(14),
                itemCount: _questions.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (_, i) {
                  final q = _questions[i];
                  final isSelected = i == activeIndex;
                  return ListTile(
                    selected: isSelected,
                    selectedTileColor: AppColors.primary.withValues(alpha: 0.08),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: isSelected
                            ? AppColors.primary
                            : AppColors.border,
                      ),
                    ),
                    leading: CircleAvatar(
                      radius: 15,
                      backgroundColor: isSelected
                          ? AppColors.primary
                          : AppColors.primary.withValues(alpha: 0.12),
                      child: Text(
                        '${i + 1}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: isSelected ? Colors.white : AppColors.primary,
                        ),
                      ),
                    ),
                    title: Text(
                      q.questionText.replaceAll('\n', ' ').replaceAll(r'$', ''),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13),
                    ),
                    trailing: Chip(
                      label: Text(
                        'Ans: ${q.correctAnswer}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: AppColors.success,
                        ),
                      ),
                      backgroundColor: AppColors.success.withValues(alpha: 0.1),
                      side: BorderSide.none,
                      visualDensity: VisualDensity.compact,
                    ),
                    onTap: () {
                      Navigator.pop(ctx);
                      setState(() => _selectedIndex = i);
                    },
                  );
                },
              ),
            ),
          ],
        ),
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
      margin: const EdgeInsets.fromLTRB(14, 8, 14, 6),
      constraints: const BoxConstraints(maxHeight: 180),
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Center(child: imgWidget),
    );
  }

  Future<void> _cropFromPdfPage(int index) async {
    final pages = widget.pdfPageImages;
    if (pages == null || pages.isEmpty) return;

    int selectedPage = 0;
    Rect? normSelection; // normalized 0..1 coordinates on the displayed image
    Offset? dragStart;
    bool isCropping = false;

    final croppedUri = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final pageBytes = pages[selectedPage];
          return Dialog(
            insetPadding: const EdgeInsets.all(16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      const Icon(AppIcons.image, color: AppColors.primary),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Drag on page to crop diagram',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      if (pages.length > 1)
                        DropdownButton<int>(
                          value: selectedPage,
                          items: List.generate(
                            pages.length,
                            (i) => DropdownMenuItem(
                              value: i,
                              child: Text('Page ${i + 1}'),
                            ),
                          ),
                          onChanged: (val) {
                            if (val != null) {
                              setDialogState(() {
                                selectedPage = val;
                                normSelection = null;
                              });
                            }
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.of(ctx).size.height * 0.62,
                    ),
                    child: SingleChildScrollView(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          return GestureDetector(
                            onPanStart: (d) {
                              final box =
                                  context.findRenderObject() as RenderBox;
                              final sz = box.size;
                              final pt = Offset(
                                (d.localPosition.dx / sz.width).clamp(0.0, 1.0),
                                (d.localPosition.dy / sz.height).clamp(
                                  0.0,
                                  1.0,
                                ),
                              );
                              setDialogState(() {
                                dragStart = pt;
                                normSelection = Rect.fromPoints(pt, pt);
                              });
                            },
                            onPanUpdate: (d) {
                              if (dragStart == null) return;
                              final box =
                                  context.findRenderObject() as RenderBox;
                              final sz = box.size;
                              final pt = Offset(
                                (d.localPosition.dx / sz.width).clamp(0.0, 1.0),
                                (d.localPosition.dy / sz.height).clamp(
                                  0.0,
                                  1.0,
                                ),
                              );
                              setDialogState(() {
                                normSelection = Rect.fromPoints(dragStart!, pt);
                              });
                            },
                            child: Stack(
                              children: [
                                Image.memory(pageBytes, fit: BoxFit.contain),
                                if (normSelection != null)
                                  Positioned.fill(
                                    child: LayoutBuilder(
                                      builder: (_, imgConstraints) {
                                        final w = imgConstraints.maxWidth;
                                        final h = imgConstraints.maxHeight;
                                        final r = normSelection!;
                                        return Stack(
                                          children: [
                                            Positioned(
                                              left: r.left * w,
                                              top: r.top * h,
                                              width: (r.width * w).clamp(
                                                2.0,
                                                w,
                                              ),
                                              height: (r.height * h).clamp(
                                                2.0,
                                                h,
                                              ),
                                              child: Container(
                                                decoration: BoxDecoration(
                                                  color: AppColors.primary
                                                      .withValues(alpha: 0.18),
                                                  border: Border.all(
                                                    color: AppColors.primary,
                                                    width: 2,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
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
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: isCropping ? null : () => Navigator.pop(ctx),
                        child: const Text('Cancel'),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: (isCropping ||
                                normSelection == null ||
                                normSelection!.width < 0.02 ||
                                normSelection!.height < 0.02)
                            ? null
                            : () async {
                                setDialogState(() => isCropping = true);
                                ui.Image? srcImg;
                                ui.Image? outImg;
                                try {
                                  final codec = await ui.instantiateImageCodec(
                                    pageBytes,
                                  );
                                  final frame = await codec.getNextFrame();
                                  srcImg = frame.image;
                                  final imgW = srcImg.width.toDouble();
                                  final imgH = srcImg.height.toDouble();
                                  final r = normSelection!;
                                  final srcRect = Rect.fromLTWH(
                                    r.left * imgW,
                                    r.top * imgH,
                                    (r.width * imgW).clamp(8.0, imgW),
                                    (r.height * imgH).clamp(8.0, imgH),
                                  );
                                  final recorder = ui.PictureRecorder();
                                  final canvas = Canvas(recorder);
                                  canvas.drawImageRect(
                                    srcImg,
                                    srcRect,
                                    Rect.fromLTWH(
                                      0,
                                      0,
                                      srcRect.width,
                                      srcRect.height,
                                    ),
                                    Paint(),
                                  );
                                  final pic = recorder.endRecording();
                                  outImg = await pic.toImage(
                                    srcRect.width.round(),
                                    srcRect.height.round(),
                                  );
                                  final bd = await outImg.toByteData(
                                    format: ui.ImageByteFormat.png,
                                  );
                                  if (bd != null && ctx.mounted) {
                                    final b64 =
                                        'data:image/png;base64,${base64Encode(bd.buffer.asUint8List())}';
                                    Navigator.pop(ctx, b64);
                                  }
                                } catch (_) {
                                  if (ctx.mounted) {
                                    setDialogState(() => isCropping = false);
                                  }
                                } finally {
                                  srcImg?.dispose();
                                  outImg?.dispose();
                                }
                              },
                        child: Text(
                          isCropping ? 'Cropping...' : 'Crop & Attach',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );

    if (croppedUri != null && mounted) {
      setState(() {
        _questions[index] = _questions[index].copyWith(imageUrl: croppedUri);
        _hasUnsavedChanges = true;
      });
    }
  }

  Future<void> _pickImageForQuestion(int index) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        withData: true,
      );
      if (result != null && result.files.isNotEmpty) {
        final picked = result.files.single;
        final bytes =
            picked.bytes ??
            (!kIsWeb && picked.path != null
                ? await File(picked.path!).readAsBytes()
                : null);
        if (bytes == null) return;
        final ext = (picked.extension ?? 'png').toLowerCase();
        final mime = (ext == 'jpg' || ext == 'jpeg')
            ? 'image/jpeg'
            : (ext == 'webp' ? 'image/webp' : 'image/png');
        final base64Image = 'data:$mime;base64,${base64Encode(bytes)}';
        setState(() {
          _questions[index] = _questions[index].copyWith(imageUrl: base64Image);
          _hasUnsavedChanges = true;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not pick image: $e')));
      }
    }
  }

  Future<void> _autoGenerateDiagram(int index) async {
    final q = _questions[index];
    final diagram = await ReactionDiagramService.autoGenerateDiagramForQuestion(
      q.questionText,
      q.explanation,
    );
    if (diagram != null && mounted) {
      setState(() {
        _questions[index] = _questions[index].copyWith(imageUrl: diagram);
        _hasUnsavedChanges = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✨ Reaction diagram generated successfully!'),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 2),
        ),
      );
    } else if (mounted) {
      // Offer manual formula input modal
      final controller = TextEditingController(text: q.questionText);
      final userScheme = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Row(
            children: [
              Icon(AppIcons.science, color: AppColors.primary, size: 20),
              SizedBox(width: 8),
              Text(
                'Reaction Scheme',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Enter reaction sequence using arrows (e.g. A ──(Reagents)──> B):',
                style: AppTextStyles.caption,
              ),
              const SizedBox(height: 10),
              TextField(
                controller: controller,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText:
                      'e.g. CH₃-CH₂-OH ──(PCl₅)──> X ──(જલીય KOH)──> Y\nor બેન્ઝિન ──(CH₃Cl/AlCl₃)──> A',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  contentPadding: const EdgeInsets.all(10),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, controller.text),
              child: const Text('Generate Diagram'),
            ),
          ],
        ),
      );

      if (userScheme != null && userScheme.trim().isNotEmpty) {
        final manualDiagram =
            await ReactionDiagramService.autoGenerateDiagramForQuestion(
              userScheme.trim(),
            );
        if (manualDiagram != null && mounted) {
          setState(() {
            _questions[index] = _questions[index].copyWith(
              imageUrl: manualDiagram,
            );
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('✨ Reaction diagram generated successfully!'),
              backgroundColor: AppColors.success,
              behavior: SnackBarBehavior.floating,
            ),
          );
        } else if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Could not generate diagram from provided formula.',
              ),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    }
  }

  Widget _buildOption(
    String label,
    String text,
    bool isCorrect, {
    VoidCallback? onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: isCorrect
                ? AppColors.success.withValues(alpha: 0.08)
                : AppColors.background,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isCorrect
                  ? AppColors.success.withValues(alpha: 0.5)
                  : AppColors.border,
              width: isCorrect ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: isCorrect ? AppColors.success : AppColors.cardLight,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  label,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                    color: isCorrect ? Colors.white : AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FormulaText(
                  text,
                  style: TextStyle(
                    fontSize: 13,
                    color: isCorrect ? AppColors.success : AppColors.textPrimary,
                    fontWeight: isCorrect ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
              if (isCorrect)
                const Icon(
                  AppIcons.checkCircle,
                  color: AppColors.success,
                  size: 16,
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _setCorrectAnswer(int index, String letter) {
    if (_questions[index].correctAnswer == letter) return;
    setState(() {
      _questions[index] = _questions[index].copyWith(correctAnswer: letter);
      _hasUnsavedChanges = true;
    });
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Q${index + 1} correct answer changed to $letter'),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 1),
      ),
    );
  }

  Future<void> _confirmDeleteQuestion(int index) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Question?'),
        content: Text(
          'Remove Question ${index + 1} from this test? You can add new questions anytime.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      setState(() {
        _questions.removeAt(index);
        _selectedIndex = _safeSelectedIndex;
        _hasUnsavedChanges = true;
      });
    }
  }

  Future<void> _showQuestionEditorSheet({int? index}) async {
    final isEditing = index != null;
    final existing = isEditing ? _questions[index] : null;

    final qController = TextEditingController(
      text: existing?.questionText ?? '',
    );
    final aController = TextEditingController(text: existing?.optionA ?? '');
    final bController = TextEditingController(text: existing?.optionB ?? '');
    final cController = TextEditingController(text: existing?.optionC ?? '');
    final dController = TextEditingController(text: existing?.optionD ?? '');
    final expController = TextEditingController(
      text: existing?.explanation ?? '',
    );
    String selectedCorrect = existing?.correctAnswer ?? 'A';
    final formKey = GlobalKey<FormState>();

    // AI generation state (only used when adding new questions)
    bool useAiMode = !isEditing;
    final aiTopicController = TextEditingController(text: _test.topic);
    int aiCount = 5;
    bool isGeneratingAi = false;
    String? aiError;

    final result = await showModalBottomSheet<List<Question>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          Future<void> generateWithAi() async {
            final topicText = aiTopicController.text.trim();
            if (topicText.isEmpty) {
              setSheetState(() => aiError = 'Please enter a topic');
              return;
            }
            setSheetState(() {
              isGeneratingAi = true;
              aiError = null;
            });

            try {
              final supabase = SupabaseService();
              final allKeys = await supabase.getApiKeys();
              if (allKeys.isEmpty) {
                throw 'No active AI API keys found. Please ask Admin to add one.';
              }

              final candidateKeys = kIsWeb
                  ? [
                      ...allKeys.where((k) => !k.key.trim().startsWith('sk-')),
                      ...allKeys.where((k) => k.key.trim().startsWith('sk-')),
                    ]
                  : allKeys;

              final aiService = AiGeneratorService();
              List<Question>? generated;
              Object? lastErr;
              var usedKey = candidateKeys.first;

              for (final candidate in candidateKeys) {
                usedKey = candidate;
                aiService.resetTokenCount();
                try {
                  generated = await aiService.generateQuestions(
                    subject: _test.subject,
                    topic: topicText,
                    level: _test.level,
                    count: aiCount,
                    testId: _test.id,
                    medium: _test.medium,
                    apiKey: candidate.key,
                    modelName: 'gemini-2.5-flash',
                  );
                  break;
                } catch (e) {
                  lastErr = e;
                }
              }

              if (generated == null) {
                throw lastErr ?? 'Failed to generate questions.';
              }

              if (aiService.estimatedTokensUsed > 0) {
                try {
                  await supabase.incrementTokenUsage(
                    usedKey.id,
                    aiService.estimatedTokensUsed,
                  );
                } catch (_) {}
              }

              final existingNorms = _questions
                  .map(
                    (q) =>
                        AiGeneratorService.normalizeQuestionText(q.questionText),
                  )
                  .toSet();
              final uniqueNew = generated
                  .where(
                    (q) => !existingNorms.contains(
                      AiGeneratorService.normalizeQuestionText(q.questionText),
                    ),
                  )
                  .toList();

              if (ctx.mounted) {
                Navigator.pop(ctx, uniqueNew);
              }
            } catch (e) {
              if (ctx.mounted) {
                setSheetState(() {
                  isGeneratingAi = false;
                  aiError = e.toString();
                });
              }
            }
          }

          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              16,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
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
                    Text(
                      isEditing
                          ? 'Edit Question ${index + 1}'
                          : 'Add New Question',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (!isEditing) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: InkWell(
                                onTap: isGeneratingAi
                                    ? null
                                    : () => setSheetState(
                                        () => useAiMode = true,
                                      ),
                                borderRadius: BorderRadius.circular(10),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: useAiMode
                                        ? AppColors.primary
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        AppIcons.autoAwesome,
                                        size: 16,
                                        color: useAiMode
                                            ? Colors.white
                                            : AppColors.textSecondary,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        'Generate with AI',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: useAiMode
                                              ? Colors.white
                                              : AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: InkWell(
                                onTap: isGeneratingAi
                                    ? null
                                    : () => setSheetState(
                                        () => useAiMode = false,
                                      ),
                                borderRadius: BorderRadius.circular(10),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: !useAiMode
                                        ? AppColors.primary
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        AppIcons.edit,
                                        size: 16,
                                        color: !useAiMode
                                            ? Colors.white
                                            : AppColors.textSecondary,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        'Manual Entry',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: !useAiMode
                                              ? Colors.white
                                              : AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    if (useAiMode && !isEditing) ...[
                      TextFormField(
                        controller: aiTopicController,
                        enabled: !isGeneratingAi,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Topic / Sub-topic *',
                          hintText: 'e.g. Newton\'s Laws of Motion',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'How many questions to add?',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [1, 2, 3, 5, 10].map((cnt) {
                          final isSel = aiCount == cnt;
                          return Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 3,
                              ),
                              child: InkWell(
                                onTap: isGeneratingAi
                                    ? null
                                    : () => setSheetState(() => aiCount = cnt),
                                borderRadius: BorderRadius.circular(10),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isSel
                                        ? AppColors.primary
                                        : AppColors.background,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: isSel
                                          ? AppColors.primary
                                          : AppColors.border,
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    '$cnt',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: isSel
                                          ? Colors.white
                                          : AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      if (aiError != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.error.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: AppColors.error.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Text(
                            aiError!,
                            style: const TextStyle(
                              color: AppColors.error,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: isGeneratingAi
                                  ? null
                                  : () => Navigator.pop(ctx),
                              child: const Text('Cancel'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: ElevatedButton.icon(
                              onPressed: isGeneratingAi ? null : generateWithAi,
                              icon: isGeneratingAi
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(AppIcons.autoAwesome, size: 18),
                              label: Text(
                                isGeneratingAi
                                    ? 'Generating...'
                                    : 'Generate & Add ($aiCount)',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ] else ...[
                      TextFormField(
                        controller: qController,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Question Text *',
                          hintText: 'Enter the question...',
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) =>
                            (v == null || v.trim().isEmpty) ? 'Required' : null,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: aController,
                              decoration: const InputDecoration(
                                labelText: 'Option A *',
                                border: OutlineInputBorder(),
                              ),
                              validator: (v) => (v == null || v.trim().isEmpty)
                                  ? 'Required'
                                  : null,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextFormField(
                              controller: bController,
                              decoration: const InputDecoration(
                                labelText: 'Option B *',
                                border: OutlineInputBorder(),
                              ),
                              validator: (v) => (v == null || v.trim().isEmpty)
                                  ? 'Required'
                                  : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: cController,
                              decoration: const InputDecoration(
                                labelText: 'Option C *',
                                border: OutlineInputBorder(),
                              ),
                              validator: (v) => (v == null || v.trim().isEmpty)
                                  ? 'Required'
                                  : null,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextFormField(
                              controller: dController,
                              decoration: const InputDecoration(
                                labelText: 'Option D *',
                                border: OutlineInputBorder(),
                              ),
                              validator: (v) => (v == null || v.trim().isEmpty)
                                  ? 'Required'
                                  : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Correct Answer',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: ['A', 'B', 'C', 'D'].map((letter) {
                          final isSel = selectedCorrect == letter;
                          return Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                              child: InkWell(
                                onTap: () => setSheetState(
                                  () => selectedCorrect = letter,
                                ),
                                borderRadius: BorderRadius.circular(10),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isSel
                                        ? AppColors.success
                                        : AppColors.background,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: isSel
                                          ? AppColors.success
                                          : AppColors.border,
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    letter,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: isSel
                                          ? Colors.white
                                          : AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: expController,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Explanation (Optional)',
                          hintText: 'Why is this answer correct?',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => Navigator.pop(ctx),
                              child: const Text('Cancel'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: ElevatedButton(
                              onPressed: () {
                                if (!formKey.currentState!.validate()) return;
                                final edited = Question(
                                  id: existing?.id ?? '',
                                  testId: existing?.testId ?? _test.id,
                                  questionText: qController.text.trim(),
                                  imageUrl: existing?.imageUrl,
                                  optionA: aController.text.trim(),
                                  optionB: bController.text.trim(),
                                  optionC: cController.text.trim(),
                                  optionD: dController.text.trim(),
                                  correctAnswer: selectedCorrect,
                                  explanation: expController.text.trim(),
                                );
                                Navigator.pop(ctx, [edited]);
                              },
                              child: Text(
                                isEditing ? 'Save Question' : 'Add Question',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );

    if (result != null && result.isNotEmpty && mounted) {
      setState(() {
        if (isEditing) {
          _questions[index] = result.first;
        } else {
          _questions.addAll(result);
          _selectedIndex = _questions.length - 1;
        }
        _hasUnsavedChanges = true;
      });
      if (!isEditing) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result.length == 1
                  ? '✅ Added 1 new question!'
                  : '✨ Added ${result.length} new questions!',
            ),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _showEditTestDialog() async {
    final titleController = TextEditingController(text: _test.title ?? '');
    final subjectController = TextEditingController(text: _test.subject);
    final topicController = TextEditingController(text: _test.topic);
    final durationController = TextEditingController(
      text: _test.duration.toString(),
    );
    final classController = TextEditingController(text: _test.studentClass);
    final divisionController = TextEditingController(
      text: _test.division ?? '',
    );
    String selectedMedium = _test.medium;
    String selectedLevel = _test.level;
    bool shuffleQuestions = _test.shuffleQuestions;
    final formKey = GlobalKey<FormState>();

    final mediumOptions = <String>{
      'English',
      'Gujarati',
      'Both',
      _test.medium,
    }.toList();
    final levelOptions = <String>{
      'Boards / GUJCET',
      'JEE',
      'NEET',
      'Easy',
      'Medium',
      'Hard',
      _test.level,
    }.toList();

    final updated = await showModalBottomSheet<Test>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              16,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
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
                    const Text(
                      'Edit Test Details',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: titleController,
                      decoration: const InputDecoration(
                        labelText: 'Test Title (Optional)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: subjectController,
                      decoration: const InputDecoration(
                        labelText: 'Subject *',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Required' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: topicController,
                      decoration: const InputDecoration(
                        labelText: 'Topic *',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Required' : null,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: durationController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Duration (mins) *',
                              border: OutlineInputBorder(),
                            ),
                            validator: (v) {
                              final n = int.tryParse(v?.trim() ?? '');
                              if (n == null || n <= 0) {
                                return 'Enter valid mins';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextFormField(
                            controller: classController,
                            decoration: const InputDecoration(
                              labelText: 'Class / Std *',
                              border: OutlineInputBorder(),
                            ),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Required'
                                : null,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: divisionController,
                      decoration: const InputDecoration(
                        labelText: 'Division (Optional, blank = All)',
                        hintText: 'e.g. A or A, B',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: selectedMedium,
                            decoration: const InputDecoration(
                              labelText: 'Medium',
                              border: OutlineInputBorder(),
                            ),
                            items: mediumOptions
                                .map(
                                  (m) => DropdownMenuItem(
                                    value: m,
                                    child: Text(m),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) {
                              if (v != null) {
                                setSheetState(() => selectedMedium = v);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: selectedLevel,
                            decoration: const InputDecoration(
                              labelText: 'Level',
                              border: OutlineInputBorder(),
                            ),
                            items: levelOptions
                                .map(
                                  (l) => DropdownMenuItem(
                                    value: l,
                                    child: Text(
                                      l,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) {
                              if (v != null) {
                                setSheetState(() => selectedLevel = v);
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Shuffle Questions',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      value: shuffleQuestions,
                      onChanged: (val) =>
                          setSheetState(() => shuffleQuestions = val),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text('Cancel'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: ElevatedButton(
                            onPressed: () {
                              if (!formKey.currentState!.validate()) return;
                              final divText = divisionController.text.trim();
                              final editedTest = _test.copyWith(
                                title: titleController.text.trim(),
                                subject: subjectController.text.trim(),
                                topic: topicController.text.trim(),
                                duration: int.parse(
                                  durationController.text.trim(),
                                ),
                                studentClass: classController.text.trim(),
                                division: divText.isEmpty ? null : divText,
                                medium: selectedMedium,
                                level: selectedLevel,
                                shuffleQuestions: shuffleQuestions,
                              );
                              Navigator.pop(ctx, editedTest);
                            },
                            child: const Text('Apply Changes'),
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
      ),
    );

    if (updated != null && mounted) {
      setState(() {
        _test = updated;
        _hasUnsavedChanges = true;
      });
    }
  }

  // ── Bottom bar ────────────────────────────────────────────────────────────

  Widget _buildBottomBar() {
    if (_test.status == TestStatus.published) {
      return Container(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: const Border(top: BorderSide(color: AppColors.border)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 52,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Generating test question paper PDF...'),
                      ),
                    );
                    try {
                      final path =
                          await PdfExportService.generateAndSaveTestPaperPdf(
                            test: _test,
                            questions: _questions,
                            includeAnswerKey: true,
                          );
                      if (context.mounted && path != null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('PDF downloaded: $path'),
                            backgroundColor: AppColors.success,
                          ),
                        );
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Failed: $e'),
                            backgroundColor: AppColors.error,
                          ),
                        );
                      }
                    }
                  },
                  icon: const Icon(AppIcons.pdf, size: 18),
                  label: const Text(
                    'Download PDF',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(
                      color: AppColors.primary,
                      width: 1.5,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SizedBox(
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _isLoading
                      ? null
                      : (_hasUnsavedChanges
                            ? () => _saveTest(TestStatus.published)
                            : () => Navigator.pop(
                                context,
                                widget.test != _test ||
                                    _questions.length !=
                                        widget.questions.length,
                              )),
                  icon: Icon(
                    _hasUnsavedChanges ? AppIcons.saveOutline : AppIcons.check,
                    size: 18,
                  ),
                  label: Text(
                    _hasUnsavedChanges ? 'Save Changes' : 'Done',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: const Border(top: BorderSide(color: AppColors.border)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1.0,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: Row(
              children: [
                // Save Draft button
                Expanded(
                  child: SizedBox(
                    height: 50,
                    child: OutlinedButton.icon(
                      onPressed: _isLoading
                          ? null
                          : () => _saveTest(TestStatus.draft),
                      icon: const Icon(AppIcons.saveOutline, size: 18),
                      label: const Text(
                        'Save Draft',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: const BorderSide(
                          color: AppColors.primary,
                          width: 1.5,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // Publish Test button
                Expanded(
                  flex: 2,
                  child: SizedBox(
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: _isLoading
                          ? null
                          : () => _showPublishConfirm(),
                      icon: const Icon(AppIcons.rocketLaunch, size: 18),
                      label: const Text(
                        'Publish Test',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showPublishConfirm() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                AppIcons.rocketLaunch,
                color: AppColors.primary,
                size: 32,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Publish this test?',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Students will be able to join using the test code. You have ${_questions.length} questions ready.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 14,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _saveTest(TestStatus.published);
                    },
                    child: const Text('Yes, Publish!'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  // ── Loading overlay ───────────────────────────────────────────────────────

  Widget _buildLoadingOverlay() {
    return Container(
      color: Colors.white.withValues(alpha: 0.85),
      child: const Center(
        child: SpinKitFadingCube(color: AppColors.primary, size: 40.0),
      ),
    );
  }
}

class _PostPublishShareDialog extends StatefulWidget {
  final Test test;
  final String divStr;
  final VoidCallback onDone;

  const _PostPublishShareDialog({
    required this.test,
    required this.divStr,
    required this.onDone,
  });

  @override
  State<_PostPublishShareDialog> createState() =>
      _PostPublishShareDialogState();
}

class _PostPublishShareDialogState extends State<_PostPublishShareDialog> {
  final SupabaseService _supabase = SupabaseService();
  bool _isBroadcasting = false;

  Future<void> _broadcastToClass() async {
    final choice = await TestSendModeDialog.show(
      context,
      initialSchedule: widget.test.scheduledAt,
    );
    if (choice == null || !mounted) return;

    setState(() => _isBroadcasting = true);
    try {
      final DateTime? scheduledAt = choice.isInstant
          ? null
          : choice.scheduledAt;
      await _supabase.updateTestSchedule(widget.test.id, scheduledAt);
      final testToSend = choice.isInstant
          ? widget.test.copyWith(clearScheduledAt: true)
          : widget.test.copyWith(scheduledAt: scheduledAt);

      final sentCount = await _supabase.broadcastTestToClass(test: testToSend);
      if (mounted) {
        final scheduleNote = scheduledAt != null
            ? ' (Scheduled for ${TestScheduleHelper.formatDateTime(scheduledAt)})'
            : '';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(AppIcons.checkCircle, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    sentCount > 0
                        ? '🎉 Test sent to $sentCount students in Std ${widget.test.studentClass}${widget.divStr}$scheduleNote!'
                        : 'Notice: No enrolled students found for Std ${widget.test.studentClass}${widget.divStr}.',
                  ),
                ),
              ],
            ),
            backgroundColor: sentCount > 0
                ? AppColors.success
                : AppColors.secondary,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
        widget.onDone();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isBroadcasting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to broadcast to class: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.test;
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.18),
              blurRadius: 28,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: AppColors.primaryGradient,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.35),
                    blurRadius: 14,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: const Icon(
                AppIcons.rocketLaunch,
                color: Colors.white,
                size: 34,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              '🎉 Test Published Live!',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${t.subject}: ${t.topic}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.primaryDark,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Std ${t.studentClass}${widget.divStr} • ${t.duration} mins${t.testCode != null ? " • Code: ${t.testCode}" : ""}',
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.18),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    AppIcons.chatUnread,
                    color: AppColors.primary,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Broadcast an interactive card into the class chat so students can take this test with 1-tap!',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textPrimary.withValues(alpha: 0.85),
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isBroadcasting ? null : _broadcastToClass,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 2,
                ),
                icon: _isBroadcasting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(AppIcons.send, size: 18),
                label: Text(
                  _isBroadcasting ? 'Broadcasting...' : '📢 Send to Class Chat',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: _isBroadcasting ? null : widget.onDone,
                child: const Text(
                  'Later, Go to Dashboard',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
