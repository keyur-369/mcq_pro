import 'package:flutter_test/flutter_test.dart';
import 'package:mcq_test_app/core/services/test_progress_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('saves, loads, finds latest, and clears test progress per student', () async {
    final earlier = TestProgressData(
      testId: 'test-1',
      studentId: 'student-a',
      testTitle: 'Physics Ch 1',
      currentQuestionIndex: 2,
      remainingSeconds: 1200,
      selectedAnswers: const {'q1': 'A', 'q2': 'C'},
      updatedAt: DateTime(2026, 12, 12, 10, 0),
    );
    final latest = TestProgressData(
      testId: 'test-2',
      studentId: 'student-a',
      testTitle: 'Chemistry Ch 3',
      currentQuestionIndex: 4,
      remainingSeconds: 845,
      selectedAnswers: const {'q1': 'B', 'q3': 'D', 'q4': 'A'},
      updatedAt: DateTime(2026, 12, 12, 10, 15),
    );
    final otherStudent = TestProgressData(
      testId: 'test-1',
      studentId: 'student-b',
      testTitle: 'Physics Ch 1',
      currentQuestionIndex: 1,
      remainingSeconds: 1500,
      selectedAnswers: const {'q1': 'D'},
      updatedAt: DateTime(2026, 12, 12, 11, 0),
    );

    await TestProgressService.saveProgress(earlier);
    await TestProgressService.saveProgress(latest);
    await TestProgressService.saveProgress(otherStudent);

    final loaded = await TestProgressService.loadProgress(
      studentId: 'student-a',
      testId: 'test-2',
    );
    expect(loaded, isNotNull);
    expect(loaded!.currentQuestionIndex, 4);
    expect(loaded.remainingSeconds, 845);
    expect(loaded.selectedAnswers, {'q1': 'B', 'q3': 'D', 'q4': 'A'});

    final latestForA =
        await TestProgressService.findLatestProgressForStudent('student-a');
    expect(latestForA, isNotNull);
    expect(latestForA!.testId, 'test-2');

    await TestProgressService.clearProgress(
      studentId: 'student-a',
      testId: 'test-2',
    );
    final afterClear = await TestProgressService.loadProgress(
      studentId: 'student-a',
      testId: 'test-2',
    );
    expect(afterClear, isNull);

    final fallbackForA =
        await TestProgressService.findLatestProgressForStudent('student-a');
    expect(fallbackForA?.testId, 'test-1');
  });
}
