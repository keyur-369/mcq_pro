import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:mcq_test_app/core/services/ai_generator_service.dart';
import 'package:mcq_test_app/core/services/pdf_export_service.dart';
import 'package:mcq_test_app/core/services/reaction_diagram_service.dart';
import 'package:mcq_test_app/core/services/supabase_service.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/core/widgets/cached_base64_image.dart';
import 'package:mcq_test_app/core/widgets/formula_text.dart';
import 'package:mcq_test_app/core/widgets/test_schedule_dialog.dart';
import 'package:mcq_test_app/features/teacher/theme/teacher_arctic_palette.dart';
import 'package:mcq_test_app/features/teacher/widgets/teacher_arctic_components.dart';
import 'package:mcq_test_app/models/question.dart';
import 'package:mcq_test_app/models/test.dart';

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
      showTeacherToast(
        context,
        'Cannot save or publish a test with 0 questions.',
        isError: true,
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
          showTeacherToast(context, 'Test changes saved!', isSuccess: true);
        } else {
          showTeacherToast(context, 'Saved as draft');
          if (widget.test.id.isNotEmpty) {
            Navigator.pop(context, true);
          } else {
            Navigator.popUntil(context, (route) => route.isFirst);
          }
        }
      }
    } catch (e) {
      if (mounted) {
        showTeacherToast(context, 'Failed to save: $e', isError: true);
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

  Future<void> _handleBack() async {
    if (!_hasUnsavedChanges) {
      Navigator.pop(context);
      return;
    }
    final discard = await TeacherConfirmDialog.show(
      context,
      icon: AppIcons.warning,
      title: 'Discard Unsaved Changes?',
      message: 'You have unsaved edits to this test. Leave without saving?',
      confirmLabel: 'Discard',
      destructive: true,
    );
    if (discard && mounted) {
      Navigator.pop(context);
    }
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final subtitle = _questions.isEmpty
        ? 'Add questions to get started'
        : '${_questions.length} MCQs • ${_test.duration} mins • ${_test.subject}';

    return PopScope(
      canPop: !_hasUnsavedChanges,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: Stack(
        children: [
          TeacherPageScaffold(
            title: 'Review Questions',
            subtitle: subtitle,
            headerIcon: AppIcons.quiz,
            maxContentWidth: 1320,
            onBack: _handleBack,
            actions: [
              if (_hasUnsavedChanges)
                const Padding(
                  padding: EdgeInsets.only(right: 8),
                  child: Center(
                    child: TeacherStatusBadge(
                      label: 'Unsaved',
                      foreground: TeacherArcticPalette.warningAmber,
                      background: TeacherArcticPalette.warningBg,
                      borderColor: TeacherArcticPalette.warningBorder,
                    ),
                  ),
                ),
              if (_questions.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Center(
                    child: TeacherStatusBadge(
                      label: 'Q ${_safeSelectedIndex + 1} / ${_questions.length}',
                      foreground: TeacherArcticPalette.primaryNavy,
                      background: TeacherArcticPalette.lightCyan,
                    ),
                  ),
                ),
            ],
            bottomNavigationBar: _buildBottomBar(),
            body: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 860;

                if (_questions.isEmpty) {
                  return ListView(
                    padding: const EdgeInsets.only(bottom: 24),
                    children: [
                      _buildSummaryHeader(compact: !isWide),
                      const SizedBox(height: 14),
                      _buildMetaActionBar(),
                      const SizedBox(height: 20),
                      _buildEmptyQuestionsState(),
                    ],
                  );
                }

                final activeIndex = _safeSelectedIndex;

                if (isWide) {
                  return Column(
                    children: [
                      _buildSummaryHeader(compact: false),
                      const SizedBox(height: 14),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                flex: 7,
                                child: _buildActiveQuestionPane(
                                  _questions[activeIndex],
                                  activeIndex,
                                ),
                              ),
                              const SizedBox(width: 16),
                              SizedBox(
                                width: constraints.maxWidth >= 1150
                                    ? 360
                                    : 300,
                                child: _buildQuestionListSidebar(activeIndex),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                }

                return Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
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
          if (_isLoading) _buildLoadingOverlay(),
        ],
      ),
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
              TeacherArcticPalette.primaryTeal,
            ),
            _metaChip(
              AppIcons.timer,
              '${_test.duration} min',
              TeacherArcticPalette.successGreen,
            ),
          ],
        ),
        OutlinedButton.icon(
          onPressed: () => _showQuestionEditorSheet(),
          style: OutlinedButton.styleFrom(
            foregroundColor: TeacherArcticPalette.primaryTeal,
            backgroundColor: TeacherArcticPalette.cardBackground,
            side: const BorderSide(color: TeacherArcticPalette.cardBorder),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(11),
            ),
          ),
          icon: const Icon(AppIcons.addCircleOutline, size: 16),
          label: const Text(
            'Add Question',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
          ),
        ),
      ],
    );
  }

  Widget _metaChip(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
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
    return TeacherEmptyStatePanel(
      icon: AppIcons.quiz,
      title: 'No questions in this test',
      message: 'Add at least one MCQ before saving or publishing.',
      actionLabel: 'Add New Question',
      onAction: () => _showQuestionEditorSheet(),
    );
  }

  // ── Summary header ────────────────────────────────────────────────────────

  Widget _buildSummaryHeader({bool compact = false}) {
    return Container(
      padding: EdgeInsets.all(compact ? 14 : 18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            TeacherArcticPalette.primaryNavy,
            TeacherArcticPalette.primaryBlue,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: TeacherArcticPalette.primaryNavy.withValues(alpha: 0.2),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: compact ? 16.5 : 18,
                          letterSpacing: -0.2,
                          fontFamilyFallback:
                              TeacherArcticPalette.fontFallback,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Material(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(9),
                      child: InkWell(
                        onTap: _showEditTestDialog,
                        borderRadius: BorderRadius.circular(9),
                        mouseCursor: SystemMouseCursors.click,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                AppIcons.edit,
                                color: Colors.white,
                                size: 14,
                              ),
                              if (!compact) ...[
                                const SizedBox(width: 5),
                                const Text(
                                  'Edit Details',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                if (_test.topic.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    (_test.title != null && _test.title!.isNotEmpty)
                        ? '${_test.subject} • ${_test.topic}'
                        : _test.topic,
                    style: const TextStyle(
                      color: TeacherArcticPalette.lightCyan,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    InkWell(
                      onTap: () {
                        if (_test.testCode != null) {
                          Clipboard.setData(
                            ClipboardData(text: _test.testCode!),
                          );
                          showTeacherToast(context, 'Test code copied!');
                        }
                      },
                      borderRadius: BorderRadius.circular(9),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.34),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              AppIcons.vpnKey,
                              color: TeacherArcticPalette.lightCyan,
                              size: 13.5,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _test.testCode ?? 'N/A',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                                letterSpacing: 1.6,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(
                              AppIcons.copy,
                              color: TeacherArcticPalette.lightCyan,
                              size: 13,
                            ),
                          ],
                        ),
                      ),
                    ),
                    _whiteBadge(
                      'Std ${_test.studentClass}${(_test.division ?? '').isNotEmpty ? "-${_test.division}" : ""}',
                    ),
                    _whiteBadge(_test.level.toUpperCase()),
                    _whiteBadge(_test.medium.toUpperCase()),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _whiteBadge(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  // ── Left Pane: Active Question & Options Editor ───────────────────────────

  Widget _buildActiveQuestionPane(Question question, int index) {
    final correctLetter = question.correctAnswer;
    final hasImage =
        question.imageUrl != null && question.imageUrl!.trim().isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        color: TeacherArcticPalette.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: TeacherArcticPalette.cardBorder),
        boxShadow: TeacherArcticPalette.cardShadow,
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: const BoxDecoration(
              color: TeacherArcticPalette.softSurface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
              border: Border(
                bottom: BorderSide(color: TeacherArcticPalette.cardBorder),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: TeacherArcticPalette.primaryTeal,
                    borderRadius: BorderRadius.circular(9),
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
                TeacherStatusBadge(
                  label: 'Answer: $correctLetter',
                  foreground: TeacherArcticPalette.successGreen,
                  background: TeacherArcticPalette.successBg,
                  borderColor: TeacherArcticPalette.successBorder,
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
                    color: TeacherArcticPalette.primaryTeal,
                  ),
                ),
                IconButton(
                  onPressed: () => _confirmDeleteQuestion(index),
                  tooltip: 'Delete Question',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(
                    AppIcons.deleteOutline,
                    size: 19,
                    color: TeacherArcticPalette.errorRed,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FormulaText(
                    question.questionText,
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: TeacherArcticPalette.primaryText,
                      height: 1.5,
                    ),
                  ),
                  if (hasImage) ...[
                    const SizedBox(height: 10),
                    _buildQuestionImage(question.imageUrl!),
                  ],
                  const SizedBox(height: 12),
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
                        OutlinedButton.icon(
                          onPressed: () => _autoGenerateDiagram(index),
                          icon: const Icon(AppIcons.autoAwesome, size: 15),
                          label: Text(
                            hasImage
                                ? 'Regenerate Diagram'
                                : 'Auto-Generate Diagram',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: TeacherArcticPalette.primaryBlue,
                            backgroundColor: TeacherArcticPalette.lightCyan,
                            side: const BorderSide(
                              color: TeacherArcticPalette.cardBorder,
                            ),
                            visualDensity: VisualDensity.compact,
                          ),
                        ),
                      OutlinedButton.icon(
                        onPressed: () => _pickImageForQuestion(index),
                        icon: Icon(
                          hasImage
                              ? AppIcons.photoLibrary
                              : AppIcons.uploadFile,
                          size: 15,
                        ),
                        label: Text(
                          hasImage ? 'Change Image' : 'Upload Image',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: TeacherArcticPalette.primaryText,
                          backgroundColor: TeacherArcticPalette.softSurface,
                          side: const BorderSide(
                            color: TeacherArcticPalette.cardBorder,
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                      if (widget.pdfPageImages != null &&
                          widget.pdfPageImages!.isNotEmpty)
                        OutlinedButton.icon(
                          onPressed: () => _cropFromPdfPage(index),
                          icon: const Icon(AppIcons.image, size: 15),
                          label: const Text(
                            'Crop from PDF',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: TeacherArcticPalette.primaryTeal,
                            backgroundColor: TeacherArcticPalette.lightCyan,
                            side: const BorderSide(
                              color: TeacherArcticPalette.cardBorder,
                            ),
                            visualDensity: VisualDensity.compact,
                          ),
                        ),
                      if (hasImage)
                        IconButton(
                          icon: const Icon(
                            AppIcons.deleteOutline,
                            size: 18,
                            color: TeacherArcticPalette.errorRed,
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
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: TeacherArcticPalette.successBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: TeacherArcticPalette.successBorder,
                      ),
                    ),
                    child: Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      alignment: WrapAlignment.spaceBetween,
                      children: [
                        const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              AppIcons.checkCircle,
                              size: 17,
                              color: TeacherArcticPalette.successGreen,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Select Correct Answer:',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: TeacherArcticPalette.primaryText,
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
                                      : TeacherArcticPalette.primaryText,
                                ),
                              ),
                              selected: isSelected,
                              selectedColor: TeacherArcticPalette.successGreen,
                              backgroundColor: Colors.white,
                              side: BorderSide(
                                color: isSelected
                                    ? TeacherArcticPalette.successGreen
                                    : TeacherArcticPalette.cardBorder,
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
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: TeacherArcticPalette.softSurface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: TeacherArcticPalette.cardBorder,
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            AppIcons.lightbulb,
                            color: TeacherArcticPalette.primaryTeal,
                            size: 17,
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: FormulaText(
                              question.explanation,
                              style: const TextStyle(
                                fontSize: 13,
                                color: TeacherArcticPalette.secondaryText,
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
        color: TeacherArcticPalette.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: TeacherArcticPalette.cardBorder),
        boxShadow: TeacherArcticPalette.cardShadow,
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
            decoration: const BoxDecoration(
              color: TeacherArcticPalette.softSurface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
              border: Border(
                bottom: BorderSide(color: TeacherArcticPalette.cardBorder),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  AppIcons.quiz,
                  size: 17,
                  color: TeacherArcticPalette.primaryTeal,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'All MCQs (${_questions.length})',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                      color: TeacherArcticPalette.primaryText,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => _showQuestionEditorSheet(),
                  icon: const Icon(
                    AppIcons.addCircleOutline,
                    size: 15,
                    color: TeacherArcticPalette.primaryTeal,
                  ),
                  label: const Text(
                    'Add',
                    style: TextStyle(
                      color: TeacherArcticPalette.primaryTeal,
                      fontWeight: FontWeight.w800,
                      fontSize: 12.5,
                    ),
                  ),
                  style: TextButton.styleFrom(
                    backgroundColor: TeacherArcticPalette.lightCyan,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    visualDensity: VisualDensity.compact,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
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
              separatorBuilder: (context, index) => const SizedBox(height: 8),
              itemBuilder: (context, i) {
                final q = _questions[i];
                final isSelected = i == activeIndex;
                final hasImg =
                    q.imageUrl != null && q.imageUrl!.trim().isNotEmpty;

                return InkWell(
                  onTap: () => setState(() => _selectedIndex = i),
                  borderRadius: BorderRadius.circular(12),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? TeacherArcticPalette.selectedBg
                          : TeacherArcticPalette.softSurface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected
                            ? TeacherArcticPalette.primaryTeal
                            : TeacherArcticPalette.cardBorder,
                        width: isSelected ? 1.5 : 1,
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
                                ? TeacherArcticPalette.primaryTeal
                                : TeacherArcticPalette.lightCyan,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${i + 1}',
                            style: TextStyle(
                              color: isSelected
                                  ? Colors.white
                                  : TeacherArcticPalette.primaryNavy,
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
                                  color: TeacherArcticPalette.primaryText,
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
                                      color: TeacherArcticPalette.successBg,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      'Ans: ${q.correctAnswer}',
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w800,
                                        color: TeacherArcticPalette.successGreen,
                                      ),
                                    ),
                                  ),
                                  if (hasImg) ...[
                                    const SizedBox(width: 6),
                                    const Icon(
                                      AppIcons.image,
                                      size: 13,
                                      color: TeacherArcticPalette.secondaryText,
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
      height: 42,
      child: Row(
        children: [
          Expanded(
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _questions.length,
              separatorBuilder: (context, index) => const SizedBox(width: 6),
              itemBuilder: (context, i) {
                final q = _questions[i];
                final isSelected = i == activeIndex;
                return InkWell(
                  onTap: () => setState(() => _selectedIndex = i),
                  borderRadius: BorderRadius.circular(11),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? TeacherArcticPalette.primaryTeal
                          : TeacherArcticPalette.cardBackground,
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(
                        color: isSelected
                            ? TeacherArcticPalette.primaryTeal
                            : TeacherArcticPalette.cardBorder,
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
                              : TeacherArcticPalette.primaryText,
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
            borderRadius: BorderRadius.circular(11),
            child: Container(
              height: 42,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: TeacherArcticPalette.lightCyan,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: TeacherArcticPalette.cardBorder),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    AppIcons.quiz,
                    size: 15,
                    color: TeacherArcticPalette.primaryTeal,
                  ),
                  SizedBox(width: 5),
                  Text(
                    'All',
                    style: TextStyle(
                      color: TeacherArcticPalette.primaryNavy,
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
      backgroundColor: TeacherArcticPalette.cardBackground,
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
                      color: TeacherArcticPalette.primaryText,
                    ),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _showQuestionEditorSheet();
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: TeacherArcticPalette.primaryTeal,
                    ),
                    icon: const Icon(AppIcons.addCircleOutline, size: 16),
                    label: const Text(
                      'Add Question',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: TeacherArcticPalette.rowDivider),
            Expanded(
              child: ListView.separated(
                controller: scrollCtrl,
                padding: const EdgeInsets.all(14),
                itemCount: _questions.length,
                separatorBuilder: (context, index) => const SizedBox(height: 8),
                itemBuilder: (context, i) {
                  final q = _questions[i];
                  final isSelected = i == activeIndex;
                  return ListTile(
                    selected: isSelected,
                    selectedTileColor: TeacherArcticPalette.selectedBg,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: isSelected
                            ? TeacherArcticPalette.primaryTeal
                            : TeacherArcticPalette.cardBorder,
                      ),
                    ),
                    leading: CircleAvatar(
                      radius: 15,
                      backgroundColor: isSelected
                          ? TeacherArcticPalette.primaryTeal
                          : TeacherArcticPalette.lightCyan,
                      child: Text(
                        '${i + 1}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: isSelected
                              ? Colors.white
                              : TeacherArcticPalette.primaryNavy,
                        ),
                      ),
                    ),
                    title: Text(
                      q.questionText.replaceAll('\n', ' ').replaceAll(r'$', ''),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        color: TeacherArcticPalette.primaryText,
                      ),
                    ),
                    trailing: TeacherStatusBadge(
                      label: 'Ans: ${q.correctAnswer}',
                      foreground: TeacherArcticPalette.successGreen,
                      background: TeacherArcticPalette.successBg,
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
        placeholder: (context, url) => const Center(
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: TeacherArcticPalette.primaryTeal,
          ),
        ),
        errorWidget: (context, url, error) => const Icon(
          AppIcons.brokenImage,
          color: TeacherArcticPalette.secondaryText,
        ),
      );
    } else {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      constraints: const BoxConstraints(maxHeight: 190),
      width: double.infinity,
      decoration: BoxDecoration(
        color: TeacherArcticPalette.cardBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: TeacherArcticPalette.cardBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: Center(child: imgWidget),
    );
  }

  Future<void> _cropFromPdfPage(int index) async {
    final pages = widget.pdfPageImages;
    if (pages == null || pages.isEmpty) return;

    int selectedPage = 0;
    final selectionNotifier = ValueNotifier<Rect?>(null);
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
                      const Icon(
                        AppIcons.image,
                        color: TeacherArcticPalette.primaryTeal,
                      ),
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
                              selectionNotifier.value = null;
                              setDialogState(() {
                                selectedPage = val;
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
                              dragStart = pt;
                              selectionNotifier.value = Rect.fromPoints(pt, pt);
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
                              selectionNotifier.value = Rect.fromPoints(
                                dragStart!,
                                pt,
                              );
                            },
                            child: Stack(
                              children: [
                                Image.memory(
                                  pageBytes,
                                  key: ValueKey('crop_page_$selectedPage'),
                                  fit: BoxFit.contain,
                                  gaplessPlayback: true,
                                ),
                                Positioned.fill(
                                  child: ValueListenableBuilder<Rect?>(
                                    valueListenable: selectionNotifier,
                                    builder: (_, r, _) {
                                      if (r == null) {
                                        return const SizedBox.shrink();
                                      }
                                      return LayoutBuilder(
                                        builder: (_, imgConstraints) {
                                          final w = imgConstraints.maxWidth;
                                          final h = imgConstraints.maxHeight;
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
                                                    color: TeacherArcticPalette
                                                        .primaryTeal
                                                        .withValues(alpha: 0.18),
                                                    border: Border.all(
                                                      color: TeacherArcticPalette
                                                          .primaryTeal,
                                                      width: 2,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          );
                                        },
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
                      ValueListenableBuilder<Rect?>(
                        valueListenable: selectionNotifier,
                        builder: (_, normSelection, _) => ElevatedButton(
                          onPressed: (isCropping ||
                                  normSelection == null ||
                                  normSelection.width < 0.02 ||
                                  normSelection.height < 0.02)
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
                                    final r = normSelection;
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

    selectionNotifier.dispose();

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
      showTeacherToast(
        context,
        'Reaction diagram generated successfully!',
        isSuccess: true,
      );
    } else if (mounted) {
      // Offer manual formula input modal
      final controller = TextEditingController(text: q.questionText);
      final userScheme = await showDialog<String>(
        context: context,
        barrierColor: TeacherArcticPalette.primaryNavy.withValues(alpha: 0.45),
        builder: (ctx) => Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: TeacherArcticPalette.lightCyan,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          AppIcons.science,
                          color: TeacherArcticPalette.primaryTeal,
                          size: 19,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'Reaction Scheme',
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          color: TeacherArcticPalette.primaryText,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Enter reaction sequence using arrows (e.g. A ──(Reagents)──> B):',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: TeacherArcticPalette.secondaryText,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: controller,
                    maxLines: 3,
                    decoration: TeacherArcticPalette.inputDecoration(
                      hintText:
                          'e.g. CH₃-CH₂-OH ──(PCl₅)──> X ──(KOH)──> Y',
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Cancel'),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: TeacherArcticPalette.primaryTeal,
                          foregroundColor: Colors.white,
                          elevation: 0,
                        ),
                        onPressed: () => Navigator.pop(ctx, controller.text),
                        child: const Text('Generate Diagram'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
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
            _hasUnsavedChanges = true;
          });
          showTeacherToast(
            context,
            'Reaction diagram generated successfully!',
            isSuccess: true,
          );
        } else if (mounted) {
          showTeacherToast(
            context,
            'Could not generate diagram from provided formula.',
            isError: true,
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
      child: Material(
        color: isCorrect
            ? TeacherArcticPalette.successBg
            : TeacherArcticPalette.cardBackground,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          mouseCursor: SystemMouseCursors.click,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isCorrect
                    ? TeacherArcticPalette.successGreen
                    : TeacherArcticPalette.cardBorder,
                width: isCorrect ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: isCorrect
                        ? TeacherArcticPalette.successGreen
                        : TeacherArcticPalette.lightCyan,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    label,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                      color: isCorrect
                          ? Colors.white
                          : TeacherArcticPalette.primaryNavy,
                    ),
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: FormulaText(
                    text,
                    style: TextStyle(
                      fontSize: 13.5,
                      color: isCorrect
                          ? TeacherArcticPalette.successGreen
                          : TeacherArcticPalette.primaryText,
                      fontWeight:
                          isCorrect ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
                if (isCorrect)
                  const Icon(
                    AppIcons.checkCircle,
                    color: TeacherArcticPalette.successGreen,
                    size: 17,
                  ),
              ],
            ),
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
    showTeacherToast(
      context,
      'Q${index + 1} correct answer changed to $letter',
      isSuccess: true,
      duration: const Duration(seconds: 1),
    );
  }

  Future<void> _confirmDeleteQuestion(int index) async {
    final confirm = await TeacherConfirmDialog.show(
      context,
      icon: AppIcons.deleteOutline,
      title: 'Delete Question?',
      message:
          'Remove Question ${index + 1} from this test? You can add new questions anytime.',
      confirmLabel: 'Delete',
      destructive: true,
    );

    if (confirm && mounted) {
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

    bool useAiMode = !isEditing;
    final aiTopicController = TextEditingController(text: _test.topic);
    int aiCount = 5;
    bool isGeneratingAi = false;
    String? aiError;
    final isDesktopModal = MediaQuery.sizeOf(context).width >= 700;

    Widget buildEditorContent(BuildContext ctx, StateSetter setSheetState) {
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
                (q) => AiGeneratorService.normalizeQuestionText(q.questionText),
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

      return SingleChildScrollView(
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!isDesktopModal) ...[
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: TeacherArcticPalette.cardBorder,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
              ],
              Row(
                children: [
                  Expanded(
                    child: Text(
                      isEditing
                          ? 'Edit Question ${index + 1}'
                          : 'Add New Question',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: TeacherArcticPalette.primaryText,
                      ),
                    ),
                  ),
                  if (isDesktopModal)
                    IconButton(
                      onPressed: isGeneratingAi
                          ? null
                          : () => Navigator.pop(ctx),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: TeacherArcticPalette.secondaryText,
                      ),
                    ),
                ],
              ),
              if (!isEditing) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: TeacherArcticPalette.softSurface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: TeacherArcticPalette.cardBorder,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: isGeneratingAi
                              ? null
                              : () => setSheetState(() => useAiMode = true),
                          borderRadius: BorderRadius.circular(9),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            decoration: BoxDecoration(
                              color: useAiMode
                                  ? TeacherArcticPalette.primaryTeal
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  AppIcons.autoAwesome,
                                  size: 15,
                                  color: useAiMode
                                      ? Colors.white
                                      : TeacherArcticPalette.secondaryText,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Generate with AI',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: useAiMode
                                        ? Colors.white
                                        : TeacherArcticPalette.secondaryText,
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
                              : () => setSheetState(() => useAiMode = false),
                          borderRadius: BorderRadius.circular(9),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            decoration: BoxDecoration(
                              color: !useAiMode
                                  ? TeacherArcticPalette.primaryTeal
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  AppIcons.edit,
                                  size: 15,
                                  color: !useAiMode
                                      ? Colors.white
                                      : TeacherArcticPalette.secondaryText,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Manual Entry',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: !useAiMode
                                        ? Colors.white
                                        : TeacherArcticPalette.secondaryText,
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
                  decoration: TeacherArcticPalette.inputDecoration(
                    labelText: 'Topic / Sub-topic *',
                    hintText: 'e.g. Newton\'s Laws of Motion',
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'How many questions to add?',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: TeacherArcticPalette.primaryText,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [1, 2, 3, 5, 10].map((cnt) {
                    final isSel = aiCount == cnt;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: InkWell(
                          onTap: isGeneratingAi
                              ? null
                              : () => setSheetState(() => aiCount = cnt),
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: isSel
                                  ? TeacherArcticPalette.primaryTeal
                                  : TeacherArcticPalette.softSurface,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: isSel
                                    ? TeacherArcticPalette.primaryTeal
                                    : TeacherArcticPalette.cardBorder,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              '$cnt',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: isSel
                                    ? Colors.white
                                    : TeacherArcticPalette.primaryText,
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
                      color: TeacherArcticPalette.errorBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: TeacherArcticPalette.errorBorder,
                      ),
                    ),
                    child: Text(
                      aiError!,
                      style: const TextStyle(
                        color: TeacherArcticPalette.errorRed,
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
                        style: OutlinedButton.styleFrom(
                          foregroundColor: TeacherArcticPalette.primaryText,
                          side: const BorderSide(
                            color: TeacherArcticPalette.cardBorder,
                          ),
                          minimumSize: const Size(0, 44),
                        ),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton.icon(
                        onPressed: isGeneratingAi ? null : generateWithAi,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: TeacherArcticPalette.primaryTeal,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          minimumSize: const Size(0, 44),
                        ),
                        icon: isGeneratingAi
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(AppIcons.autoAwesome, size: 17),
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
                  decoration: TeacherArcticPalette.inputDecoration(
                    labelText: 'Question Text *',
                    hintText: 'Enter the question...',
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
                        decoration: TeacherArcticPalette.inputDecoration(
                          labelText: 'Option A *',
                          hintText: 'Option A',
                        ),
                        validator: (v) =>
                            (v == null || v.trim().isEmpty) ? 'Required' : null,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: bController,
                        decoration: TeacherArcticPalette.inputDecoration(
                          labelText: 'Option B *',
                          hintText: 'Option B',
                        ),
                        validator: (v) =>
                            (v == null || v.trim().isEmpty) ? 'Required' : null,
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
                        decoration: TeacherArcticPalette.inputDecoration(
                          labelText: 'Option C *',
                          hintText: 'Option C',
                        ),
                        validator: (v) =>
                            (v == null || v.trim().isEmpty) ? 'Required' : null,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: dController,
                        decoration: TeacherArcticPalette.inputDecoration(
                          labelText: 'Option D *',
                          hintText: 'Option D',
                        ),
                        validator: (v) =>
                            (v == null || v.trim().isEmpty) ? 'Required' : null,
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
                    color: TeacherArcticPalette.primaryText,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: ['A', 'B', 'C', 'D'].map((letter) {
                    final isSel = selectedCorrect == letter;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: InkWell(
                          onTap: () =>
                              setSheetState(() => selectedCorrect = letter),
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: isSel
                                  ? TeacherArcticPalette.successGreen
                                  : TeacherArcticPalette.softSurface,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: isSel
                                    ? TeacherArcticPalette.successGreen
                                    : TeacherArcticPalette.cardBorder,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              letter,
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: isSel
                                    ? Colors.white
                                    : TeacherArcticPalette.primaryText,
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
                  decoration: TeacherArcticPalette.inputDecoration(
                    labelText: 'Explanation (Optional)',
                    hintText: 'Why is this answer correct?',
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: TeacherArcticPalette.primaryText,
                          side: const BorderSide(
                            color: TeacherArcticPalette.cardBorder,
                          ),
                          minimumSize: const Size(0, 44),
                        ),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: TeacherArcticPalette.primaryTeal,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          minimumSize: const Size(0, 44),
                        ),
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
      );
    }

    final result = isDesktopModal
        ? await showDialog<List<Question>>(
            context: context,
            barrierColor: TeacherArcticPalette.primaryNavy.withValues(
              alpha: 0.45,
            ),
            builder: (ctx) => StatefulBuilder(
              builder: (ctx, setSheetState) => Dialog(
                backgroundColor: Colors.transparent,
                elevation: 0,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: 600,
                    maxHeight: 680,
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: TeacherArcticPalette.cardBackground,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: TeacherArcticPalette.cardBorder,
                      ),
                      boxShadow: TeacherArcticPalette.dialogShadow,
                    ),
                    child: buildEditorContent(ctx, setSheetState),
                  ),
                ),
              ),
            ),
          )
        : await showModalBottomSheet<List<Question>>(
            context: context,
            isScrollControlled: true,
            backgroundColor: TeacherArcticPalette.cardBackground,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
            ),
            builder: (ctx) => StatefulBuilder(
              builder: (ctx, setSheetState) => Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  16,
                  20,
                  MediaQuery.of(ctx).viewInsets.bottom + 24,
                ),
                child: buildEditorContent(ctx, setSheetState),
              ),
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
        showTeacherToast(
          context,
          result.length == 1
              ? 'Added 1 new question!'
              : 'Added ${result.length} new questions!',
          isSuccess: true,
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
    final isDesktopModal = MediaQuery.sizeOf(context).width >= 700;

    Widget buildForm(BuildContext ctx, StateSetter setSheetState) {
      return SingleChildScrollView(
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!isDesktopModal) ...[
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: TeacherArcticPalette.cardBorder,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
              ],
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Edit Test Details',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: TeacherArcticPalette.primaryText,
                      ),
                    ),
                  ),
                  if (isDesktopModal)
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: TeacherArcticPalette.secondaryText,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: titleController,
                decoration: TeacherArcticPalette.inputDecoration(
                  labelText: 'Test Title (Optional)',
                  hintText: 'e.g. Weekly Test 1',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: subjectController,
                decoration: TeacherArcticPalette.inputDecoration(
                  labelText: 'Subject *',
                  hintText: 'Physics',
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: topicController,
                decoration: TeacherArcticPalette.inputDecoration(
                  labelText: 'Topic *',
                  hintText: 'Laws of Motion',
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
                      decoration: TeacherArcticPalette.inputDecoration(
                        labelText: 'Duration (mins) *',
                        hintText: '30',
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
                      decoration: TeacherArcticPalette.inputDecoration(
                        labelText: 'Class / Std *',
                        hintText: '12',
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Required' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: divisionController,
                decoration: TeacherArcticPalette.inputDecoration(
                  labelText: 'Division (Optional, blank = All)',
                  hintText: 'e.g. A or A, B',
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: selectedMedium,
                      decoration: TeacherArcticPalette.inputDecoration(
                        labelText: 'Medium',
                        hintText: 'English',
                      ),
                      items: mediumOptions
                          .map(
                            (m) => DropdownMenuItem(value: m, child: Text(m)),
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
                      decoration: TeacherArcticPalette.inputDecoration(
                        labelText: 'Level',
                        hintText: 'Boards / GUJCET',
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
                activeThumbColor: TeacherArcticPalette.primaryTeal,
                title: const Text(
                  'Shuffle Questions',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: TeacherArcticPalette.primaryText,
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
                      style: OutlinedButton.styleFrom(
                        foregroundColor: TeacherArcticPalette.primaryText,
                        side: const BorderSide(
                          color: TeacherArcticPalette.cardBorder,
                        ),
                        minimumSize: const Size(0, 44),
                      ),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: TeacherArcticPalette.primaryTeal,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        minimumSize: const Size(0, 44),
                      ),
                      onPressed: () {
                        if (!formKey.currentState!.validate()) return;
                        final divText = divisionController.text.trim();
                        final editedTest = _test.copyWith(
                          title: titleController.text.trim(),
                          subject: subjectController.text.trim(),
                          topic: topicController.text.trim(),
                          duration: int.parse(durationController.text.trim()),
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
      );
    }

    final updated = isDesktopModal
        ? await showDialog<Test>(
            context: context,
            barrierColor: TeacherArcticPalette.primaryNavy.withValues(
              alpha: 0.45,
            ),
            builder: (ctx) => StatefulBuilder(
              builder: (ctx, setSheetState) => Dialog(
                backgroundColor: Colors.transparent,
                elevation: 0,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: 560,
                    maxHeight: 680,
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: TeacherArcticPalette.cardBackground,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: TeacherArcticPalette.cardBorder,
                      ),
                      boxShadow: TeacherArcticPalette.dialogShadow,
                    ),
                    child: buildForm(ctx, setSheetState),
                  ),
                ),
              ),
            ),
          )
        : await showModalBottomSheet<Test>(
            context: context,
            isScrollControlled: true,
            backgroundColor: TeacherArcticPalette.cardBackground,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
            ),
            builder: (ctx) => StatefulBuilder(
              builder: (ctx, setSheetState) => Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  16,
                  20,
                  MediaQuery.of(ctx).viewInsets.bottom + 24,
                ),
                child: buildForm(ctx, setSheetState),
              ),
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
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        decoration: const BoxDecoration(
          color: TeacherArcticPalette.cardBackground,
          border: Border(
            top: BorderSide(color: TeacherArcticPalette.cardBorder),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Center(
            heightFactor: 1.0,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1320),
              child: Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          showTeacherToast(
                            context,
                            'Generating test question paper PDF...',
                          );
                          try {
                            final path = await PdfExportService
                                .generateAndSaveTestPaperPdf(
                              test: _test,
                              questions: _questions,
                              includeAnswerKey: true,
                            );
                            if (mounted && path != null) {
                              showTeacherToast(
                                context,
                                'PDF downloaded: $path',
                                isSuccess: true,
                              );
                            }
                          } catch (e) {
                            if (mounted) {
                              showTeacherToast(
                                context,
                                'Failed: $e',
                                isError: true,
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
                          foregroundColor: TeacherArcticPalette.primaryTeal,
                          side: const BorderSide(
                            color: TeacherArcticPalette.primaryTeal,
                            width: 1.4,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 48,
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
                          _hasUnsavedChanges
                              ? AppIcons.saveOutline
                              : AppIcons.check,
                          size: 18,
                        ),
                        label: Text(
                          _hasUnsavedChanges ? 'Save Changes' : 'Done',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: TeacherArcticPalette.primaryTeal,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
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

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: const BoxDecoration(
        color: TeacherArcticPalette.cardBackground,
        border: Border(
          top: BorderSide(color: TeacherArcticPalette.cardBorder),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1.0,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1320),
            child: Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 48,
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
                        foregroundColor: TeacherArcticPalette.primaryTeal,
                        side: const BorderSide(
                          color: TeacherArcticPalette.primaryTeal,
                          width: 1.4,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: SizedBox(
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: _isLoading ? null : _showPublishConfirm,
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
                        backgroundColor: TeacherArcticPalette.primaryTeal,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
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

  Future<void> _showPublishConfirm() async {
    final confirm = await TeacherConfirmDialog.show(
      context,
      icon: AppIcons.rocketLaunch,
      title: 'Publish this test?',
      message:
          'Students will be able to join using the test code. You have ${_questions.length} questions ready.',
      confirmLabel: 'Yes, Publish!',
    );
    if (confirm && mounted) {
      _saveTest(TestStatus.published);
    }
  }

  // ── Loading overlay ───────────────────────────────────────────────────────

  Widget _buildLoadingOverlay() {
    return Positioned.fill(
      child: Container(
        color: TeacherArcticPalette.primaryNavy.withValues(alpha: 0.42),
        child: Center(
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: TeacherArcticPalette.cardBackground,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: TeacherArcticPalette.cardBorder),
              boxShadow: TeacherArcticPalette.dialogShadow,
            ),
            child: const SpinKitFadingCube(
              color: TeacherArcticPalette.primaryTeal,
              size: 38.0,
            ),
          ),
        ),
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
                ? TeacherArcticPalette.successGreen
                : TeacherArcticPalette.primaryTeal,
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
        showTeacherToast(
          context,
          'Failed to broadcast to class: $e',
          isError: true,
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
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: TeacherArcticPalette.cardBackground,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: TeacherArcticPalette.cardBorder),
            boxShadow: TeacherArcticPalette.dialogShadow,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      TeacherArcticPalette.primaryNavy,
                      TeacherArcticPalette.primaryTeal,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: TeacherArcticPalette.primaryTeal.withValues(
                        alpha: 0.28,
                      ),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Icon(
                  AppIcons.rocketLaunch,
                  color: Colors.white,
                  size: 30,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Test Published Live!',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: TeacherArcticPalette.primaryText,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${t.subject}: ${t.topic}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: TeacherArcticPalette.primaryTeal,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Std ${t.studentClass}${widget.divStr} • ${t.duration} mins${t.testCode != null ? " • Code: ${t.testCode}" : ""}',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: TeacherArcticPalette.secondaryText,
                ),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: TeacherArcticPalette.softSurface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: TeacherArcticPalette.cardBorder),
                ),
                child: const Row(
                  children: [
                    Icon(
                      AppIcons.chatUnread,
                      color: TeacherArcticPalette.primaryTeal,
                      size: 21,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Broadcast an interactive card into the class chat so students can take this test with 1-tap!',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: TeacherArcticPalette.primaryText,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isBroadcasting ? null : _broadcastToClass,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: TeacherArcticPalette.primaryTeal,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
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
                    _isBroadcasting ? 'Broadcasting...' : 'Send to Class Chat',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: _isBroadcasting ? null : widget.onDone,
                  child: const Text(
                    'Later, Go to Dashboard',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: TeacherArcticPalette.secondaryText,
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
}
