import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mcq_test_app/core/services/supabase_service.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/features/student/navigation/student_web_navigation.dart';
import 'package:mcq_test_app/features/student/screens/result_screen.dart';
import 'package:mcq_test_app/features/student/student_progress_summary.dart';
import 'package:mcq_test_app/features/student/widgets/student_dashboard_components.dart';
import 'package:mcq_test_app/features/student/widgets/student_web_shell.dart';
import 'package:mcq_test_app/models/test.dart';

/// Arctic Ice My Performance & Test History screen supporting both standalone
/// mobile navigation and embedded presentation inside `StudentWebShell`.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({
    super.key,
    this.embeddedInShell = false,
    this.progressSummary,
    this.onOpenResult,
    this.loadHistoryOverride,
  });

  final bool embeddedInShell;
  final StudentProgressSummary? progressSummary;
  final ValueChanged<StudentResultTarget>? onOpenResult;

  @visibleForTesting
  final Future<List<Map<String, dynamic>>> Function()? loadHistoryOverride;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final SupabaseService _supabase = SupabaseService();
  late Future<List<Map<String, dynamic>>> _historyFuture;

  @override
  void initState() {
    super.initState();
    _historyFuture = _fetchHistory();
  }

  Future<List<Map<String, dynamic>>> _fetchHistory() {
    if (widget.loadHistoryOverride != null) {
      return widget.loadHistoryOverride!();
    }
    return _supabase.getStudentHistory();
  }

  void _reload() {
    setState(() {
      _historyFuture = _fetchHistory();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isEmbedded =
        widget.embeddedInShell || StudentWebShellScope.maybeOf(context) != null;

    final body = FutureBuilder<List<Map<String, dynamic>>>(
      future: _historyFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: CircularProgressIndicator(
                color: StudentArcticPalette.primaryBlue,
              ),
            ),
          );
        }
        if (snapshot.hasError) {
          return Center(
            child: Container(
              margin: const EdgeInsets.all(24),
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: StudentArcticPalette.cardBackground,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: StudentArcticPalette.cardBorder),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    AppIcons.errorOutline,
                    size: 36,
                    color: StudentArcticPalette.errorRed,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Unable to load test history: ${snapshot.error}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: StudentArcticPalette.secondaryText,
                    ),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: _reload,
                    style: FilledButton.styleFrom(
                      backgroundColor: StudentArcticPalette.primaryBlue,
                    ),
                    icon: const Icon(AppIcons.refresh, size: 17),
                    label: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        }

        final attempts = snapshot.data ?? [];
        final summary =
            widget.progressSummary ?? StudentProgressSummary.fromAttempts(attempts);

        return Scrollbar(
          child: RefreshIndicator(
            onRefresh: () async => _reload(),
            color: StudentArcticPalette.primaryBlue,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              padding: EdgeInsets.fromLTRB(
                isEmbedded ? 0 : 16,
                isEmbedded ? 0 : 16,
                isEmbedded ? 0 : 16,
                32,
              ),
              children: [
                if (isEmbedded) ...[
                  _buildWebHeading(),
                  const SizedBox(height: 16),
                ],
                _buildSummaryStrip(summary),
                const SizedBox(height: 16),
                if (attempts.isEmpty)
                  _buildEmptyHistoryCard()
                else
                  for (var i = 0; i < attempts.length; i++) ...[
                    if (i > 0) const SizedBox(height: 12),
                    _buildAttemptCard(attempts[i]),
                  ],
              ],
            ),
          ),
        );
      },
    );

    if (isEmbedded) {
      return body;
    }

    return Scaffold(
      backgroundColor: StudentArcticPalette.pageBackground,
      appBar: AppBar(
        backgroundColor: StudentArcticPalette.primaryNavy,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'My Performance',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            onPressed: _reload,
            icon: const Icon(AppIcons.refresh, size: 20),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: StudentArcticBackground(child: body),
    );
  }

  Widget _buildWebHeading() {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: StudentArcticPalette.lightCyan,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: StudentArcticPalette.cardBorder),
          ),
          alignment: Alignment.center,
          child: const Icon(
            AppIcons.analytics,
            size: 22,
            color: StudentArcticPalette.tealAccent,
          ),
        ),
        const SizedBox(width: 14),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'My Performance & Test History',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: StudentArcticPalette.primaryText,
                  letterSpacing: -0.3,
                  fontFamilyFallback: StudentArcticPalette.fontFallback,
                ),
              ),
              SizedBox(height: 2),
              Text(
                'Track your scores and review detailed solutions for every completed assessment.',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                  color: StudentArcticPalette.secondaryText,
                ),
              ),
            ],
          ),
        ),
        OutlinedButton.icon(
          onPressed: _reload,
          style: OutlinedButton.styleFrom(
            foregroundColor: StudentArcticPalette.primaryBlue,
            backgroundColor: StudentArcticPalette.cardBackground,
            side: const BorderSide(color: StudentArcticPalette.cardBorder),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(11),
            ),
          ),
          icon: const Icon(AppIcons.refresh, size: 17),
          label: const Text(
            'Refresh',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryStrip(StudentProgressSummary summary) {
    return StudentQuickStats(
      papersCount: summary.papers,
      averageValue: '${summary.avg}',
      bestScore: summary.best,
      isLoading: false,
      embedded: false,
    );
  }

  Widget _buildEmptyHistoryCard() {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: StudentArcticPalette.cardBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: StudentArcticPalette.cardBorder),
        boxShadow: StudentArcticPalette.cardShadow,
      ),
      child: const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            AppIcons.quizOutline,
            size: 38,
            color: StudentArcticPalette.tealAccent,
          ),
          SizedBox(height: 12),
          Text(
            'No past tests found',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: StudentArcticPalette.primaryText,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'Completed quizzes and detailed solution reports will appear here.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: StudentArcticPalette.secondaryText,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAttemptCard(Map<String, dynamic> attempt) {
    dynamic rawTestData = attempt['tests'];
    Map<String, dynamic>? testData;
    if (rawTestData is Map<String, dynamic>) {
      testData = rawTestData;
    } else if (rawTestData is List &&
        rawTestData.isNotEmpty &&
        rawTestData.first is Map<String, dynamic>) {
      testData = rawTestData.first as Map<String, dynamic>;
    }

    if (testData == null) {
      return const SizedBox.shrink();
    }

    final attemptId = attempt['id']?.toString() ?? '';
    final testId = testData['id']?.toString() ?? '';
    final subject = testData['subject']?.toString() ?? 'Unknown Subject';
    final topic = testData['topic']?.toString() ?? 'Unknown Topic';
    final score = (attempt['score'] is int)
        ? attempt['score'] as int
        : (int.tryParse(attempt['score']?.toString() ?? '') ?? 0);
    final submittedAtStr = attempt['submitted_at']?.toString();
    final submittedAt = submittedAtStr != null
        ? DateTime.tryParse(submittedAtStr)
        : null;
    final testModel = Test.fromMap(testData);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: StudentArcticPalette.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: StudentArcticPalette.cardBorder),
        boxShadow: StudentArcticPalette.cardShadow,
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: StudentArcticPalette.lightCyan,
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: Text(
              '$score',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: StudentArcticPalette.primaryNavy,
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
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14.5,
                    color: StudentArcticPalette.primaryText,
                    fontFamilyFallback: StudentArcticPalette.fontFallback,
                  ),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 10,
                  runSpacing: 4,
                  children: [
                    Text(
                      'Score: $score',
                      style: const TextStyle(
                        color: StudentArcticPalette.tealAccent,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                    if (submittedAt != null)
                      Text(
                        DateFormat.yMMMd().add_jm().format(
                          submittedAt.toLocal(),
                        ),
                        style: const TextStyle(
                          color: StudentArcticPalette.secondaryText,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          FilledButton(
            onPressed: () => _openResultPreview(
              context,
              attemptId,
              testId,
              score,
              test: testModel,
            ),
            style: FilledButton.styleFrom(
              backgroundColor: StudentArcticPalette.primaryBlue,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(11),
              ),
            ),
            child: const Text(
              'Review',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openResultPreview(
    BuildContext context,
    String attemptId,
    String testId,
    int score, {
    Test? test,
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

      if (widget.onOpenResult != null) {
        widget.onOpenResult!(
          StudentResultTarget(
            score: score,
            total: questions.length,
            questions: questions,
            selectedAnswers: selectedAnswers,
            test: test,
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
      if (context.mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load test details: $e')),
        );
      }
    }
  }
}
