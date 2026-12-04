import 'package:flutter_test/flutter_test.dart';
import 'package:mcq_test_app/core/constants/app_colors.dart';
import 'package:mcq_test_app/features/student/student_progress_summary.dart';

void main() {
  group('fromScores', () {
    test('an empty history is zeroed, not an error', () {
      final empty = StudentProgressSummary.fromScores(const <int>[]);
      expect(empty.papers, 0);
      expect(empty.best, 0);
      expect(empty.avg, 0);
      expect(empty.hasPapers, isFalse);
    });

    test('averages to the nearest whole point', () {
      // 7 + 8 = 15 / 2 = 7.5 -> 8
      expect(StudentProgressSummary.fromScores([7, 8]).avg, 8);
      // 7 + 8 + 9 = 24 / 3 = 8
      expect(StudentProgressSummary.fromScores([7, 8, 9]).avg, 8);
    });

    test('order of the attempts does not matter', () {
      final a = StudentProgressSummary.fromScores([4, 9, 7]);
      final b = StudentProgressSummary.fromScores([9, 7, 4]);
      expect([a.papers, a.best, a.avg], [b.papers, b.best, b.avg]);
    });

    test('reads scores off raw attempt maps, bad values counting as zero', () {
      final s = StudentProgressSummary.fromAttempts([
        {'score': 9},
        {'score': '7'},
        {'score': null},
        {'score': 'not a number'},
      ]);
      expect(s.papers, 4);
      expect(s.best, 9);
      expect(s.avg, 4, reason: '(9 + 7 + 0 + 0) / 4 = 4');
    });
  });

  group('gapToBest', () {
    test('is the distance from average up to best', () {
      expect(StudentProgressSummary.fromScores([4, 10]).gapToBest, 3);
    });

    test('is zero, never negative, when every paper scored the same', () {
      final s = StudentProgressSummary.fromScores([8, 8, 8]);
      expect(s.avg, 8);
      expect(s.best, 8);
      expect(s.gapToBest, 0);
    });
  });

  group('avgShareOfBest', () {
    test('is the average as a fraction of the best', () {
      expect(
        StudentProgressSummary.fromScores([5, 10]).avgShareOfBest,
        closeTo(0.8, 0.001),
        reason: 'avg 8 (rounded) of best 10',
      );
    });

    test('is zero when there is no best, rather than dividing by zero', () {
      // An all-zero history is reachable: unparseable scores count as zero.
      final s = StudentProgressSummary.fromScores([0, 0]);
      expect(s.best, 0);
      expect(s.avgShareOfBest, 0);
      expect(s.avgShareOfBest.isNaN, isFalse);
    });

    test('never exceeds one', () {
      expect(StudentProgressSummary.fromScores([10]).avgShareOfBest, 1.0);
    });
  });

  group('copy', () {
    test('invites a first attempt when there is no history', () {
      final s = StudentProgressSummary.fromScores(const <int>[]);
      expect(s.headline, 'Your first paper is waiting');
      expect(s.supporting, contains('code your teacher'));
      expect(s.supporting, isNot(contains('0 papers')));
    });

    test('singular for exactly one paper', () {
      final s = StudentProgressSummary.fromScores([6]);
      expect(s.supporting, startsWith('1 paper done.'));
      expect(s.supporting, isNot(contains('1 papers')));
    });

    test('plural beyond one', () {
      expect(
        StudentProgressSummary.fromScores([6, 6]).supporting,
        startsWith('2 papers done.'),
      );
    });

    test('singular point when the gap is exactly one', () {
      // avg 9, best 10 -> a one-point gap
      final s = StudentProgressSummary.fromScores([8, 10]);
      expect(s.gapToBest, 1);
      expect(s.supporting, contains('1 point to match'));
      expect(s.supporting, isNot(contains('1 points')));
    });

    test('celebrates a flat record instead of naming a zero gap', () {
      final s = StudentProgressSummary.fromScores([8, 8]);
      expect(s.headline, 'Every paper at your best');
      expect(s.supporting, '2 papers done. Keep it up.');
      expect(s.supporting, isNot(contains('0 points')));
    });

    test('names the best to aim at when behind it', () {
      final s = StudentProgressSummary.fromScores([4, 10]);
      expect(s.headline, 'You are getting there');
      expect(s.supporting, contains('best of 10'));
    });
  });

  group('standingFor', () {
    final summary = StudentProgressSummary.fromScores([4, 7, 10]);

    test('matching the best reads as a personal best', () {
      expect(summary.standingFor(10), ScoreStanding.personalBest);
      expect(summary.standingFor(11), ScoreStanding.personalBest);
    });

    test('at or above the average reads as above average', () {
      expect(summary.avg, 7);
      expect(summary.standingFor(7), ScoreStanding.aboveAverage);
      expect(summary.standingFor(9), ScoreStanding.aboveAverage);
    });

    test('below the average asks for another look', () {
      expect(summary.standingFor(3), ScoreStanding.belowAverage);
    });

    test('an empty history does not call a zero a personal best', () {
      final empty = StudentProgressSummary.fromScores(const <int>[]);
      expect(
        empty.standingFor(0),
        ScoreStanding.aboveAverage,
        reason: 'best is 0, so the personal-best branch must not fire',
      );
    });

    test('each standing carries a distinct tone and note', () {
      final tones = ScoreStanding.values.map((s) => s.tone).toList();
      final notes = ScoreStanding.values.map((s) => s.note).toList();
      expect(tones.toSet(), hasLength(ScoreStanding.values.length));
      expect(notes.toSet(), hasLength(ScoreStanding.values.length));
      expect(ScoreStanding.personalBest.tone, AppColors.accent);
    });
  });
}
