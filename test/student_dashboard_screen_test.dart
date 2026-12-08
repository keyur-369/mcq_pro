import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mcq_test_app/features/student/screens/student_dashboard.dart';
import 'package:mcq_test_app/features/student/screens/student_profile_screen.dart';
import 'package:mcq_test_app/features/student/widgets/student_dashboard_components.dart';
import 'package:mcq_test_app/features/student/widgets/student_tests_notifications_views.dart';
import 'package:mcq_test_app/features/student/widgets/student_web_shell.dart';
import 'package:mcq_test_app/models/app_user.dart';
import 'package:mcq_test_app/models/assigned_teacher.dart';
import 'package:mcq_test_app/models/chat_conversation.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  const requiredViewports = <Size>[
    Size(320, 640),
    Size(360, 800),
    Size(390, 844),
    Size(412, 915),
    Size(600, 960),
    Size(768, 1024),
    Size(1024, 768),
    Size(1280, 800),
    Size(1440, 900),
    Size(1920, 1080),
    // Landscape phone check
    Size(800, 360),
  ];

  AppUser sampleStudent({
    String name = 'Aatreya Pandya',
    String group = 'Biology (Group B)',
  }) {
    return AppUser(
      id: 'stu-1',
      role: 'student',
      email: 'aatreya@mcqpro.edu',
      name: name,
      studentClass: '12',
      division: 'ACC',
      rollNo: '179',
      studentGroup: group,
      medium: 'English',
      institution: 'Tuition ACC',
      academicYear: '2026-2027',
      isActive: true,
    );
  }

  List<Map<String, dynamic>> sampleAttempts() {
    return [
      {
        'id': 'att-1',
        'score': 8,
        'tests': {
          'id': 't-1',
          'subject': 'Math',
          'topic': 'Matrices & Determinants',
        },
      },
      {
        'id': 'att-2',
        'score': 9,
        'tests': {
          'id': 't-2',
          'subject': 'Chemistry',
          'topic': 'રસાયણશાસ્ત્ર: દ્રાવણો અને ગુણધર્મો',
        },
      },
      {
        'id': 'att-3',
        'score': 4,
        'tests': {
          'id': 't-3',
          'subject': 'Biology',
          'topic': 'Molecular Basis of Inheritance',
        },
      },
      {
        'id': 'att-4',
        'score': 10,
        'tests': {
          'id': 't-4',
          'subject': 'Physics',
          'topic': 'Electrostatics & Capacitance',
        },
      },
    ];
  }

  List<AssignedTeacher> sampleTeachers() {
    return [
      AssignedTeacher(
        teacherId: 't-priyank',
        name: 'Priyank Shah',
        email: 'priyank@mcqpro.edu',
        subjects: ['Chemistry', 'Biology'],
      ),
      AssignedTeacher(
        teacherId: 't-kiran',
        name: 'Kiran Patel',
        email: 'kiran@mcqpro.edu',
        subjects: ['Physics'],
      ),
    ];
  }

  List<ChatConversation> sampleConversations() {
    return [
      ChatConversation(
        id: 'conv-1',
        studentId: 'stu-1',
        teacherId: 't-priyank',
        otherUserId: 't-priyank',
        otherUserName: 'Priyank Shah',
        otherUserEmail: 'priyank@mcqpro.edu',
        otherUserRole: 'teacher',
        lastMessageText: 'Test Assignment: Chemistry — આલ્કોહોલ',
        lastMessageAt: DateTime(2026, 10, 20, 14, 30),
        unreadCount: 2,
      ),
    ];
  }

  Future<void> pumpDashboard(
    WidgetTester tester,
    Size size, {
    AppUser? student,
    Future<StudentDashboardSnapshot> Function()? loadDashboardOverride,
    Future<bool> Function(BuildContext ctx, String code)? joinTestOverride,
    bool disableAnimations = false,
  }) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);

    final activeUser = student ?? sampleStudent();
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(
          size: size,
          disableAnimations: disableAnimations,
        ),
        child: MaterialApp(
          home: StudentDashboard(
            user: activeUser,
            loadDashboardOverride:
                loadDashboardOverride ??
                () async => StudentDashboardSnapshot(
                  profile: activeUser,
                  history: sampleAttempts(),
                  assignedTeachers: sampleTeachers(),
                  conversations: sampleConversations(),
                ),
            joinTestByCodeOverride: joinTestOverride,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('Responsive Viewport & Zero-Overflow Checks', () {
    for (final size in requiredViewports) {
      testWidgets(
        'renders cleanly without overflow at ${size.width.toInt()}x${size.height.toInt()}',
        (tester) async {
          await pumpDashboard(tester, size);

          expect(tester.takeException(), isNull);
          expect(find.byType(StudentDashboardHeader), findsOneWidget);
          expect(find.byType(StudentWelcomeBanner), findsOneWidget);
          expect(find.byType(StudentPerformanceCard), findsOneWidget);
          expect(find.byType(StudentQuickStats), findsOneWidget);
          expect(find.byType(StudentRecentActivity), findsOneWidget);
          expect(find.byType(StudentTeacherChatPreview), findsOneWidget);
          expect(find.text('MCQ Pro'), findsOneWidget);

          if (size.width < 600) {
            expect(find.byType(StudentBottomNavigation), findsOneWidget);
            expect(find.byIcon(Icons.menu_rounded), findsNothing);
            expect(find.byTooltip('Open Menu'), findsNothing);
            expect(find.text('A'), findsOneWidget);
            expect(find.text('Roll No.'), findsOneWidget);
            expect(find.text('Std'), findsOneWidget);
            expect(find.text('Div'), findsOneWidget);
          } else {
            expect(find.byType(StudentBottomNavigation), findsNothing);
            expect(find.byType(StudentWebShell), findsOneWidget);
            expect(find.byType(StudentDesktopSidebar), findsOneWidget);
            expect(find.text('LEARNING'), findsOneWidget);
            expect(find.text('ACCOUNT'), findsOneWidget);
            expect(find.text('Institution'), findsOneWidget);
            expect(find.text('Medium'), findsOneWidget);
            expect(find.text('Stream / Group'), findsOneWidget);
          }
        },
      );
    }
  });

  group('Data Edge Cases, Interactions, and States', () {
    testWidgets('handles long names, Gujarati titles, and zero fake percentages', (
      tester,
    ) async {
      await pumpDashboard(
        tester,
        const Size(360, 800),
        student: sampleStudent(
          name: 'Aatreyapandya Venkataramanaswamy Subramanium',
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.textContaining('Aatreyapandya'), findsWidgets);
      expect(
        find.textContaining('રસાયણશાસ્ત્ર: દ્રાવણો અને ગુણધર્મો'),
        findsOneWidget,
      );
      // No arbitrary '%' shown when max_score / total_questions are absent.
      expect(find.textContaining('%'), findsNothing);
    });

    testWidgets('displays honest empty states when student has 0 attempts and 0 teachers', (
      tester,
    ) async {
      await pumpDashboard(
        tester,
        const Size(1440, 900),
        loadDashboardOverride: () async => StudentDashboardSnapshot(
          profile: sampleStudent(),
          history: const [],
          assignedTeachers: const [],
          conversations: const [],
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('Your first paper is waiting'), findsOneWidget);
      expect(find.text('No tests attempted yet'), findsOneWidget);
      expect(find.text('No teacher conversations yet'), findsOneWidget);
    });

    testWidgets('handles slow network loading and network error retry state', (
      tester,
    ) async {
      final completer = Completer<StudentDashboardSnapshot>();
      await pumpDashboard(
        tester,
        const Size(390, 844),
        loadDashboardOverride: () => completer.future,
      );

      expect(tester.takeException(), isNull);
      completer.completeError(Exception('Network timeout'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Could not load data'), findsOneWidget);
      expect(find.byTooltip('Retry'), findsOneWidget);
    });

    testWidgets('join test view on desktop and dialog on mobile validate and submit test code', (
      tester,
    ) async {
      String? joinedCode;
      await pumpDashboard(
        tester,
        const Size(1280, 800),
        joinTestOverride: (_, code) async {
          joinedCode = code;
          return true;
        },
      );

      await tester.tap(find.text('Join a Test').last);
      await tester.pumpAndSettle();

      expect(find.byType(StudentTestsView), findsOneWidget);
      expect(find.byType(StudentDesktopSidebar), findsOneWidget);

      await tester.tap(find.widgetWithText(ElevatedButton, 'Join Test'));
      await tester.pumpAndSettle();
      expect(find.text('Please enter a valid test code'), findsOneWidget);

      await tester.enterText(find.byType(TextField).last, 'ab12cd');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Join Test'));
      await tester.pumpAndSettle();

      expect(joinedCode, equals('ab12cd'));

      // Mobile preserves JoinTestDialog modal workflow.
      joinedCode = null;
      await pumpDashboard(
        tester,
        const Size(390, 844),
        joinTestOverride: (_, code) async {
          joinedCode = code;
          return true;
        },
      );

      await tester.tap(find.text('Join a Test').last);
      await tester.pumpAndSettle();
      expect(find.byType(JoinTestDialog), findsOneWidget);

      await tester.tap(find.widgetWithText(ElevatedButton, 'Join Test'));
      await tester.pumpAndSettle();
      expect(find.text('Please enter test code'), findsOneWidget);

      await tester.enterText(find.byType(TextField).last, 'mob99');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Join Test'));
      await tester.pumpAndSettle();
      expect(joinedCode, equals('mob99'));
    });

    testWidgets('profile button navigates to StudentProfileScreen without popup modal', (
      tester,
    ) async {
      await pumpDashboard(tester, const Size(390, 844));

      await tester.tap(find.text('Profile').last);
      await tester.pumpAndSettle();

      expect(find.byType(StudentProfileScreen), findsOneWidget);
      expect(find.byType(Dialog), findsNothing);
      expect(find.text('Tuition ACC'), findsWidgets);
      expect(find.text('Biology (Group B)'), findsOneWidget);
      expect(find.text('2026-2027'), findsOneWidget);
      expect(find.text('Log Out'), findsOneWidget);
    });
  });
}
