import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mcq_test_app/features/chat/screens/chat_screen.dart';
import 'package:mcq_test_app/features/student/screens/student_chat_list_screen.dart';
import 'package:mcq_test_app/features/student/widgets/student_chat_components.dart';
import 'package:mcq_test_app/features/student/widgets/student_dashboard_components.dart';
import 'package:mcq_test_app/models/app_user.dart';
import 'package:mcq_test_app/models/assigned_teacher.dart';
import 'package:mcq_test_app/models/chat_conversation.dart';
import 'package:mcq_test_app/models/chat_message.dart';
import 'package:mcq_test_app/models/chat_test_card.dart';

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
  ];

  final sampleStudent = AppUser(
    id: 'student-1',
    email: 'shivaay@example.com',
    name: 'Aatreya Pandya',
    role: 'student',
    studentClass: '12',
    division: 'ACC',
    medium: 'English',
    studentGroup: 'Biology',
    institution: 'Tuition ACC',
  );

  List<AssignedTeacher> sampleTeachers() {
    return [
      AssignedTeacher(
        teacherId: 't-1',
        name: 'Priyank Shah',
        email: 'priyank@example.com',
        subjects: const ['Chemistry'],
      ),
      AssignedTeacher(
        teacherId: 't-2',
        name: 'Dr. Raghavendra Narayan Swaminathan',
        email: 'raghav@example.com',
        subjects: const ['Physics'],
      ),
      AssignedTeacher(
        teacherId: 't-3',
        name: 'Kiran Mehta',
        email: 'kiran@example.com',
        subjects: const ['Biology'],
      ),
    ];
  }

  List<ChatConversation> sampleConversations() {
    final now = DateTime.now();
    return [
      ChatConversation(
        id: 'conv-1',
        studentId: 'student-1',
        teacherId: 't-2',
        otherUserId: 't-2',
        otherUserName: 'Dr. Raghavendra Narayan Swaminathan',
        otherUserEmail: 'raghav@example.com',
        otherUserRole: 'teacher',
        lastMessageAt: now.subtract(const Duration(minutes: 15)),
        lastMessageText:
            '📝 Test Assignment: Physics - એકમ ૩ : વિદ્યુતપ્રવાહ અને ચુંબકત્વનાં મૂળભૂત સિદ્ધાંતો\n[TEST_CARD:{"testId":"test-1","subject":"Physics","topic":"એકમ ૩","duration":30,"studentClass":"12"}]',
        unreadCount: 2,
      ),
      ChatConversation(
        id: 'conv-2',
        studentId: 'student-1',
        teacherId: 't-1',
        otherUserId: 't-1',
        otherUserName: 'Priyank Shah',
        otherUserEmail: 'priyank@example.com',
        otherUserRole: 'teacher',
        lastMessageAt: null,
        lastMessageText: null,
        unreadCount: 0,
      ),
      ChatConversation(
        id: 'conv-3',
        studentId: 'student-1',
        teacherId: 't-3',
        otherUserId: 't-3',
        otherUserName: 'Kiran Mehta',
        otherUserEmail: 'kiran@example.com',
        otherUserRole: 'teacher',
        lastMessageAt: now.subtract(const Duration(days: 5)),
        lastMessageText: 'Doubt in Chapter 2 – Cell Structure',
        unreadCount: 0,
      ),
    ];
  }

  String buildTestCardPayload({
    required String testId,
    required String testCode,
    required String subject,
    required String topic,
    DateTime? scheduledAt,
  }) {
    final map = <String, dynamic>{
      'testId': testId,
      'testCode': testCode,
      'subject': subject,
      'topic': topic,
      'duration': 30,
      'studentClass': '12',
      'division': 'ACC',
      'medium': 'English',
      'level': 'Medium',
      'teacherId': 't-1',
      if (scheduledAt != null)
        'scheduledAt': scheduledAt.toUtc().toIso8601String(),
    };
    return '📝 Test Assignment: $subject\n[TEST_CARD:${jsonEncode(map)}]';
  }

  List<ChatMessage> sampleMessages() {
    final now = DateTime.now();
    return [
      ChatMessage(
        id: 'm-1',
        conversationId: 'conv-1',
        senderId: 't-1',
        messageText: 'નમસ્તે! પ્રશ્ન હોય તો અહીં પૂછી શકો છો.',
        createdAt: now.subtract(const Duration(days: 4)),
        readAt: now.subtract(const Duration(days: 3)),
      ),
      ChatMessage(
        id: 'm-2',
        conversationId: 'conv-1',
        senderId: 'student-1',
        messageText: 'Thank you sir! Can I attempt the Chemistry revision quiz?',
        createdAt: now.subtract(const Duration(days: 1)),
        readAt: now.subtract(const Duration(hours: 20)),
      ),
      ChatMessage(
        id: 'm-3',
        conversationId: 'conv-1',
        senderId: 't-1',
        messageText: buildTestCardPayload(
          testId: 'test-pending',
          testCode: 'CHEM42',
          subject: 'Chemistry',
          topic: 'એકમ ૩ : દ્રાવણો અને રાસાયણિક ગતિકી — સંપૂર્ણ પ્રકરણ સમીક્ષા',
        ),
        createdAt: now.subtract(const Duration(minutes: 25)),
      ),
      ChatMessage(
        id: 'm-4',
        conversationId: 'conv-1',
        senderId: 't-1',
        messageText: buildTestCardPayload(
          testId: 'test-submitted',
          testCode: 'BIO19',
          subject: 'Biology',
          topic: 'Cell Structure and Function',
        ),
        createdAt: now.subtract(const Duration(minutes: 10)),
      ),
    ];
  }

  Future<void> pumpListScreen(
    WidgetTester tester, {
    required Size size,
    Key? key,
    List<AssignedTeacher>? teachers,
    List<ChatConversation>? conversations,
    Future<List<AssignedTeacher>> Function()? loadTeachersOverride,
    Future<List<ChatConversation>> Function()? loadConversationsOverride,
    Future<List<ChatMessage>> Function(String)? loadMessagesOverride,
    Future<String> Function(String, String)? getOrCreateConversationOverride,
    Future<ChatMessage> Function(String, String)? sendMessageOverride,
    Future<bool> Function(String)? hasAttemptedOverride,
    Future<void> Function(ChatTestCardData)? onStartTestOverride,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;

    await tester.pumpWidget(
      MaterialApp(
        home: StudentChatListScreen(
          key: key ?? UniqueKey(),
          studentName: 'Aatreya Pandya',
          studentInitial: 'A',
          studentProfile: sampleStudent,
          initialStudentId: 'student-1',
          enableRealtime: false,
          loadTeachersOverride:
              loadTeachersOverride ?? () async => teachers ?? sampleTeachers(),
          loadConversationsOverride:
              loadConversationsOverride ??
              () async => conversations ?? sampleConversations(),
          loadMessagesOverride:
              loadMessagesOverride ?? (_) async => sampleMessages(),
          getOrCreateConversationOverride:
              getOrCreateConversationOverride ?? (_, _) async => 'conv-1',
          sendMessageOverride: sendMessageOverride,
          hasAttemptedOverride: hasAttemptedOverride,
          onStartTestOverride: onStartTestOverride,
        ),
      ),
    );
  }

  Future<void> pumpChatScreen(
    WidgetTester tester, {
    required Size size,
    Key? key,
    String? conversationId = 'conv-1',
    String teacherId = 't-1',
    String teacherName = 'Priyank Shah',
    String subtitle = 'Chemistry',
    Future<List<ChatMessage>> Function(String)? loadMessagesOverride,
    Future<ChatMessage> Function(String, String)? sendMessageOverride,
    Future<bool> Function(String)? hasAttemptedOverride,
    Future<void> Function(ChatTestCardData)? onStartTestOverride,
    List<AssignedTeacher>? sidebarTeachers,
    List<ChatConversation>? sidebarConversations,
    EdgeInsets viewInsets = EdgeInsets.zero,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    tester.view.viewInsets = FakeViewPadding(
      left: viewInsets.left,
      top: viewInsets.top,
      right: viewInsets.right,
      bottom: viewInsets.bottom,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: ChatScreen(
          key: key ?? UniqueKey(),
          conversationId: conversationId,
          teacherId: teacherId,
          studentId: 'student-1',
          otherUserName: teacherName,
          otherUserRole: 'teacher',
          otherUserSubtitle: subtitle,
          studentName: 'Aatreya Pandya',
          studentInitial: 'A',
          studentProfile: sampleStudent,
          enableRealtime: false,
          currentUserIdOverride: 'student-1',
          getOrCreateConversationOverride: (_, _) async => 'conv-1',
          loadMessagesOverride:
              loadMessagesOverride ?? (_) async => sampleMessages(),
          sendMessageOverride: sendMessageOverride,
          hasAttemptedOverride: hasAttemptedOverride,
          onStartTestOverride: onStartTestOverride,
          loadTeachersOverride: () async => sidebarTeachers ?? sampleTeachers(),
          loadConversationsOverride: () async =>
              sidebarConversations ?? sampleConversations(),
        ),
      ),
    );
  }

  testWidgets('Chat list renders cleanly across all required viewports', (
    tester,
  ) async {
    final errors = <FlutterErrorDetails>[];
    final prevOnError = FlutterError.onError;
    FlutterError.onError = errors.add;
    addTearDown(() {
      FlutterError.onError = prevOnError;
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    for (final size in requiredViewports) {
      await pumpListScreen(tester, size: size);
      await tester.pumpAndSettle();

      expect(find.text('Chat with Teacher'), findsWidgets);
      expect(find.text('Your Assigned Teachers'), findsOneWidget);
      expect(find.text('Conversations'), findsOneWidget);
      expect(find.text('Tap to chat with teacher'), findsOneWidget);
      expect(find.text('Doubt in Chapter 2 – Cell Structure'), findsOneWidget);

      if (size.width >= 600) {
        expect(find.byType(StudentDashboardHeader), findsOneWidget);
        expect(find.byType(StudentDesktopSidebar), findsOneWidget);
        expect(find.byType(StudentBottomNavigation), findsNothing);
        expect(
          find.text(
            'Ask questions, clarify doubts and discuss your assignments with your teachers.',
          ),
          findsOneWidget,
        );
      } else {
        expect(find.byType(StudentDashboardHeader), findsNothing);
        expect(find.byType(StudentDesktopSidebar), findsNothing);
        expect(find.byType(StudentBottomNavigation), findsOneWidget);
        expect(
          find.text(
            'Ask questions, clarify doubts and discuss your assignments with your teachers.',
          ),
          findsNothing,
        );
      }
      expect(find.byType(BottomNavigationBar), findsNothing);
      expect(
        errors,
        isEmpty,
        reason: 'Unexpected FlutterError at viewport ${size.width}x${size.height}',
      );
    }
  });

  testWidgets(
    'Single teacher, empty teachers, empty conversations, search & error retry',
    (tester) async {
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      // Loading skeleton before completer finishes
      final completer = Completer<List<AssignedTeacher>>();
      await pumpListScreen(
        tester,
        size: const Size(1280, 800),
        loadTeachersOverride: () => completer.future,
      );
      await tester.pump();
      expect(find.byType(ConversationLoadingSkeleton), findsOneWidget);
      completer.complete([sampleTeachers().first]);
      await tester.pumpAndSettle();

      // Single teacher renders without placeholders
      expect(find.byType(AssignedTeacherCard), findsOneWidget);

      // Search filters and shows noSearchResults with Clear Search
      await tester.enterText(find.byType(TextField), 'NonexistentTeacher');
      await tester.pumpAndSettle();
      expect(find.text('No matching conversations.'), findsOneWidget);
      await tester.tap(find.text('Clear Search'));
      await tester.pumpAndSettle();
      expect(find.text('Doubt in Chapter 2 – Cell Structure'), findsOneWidget);

      // Mobile search toggle expands compact search field
      await pumpListScreen(tester, size: const Size(390, 844));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('mobile_conversations_search_toggle')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ConversationSearchField), findsOneWidget);

      // Empty teachers and empty conversations
      await pumpListScreen(
        tester,
        size: const Size(1280, 800),
        teachers: const [],
        conversations: const [],
      );
      await tester.pumpAndSettle();
      expect(find.text('No teachers assigned yet.'), findsOneWidget);
      expect(find.text('No conversations yet.'), findsOneWidget);

      // Error state and Retry
      var shouldFail = true;
      await pumpListScreen(
        tester,
        size: const Size(390, 844),
        loadTeachersOverride: () async {
          if (shouldFail) throw 'Network unavailable';
          return sampleTeachers();
        },
      );
      await tester.pumpAndSettle();
      expect(find.text('Unable to load chat'), findsOneWidget);
      shouldFail = false;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('Priyank Shah'), findsWidgets);
    },
  );

  testWidgets(
    'Desktop integrates ConversationSidebar and active conversation cleanly',
    (tester) async {
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await pumpListScreen(tester, size: const Size(1280, 800));
      await tester.pumpAndSettle();

      // Initially hub view shows 35/65 AssignedTeachersPanel + ConversationsPanel
      expect(find.byType(AssignedTeachersPanel), findsOneWidget);
      expect(find.byType(ConversationSidebar), findsNothing);

      // Selecting teacher opens Integrated Two-Panel Messaging View
      await tester.tap(find.byType(AssignedTeacherCard).first);
      await tester.pumpAndSettle();

      expect(find.byType(ConversationSidebar), findsOneWidget);
      expect(find.byType(StudentChatHeader), findsOneWidget);
      expect(find.byType(ChatMessageComposer), findsOneWidget);
      expect(find.text('Messages'), findsWidgets);

      // Clicking back returns to Select Teacher / Overview gracefully
      await tester.tap(find.byKey(const ValueKey('chat_desktop_back')));
      await tester.pumpAndSettle();
      expect(find.byType(AssignedTeachersPanel), findsOneWidget);
    },
  );

  testWidgets(
    'ChatScreen supports Mobile/Desktop, Gujarati text, Pending/Submitted tests, Copy, Send & resize',
    (tester) async {
      final errors = <FlutterErrorDetails>[];
      final prevOnError = FlutterError.onError;
      FlutterError.onError = errors.add;

      final clipboardValues = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            final args = call.arguments as Map<dynamic, dynamic>;
            clipboardValues.add(args['text']?.toString() ?? '');
          }
          return null;
        },
      );

      addTearDown(() {
        FlutterError.onError = prevOnError;
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        );
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.view.resetViewInsets();
      });

      ChatTestCardData? startedTest;
      String? lastSentText;

      // 1. Mobile ChatScreen with keyboard open
      await pumpChatScreen(
        tester,
        size: const Size(390, 844),
        viewInsets: const EdgeInsets.only(bottom: 260),
        hasAttemptedOverride: (id) async => id == 'test-submitted',
        onStartTestOverride: (data) async => startedTest = data,
        sendMessageOverride: (convId, text) async {
          lastSentText = text;
          return ChatMessage(
            id: 'sent-1',
            conversationId: convId,
            senderId: 'student-1',
            messageText: text,
            createdAt: DateTime.now(),
          );
        },
      );
      await tester.pumpAndSettle();

      expect(find.byType(StudentChatHeader), findsOneWidget);
      expect(find.byType(StudentDashboardHeader), findsNothing);
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Yesterday'), findsOneWidget);
      expect(
        find.text('નમસ્તે! પ્રશ્ન હોય તો અહીં પૂછી શકો છો.'),
        findsOneWidget,
      );
      expect(
        find.text('એકમ ૩ : દ્રાવણો અને રાસાયણિક ગતિકી — સંપૂર્ણ પ્રકરણ સમીક્ષા'),
        findsOneWidget,
      );
      expect(find.text('Start Test Now'), findsOneWidget);
      expect(find.text('Test Submitted'), findsOneWidget);

      // Copy test code action
      await tester.tap(find.text('Copy').first);
      await tester.pumpAndSettle();
      expect(clipboardValues, contains('CHEM42'));
      expect(find.text('Test code CHEM42 copied to clipboard!'), findsOneWidget);

      // Start Test Now button
      await tester.tap(find.text('Start Test Now'));
      await tester.pumpAndSettle();
      expect(startedTest?.testId, 'test-pending');

      // Send button disabled while empty, active when non-empty
      await tester.tap(find.byKey(const ValueKey('chat_send_button')));
      await tester.pump();
      expect(lastSentText, isNull);

      await tester.enterText(find.byType(TextField).last, 'Hello Sir!');
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('chat_send_button')));
      await tester.pumpAndSettle();
      expect(lastSentText, 'Hello Sir!');
      expect(find.text('Hello Sir!'), findsOneWidget);

      // 2. Empty conversation state
      await pumpChatScreen(
        tester,
        size: const Size(390, 844),
        loadMessagesOverride: (_) async => const [],
      );
      await tester.pumpAndSettle();
      expect(find.text('Start a conversation'), findsOneWidget);

      // 3. Resize to Desktop (1440x900) shows integrated two-panel layout inside StudentWebShell without errors
      await pumpChatScreen(tester, size: const Size(1440, 900));
      await tester.pumpAndSettle();
      expect(find.byType(StudentDashboardHeader), findsOneWidget);
      expect(find.byType(StudentDesktopSidebar), findsOneWidget);
      expect(find.byType(ConversationSidebar), findsOneWidget);
      expect(find.byType(StudentChatHeader), findsOneWidget);

      // Clicking back in desktop right panel shows Select Teacher empty prompt
      await tester.tap(find.byKey(const ValueKey('chat_desktop_back')));
      await tester.pumpAndSettle();
      expect(
        find.text('Select a teacher to start a conversation.'),
        findsOneWidget,
      );

      expect(errors, isEmpty);
    },
  );
}
