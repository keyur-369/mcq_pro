import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mcq_test_app/features/student/widgets/student_tests_notifications_views.dart';
import 'package:mcq_test_app/features/student/widgets/test_instructions_dialog.dart';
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
    String? title = 'Unit Test',
    String topic = 'Trigonometry',
    String subject = 'Math',
    String studentClass = '12',
    int duration = 30,
  }) {
    return Test(
      id: 't-1',
      teacherId: 'teacher-1',
      studentClass: studentClass,
      division: 'A',
      medium: 'English',
      subject: subject,
      topic: topic,
      title: title,
      level: 'Standard',
      duration: duration,
      status: TestStatus.published,
    );
  }

  Future<void> pumpDialogViaShow(
    WidgetTester tester, {
    required Size size,
    required Test test,
    ValueChanged<bool>? onResult,
    Future<bool> Function()? onConfirmStart,
    bool disableAnimations = true,
  }) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(size: size, disableAnimations: disableAnimations),
        child: MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                Expanded(
                  child: StudentTestsView(
                    studentClass: test.studentClass,
                    studentDivision: test.division ?? 'A',
                    upcomingTests: const [],
                    onJoinCode: (_) async => null,
                    onTapUpcomingTest: (_) {},
                    onRefreshUpcoming: () async {},
                  ),
                ),
                Builder(
                  builder: (context) => TextButton(
                    key: const ValueKey('open_instructions_trigger'),
                    onPressed: () async {
                      final res = await TestInstructionsDialog.show(
                        context,
                        test,
                        onConfirmStart: onConfirmStart,
                      );
                      onResult?.call(res);
                    },
                    child: const Text('Open Instructions'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('open_instructions_trigger')));
    await tester.pumpAndSettle();
  }

  group('Responsive Viewports & Layout Checks', () {
    for (final size in requiredViewports) {
      testWidgets(
        'renders cleanly across ${size.width.toInt()}x${size.height.toInt()} with proper button arrangement',
        (tester) async {
          final errors = <FlutterErrorDetails>[];
          final prev = FlutterError.onError;
          FlutterError.onError = errors.add;
          addTearDown(() => FlutterError.onError = prev);

          await pumpDialogViaShow(
            tester,
            size: size,
            test: buildTest(duration: 45),
          );

          expect(find.byType(ExamInstructionsDialog), findsOneWidget);
          expect(find.byType(StudentTestsView), findsOneWidget);
          expect(find.text('Exam Instructions'), findsOneWidget);
          expect(
            find.text('Please read all rules carefully before starting the test.'),
            findsOneWidget,
          );
          expect(find.text('Unit Test'), findsOneWidget);
          expect(find.text('Math'), findsOneWidget);
          expect(find.text('Std 12'), findsOneWidget);
          expect(find.text('45 mins'), findsOneWidget);
          expect(find.text('Test Instructions'), findsOneWidget);
          expect(find.text('Timer Auto-Submission'), findsOneWidget);
          expect(
            find.text(
              'The test has a 45-minute timer. When the countdown reaches zero, all answers will be automatically submitted.',
            ),
            findsOneWidget,
          );
          expect(
            find.text('I have read and understood the test timer instructions.'),
            findsOneWidget,
          );

          final cancelRect = tester.getRect(
            find.byKey(const ValueKey('exam_instructions_cancel')),
          );
          final startRect = tester.getRect(
            find.byKey(const ValueKey('exam_instructions_start')),
          );

          if (size.width < 600) {
            expect(cancelRect.bottom, lessThan(startRect.top));
            expect((cancelRect.width - startRect.width).abs(), lessThan(2.0));
            expect(cancelRect.height, inInclusiveRange(48.0, 52.0));
            expect(startRect.height, inInclusiveRange(48.0, 52.0));
          } else {
            expect((cancelRect.center.dy - startRect.center.dy).abs(), lessThan(2.0));
            expect(startRect.width, greaterThan(cancelRect.width));
          }

          expect(errors, isEmpty);
          expect(tester.takeException(), isNull);
        },
      );
    }
  });

  group('State, Content, Animation, and Submission Guard Checks', () {
    testWidgets(
      'starts unchecked, toggles full container, enforces disabled Start Test until agreed',
      (tester) async {
        bool? dialogResult;
        await pumpDialogViaShow(
          tester,
          size: const Size(1366, 768),
          test: buildTest(),
          onResult: (res) => dialogResult = res,
        );

        ElevatedButton startButton() => tester.widget<ElevatedButton>(
          find.byKey(const ValueKey('exam_instructions_start')),
        );

        expect(startButton().onPressed, isNull);

        // Tapping Start Test while unchecked does nothing
        await tester.tap(find.byKey(const ValueKey('exam_instructions_start')));
        await tester.pumpAndSettle();
        expect(find.byType(ExamInstructionsDialog), findsOneWidget);
        expect(dialogResult, isNull);

        // Tap anywhere on the acknowledgment container to check
        await tester.tap(
          find.byKey(const ValueKey('exam_instructions_ack_container')),
        );
        await tester.pumpAndSettle();
        expect(startButton().onPressed, isNotNull);

        // Confirming starts test and returns true
        await tester.tap(find.byKey(const ValueKey('exam_instructions_start')));
        await tester.pumpAndSettle();
        expect(dialogResult, isTrue);
        expect(find.byType(ExamInstructionsDialog), findsNothing);
      },
    );

    testWidgets(
      'handles long titles, Gujarati text, singular duration, cancel & close icon',
      (tester) async {
        bool? resultFromCancel;
        await pumpDialogViaShow(
          tester,
          size: const Size(360, 800),
          test: buildTest(
            title:
                'ભૌતિકશાસ્ત્ર: વિદ્યુતભાર અને ક્ષેત્રો — સંપૂર્ણ પ્રકરણ મૂલ્યાંકન કસોટી (Long Assessment Title)',
            subject: 'ભૌતિકશાસ્ત્ર',
            studentClass: '11',
            duration: 1,
          ),
          onResult: (res) => resultFromCancel = res,
        );

        expect(tester.takeException(), isNull);
        expect(find.text('1 min'), findsOneWidget);
        expect(
          find.textContaining('The test has a 1-minute timer.'),
          findsOneWidget,
        );
        expect(find.text('Std 11'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('exam_instructions_cancel')));
        await tester.pumpAndSettle();
        expect(resultFromCancel, isFalse);

        // Reopen and verify top-right close button also cancels cleanly
        bool? resultFromClose;
        await pumpDialogViaShow(
          tester,
          size: const Size(1366, 768),
          test: buildTest(title: '', topic: 'Organic Reactions Overview', duration: 60),
          onResult: (res) => resultFromClose = res,
        );

        expect(find.text('Organic Reactions Overview'), findsOneWidget);
        expect(find.text('60 mins'), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('exam_instructions_close')));
        await tester.pumpAndSettle();
        expect(resultFromClose, isFalse);
      },
    );

    testWidgets(
      'prevents duplicate submissions while async start operation is loading and animates smoothly',
      (tester) async {
        var calls = 0;
        final completer = Completer<bool>();
        bool? finalResult;

        await pumpDialogViaShow(
          tester,
          size: const Size(1366, 768),
          test: buildTest(duration: 30),
          disableAnimations: false,
          onResult: (res) => finalResult = res,
          onConfirmStart: () {
            calls++;
            return completer.future;
          },
        );

        await tester.tap(
          find.byKey(const ValueKey('exam_instructions_ack_container')),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('exam_instructions_start')));
        await tester.pump();
        expect(find.text('Starting...'), findsOneWidget);

        // Rapid second tap while in-flight is ignored
        await tester.tap(find.byKey(const ValueKey('exam_instructions_start')));
        await tester.pump();
        expect(calls, 1);

        completer.complete(true);
        await tester.pumpAndSettle();
        expect(finalResult, isTrue);
        expect(find.byType(ExamInstructionsDialog), findsNothing);
      },
    );
  });
}
