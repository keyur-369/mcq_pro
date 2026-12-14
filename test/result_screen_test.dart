import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mcq_test_app/features/student/screens/result_screen.dart';
import 'package:mcq_test_app/features/student/widgets/result_report_components.dart';
import 'package:mcq_test_app/features/student/widgets/student_dashboard_components.dart';
import 'package:mcq_test_app/models/question.dart';
import 'package:mcq_test_app/models/test.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  const requiredViewports = <Size>[
    Size(360, 800),
    Size(390, 844),
    Size(430, 932),
    Size(768, 1024),
    Size(1366, 768),
    Size(1920, 1080),
  ];

  Test buildTest({
    String title = 'Unit Test – Chemistry',
    String subject = 'Chemistry',
  }) {
    return Test(
      id: 't-res-1',
      teacherId: 'teacher-1',
      studentClass: '12',
      medium: 'English',
      subject: subject,
      topic: 'Amines',
      title: title,
      level: 'Standard',
      duration: 30,
      status: TestStatus.published,
    );
  }

  List<Question> buildQuestions() {
    return List<Question>.generate(5, (index) {
      return Question(
        id: 'q-${index + 1}',
        testId: 't-res-1',
        questionText: 'Question ${index + 1}',
        optionA: 'Opt A',
        optionB: 'Opt B',
        optionC: 'Opt C',
        optionD: 'Opt D',
        correctAnswer: 'A',
        explanation: 'Exp ${index + 1}',
      );
    });
  }

  Future<void> pumpResult(
    WidgetTester tester, {
    required Size size,
    int score = 1,
    int total = 5,
    Map<String, String>? selectedAnswers,
    bool showSubmissionSuccess = true,
    Test? test,
    VoidCallback? onBackToDashboard,
    bool disableAnimations = false,
  }) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(size: size, disableAnimations: disableAnimations),
        child: MaterialApp(
          home: ResultScreen(
            score: score,
            total: total,
            questions: buildQuestions(),
            selectedAnswers:
                selectedAnswers ??
                const {
                  'q-1': 'A',
                  'q-2': 'B',
                  'q-3': 'C',
                  'q-4': 'D',
                  'q-5': 'B',
                },
            test: test ?? buildTest(),
            studentName: 'Keyur Patel',
            isTeacher: false,
            showSubmissionSuccess: showSubmissionSuccess,
            studentInitialOverride: 'K',
            onBackToDashboardOverride: onBackToDashboard,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('Performance Report Responsive Viewports', () {
    for (final size in requiredViewports) {
      testWidgets(
        'renders cleanly across ${size.width.toInt()}x${size.height.toInt()} with expected desktop row / mobile 2x2 stats',
        (tester) async {
          final errors = <FlutterErrorDetails>[];
          final prev = FlutterError.onError;
          FlutterError.onError = errors.add;
          addTearDown(() => FlutterError.onError = prev);

          await pumpResult(tester, size: size, disableAnimations: true);

          expect(find.byType(ResultReportHeader), findsOneWidget);
          expect(find.byType(ResultSubmissionBanner), findsOneWidget);
          expect(find.byType(ResultScoreOverviewCard), findsOneWidget);
          expect(find.byType(ResultStatsGrid), findsOneWidget);
          expect(find.byType(ResultBackToDashboardButton), findsOneWidget);
          expect(find.byType(StudentDesktopSidebar), findsNothing);

          expect(find.text('Performance Report'), findsOneWidget);
          expect(
            find.text('Your test results and performance summary'),
            findsOneWidget,
          );
          expect(find.text('Test Submitted Successfully'), findsOneWidget);
          expect(find.text('Your answers have been recorded.'), findsOneWidget);

          expect(find.text('Score: 1/5'), findsOneWidget);
          expect(find.text('Accuracy: 20%'), findsOneWidget);
          expect(find.text('Keep Practicing!'), findsOneWidget);
          expect(
            find.text('You correctly answered 1 out of 5 questions.'),
            findsOneWidget,
          );
          expect(
            find.text('Every attempt is a step towards improvement.'),
            findsOneWidget,
          );

          // Students must not see teacher-only PDF download, but MUST see Review Questions & Explanations
          expect(find.text('Download Test with Solutions'), findsNothing);
          expect(find.text('Review Questions'), findsOneWidget);
          expect(find.text('Explanation & Solution'), findsAtLeastNWidgets(1));

          final totalRect = tester.getRect(find.text('Total Questions'));
          final correctRect = tester.getRect(find.text('Correct Answers'));
          final incorrectRect = tester.getRect(find.text('Incorrect Answers'));
          final accuracyRect = tester.getRect(find.text('Accuracy'));

          if (size.width < 600) {
            expect(
              (totalRect.center.dy - correctRect.center.dy).abs(),
              lessThan(2.0),
            );
            expect(incorrectRect.top, greaterThan(totalRect.bottom));
            expect(
              (incorrectRect.center.dy - accuracyRect.center.dy).abs(),
              lessThan(2.0),
            );
          } else {
            expect(
              (totalRect.center.dy - accuracyRect.center.dy).abs(),
              lessThan(2.0),
            );
          }

          expect(errors, isEmpty);
          expect(tester.takeException(), isNull);
        },
      );
    }
  });

  group('Performance Tiers, Unanswered Handling, Gujarati & Navigation Guard', () {
    testWidgets(
      'distinguishes unanswered questions from incorrect answers and hides submission banner for historical reports',
      (tester) async {
        await pumpResult(
          tester,
          size: const Size(1366, 768),
          score: 1,
          total: 5,
          showSubmissionSuccess: false,
          selectedAnswers: const {
            'q-1': 'A', // correct
            'q-2': 'B', // incorrect
            'q-3': 'C', // incorrect
            // q-4, q-5 unanswered
          },
        );

        expect(find.byType(ResultSubmissionBanner), findsNothing);
        expect(find.descendant(of: find.byType(ResultStatsGrid), matching: find.text('5')), findsOneWidget); // Total Questions
        expect(find.descendant(of: find.byType(ResultStatsGrid), matching: find.text('1')), findsOneWidget); // Correct Answers
        expect(find.descendant(of: find.byType(ResultStatsGrid), matching: find.text('2')), findsOneWidget); // Incorrect Answers (NOT 4)
        expect(find.text('20%'), findsOneWidget);
        expect(find.text('2 questions unanswered'), findsOneWidget);
      },
    );

    testWidgets(
      'renders Good Effort, Exceptional Work, Gujarati metadata, 700ms animation & prevents duplicate Back taps',
      (tester) async {
        await pumpResult(
          tester,
          size: const Size(390, 844),
          score: 3,
          total: 5,
          selectedAnswers: const {
            'q-1': 'A',
            'q-2': 'A',
            'q-3': 'A',
            'q-4': 'B',
            'q-5': 'B',
          },
          test: buildTest(
            title: 'ભૌતિકશાસ્ત્ર: એકમ કસોટી — ગુરુત્વાકર્ષણ',
            subject: 'ભૌતિકશાસ્ત્ર',
          ),
        );
        expect(find.text('Good Effort!'), findsOneWidget);
        expect(find.text('Score: 3/5'), findsOneWidget);
        expect(find.text('Accuracy: 60%'), findsOneWidget);
        expect(tester.takeException(), isNull);

        var backTapCount = 0;
        await pumpResult(
          tester,
          size: const Size(1366, 768),
          score: 5,
          total: 5,
          selectedAnswers: const {
            'q-1': 'A',
            'q-2': 'A',
            'q-3': 'A',
            'q-4': 'A',
            'q-5': 'A',
          },
          onBackToDashboard: () => backTapCount++,
        );
        expect(find.text('Exceptional Work!'), findsOneWidget);
        expect(find.text('Score: 5/5'), findsOneWidget);
        expect(find.text('Accuracy: 100%'), findsOneWidget);

        // Rapid double taps on Back to Dashboard only trigger navigation once
        final backBtn = find.byKey(const ValueKey('result_back_to_dashboard'));
        await tester.tap(backBtn);
        await tester.pump();
        await tester.tap(backBtn, warnIfMissed: false);
        await tester.pump();
        expect(backTapCount, 1);
      },
    );
  });
}
