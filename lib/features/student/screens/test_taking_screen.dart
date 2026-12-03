import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:mcq_test_app/core/constants/app_colors.dart';
import 'package:mcq_test_app/core/services/supabase_service.dart';
import 'package:mcq_test_app/core/widgets/animated_page.dart';
import 'package:mcq_test_app/core/widgets/app_gradient_background.dart';
import 'package:mcq_test_app/core/widgets/formula_text.dart';
import 'package:mcq_test_app/models/test.dart';
import 'package:mcq_test_app/models/question.dart';
import 'package:mcq_test_app/features/student/screens/result_screen.dart';

class TestTakingScreen extends StatefulWidget {
  final Test test;
  const TestTakingScreen({super.key, required this.test});

  @override
  State<TestTakingScreen> createState() => _TestTakingScreenState();
}

class _TestTakingScreenState extends State<TestTakingScreen> {
  late int _remainingSeconds;
  Timer? _timer;
  int _currentQuestionIndex = 0;
  final Map<String, String> _selectedAnswers = {};
  List<Question> _questions = [];
  bool _isLoading = true;
  String? _questionsLoadError;

  @override
  void initState() {
    super.initState();
    _remainingSeconds = widget.test.duration * 60;
    _loadQuestions();
  }

  int _deterministicHash(String input) {
    int hash = 0x811c9dc5;
    for (int i = 0; i < input.length; i++) {
      hash ^= input.codeUnitAt(i);
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    return hash;
  }

  void _loadQuestions() async {
    setState(() => _isLoading = true);
    try {
      final questions = await SupabaseService().getTestQuestions(widget.test.id);
      if (widget.test.shuffleQuestions && questions.length > 1) {
        final studentId = SupabaseService().currentUser?.id ?? '';
        final seed = _deterministicHash('${widget.test.id}_$studentId');
        questions.shuffle(Random(seed));
      }
      if (mounted) {
        setState(() {
          _questions = questions;
          _isLoading = false;
          _questionsLoadError = null;
        });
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

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        if (_remainingSeconds > 0) {
          _remainingSeconds--;
        } else {
          _submitTest();
        }
      });
    });
  }

  String _formatTime(int seconds) {
    int minutes = seconds ~/ 60;
    int remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  void _submitTest() async {
    _timer?.cancel();
    if (_isLoading) return;

    setState(() => _isLoading = true);
    try {
      int score = 0;
      for (var q in _questions) {
        if (_selectedAnswers[q.id] == q.correctAnswer) score++;
      }

      await SupabaseService().submitAttempt(
        testId: widget.test.id,
        score: score,
        selectedAnswers: _selectedAnswers,
      );

      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => ResultScreen(
              score: score,
              total: _questions.length,
              questions: _questions,
              selectedAnswers: _selectedAnswers,
              test: widget.test,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Submission failed: $e'),
            backgroundColor: AppColors.error,
          ),
        );
        setState(() => _isLoading = false);
        _startTimer();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final progress = _questions.isEmpty
        ? 0.0
        : (_currentQuestionIndex + 1) / _questions.length;

    return PopScope(
      canPop: true,
      child: Scaffold(
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          automaticallyImplyLeading: true,
          title: Text(
            _isLoading
                ? 'Loading Test...'
                : _questions.isEmpty
                    ? 'Test Unavailable'
                    : 'Question ${_currentQuestionIndex + 1} of ${_questions.length}',
          ),
          actions: [
            Container(
              margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: _remainingSeconds < 60
                    ? AppColors.error.withOpacity(0.1)
                    : AppColors.cardLight,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _remainingSeconds < 60
                      ? AppColors.error
                      : AppColors.border,
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.timer_outlined,
                    color: _remainingSeconds < 60
                        ? AppColors.error
                        : AppColors.primary,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _formatTime(_remainingSeconds),
                    style: TextStyle(
                      color: _remainingSeconds < 60
                          ? AppColors.error
                          : AppColors.textPrimary,
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        body: AppGradientBackground(
          child: _isLoading && _questions.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : !_isLoading && _questions.isEmpty
                  ? SafeArea(
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: AppColors.warning.withOpacity(0.12),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.quiz_outlined,
                                    size: 48,
                                    color: AppColors.warning,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  _questionsLoadError == null
                                      ? 'No Questions Found'
                                      : 'Could Not Load Questions',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _questionsLoadError == null
                                      ? 'This test does not have any questions yet. Please ask your teacher to check that the test was published with questions.'
                                      : 'The questions could not be reached. Check your internet connection and retry. If this continues, ask your teacher to verify the test access settings.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: AppColors.textSecondary,
                                    height: 1.4,
                                  ),
                                ),
                                const SizedBox(height: 24),
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton(
                                        onPressed: () => Navigator.pop(context),
                                        child: const Text('Go Back'),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: ElevatedButton(
                                        onPressed: _loadQuestions,
                                        child: const Text('Retry'),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    )
                  : SafeArea(
            child: AnimatedPage(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 10,
                            backgroundColor: AppColors.cardLight,
                            valueColor:
                            const AlwaysStoppedAnimation<Color>(
                                AppColors.primary),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${(progress * 100).toInt()}% completed',
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_questions.isNotEmpty)
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // ✅ Formula-aware question card
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(24),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                    color: AppColors.border),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.03),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: FormulaText(
                                _questions[_currentQuestionIndex]
                                    .questionText,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  height: 1.5,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                            _buildQuestionImage(_questions[_currentQuestionIndex].imageUrl),
                            const SizedBox(height: 24),
                            ..._buildOptions(
                                _questions[_currentQuestionIndex]),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        bottomNavigationBar: (_isLoading || _questions.isEmpty)
            ? null
            : Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: const Border(top: BorderSide(color: AppColors.border)),
          ),
          child: Row(
            children: [
              if (_currentQuestionIndex > 0)
                Expanded(
                  child: OutlinedButton(
                    onPressed: () =>
                        setState(() => _currentQuestionIndex--),
                    child: const Text('Back'),
                  ),
                ),
              if (_currentQuestionIndex > 0) const SizedBox(width: 16),
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: _isLoading
                      ? null
                      : () {
                    if (_currentQuestionIndex <
                        _questions.length - 1) {
                      setState(() => _currentQuestionIndex++);
                    } else {
                      _showSubmitDialog();
                    }
                  },
                  child: Text(
                    _currentQuestionIndex < _questions.length - 1
                        ? 'Next Question'
                        : 'Finish Test',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSubmitDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Submit Test?'),
        content: const Text(
            'You are about to finish the test. Are you sure you want to submit your answers?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Review')),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _submitTest();
            },
            style:
            ElevatedButton.styleFrom(minimumSize: const Size(100, 45)),
            child: const Text('Submit'),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildOptions(Question question) {
    final entries = [
      MapEntry('A', question.optionA),
      MapEntry('B', question.optionB),
      MapEntry('C', question.optionC),
      MapEntry('D', question.optionD),
    ];

    if (widget.test.shuffleQuestions) {
      final studentId = SupabaseService().currentUser?.id ?? '';
      final optSeed = _deterministicHash('${widget.test.id}_${studentId}_${question.id}');
      entries.shuffle(Random(optSeed));
    }

    const displayLabels = ['A', 'B', 'C', 'D'];

    return List.generate(entries.length, (index) {
      final entry = entries[index];
      final displayLabel = displayLabels[index];
      final isSelected = _selectedAnswers[question.id] == entry.key;
      return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: GestureDetector(
          onTap: () =>
              setState(() => _selectedAnswers[question.id] = entry.key),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color:
              isSelected ? AppColors.primarySoft : AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color:
                isSelected ? AppColors.primary : AppColors.border,
                width: isSelected ? 2 : 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: isSelected
                      ? AppColors.primary.withOpacity(0.1)
                      : Colors.black.withOpacity(0.02),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isSelected
                          ? AppColors.primary
                          : AppColors.textMuted,
                      width: 2,
                    ),
                    color: isSelected
                        ? AppColors.primary
                        : Colors.transparent,
                  ),
                  child: Center(
                    child: Text(
                      displayLabel,
                      style: TextStyle(
                        color: isSelected
                            ? Colors.white
                            : AppColors.textMuted,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  // ✅ Formula-aware option text
                  child: FormulaText(
                    entry.value,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: isSelected
                          ? AppColors.primary
                          : AppColors.textPrimary,
                    ),
                  ),
                ),
                if (isSelected)
                  const Icon(Icons.check_circle_rounded,
                      color: AppColors.primary, size: 24),
              ],
            ),
          ),
        ),
      );
    });
  }

  Widget _buildQuestionImage(String? imageSource) {
    if (imageSource == null || imageSource.trim().isEmpty) return const SizedBox.shrink();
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
    } else if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      imgWidget = CachedNetworkImage(
        imageUrl: trimmed,
        fit: BoxFit.contain,
        placeholder: (_, __) => const Center(child: CircularProgressIndicator(strokeWidth: 2)),
        errorWidget: (_, __, ___) => const Icon(Icons.broken_image_rounded, color: AppColors.textMuted),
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
      margin: const EdgeInsets.only(top: 16),
      constraints: const BoxConstraints(maxHeight: 220),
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
