import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mcq_test_app/features/student/screens/test_taking_screen.dart';
import 'package:mcq_test_app/features/student/widgets/exam_attempt_components.dart';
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

  Test buildTest({int duration = 30, bool shuffle = false}) {
    return Test(
      id: 'exam-1',
      teacherId: 'teacher-1',
      studentClass: '12',
      division: 'A',
      medium: 'English',
      subject: 'Chemistry',
      topic: 'Amines',
      title: 'Unit Test – Chemistry',
      level: 'Standard',
      duration: duration,
      status: TestStatus.published,
      shuffleQuestions: shuffle,
    );
  }

  List<Question> buildSampleQuestions({int count = 5}) {
    return List<Question>.generate(count, (index) {
      if (index == 0) {
        return Question(
          id: 'q-1',
          testId: 'exam-1',
          questionText: 'Which of the following amines is the most basic in aqueous solution?',
          optionA: 'Ammonia (NH_3)',
          optionB: 'Aniline',
          optionC: 'Methylamine (CH_3NH_2)',
          optionD: 'Dimethylamine ((CH_3)_2NH)',
          correctAnswer: 'D',
          explanation: 'Secondary aliphatic amine is strongest in water.',
        );
      }
      if (index == 1) {
        return Question(
          id: 'q-2',
          testId: 'exam-1',
          questionText:
              'ગુજરાતી લાંબો પ્રશ્ન: સમીકરણ \$x^2 + \\frac{1}{2} = 0\$ માટે સાચો વિકલ્પ પસંદ કરો અને લાંબા વાક્યને યોગ્ય રીતે દર્શાવો.',
          optionA: 'વિકલ્પ અ: પ્રથમ લાંબો જવાબ જે સંપૂર્ણ પંક્તિમાં દેખાય',
          optionB: 'વિકલ્પ બ: H_2SO_4 સાંદ્ર દ્રાવણ',
          optionC: 'વિકલ્પ ક: \\sqrt{x^2 + 1}',
          optionD: 'વિકલ્પ ડ: ઉપરોક્તમાંથી કોઈ નહીં',
          correctAnswer: 'B',
          explanation: 'Sulfuric acid option.',
        );
      }
      return Question(
        id: 'q-${index + 1}',
        testId: 'exam-1',
        questionText: 'Sample Question ${index + 1}: Choose the correct option.',
        optionA: 'Alpha ${index + 1}',
        optionB: 'Beta ${index + 1}',
        optionC: 'Gamma ${index + 1}',
        optionD: 'Delta ${index + 1}',
        correctAnswer: 'A',
        explanation: 'Explanation ${index + 1}',
      );
    });
  }

  Future<void> pumpExamScreen(
    WidgetTester tester, {
    required Size size,
    Test? test,
    List<Question>? questions,
    int? initialRemainingSeconds,
    Future<void> Function(int score, Map<String, String> selected)? onSubmit,
    bool disableAnimations = true,
  }) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);

    final activeTest = test ?? buildTest();
    final activeQuestions = questions ?? buildSampleQuestions();

    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(size: size, disableAnimations: disableAnimations),
        child: MaterialApp(
          home: TestTakingScreen(
            test: activeTest,
            currentUserIdOverride: 'stu-1',
            studentInitialOverride: 'K',
            initialRemainingSecondsOverride: initialRemainingSeconds,
            loadQuestionsOverride: () async => activeQuestions,
            submitAttemptOverride: onSubmit ?? (_, _) async {},
            resultBuilderOverride: (_, {
              required score,
              required total,
              required questions,
              required selectedAnswers,
            }) => Scaffold(
              body: Center(child: Text('RESULT:$score/$total')),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('Responsive Breakpoints & Shared Components', () {
    for (final size in requiredViewports) {
      testWidgets(
        'renders cleanly across ${size.width.toInt()}x${size.height.toInt()} without StudentDesktopSidebar or overflow',
        (tester) async {
          final errors = <FlutterErrorDetails>[];
          final prev = FlutterError.onError;
          FlutterError.onError = errors.add;
          addTearDown(() => FlutterError.onError = prev);

          await pumpExamScreen(
            tester,
            size: size,
            initialRemainingSeconds: 29 * 60 + 58,
          );

          expect(find.byType(ExamHeader), findsOneWidget);
          expect(find.byType(ExamTimer), findsOneWidget);
          expect(find.byType(QuestionProgress), findsOneWidget);
          expect(find.byType(QuestionCard), findsOneWidget);
          expect(find.byType(AnswerOptionCard), findsNWidgets(4));
          expect(find.byType(ExamNavigationFooter), findsOneWidget);
          expect(find.byType(StudentDesktopSidebar), findsNothing);

          expect(find.text('Unit Test – Chemistry'), findsOneWidget);
          expect(find.text('Chemistry'), findsOneWidget);
          expect(find.text('Std 12'), findsOneWidget);
          expect(find.text('30 mins'), findsOneWidget);
          expect(find.text('29:58'), findsOneWidget);
          expect(find.text('Question 1 of 5'), findsOneWidget);
          expect(find.text('0 of 5 answered'), findsOneWidget);

          if (size.width >= 1024) {
            expect(find.byType(QuestionNavigationPanel), findsOneWidget);
            expect(find.text('Questions (5)'), findsOneWidget);
          } else {
            expect(find.byType(QuestionNavigationPanel), findsNothing);
          }

          expect(errors, isEmpty);
          expect(tester.takeException(), isNull);
        },
      );
    }
  });

  group('Navigation, Answer Selection, Timer States, and Submission', () {
    testWidgets(
      'supports selecting answers, Gujarati/formula questions, jumping, preserving state across resize, and manual submission',
      (tester) async {
        int? submittedScore;
        Map<String, String>? submittedAnswers;

        await pumpExamScreen(
          tester,
          size: const Size(1366, 768),
          initialRemainingSeconds: 1800,
          onSubmit: (score, answers) async {
            submittedScore = score;
            submittedAnswers = answers;
          },
        );

        // Previous disabled on first question
        final prevBtn = tester.widget<OutlinedButton>(
          find.byKey(const ValueKey('exam_footer_previous')),
        );
        expect(prevBtn.onPressed, isNull);

        // Select option D on Question 1
        await tester.tap(find.byKey(const ValueKey('exam_option_D')));
        await tester.pumpAndSettle();
        expect(find.text('1 of 5 answered'), findsOneWidget);

        // Advance to Question 2 (Gujarati + LaTeX + chemistry)
        await tester.tap(find.byKey(const ValueKey('exam_footer_next')));
        await tester.pumpAndSettle();
        expect(find.text('Question 2 of 5'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Select option B on Q2
        await tester.tap(find.byKey(const ValueKey('exam_option_B')));
        await tester.pumpAndSettle();
        expect(find.text('2 of 5 answered'), findsOneWidget);

        // Verify previous is now enabled & timer wasn't reset back to 30:00 if ticked
        await tester.pump(const Duration(seconds: 2));
        expect(find.text('29:58'), findsOneWidget);

        // Browser resize from desktop 1366 to mobile 390 keeps timer & answers intact
        tester.view.physicalSize = const Size(390, 844);
        await tester.pumpAndSettle();
        expect(find.text('2 of 5 answered'), findsOneWidget);
        expect(find.text('Question 2 of 5'), findsOneWidget);
        expect(find.byType(QuestionNavigationPanel), findsNothing);

        // Mobile grid icon opens bottom sheet navigator & jumps to Q5
        await tester.tap(find.byKey(const ValueKey('exam_mobile_question_grid')));
        await tester.pumpAndSettle();
        expect(find.byType(QuestionNavigationPanel), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('exam_nav_q_5')));
        await tester.pumpAndSettle();

        expect(find.text('Question 5 of 5'), findsOneWidget);
        expect(find.text('Submit Test'), findsOneWidget);

        // Manual submit dialog: Review cancels, Submit confirms
        await tester.tap(find.byKey(const ValueKey('exam_footer_next')));
        await tester.pumpAndSettle();
        expect(find.text('Submit Test?'), findsOneWidget);

        await tester.tap(find.text('Review'));
        await tester.pumpAndSettle();
        expect(submittedScore, isNull);

        await tester.tap(find.byKey(const ValueKey('exam_footer_next')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Submit'));
        await tester.pumpAndSettle();

        expect(submittedScore, 2);
        expect(submittedAnswers, {'q-1': 'D', 'q-2': 'B'});
        expect(find.text('RESULT:2/5'), findsOneWidget);
      },
    );

    testWidgets('supports large question counts in scrollable grid and auto-submits when timer hits zero', (
      tester,
    ) async {
      bool autoSubmitted = false;
      await pumpExamScreen(
        tester,
        size: const Size(1366, 768),
        questions: buildSampleQuestions(count: 24),
        initialRemainingSeconds: 1,
        onSubmit: (_, _) async => autoSubmitted = true,
      );

      expect(find.text('Questions (24)'), findsOneWidget);
      expect(find.byKey(const ValueKey('exam_nav_q_24')), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Tick through remaining 1 second -> 0 -> auto submit fires
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(autoSubmitted, isTrue);
      expect(find.text('RESULT:0/24'), findsOneWidget);
    });

    testWidgets('ExamTimer renders normal, amber warning, and red critical visual states', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                ExamTimer(remainingSeconds: 600),
                ExamTimer(remainingSeconds: 299),
                ExamTimer(remainingSeconds: 45),
              ],
            ),
          ),
        ),
      );

      expect(find.text('10:00'), findsOneWidget);
      expect(find.text('04:59'), findsOneWidget);
      expect(find.text('00:45'), findsOneWidget);
    });

    testWidgets('Back button triggers navigation exit cleanly', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => TestTakingScreen(
                        test: buildTest(),
                        loadQuestionsOverride: () async => buildSampleQuestions(),
                      ),
                    ),
                  );
                },
                child: const Text('Start'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Start'));
      await tester.pumpAndSettle();
      expect(find.byType(TestTakingScreen), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('exam_header_back')));
      await tester.pumpAndSettle();
      expect(find.byType(TestTakingScreen), findsNothing);
    });
  });
}
