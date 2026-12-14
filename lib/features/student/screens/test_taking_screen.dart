import 'dart:async';
import 'dart:math';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mcq_test_app/core/services/supabase_service.dart';
import 'package:mcq_test_app/core/services/test_progress_service.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/core/widgets/app_content_width.dart';
import 'package:mcq_test_app/core/widgets/cached_base64_image.dart';
import 'package:mcq_test_app/features/student/screens/result_screen.dart';
import 'package:mcq_test_app/features/student/widgets/exam_attempt_components.dart';
import 'package:mcq_test_app/features/student/widgets/student_dashboard_components.dart';
import 'package:mcq_test_app/models/question.dart';
import 'package:mcq_test_app/models/test.dart';

class TestTakingScreen extends StatefulWidget {
  const TestTakingScreen({
    super.key,
    required this.test,
    this.loadQuestionsOverride,
    this.submitAttemptOverride,
    this.currentUserIdOverride,
    this.studentInitialOverride,
    this.initialRemainingSecondsOverride,
    this.resultBuilderOverride,
  });

  final Test test;

  @visibleForTesting
  final Future<List<Question>> Function()? loadQuestionsOverride;

  @visibleForTesting
  final Future<void> Function(int score, Map<String, String> selectedAnswers)?
  submitAttemptOverride;

  @visibleForTesting
  final String? currentUserIdOverride;

  @visibleForTesting
  final String? studentInitialOverride;

  @visibleForTesting
  final int? initialRemainingSecondsOverride;

  @visibleForTesting
  final Widget Function(
    BuildContext context, {
    required int score,
    required int total,
    required List<Question> questions,
    required Map<String, String> selectedAnswers,
  })?
  resultBuilderOverride;

  @override
  State<TestTakingScreen> createState() => _TestTakingScreenState();
}

class _TestTakingScreenState extends State<TestTakingScreen>
    with WidgetsBindingObserver {
  static const double _mobileMaxWidth = 600.0;
  static const double _desktopMinWidth = 1024.0;
  static const double _maxWorkspaceWidth = 1200.0;

  final ScrollController _questionScrollController = ScrollController();

  late int _remainingSeconds;
  Timer? _timer;
  int _currentQuestionIndex = 0;
  final Map<String, String> _selectedAnswers = {};
  List<Question> _questions = [];
  bool _isLoading = true;
  bool _hasSubmitted = false;
  String? _questionsLoadError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _remainingSeconds =
        widget.initialRemainingSecondsOverride ?? (widget.test.duration * 60);
    _loadQuestions();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _persistProgress();
    }
  }

  bool get _useProgressPersistence =>
      widget.loadQuestionsOverride == null &&
      widget.submitAttemptOverride == null;

  String _safeCurrentUserId() {
    if (widget.currentUserIdOverride != null) {
      return widget.currentUserIdOverride!;
    }
    try {
      return SupabaseService().currentUser?.id ?? '';
    } catch (_) {
      return '';
    }
  }

  String _resolvedStudentInitial() {
    final override = widget.studentInitialOverride?.trim() ?? '';
    if (override.isNotEmpty) return override[0].toUpperCase();
    try {
      final user = SupabaseService().currentUser;
      final metaName = user?.userMetadata?['name']?.toString().trim() ?? '';
      if (metaName.isNotEmpty) return metaName[0].toUpperCase();
      final email = user?.email?.trim() ?? '';
      if (email.isNotEmpty) return email[0].toUpperCase();
    } catch (_) {}
    return 'S';
  }

  int _deterministicHash(String input) {
    int hash = 0x811c9dc5;
    for (int i = 0; i < input.length; i++) {
      hash ^= input.codeUnitAt(i);
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    return hash;
  }

  Future<void> _loadQuestions() async {
    setState(() => _isLoading = true);
    try {
      final fetched = widget.loadQuestionsOverride != null
          ? await widget.loadQuestionsOverride!()
          : await SupabaseService().getTestQuestions(widget.test.id);
      final questions = List<Question>.from(fetched);
      final studentId = _safeCurrentUserId();
      if (widget.test.shuffleQuestions && questions.length > 1) {
        final seed = _deterministicHash('${widget.test.id}_$studentId');
        questions.shuffle(Random(seed));
      }

      TestProgressData? savedProgress;
      if (_useProgressPersistence &&
          questions.isNotEmpty &&
          studentId.isNotEmpty &&
          widget.initialRemainingSecondsOverride == null) {
        savedProgress = await TestProgressService.loadProgress(
          studentId: studentId,
          testId: widget.test.id,
        );
      }

      if (mounted) {
        var restoredIndex = 0;
        var restoredSeconds = _remainingSeconds;
        final restoredAnswers = <String, String>{};
        var didResume = false;

        if (savedProgress != null && questions.isNotEmpty) {
          final validIds = questions.map((q) => q.id).toSet();
          for (final entry in savedProgress.selectedAnswers.entries) {
            if (validIds.contains(entry.key)) {
              restoredAnswers[entry.key] = entry.value;
            }
          }
          restoredIndex = savedProgress.currentQuestionIndex.clamp(
            0,
            questions.length - 1,
          );
          final maxSeconds = max(1, widget.test.duration * 60);
          restoredSeconds = savedProgress.remainingSeconds.clamp(1, maxSeconds);
          didResume =
              restoredAnswers.isNotEmpty ||
              restoredIndex > 0 ||
              restoredSeconds < maxSeconds;
        }

        setState(() {
          _questions = questions;
          if (didResume) {
            _selectedAnswers
              ..clear()
              ..addAll(restoredAnswers);
            _currentQuestionIndex = restoredIndex;
            _remainingSeconds = restoredSeconds;
          }
          _isLoading = false;
          _questionsLoadError = null;
        });
        if (didResume) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Resumed test from Q ${_currentQuestionIndex + 1} (${_selectedAnswers.length} answered)',
              ),
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 3),
            ),
          );
        }
        if (questions.isNotEmpty && _timer == null) {
          _startTimer();
        }
      }
    } catch (e) {
      if (mounted) {
        debugPrint('Failed to load questions for test ${widget.test.id}: $e');
        setState(() {
          _questions = [];
          _isLoading = false;
          _questionsLoadError = e.toString();
        });
      }
    }
  }

  Future<void> _persistProgress() async {
    if (!_useProgressPersistence || _hasSubmitted || _questions.isEmpty) {
      return;
    }
    final studentId = _safeCurrentUserId();
    if (studentId.isEmpty) return;
    await TestProgressService.saveProgress(
      TestProgressData(
        testId: widget.test.id,
        studentId: studentId,
        testTitle: _resolvedTestTitle(),
        currentQuestionIndex: _currentQuestionIndex,
        remainingSeconds: _remainingSeconds,
        selectedAnswers: Map<String, String>.from(_selectedAnswers),
        updatedAt: DateTime.now(),
      ),
    );
  }

  void _selectOption(String questionId, String key) {
    HapticFeedback.selectionClick();
    setState(() => _selectedAnswers[questionId] = key);
    _persistProgress();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _persistProgress();
    _questionScrollController.dispose();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_remainingSeconds > 0) {
        setState(() => _remainingSeconds--);
        if (_remainingSeconds % 2 == 0) {
          _persistProgress();
        }
      } else {
        _submitTest();
      }
    });
  }

  Future<void> _submitTest() async {
    _timer?.cancel();
    if (_isLoading) return;

    setState(() => _isLoading = true);
    try {
      int score = 0;
      for (final q in _questions) {
        final selected = _selectedAnswers[q.id]?.trim().toUpperCase();
        final correct = q.correctAnswer.trim().toUpperCase();
        if (selected != null && selected.isNotEmpty && selected == correct) {
          score++;
        }
      }

      if (widget.submitAttemptOverride != null) {
        await widget.submitAttemptOverride!(score, Map.of(_selectedAnswers));
      } else {
        await SupabaseService().submitAttempt(
          testId: widget.test.id,
          score: score,
          selectedAnswers: _selectedAnswers,
        );
      }

      _hasSubmitted = true;
      if (_useProgressPersistence) {
        await TestProgressService.clearProgress(
          studentId: _safeCurrentUserId(),
          testId: widget.test.id,
        );
      }

      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (ctx) => widget.resultBuilderOverride != null
                ? widget.resultBuilderOverride!(
                    ctx,
                    score: score,
                    total: _questions.length,
                    questions: _questions,
                    selectedAnswers: _selectedAnswers,
                  )
                : ResultScreen(
                    score: score,
                    total: _questions.length,
                    questions: _questions,
                    selectedAnswers: _selectedAnswers,
                    test: widget.test,
                    showSubmissionSuccess: true,
                  ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        final tokens = ExamThemeTokens.resolve(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Submission failed: $e'),
            backgroundColor: tokens.criticalRed,
          ),
        );
        setState(() => _isLoading = false);
        _startTimer();
      }
    }
  }

  void _jumpToQuestion(int index) {
    if (index < 0 || index >= _questions.length) return;
    if (_currentQuestionIndex == index) return;
    setState(() => _currentQuestionIndex = index);
    _persistProgress();
    if (_questionScrollController.hasClients) {
      _questionScrollController.jumpTo(0);
    }
  }

  List<ExamOptionItem> _buildOptionItems(Question question) {
    final rawEntries = [
      MapEntry('A', question.optionA),
      MapEntry('B', question.optionB),
      MapEntry('C', question.optionC),
      MapEntry('D', question.optionD),
    ];

    final nonEmpty = rawEntries
        .where((entry) => entry.value.trim().isNotEmpty)
        .toList();
    final entries = nonEmpty.isNotEmpty ? nonEmpty : rawEntries;

    if (widget.test.shuffleQuestions && entries.length > 1) {
      final studentId = _safeCurrentUserId();
      final optSeed = _deterministicHash(
        '${widget.test.id}_${studentId}_${question.id}',
      );
      entries.shuffle(Random(optSeed));
    }

    const displayLabels = ['A', 'B', 'C', 'D'];
    return List<ExamOptionItem>.generate(entries.length, (index) {
      final entry = entries[index];
      final label = index < displayLabels.length
          ? displayLabels[index]
          : entry.key;
      return ExamOptionItem(
        optionKey: entry.key,
        displayLabel: label,
        text: entry.value,
      );
    });
  }

  String _resolvedTestTitle() {
    final customTitle = widget.test.title?.trim() ?? '';
    if (customTitle.isNotEmpty) return customTitle;
    final topic = widget.test.topic.trim();
    if (topic.isNotEmpty) return '${widget.test.subject} – $topic';
    return widget.test.subject;
  }

  String _resolvedStandardLabel() {
    final cls = widget.test.studentClass.trim();
    if (cls.toLowerCase().startsWith('std')) return cls;
    return 'Std $cls';
  }

  String _resolvedDurationLabel() {
    final mins = widget.test.duration;
    return '$mins min${mins == 1 ? '' : 's'}';
  }

  void _showQuestionNavigator() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final tokens = ExamThemeTokens.resolve(sheetContext);
        final sheetMaxHeight = MediaQuery.sizeOf(sheetContext).height * 0.72;
        return Container(
          constraints: BoxConstraints(maxHeight: sheetMaxHeight),
          decoration: BoxDecoration(
            color: tokens.cardBackground,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
            border: Border(top: BorderSide(color: tokens.border)),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: tokens.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Flexible(
                    child: QuestionNavigationPanel(
                      questions: _questions,
                      selectedAnswers: _selectedAnswers,
                      currentIndex: _currentQuestionIndex,
                      isBottomSheet: true,
                      onSelectQuestion: (index) {
                        Navigator.pop(sheetContext);
                        _jumpToQuestion(index);
                      },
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

  void _showSubmitDialog() {
    final tokens = ExamThemeTokens.resolve(context);
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: tokens.cardBackground,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: tokens.border),
        ),
        title: Text(
          'Submit Test?',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: tokens.primaryText,
            fontFamilyFallback: StudentArcticPalette.fontFallback,
          ),
        ),
        content: Text(
          'You are about to finish the test. Are you sure you want to submit your answers?',
          style: TextStyle(
            fontSize: 14,
            color: tokens.secondaryText,
            height: 1.45,
            fontFamilyFallback: StudentArcticPalette.fontFallback,
          ),
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(dialogContext),
            style: OutlinedButton.styleFrom(
              foregroundColor: tokens.primaryText,
              side: BorderSide(color: tokens.border),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(11),
              ),
            ),
            child: const Text(
              'Review',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              _submitTest();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: tokens.primaryDarkTeal,
              foregroundColor: Colors.white,
              elevation: 0,
              minimumSize: const Size(100, 42),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(11),
              ),
            ),
            child: const Text(
              'Submit',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ExamThemeTokens.resolve(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    Widget wrapArcticBackground(Widget child) {
      if (isDark) {
        return ColoredBox(color: tokens.pageBackground, child: child);
      }
      return StudentArcticBackground(child: child);
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final isMobile = width < _mobileMaxWidth;
        final isDesktop = width >= _desktopMinWidth;

        final header = ExamHeader(
          isMobile: isMobile,
          testTitle: _resolvedTestTitle(),
          subject: widget.test.subject,
          standardLabel: _resolvedStandardLabel(),
          durationLabel: _resolvedDurationLabel(),
          studentInitial: _resolvedStudentInitial(),
          remainingSeconds: _remainingSeconds,
          maxWidth: _maxWorkspaceWidth,
          onBack: () => Navigator.maybePop(context),
        );

        Widget mainArea;
        if (_isLoading && _questions.isEmpty) {
          mainArea = _buildLoadingBody(tokens);
        } else if (!_isLoading && _questions.isEmpty) {
          mainArea = _buildEmptyOrErrorBody(tokens);
        } else if (isMobile) {
          mainArea = _buildMobileExamBody(tokens);
        } else {
          mainArea = _buildWideExamBody(
            tokens: tokens,
            isDesktop: isDesktop,
          );
        }

        final showMobileFooter =
            isMobile && !_isLoading && _questions.isNotEmpty;

        return PopScope(
          canPop: true,
          child: AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle.light,
            child: Scaffold(
              backgroundColor: tokens.pageBackground,
              bottomNavigationBar: showMobileFooter
                  ? ExamNavigationFooter(
                      isMobile: true,
                      canGoPrevious: _currentQuestionIndex > 0,
                      isLastQuestion:
                          _currentQuestionIndex >= _questions.length - 1,
                      isSubmitting: _isLoading,
                      onPrevious: () =>
                          _jumpToQuestion(_currentQuestionIndex - 1),
                      onNextOrSubmit: () {
                        if (_currentQuestionIndex < _questions.length - 1) {
                          _jumpToQuestion(_currentQuestionIndex + 1);
                        } else {
                          _showSubmitDialog();
                        }
                      },
                    )
                  : null,
              body: wrapArcticBackground(
                Column(
                  children: [
                    header,
                    Expanded(child: mainArea),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildLoadingBody(ExamThemeTokens tokens) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
          decoration: BoxDecoration(
            color: tokens.cardBackground,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: tokens.border),
            boxShadow: tokens.cardShadow,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: tokens.secondaryTeal),
              const SizedBox(height: 14),
              Text(
                'Loading examination...',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: tokens.primaryText,
                  fontFamilyFallback: StudentArcticPalette.fontFallback,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyOrErrorBody(ExamThemeTokens tokens) {
    return SafeArea(
      top: false,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: tokens.cardBackground,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: tokens.border),
                boxShadow: tokens.cardShadow,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: tokens.timerWarningBg,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      AppIcons.quizOutline,
                      size: 44,
                      color: tokens.timerWarningAmber,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _questionsLoadError == null
                        ? 'No Questions Found'
                        : 'Could Not Load Questions',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: tokens.primaryText,
                      fontFamilyFallback: StudentArcticPalette.fontFallback,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _questionsLoadError == null
                        ? 'This test does not have any questions yet. Please ask your teacher to check that the test was published with questions.'
                        : 'The questions could not be reached. Check your internet connection and retry. If this continues, ask your teacher to verify the test access settings.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.5,
                      color: tokens.secondaryText,
                      height: 1.45,
                      fontFamilyFallback: StudentArcticPalette.fontFallback,
                    ),
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(context),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: tokens.primaryText,
                            side: BorderSide(color: tokens.border),
                            minimumSize: const Size(0, 46),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'Go Back',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: _loadQuestions,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: tokens.primaryDarkTeal,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            minimumSize: const Size(0, 46),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'Retry',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMobileExamBody(ExamThemeTokens tokens) {
    final currentQuestion = _questions[_currentQuestionIndex];
    final options = _buildOptionItems(currentQuestion);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
          child: QuestionProgress(
            currentIndex: _currentQuestionIndex,
            totalQuestions: _questions.length,
            answeredCount: _selectedAnswers.length,
            isMobile: true,
            remainingSeconds: _remainingSeconds,
            onOpenQuestionGrid: _questions.length > 1
                ? _showQuestionNavigator
                : null,
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            controller: _questionScrollController,
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
            child: QuestionCard(
              question: currentQuestion,
              options: options,
              selectedOptionKey: _selectedAnswers[currentQuestion.id],
              isMobile: true,
              questionImageWidget: _buildQuestionImage(
                currentQuestion.imageUrl,
                tokens: tokens,
              ),
              onSelectOption: (key) => _selectOption(currentQuestion.id, key),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWideExamBody({
    required ExamThemeTokens tokens,
    required bool isDesktop,
  }) {
    final currentQuestion = _questions[_currentQuestionIndex];
    final options = _buildOptionItems(currentQuestion);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _maxWorkspaceWidth + 48),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 18),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (isDesktop) ...[
                QuestionNavigationPanel(
                  questions: _questions,
                  selectedAnswers: _selectedAnswers,
                  currentIndex: _currentQuestionIndex,
                  onSelectQuestion: _jumpToQuestion,
                ),
                const SizedBox(width: 20),
              ],
              Expanded(
                child: Container(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
                  decoration: BoxDecoration(
                    color: tokens.softCyanCard.withValues(alpha: 0.72),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: tokens.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      QuestionProgress(
                        currentIndex: _currentQuestionIndex,
                        totalQuestions: _questions.length,
                        answeredCount: _selectedAnswers.length,
                        isMobile: false,
                        onOpenQuestionGrid: !isDesktop && _questions.length > 1
                            ? _showQuestionNavigator
                            : null,
                      ),
                      const SizedBox(height: 14),
                      Expanded(
                        child: Scrollbar(
                          controller: _questionScrollController,
                          child: SingleChildScrollView(
                            controller: _questionScrollController,
                            padding: const EdgeInsets.only(right: 4, bottom: 8),
                            child: AppContentWidth(
                              maxWidth: 860,
                              applyGutter: false,
                              child: QuestionCard(
                                question: currentQuestion,
                                options: options,
                                selectedOptionKey:
                                    _selectedAnswers[currentQuestion.id],
                                isMobile: false,
                                questionImageWidget: _buildQuestionImage(
                                  currentQuestion.imageUrl,
                                  tokens: tokens,
                                ),
                                onSelectOption: (key) =>
                                    _selectOption(currentQuestion.id, key),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      ExamNavigationFooter(
                        isMobile: false,
                        canGoPrevious: _currentQuestionIndex > 0,
                        isLastQuestion:
                            _currentQuestionIndex >= _questions.length - 1,
                        isSubmitting: _isLoading,
                        onPrevious: () =>
                            _jumpToQuestion(_currentQuestionIndex - 1),
                        onNextOrSubmit: () {
                          if (_currentQuestionIndex < _questions.length - 1) {
                            _jumpToQuestion(_currentQuestionIndex + 1);
                          } else {
                            _showSubmitDialog();
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget? _buildQuestionImage(
    String? imageSource, {
    required ExamThemeTokens tokens,
  }) {
    if (imageSource == null || imageSource.trim().isEmpty) return null;
    Widget imgWidget;
    final trimmed = imageSource.trim();
    if (trimmed.startsWith('data:image') ||
        (trimmed.length > 50 &&
            !trimmed.contains(' ') &&
            !trimmed.startsWith('http://') &&
            !trimmed.startsWith('https://'))) {
      if (CachedBase64Image.decodeAndCache(trimmed) == null) {
        return null;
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
            color: tokens.secondaryTeal,
          ),
        ),
        errorWidget: (_, _, _) => Icon(
          AppIcons.brokenImage,
          color: tokens.secondaryText,
        ),
      );
    } else {
      return null;
    }

    return Container(
      margin: const EdgeInsets.only(top: 16),
      constraints: const BoxConstraints(maxHeight: 240),
      width: double.infinity,
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tokens.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Center(child: imgWidget),
    );
  }
}
