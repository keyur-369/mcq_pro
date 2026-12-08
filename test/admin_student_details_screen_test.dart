import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mcq_test_app/features/admin/screens/admin_student_details_screen.dart';
import 'package:mcq_test_app/features/admin/widgets/student_details_components.dart';
import 'package:mcq_test_app/features/admin/widgets/student_progress_chart.dart';
import 'package:mcq_test_app/models/app_user.dart';
import 'package:mcq_test_app/models/test.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  const allViewports = <Size>[
    Size(320, 640),
    Size(360, 800),
    Size(390, 844),
    Size(412, 915),
    Size(768, 1024),
    Size(1024, 768),
    Size(1366, 768),
    Size(1440, 900),
    Size(1920, 1080),
  ];

  AppUser sampleStudent({
    String name = 'Aatreya Pandya',
    String email = 'aatreya@mcqpro.edu',
    String group = 'Biology',
    bool isActive = true,
  }) {
    return AppUser(
      id: 'stu-1',
      role: 'student',
      name: name,
      email: email,
      studentClass: '12',
      division: 'ACC',
      rollNo: '179',
      studentGroup: group,
      medium: 'English',
      institution: 'Tuition ACC',
      academicYear: '2026-2027',
      isActive: isActive,
    );
  }

  List<Test> sevenEligibleTests() {
    return [
      Test(
        id: 'b1',
        testCode: 'v375gj',
        teacherId: 't1',
        studentClass: '12',
        division: 'ACC',
        medium: 'English',
        subject: 'Biology',
        topic: 'Chapter 9 - Biotechnology: Principle and Processes',
        level: 'boards',
        duration: 60,
        status: TestStatus.published,
      ),
      Test(
        id: 'b2',
        testCode: 'wxykur',
        teacherId: 't1',
        studentClass: '12',
        division: 'ACC',
        medium: 'English',
        subject: 'Biology',
        topic: 'Biotechnology Principles and Processes & its application',
        level: 'boards',
        duration: 60,
        status: TestStatus.published,
      ),
      Test(
        id: 'b3',
        testCode: 'kg9oca',
        teacherId: 't1',
        studentClass: '12',
        division: 'ACC',
        medium: 'English',
        subject: 'Biology',
        topic: 'Chapter 5 - Molecular Basis of Inheritance',
        level: 'boards',
        duration: 60,
        status: TestStatus.published,
      ),
      Test(
        id: 'b4',
        testCode: 'hs96ya',
        teacherId: 't1',
        studentClass: '12',
        division: 'ACC',
        medium: 'English',
        subject: 'Biology',
        topic: 'Chapter 5 - Molecular Basis of Inheritance',
        level: 'boards',
        duration: 60,
        status: TestStatus.published,
      ),
      Test(
        id: 'c1',
        testCode: 'chm101',
        teacherId: 't1',
        studentClass: '12',
        division: 'ACC',
        medium: 'English',
        subject: 'Chemistry',
        topic: 'Solutions & Colligative Properties',
        level: 'boards',
        duration: 45,
        status: TestStatus.published,
      ),
      Test(
        id: 'c2',
        testCode: 'chm102',
        teacherId: 't1',
        studentClass: '12',
        division: 'ACC',
        medium: 'English',
        subject: 'Chemistry',
        topic: 'Electrochemistry',
        level: 'boards',
        duration: 45,
        status: TestStatus.published,
      ),
      Test(
        id: 'c3',
        testCode: 'chm103',
        teacherId: 't1',
        studentClass: '12',
        division: 'ACC',
        medium: 'English',
        subject: 'Chemistry',
        topic: 'Chemical Kinetics',
        level: 'boards',
        duration: 45,
        status: TestStatus.published,
      ),
    ];
  }

  Future<void> pumpDetails(
    WidgetTester tester,
    Size size, {
    AppUser? student,
    List<Test>? eligible,
    List<Map<String, dynamic>>? attempts,
    Future<AppUser?> Function(String)? studentLoaderOverride,
    Future<void> Function(String, bool)? statusUpdaterOverride,
    Future<void> Function(String, String)? rollNumberUpdaterOverride,
    Future<void> Function({
      required String userId,
      required String email,
      required String newPassword,
      required bool mustChangePassword,
    })?
    passwordResetterOverride,
    ValueChanged<bool>? onStatusChanged,
    ValueChanged<Map<String, dynamic>>? attemptReviewOverride,
  }) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);

    final activeStudent = student ?? sampleStudent();
    await tester.pumpWidget(
      MaterialApp(
        home: AdminStudentDetailsScreen(
          student: activeStudent,
          onStatusChanged: onStatusChanged,
          studentLoaderOverride:
              studentLoaderOverride ?? (_) async => activeStudent,
          attemptsLoaderOverride: (_) async => attempts ?? const [],
          eligibleTestsLoaderOverride: ({
            required studentClass,
            required division,
            required medium,
            studentGroup,
          }) async =>
              eligible ?? sevenEligibleTests(),
          questionCountLoaderOverride: (_) async => 20,
          statusUpdaterOverride: statusUpdaterOverride ?? (_, _) async {},
          rollNumberUpdaterOverride:
              rollNumberUpdaterOverride ?? (_, _) async {},
          passwordResetterOverride:
              passwordResetterOverride ??
              ({
                required userId,
                required email,
                required newPassword,
                required mustChangePassword,
              }) async {},
          attemptReviewOverride: attemptReviewOverride,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('Responsive Layout & Zero Overflow Across Viewports', () {
    for (final size in allViewports) {
      testWidgets(
        'renders cleanly at ${size.width.toInt()}x${size.height.toInt()}',
        (tester) async {
          await pumpDetails(tester, size);

          expect(find.byType(StudentProfileCard), findsOneWidget);
          expect(find.byType(TestAvailabilityCard), findsOneWidget);
          expect(find.byType(AcademicProfileCard), findsOneWidget);
          expect(find.byType(PerformanceTrendCard), findsOneWidget);
          expect(find.byType(StudentTestSegmentedControl), findsOneWidget);

          expect(find.text('Pending Tests'), findsWidgets);
          expect(find.text('Attempted Tests'), findsWidgets);
          expect(find.text('Eligible Tests'), findsOneWidget);

          // Duplicate test titles remain distinct records
          expect(
            find.text('Chapter 5 - Molecular Basis of Inheritance'),
            findsNWidgets(2),
          );
          expect(find.text('kg9oca'), findsOneWidget);
          expect(find.text('hs96ya'), findsOneWidget);

          if (size.width >= 1024) {
            final profRect = tester.getRect(find.byType(StudentProfileCard));
            final availRect = tester.getRect(find.byType(TestAvailabilityCard));
            expect(profRect.right, lessThanOrEqualTo(availRect.left));
            expect(find.text('English Medium'), findsOneWidget);
          } else if (size.width < 600) {
            final profTop =
                tester.getTopLeft(find.byType(StudentProfileCard)).dy;
            final availTop =
                tester.getTopLeft(find.byType(TestAvailabilityCard)).dy;
            final acadTop =
                tester.getTopLeft(find.byType(AcademicProfileCard)).dy;
            final perfTop =
                tester.getTopLeft(find.byType(PerformanceTrendCard)).dy;
            final testsTop =
                tester.getTopLeft(find.byType(StudentTestSegmentedControl)).dy;
            expect(profTop, lessThan(availTop));
            expect(availTop, lessThan(acadTop));
            expect(acadTop, lessThan(perfTop));
            expect(perfTop, lessThan(testsTop));
          }

          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets(
      'handles long student names and long email addresses without overflow',
      (tester) async {
        final longStudent = sampleStudent(
          name:
              'Aatreya Chandrashekharappa Suryavanshi Pandya Junior',
          email:
              'very.long.student.academic.account.2026@institution-domain.edu.in',
        );
        await pumpDetails(tester, const Size(320, 640), student: longStudent);
        expect(find.textContaining('Aatreya'), findsWidgets);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Progress Indicator Accuracy & Test Scenarios', () {
    testWidgets(
      '0% completion displays empty horizontal bar and exact zero-attempted state',
      (tester) async {
        await pumpDetails(tester, const Size(1366, 768));

        expect(find.text('0%'), findsOneWidget);
        expect(find.text('0 of 7 (0%)'), findsOneWidget);
        expect(find.text('7 tests pending'), findsOneWidget);
        expect(find.byType(FractionallySizedBox), findsNothing);
        expect(find.text('No Progress Data Yet'), findsOneWidget);
        expect(
          find.text(
            'Performance insights will appear once this student attempts a test.',
          ),
          findsOneWidget,
        );
        expect(find.byType(PendingSubjectChip), findsNWidgets(2));
      },
    );

    testWidgets('handles zero eligible tests safely', (tester) async {
      await pumpDetails(tester, const Size(1366, 768), eligible: const []);

      expect(find.text('0%'), findsOneWidget);
      expect(find.text('No tests published yet'), findsOneWidget);
      expect(find.text('All eligible tests attempted!'), findsOneWidget);
      expect(find.byType(PendingSubjectChip), findsNothing);
    });

    testWidgets(
      'partial and full completion render proportional bar, chart, and attempted groups',
      (tester) async {
        final eligible = sevenEligibleTests();
        final attempts = [
          {
            'id': 'att-1',
            'test_id': 'b1',
            'score': 16,
            'submitted_at': '2026-12-01T10:00:00Z',
            'tests': {
              'id': 'b1',
              'subject': 'Biology',
              'topic': 'Chapter 9 - Biotechnology: Principle and Processes',
              'class': '12',
              'medium': 'English',
              'duration': 60,
              'level': 'boards',
              'test_code': 'v375gj',
            },
          },
          {
            'id': 'att-2',
            'test_id': 'c1',
            'score': 18,
            'submitted_at': '2026-12-03T12:00:00Z',
            'tests': {
              'id': 'c1',
              'subject': 'Chemistry',
              'topic': 'Solutions & Colligative Properties',
              'class': '12',
              'medium': 'English',
              'duration': 45,
              'level': 'boards',
              'test_code': 'chm101',
            },
          },
        ];

        Map<String, dynamic>? tappedAttempt;
        await pumpDetails(
          tester,
          const Size(1440, 900),
          eligible: eligible,
          attempts: attempts,
          attemptReviewOverride: (att) => tappedAttempt = att,
        );

        expect(find.text('29%'), findsOneWidget); // 2/7 = 28.57 -> 29%
        expect(find.text('2 of 7 (29%)'), findsOneWidget);
        expect(find.byType(FractionallySizedBox), findsOneWidget);
        expect(find.byType(StudentProgressChart), findsOneWidget);
        expect(find.text('No Progress Data Yet'), findsNothing);

        // Switch to Attempted Tests tab & inspect subject groups
        await tester.tap(find.text('Attempted Tests').last);
        await tester.pumpAndSettle();
        expect(find.text('1 attempted'), findsNWidgets(2));
        await tester.tap(find.text('Review').first);
        await tester.pump();
        expect(tappedAttempt?['id'], 'att-1');
      },
    );

    testWidgets('100% completion displays full bar and completed headline', (
      tester,
    ) async {
      final t1 = sevenEligibleTests().first;
      await pumpDetails(
        tester,
        const Size(1024, 768),
        eligible: [t1],
        attempts: [
          {
            'id': 'att-full',
            'test_id': t1.id,
            'score': 20,
            'submitted_at': '2026-12-05T09:00:00Z',
            'tests': {'id': t1.id, 'subject': t1.subject, 'topic': t1.topic},
          },
        ],
      );

      expect(find.text('100%'), findsWidgets);
      expect(find.text('All eligible tests completed'), findsOneWidget);
      expect(find.text('All eligible tests attempted!'), findsOneWidget);
    });
  });

  group('Actions, Expandable Sections & Resize Persistence', () {
    testWidgets(
      'supports Disable/Enable toggle, Roll Number edit, Reset Password, and Refresh',
      (tester) async {
        bool? updatedStatus;
        String? updatedRoll;
        String? resetPass;
        var loadCalls = 0;

        await pumpDetails(
          tester,
          const Size(1366, 768),
          studentLoaderOverride: (_) async {
            loadCalls++;
            return sampleStudent();
          },
          statusUpdaterOverride: (_, status) async => updatedStatus = status,
          rollNumberUpdaterOverride: (_, roll) async => updatedRoll = roll,
          passwordResetterOverride: ({
            required userId,
            required email,
            required newPassword,
            required mustChangePassword,
          }) async {
            resetPass = newPassword;
          },
        );

        expect(loadCalls, 1);

        // Refresh button
        await tester.tap(find.byTooltip('Refresh'));
        await tester.pumpAndSettle();
        expect(loadCalls, 2);

        // Disable -> Enable toggle
        await tester.tap(find.text('Disable'));
        await tester.pumpAndSettle();
        expect(updatedStatus, isFalse);
        expect(find.text('Disabled'), findsOneWidget);
        expect(find.text('Enable'), findsOneWidget);

        await tester.tap(find.text('Enable'));
        await tester.pumpAndSettle();
        expect(updatedStatus, isTrue);
        expect(find.text('Active'), findsOneWidget);

        // Edit Roll Number dialog
        await tester.tap(find.text('Roll #179'));
        await tester.pumpAndSettle();
        expect(find.text('Edit Roll Number'), findsOneWidget);
        await tester.enterText(find.byType(TextField).last, '250');
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();
        expect(updatedRoll, '250');
        expect(find.text('Roll #250'), findsOneWidget);

        // Reset Password dialog
        await tester.tap(find.text('Reset Password'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Reset & Copy'));
        await tester.pumpAndSettle();
        expect(resetPass, '123456');
        expect(find.text('Temp password'), findsOneWidget);
      },
    );

    testWidgets(
      'preserves selected tab and expanded subjects across resize & expands mobile cards',
      (tester) async {
        await pumpDetails(tester, const Size(390, 844));

        // Expand Academic Profile and Performance Trend on mobile
        await tester.ensureVisible(find.text('Academic Profile'));
        await tester.tap(find.text('Academic Profile'));
        await tester.pumpAndSettle();
        expect(find.text('English Medium'), findsOneWidget);

        await tester.ensureVisible(find.text('Performance Trend'));
        await tester.tap(find.text('Performance Trend'));
        await tester.pumpAndSettle();
        expect(find.text('No Progress Data Yet'), findsOneWidget);

        // Expand Chemistry and switch to Attempted Tests tab
        await tester.ensureVisible(find.text('Chemistry').last);
        await tester.tap(find.text('Chemistry').last);
        await tester.pumpAndSettle();
        expect(find.text('Electrochemistry'), findsOneWidget);

        await tester.tap(find.text('Attempted Tests'));
        await tester.pumpAndSettle();
        expect(find.text('No tests attempted yet'), findsOneWidget);

        // Resize Mobile -> Desktop Split -> back
        tester.view.physicalSize = const Size(1366, 768);
        await tester.pumpAndSettle();
        expect(find.text('No tests attempted yet'), findsOneWidget);

        await tester.tap(find.text('Pending Tests').last);
        await tester.pumpAndSettle();
        // Chemistry stays expanded from before resize
        expect(find.text('Electrochemistry'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
