import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mcq_test_app/core/providers/api_key_provider.dart';
import 'package:mcq_test_app/features/teacher/screens/create_test_screen.dart';
import 'package:mcq_test_app/features/teacher/screens/question_preview_screen.dart';
import 'package:mcq_test_app/features/teacher/screens/teacher_dashboard.dart';
import 'package:mcq_test_app/features/teacher/screens/teacher_materials_screen.dart';
import 'package:mcq_test_app/features/teacher/screens/teacher_messages_screen.dart';
import 'package:mcq_test_app/features/teacher/screens/teacher_profile_screen.dart';
import 'package:mcq_test_app/features/teacher/screens/teacher_results_screen.dart';
import 'package:mcq_test_app/features/teacher/screens/teacher_students_screen.dart';
import 'package:mcq_test_app/features/teacher/screens/teacher_tests_screen.dart';
import 'package:mcq_test_app/features/teacher/theme/teacher_arctic_palette.dart';
import 'package:mcq_test_app/features/teacher/widgets/teacher_arctic_components.dart';
import 'package:mcq_test_app/models/api_key.dart';
import 'package:mcq_test_app/models/app_user.dart';
import 'package:mcq_test_app/models/chat_conversation.dart';
import 'package:mcq_test_app/models/question.dart';
import 'package:mcq_test_app/models/study_material.dart';
import 'package:mcq_test_app/models/teacher_assignment.dart';
import 'package:mcq_test_app/models/test.dart';
import 'package:mcq_test_app/models/test_backup.dart';

void main() {
  final sampleTeacher = AppUser(
    id: 't-1',
    name: 'Dr. Rajesh Patel',
    email: 'rajesh@school.org',
    role: 'teacher',
    institution: 'Sharda Mandir',
    academicYear: '2026-2027',
    isActive: true,
  );

  final sampleAssignments = [
    TeacherAssignment(
      id: 'a-1',
      teacherId: 't-1',
      standard: '12',
      division: 'A',
      medium: 'English',
      subject: 'Physics',
      institution: 'Sharda Mandir',
      academicYear: '2026-2027',
    ),
    TeacherAssignment(
      id: 'a-2',
      teacherId: 't-1',
      standard: '11',
      division: 'B',
      medium: 'Gujarati',
      subject: 'Chemistry',
      institution: 'Sharda Mandir',
      academicYear: '2026-2027',
    ),
  ];

  final sampleApiKeys = [
    ApiKey(
      id: 'k-1',
      name: 'Gemini Primary Key',
      key: 'AIzaSySECRET_DO_NOT_EXPOSE_IN_UI',
      isActive: true,
      createdAt: DateTime(2026, 1, 1),
    ),
  ];

  final sampleBackups = [
    TestBackup(
      id: 'b-1',
      testId: 'test-123456',
      testCode: 'PHY12A',
      filename: 'Physics_Laws_of_Motion.pdf',
      status: 'completed',
      completedAt: DateTime(2026, 10, 12, 10, 30),
    ),
  ];

  final sampleConversations = [
    ChatConversation(
      id: 'c-1',
      studentId: 's-1',
      teacherId: 't-1',
      otherUserId: 's-1',
      otherUserName: 'Aarav Mehta',
      otherUserEmail: 'aarav@student.org',
      otherUserRole: 'student',
      studentClass: '12',
      studentDivision: 'A',
      lastMessageText: 'Sir, please check Q4.',
      lastMessageAt: DateTime(2026, 10, 12, 11, 0),
      unreadCount: 2,
    ),
  ];

  Future<void> pumpAtSize(
    WidgetTester tester,
    Size size,
    Widget child,
  ) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiKeysProvider.overrideWith((ref) async => sampleApiKeys),
        ],
        child: MaterialApp(home: child),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('TeacherDashboard renders Web Shell & masks raw AI key', (
    tester,
  ) async {
    await pumpAtSize(
      tester,
      const Size(1440, 900),
      TeacherDashboard(
        user: sampleTeacher,
        skipInitialLoad: true,
        initialAssignments: sampleAssignments,
        initialBackups: sampleBackups,
        initialConversations: sampleConversations,
      ),
    );

    expect(find.text('Dr. Rajesh Patel'), findsWidgets);
    expect(find.text('Teacher Overview'), findsOneWidget);
    expect(find.text('AI Configuration'), findsOneWidget);
    expect(find.text('Gemini Primary Key'), findsOneWidget);
    expect(find.text('AIzaSySECRET_DO_NOT_EXPOSE_IN_UI'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('TeacherDashboard renders cleanly on 360px Mobile', (
    tester,
  ) async {
    await pumpAtSize(
      tester,
      const Size(360, 800),
      TeacherDashboard(
        user: sampleTeacher,
        skipInitialLoad: true,
        initialAssignments: sampleAssignments,
        initialBackups: sampleBackups,
        initialConversations: sampleConversations,
      ),
    );

    expect(find.text('MCQ Pro'), findsOneWidget);
    expect(find.text('Create New AI Test'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('CreateTestScreen switches Step 1 -> Step 2 cleanly', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiKeysProvider.overrideWith((ref) async => sampleApiKeys),
        ],
        child: MaterialApp(
          home: CreateTestScreen(
            skipInitialLoad: true,
            initialAssignments: sampleAssignments,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('Target Students'), findsOneWidget);
    expect(find.text('Exam Details'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Source Material'), findsOneWidget);
    expect(find.text('Test Parameters'), findsOneWidget);
    expect(find.text('Generate Test'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('QuestionPreviewScreen displays master-detail editor on desktop', (
    tester,
  ) async {
    final test = Test(
      id: 'test-1',
      testCode: 'PHY101',
      title: 'Unit Test',
      teacherId: 't-1',
      studentClass: '12',
      division: 'A',
      medium: 'English',
      subject: 'Physics',
      topic: 'Kinematics',
      level: 'Boards / GUJCET',
      duration: 30,
      status: TestStatus.draft,
    );
    final questions = [
      Question(
        id: 'q-1',
        testId: 'test-1',
        questionText: 'What is the SI unit of velocity?',
        optionA: 'm/s',
        optionB: 'm/s^2',
        optionC: 'N',
        optionD: 'J',
        correctAnswer: 'A',
        explanation: 'Velocity is displacement per unit time.',
      ),
    ];

    await pumpAtSize(
      tester,
      const Size(1280, 800),
      QuestionPreviewScreen(test: test, questions: questions),
    );

    expect(find.text('Review Questions'), findsOneWidget);
    expect(find.text('All MCQs (1)'), findsOneWidget);
    expect(find.text('Save Draft'), findsOneWidget);
    expect(find.text('Publish Test'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('TeacherTestsScreen renders Published & Draft tables', (
    tester,
  ) async {
    final tests = [
      Test(
        id: 't-100',
        testCode: 'BIO12',
        title: 'Cell Biology',
        teacherId: 't-1',
        studentClass: '12',
        medium: 'English',
        subject: 'Biology',
        topic: 'Mitosis',
        level: 'NEET',
        duration: 45,
        status: TestStatus.published,
      ),
    ];

    await pumpAtSize(
      tester,
      const Size(1280, 800),
      TeacherTestsScreen(
        status: 'published',
        skipInitialLoad: true,
        initialTests: tests,
      ),
    );

    expect(find.text('Published Tests'), findsOneWidget);
    expect(find.text('Cell Biology'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('TeacherStudentsScreen renders pending requests & student list', (
    tester,
  ) async {
    final students = [
      AppUser(
        id: 's-1',
        name: 'Diya Shah',
        email: 'diya@student.org',
        role: 'student',
        studentClass: '12',
        division: 'A',
        medium: 'English',
        institution: 'Sharda Mandir',
        rollNo: '14',
        isActive: true,
      ),
    ];
    final pending = [
      {
        'id': 'req-1',
        'name': 'Rohan Desai',
        'email': 'rohan@student.org',
        'standard': '12',
        'division': 'A',
        'medium': 'English',
        'student_group': 'Maths',
        'institution': 'Sharda Mandir',
      },
    ];

    await pumpAtSize(
      tester,
      const Size(1280, 800),
      TeacherStudentsScreen(
        skipInitialLoad: true,
        initialAssignments: sampleAssignments,
        initialStudents: students,
        initialPendingRequests: pending,
      ),
    );

    expect(find.text('My Students'), findsOneWidget);
    expect(find.text('Rohan Desai'), findsOneWidget);
    expect(find.text('Diya Shah'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('TeacherResultsScreen filters & renders attempts', (
    tester,
  ) async {
    final attempts = [
      {
        'id': 'att-1',
        'score': 3,
        'submitted_at': DateTime(2026, 10, 12).toIso8601String(),
        'users': {
          'name': 'Karan Joshi',
          'class': '12',
          'student_group': 'Maths',
          'roll_no': '21',
        },
        'tests': {
          'id': 'test-1',
          'subject': 'Physics',
          'topic': 'Optics',
          'class': '12',
          'medium': 'English',
          'level': 'Boards',
          'duration': 30,
          'teacher_id': 't-1',
        },
      },
    ];

    await pumpAtSize(
      tester,
      const Size(1280, 800),
      TeacherResultsScreen(
        skipInitialLoad: true,
        initialAttempts: attempts,
      ),
    );

    expect(find.text('Performance Analytics'), findsOneWidget);
    expect(find.text('Karan Joshi'), findsOneWidget);
    expect(find.text('Students Needing Support (<50%)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('TeacherProfileScreen renders Faculty Profile & stats', (
    tester,
  ) async {
    await pumpAtSize(
      tester,
      const Size(1280, 800),
      TeacherProfileScreen(
        initialUser: sampleTeacher,
        skipInitialLoad: true,
        initialAssignments: sampleAssignments,
        initialStudentCount: 48,
        initialAttemptsCount: 12,
      ),
    );

    expect(find.text('Faculty Profile'), findsOneWidget);
    expect(find.text('Dr. Rajesh Patel'), findsOneWidget);
    expect(find.text('Assigned Classes'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('TeacherMaterialsScreen renders Grid & filters', (tester) async {
    final materials = [
      StudyMaterial(
        id: 'm-1',
        title: 'Electrostatics Lecture 1',
        description: 'Coulomb law basics',
        url: 'https://youtube.com/watch?v=abc',
        materialType: 'youtube',
        subject: 'Physics',
        teacherId: 't-1',
        teacherName: 'Dr. Rajesh Patel',
        standard: '12',
        medium: 'English',
        division: 'A',
        createdAt: DateTime(2026, 10, 1),
      ),
    ];

    await pumpAtSize(
      tester,
      const Size(1280, 800),
      TeacherMaterialsScreen(
        skipInitialLoad: true,
        initialMaterials: materials,
      ),
    );

    expect(find.text('Study Materials'), findsOneWidget);
    expect(find.text('Electrostatics Lecture 1'), findsOneWidget);
    expect(find.text('Add Material'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('TeacherMaterialsScreen shows Add Material when embedded in web shell', (
    tester,
  ) async {
    await pumpAtSize(
      tester,
      const Size(1280, 800),
      Scaffold(
        body: TeacherWebShellScope(
          activeDestination: TeacherWebDestination.materials,
          onSelectDestination: (_) {},
          child: const TeacherMaterialsScreen(
            skipInitialLoad: true,
            initialMaterials: [],
          ),
        ),
      ),
    );

    expect(find.text('Study Materials'), findsOneWidget);
    expect(find.text('Add Material'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('TeacherMessagesScreen renders 2-pane workspace on desktop', (
    tester,
  ) async {
    await pumpAtSize(
      tester,
      const Size(1280, 800),
      TeacherMessagesScreen(
        skipInitialLoad: true,
        initialConversations: sampleConversations,
      ),
    );

    expect(find.text('Student Messages'), findsOneWidget);
    expect(find.text('Aarav Mehta'), findsOneWidget);
    expect(find.text('Select a Conversation'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
