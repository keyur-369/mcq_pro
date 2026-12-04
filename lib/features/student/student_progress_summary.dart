import 'package:flutter/material.dart';
import 'package:mcq_test_app/core/constants/app_colors.dart';

/// How a student's attempt scores are summarised on the dashboard.
///
/// This is deliberately not inside the dashboard widget. The copy has real
/// edge cases — no papers at all, exactly one paper, an average already equal
/// to the best — and plural forms in three places, none of which can be
/// exercised while the logic lives in a `State` that needs a live Supabase
/// client to build.
///
/// Scores here are raw points, never percentages. Neither the attempt record
/// nor the `Test` model carries a question count, so there is no denominator
/// to turn a score into a percentage, and anything presented as one would be
/// invented. Every comparison is therefore against the student's own numbers.
@immutable
class StudentProgressSummary {
  const StudentProgressSummary({
    required this.papers,
    required this.best,
    required this.avg,
  });

  /// Reads the summary off a list of raw scores, newest-first or otherwise —
  /// order does not matter.
  factory StudentProgressSummary.fromScores(Iterable<int> scores) {
    final list = scores.toList();
    if (list.isEmpty) {
      return const StudentProgressSummary(papers: 0, best: 0, avg: 0);
    }
    return StudentProgressSummary(
      papers: list.length,
      best: list.reduce((a, b) => a > b ? a : b),
      avg: (list.reduce((a, b) => a + b) / list.length).round(),
    );
  }

  /// Parses the `score` field out of raw attempt maps, treating anything
  /// unparseable as zero — which is what the dashboard did inline before.
  factory StudentProgressSummary.fromAttempts(
    Iterable<Map<String, dynamic>> attempts,
  ) {
    return StudentProgressSummary.fromScores(
      attempts.map((a) => int.tryParse(a['score']?.toString() ?? '') ?? 0),
    );
  }

  final int papers;
  final int best;
  final int avg;

  bool get hasPapers => papers > 0;

  /// Points between the average and the best. Never negative.
  int get gapToBest => best - avg < 0 ? 0 : best - avg;

  /// The average as a share of the student's own best, for the hero bar.
  /// Zero when there is no best to measure against, so the bar stays empty
  /// rather than dividing by zero.
  double get avgShareOfBest {
    if (best <= 0) return 0;
    return (avg / best).clamp(0.0, 1.0);
  }

  String get headline {
    if (!hasPapers) return 'Your first paper is waiting';
    if (gapToBest == 0) return 'Every paper at your best';
    return 'You are getting there';
  }

  String get supporting {
    if (!hasPapers) {
      return 'Join a test with the code your teacher gives you.';
    }
    final counted = '$papers ${papers == 1 ? 'paper' : 'papers'} done.';
    if (gapToBest == 0) return '$counted Keep it up.';
    return '$counted $gapToBest '
        '${gapToBest == 1 ? 'point' : 'points'} to match your best of $best.';
  }

  /// How one attempt compares to the rest of this student's work.
  ScoreStanding standingFor(int score) {
    if (best > 0 && score >= best) return ScoreStanding.personalBest;
    if (score >= avg) return ScoreStanding.aboveAverage;
    return ScoreStanding.belowAverage;
  }
}

/// Where a single score sits against the student's own record.
enum ScoreStanding {
  personalBest(AppColors.accent, 'Your best so far'),
  aboveAverage(AppColors.secondary, 'Above your average'),
  belowAverage(AppColors.primary, 'Worth another look');

  const ScoreStanding(this.tone, this.note);

  final Color tone;
  final String note;
}
