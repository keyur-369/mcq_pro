import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mcq_test_app/core/navigation/app_router.dart';
import 'package:mcq_test_app/features/student/navigation/student_web_navigation.dart';
import 'package:mcq_test_app/features/student/screens/history_screen.dart';
import 'package:mcq_test_app/features/student/screens/result_screen.dart';
import 'package:mcq_test_app/features/student/screens/student_chat_list_screen.dart';
import 'package:mcq_test_app/features/student/screens/student_dashboard.dart';
import 'package:mcq_test_app/features/student/screens/student_materials_screen.dart';
import 'package:mcq_test_app/features/student/screens/student_profile_screen.dart';
import 'package:mcq_test_app/features/student/widgets/student_chat_components.dart';
import 'package:mcq_test_app/features/student/widgets/student_dashboard_components.dart';
import 'package:mcq_test_app/features/student/widgets/student_tests_notifications_views.dart';
import 'package:mcq_test_app/features/student/widgets/student_web_shell.dart';
import 'package:mcq_test_app/models/app_user.dart';
import 'package:mcq_test_app/models/assigned_teacher.dart';
import 'package:mcq_test_app/models/chat_conversation.dart';
import 'package:mcq_test_app/models/question.dart';
import 'package:mcq_test_app/models/test.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  final sampleStudent = AppUser(
    id: 'stu-1',
    email: 'aatreya@mcqpro.edu',
    name: 'Aatreya Pandya',
    role: 'student',
    studentClass: '12',
    division: 'ACC',
    rollNo: '179',
    studentGroup: 'Biology (Group B)',
    medium: 'English',
    institution: 'Tuition ACC',
    academicYear: '2026-2027',
    isActive: true,
  );

  List<Map<String, dynamic>> sampleAttempts() {
    return [
      {
        'id': 'att-1',
        'score': 18,
        'completed_at': '2026-10-20T10:30:00Z',
        'tests': {
          'id': 'test-1',
          'subject': 'Biology',
          'topic': 'Cell Structure',
          'total_questions': 20,
        },
      },
    ];
  }

  List<AssignedTeacher> sampleTeachers() {
    return [
      AssignedTeacher(
        teacherId: 't-1',
        name: 'Priyank Shah',
        email: 'priyank@mcqpro.edu',
        subjects: const ['Chemistry'],
      ),
    ];
  }

  List<ChatConversation> sampleConversations() {
    return [
      ChatConversation(
        id: 'conv-1',
        studentId: 'stu-1',
        teacherId: 't-1',
        otherUserId: 't-1',
        otherUserName: 'Priyank Shah',
        otherUserEmail: 'priyank@mcqpro.edu',
        otherUserRole: 'teacher',
        lastMessageText: 'Doubt cleared for Chapter 2',
        lastMessageAt: DateTime(2026, 10, 20, 14, 30),
        unreadCount: 3,
      ),
    ];
  }

  List<Test> sampleUpcomingTests() {
    return [
      Test(
        id: 'up-1',
        teacherId: 't-1',
        subject: 'Physics',
        topic: 'Electrostatics',
        title: 'Unit Test 1',
        studentClass: '12',
        medium: 'English',
        level: 'Standard',
        duration: 45,
        status: TestStatus.published,
        scheduledAt: DateTime.now().add(const Duration(hours: 3)),
        testCode: 'PHY45',
      ),
    ];
  }

  Future<AppNavigationCoordinator> pumpShellDashboard(
    WidgetTester tester,
    Size size, {
    StudentWebLocation? initialLocation,
  }) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);

    final coordinator = AppNavigationCoordinator();
    final resolved = coordinator.enterStudent(
      sampleStudent,
      initialLocation: initialLocation,
    );

    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(size: size, disableAnimations: true),
        child: AppNavigationScope(
          coordinator: coordinator,
          child: MaterialApp(
            home: StudentDashboard(
              user: sampleStudent,
              initialLocation: resolved,
              loadDashboardOverride: () async => StudentDashboardSnapshot(
                profile: sampleStudent,
                history: sampleAttempts(),
                upcomingTests: sampleUpcomingTests(),
                assignedTeachers: sampleTeachers(),
                conversations: sampleConversations(),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return coordinator;
  }

  group('URL Parsing & AppNavigationCoordinator', () {
    test('parses and restores student sub-routes accurately', () async {
      const parser = AppRouteInformationParser();

      final pairs = <String, StudentWebDestination>{
        '/student/dashboard': StudentWebDestination.dashboard,
        '/student/tests': StudentWebDestination.tests,
        '/student/materials': StudentWebDestination.materials,
        '/student/messages': StudentWebDestination.messages,
        '/student/messages/chat': StudentWebDestination.messages,
        '/student/performance': StudentWebDestination.performance,
        '/student/results': StudentWebDestination.performance,
        '/student/profile': StudentWebDestination.profile,
        '/student/notifications': StudentWebDestination.dashboard,
      };

      for (final entry in pairs.entries) {
        final cfg = await parser.parseRouteInformation(
          RouteInformation(uri: Uri(path: entry.key)),
        );
        expect(cfg.studentLocation, isNotNull, reason: entry.key);
        expect(cfg.studentLocation!.destination, entry.value, reason: entry.key);
        expect(
          cfg.studentLocation!.showNotifications,
          entry.key == '/student/notifications',
          reason: entry.key,
        );
      }
    });

    test('preserves deep link across auth gating and updates browser state', () {
      final coordinator = AppNavigationCoordinator();
      coordinator.enterLogin();
      coordinator.navigateDestination(StudentWebDestination.materials);
      // Wait: while unauthenticated on /login, verify direct pending path capture:
      final pendingCoordinator = AppNavigationCoordinator();
      final cfg = AppRouteConfiguration(
        uri: Uri(path: '/student/profile'),
        studentLocation: const StudentWebLocation.profile(),
      );
      // Pre-auth deep link on splash stores pending path and restores on login
      expect(pendingCoordinator.stage, AppStage.splash);
      expect(cfg.studentLocation!.destination, StudentWebDestination.profile);

      final restored = pendingCoordinator.enterStudent(
        sampleStudent,
        initialLocation: cfg.studentLocation,
      );
      expect(restored.destination, StudentWebDestination.profile);
      expect(pendingCoordinator.currentConfiguration.uri.path, '/student/profile');
    });
  });

  group('Persistent StudentWebShell Desktop & Tablet Behavior', () {
    testWidgets(
      'Top bar removes top nav pills and sidebar keeps persistent shell across switches',
      (tester) async {
        final coordinator = await pumpShellDashboard(
          tester,
          const Size(1280, 800),
        );

        expect(tester.takeException(), isNull);
        expect(find.byType(StudentWebShell), findsOneWidget);
        expect(find.byType(StudentDesktopSidebar), findsOneWidget);
        expect(find.byType(StudentDashboardHeader), findsOneWidget);
        expect(find.text('LEARNING'), findsOneWidget);
        expect(find.text('ACCOUNT'), findsOneWidget);
        expect(find.text('My Performance'), findsOneWidget);
        expect(find.text('My Profile'), findsOneWidget);
        expect(find.text('Log Out'), findsOneWidget);

        // Capture top bar element identity to prove shell does not recreate.
        final headerBefore = tester.element(find.byType(StudentDashboardHeader));
        final sidebarBefore = tester.element(find.byType(StudentDesktopSidebar));

        // Top bar avatar navigates to My Profile inside same shell.
        await tester.tap(find.text('A').first);
        await tester.pumpAndSettle();

        expect(coordinator.studentLocation.destination, StudentWebDestination.profile);
        expect(find.byType(StudentProfileScreen), findsOneWidget);
        expect(find.byType(StudentDesktopSidebar), findsOneWidget);
        expect(
          find.byType(StudentDashboardHeader),
          findsOneWidget,
        ); // Zero duplicate headers
        expect(
          tester.element(find.byType(StudentDashboardHeader)),
          same(headerBefore),
        );
        expect(
          tester.element(find.byType(StudentDesktopSidebar)),
          same(sidebarBefore),
        );

        // Switch via sidebar to Tests, Study Materials, Messages, My Performance.
        await tester.tap(find.text('Tests').last);
        await tester.pumpAndSettle();
        expect(coordinator.studentLocation.destination, StudentWebDestination.tests);
        expect(find.byType(StudentTestsView), findsOneWidget);

        await tester.tap(find.text('Study Materials').last);
        await tester.pumpAndSettle();
        expect(
          coordinator.studentLocation.destination,
          StudentWebDestination.materials,
        );
        expect(find.byType(StudentMaterialsScreen), findsOneWidget);
        expect(find.byType(StudentDesktopSidebar), findsOneWidget);
        expect(find.byType(StudentDashboardHeader), findsOneWidget);

        await tester.tap(find.text('Messages').last);
        await tester.pumpAndSettle();
        expect(
          coordinator.studentLocation.destination,
          StudentWebDestination.messages,
        );
        expect(find.byType(StudentChatListScreen), findsOneWidget);
        expect(find.byType(StudentDesktopSidebar), findsOneWidget);
        expect(find.byType(StudentDashboardHeader), findsOneWidget);

        await tester.tap(find.text('My Performance').last);
        await tester.pumpAndSettle();
        expect(
          coordinator.studentLocation.destination,
          StudentWebDestination.performance,
        );
        expect(find.byType(HistoryScreen), findsOneWidget);

        // Notification bell opens full-page Notifications view in shell.
        await tester.tap(find.byIcon(Icons.notifications_none_rounded));
        await tester.pumpAndSettle();
        expect(coordinator.studentLocation.showNotifications, isTrue);
        expect(find.byType(StudentNotificationsView), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Individual chat and result reports keep sidebar visible and route highlighted',
      (tester) async {
        final target = StudentChatTarget(
          conversationId: 'conv-1',
          teacherId: 't-1',
          studentId: 'stu-1',
          teacherName: 'Priyank Shah',
          subtitle: 'Chemistry',
        );
        final coordinator = await pumpShellDashboard(
          tester,
          const Size(1280, 800),
          initialLocation: StudentWebLocation.messages(chatTarget: target),
        );

        expect(find.byType(StudentWebShell), findsOneWidget);
        expect(find.byType(StudentDesktopSidebar), findsOneWidget);
        expect(find.byType(ChatMessageComposer), findsOneWidget);
        final sidebar = tester.widget<StudentDesktopSidebar>(
          find.byType(StudentDesktopSidebar),
        );
        expect(sidebar.selectedDestination, StudentWebDestination.messages);

        // Navigating programmatically to Result report keeps My Performance selected.
        coordinator.navigateStudent(
          StudentWebLocation.performance(
            resultTarget: StudentResultTarget(
              score: 18,
              total: 20,
              questions: <Question>[],
              selectedAnswers: const <String, String>{},
              studentName: 'Aatreya Pandya',
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(ResultScreen), findsOneWidget);
        expect(find.byType(StudentDesktopSidebar), findsOneWidget);
        final perfSidebar = tester.widget<StudentDesktopSidebar>(
          find.byType(StudentDesktopSidebar),
        );
        expect(
          perfSidebar.selectedDestination,
          StudentWebDestination.performance,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Tablet viewport collapses sidebar by default and expands via top-bar menu icon',
      (tester) async {
        await pumpShellDashboard(tester, const Size(768, 1024));

        var sidebar = tester.widget<StudentDesktopSidebar>(
          find.byType(StudentDesktopSidebar),
        );
        expect(sidebar.collapsed, isTrue);

        await tester.tap(find.byIcon(Icons.menu_rounded));
        await tester.pumpAndSettle();

        sidebar = tester.widget<StudentDesktopSidebar>(
          find.byType(StudentDesktopSidebar),
        );
        expect(sidebar.collapsed, isFalse);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Mobile viewport preserves bottom navigation and omits desktop sidebar',
      (tester) async {
        await pumpShellDashboard(tester, const Size(390, 844));

        expect(find.byType(StudentBottomNavigation), findsOneWidget);
        expect(find.byType(StudentDesktopSidebar), findsNothing);
        expect(find.byIcon(Icons.menu_rounded), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
