import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mcq_test_app/features/student/screens/student_profile_screen.dart';
import 'package:mcq_test_app/features/student/widgets/student_dashboard_components.dart';
import 'package:mcq_test_app/features/student/widgets/student_profile_components.dart';
import 'package:mcq_test_app/features/student/widgets/student_web_shell.dart';
import 'package:mcq_test_app/models/app_user.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  const viewports = <Size>[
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

  final bioStudent = AppUser(
    id: 'stu-1',
    role: 'student',
    email: 'shivaaypandya79@gmail.com',
    name: 'Aatreya Pandya',
    studentClass: '12',
    division: 'ACC',
    rollNo: '179',
    studentGroup: 'Biology (Group B)',
    medium: 'English',
    institution: 'Sharda Mandir Sanskardham Tuition ACC Campus',
    academicYear: '2026-2027',
    isActive: true,
    temporaryPassword: 'HIDDEN_TEMP_PASSWORD',
  );

  final mathStudent = bioStudent.copyWith(
    studentGroup: 'Math (Group A)',
    rollNo: '12',
  );

  testWidgets(
    'StudentProfileScreen renders responsively across all breakpoints with zero overflow',
    (tester) async {
      final errors = <FlutterErrorDetails>[];
      final prevOnError = FlutterError.onError;
      FlutterError.onError = errors.add;
      addTearDown(() {
        FlutterError.onError = prevOnError;
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      for (final size in viewports) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;

        await tester.pumpWidget(
          MaterialApp(
            home: StudentProfileScreen(
              key: UniqueKey(),
              studentProfile: bioStudent,
              onResetPasswordOverride: () {},
              onLogoutOverride: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('My Profile'), findsWidgets);
        expect(find.text('Aatreya Pandya'), findsWidgets);
        expect(find.text('Student'), findsOneWidget);
        expect(find.text('Academic Information'), findsOneWidget);
        expect(find.text('Enrolled Subjects'), findsOneWidget);
        expect(find.text('Physics'), findsOneWidget);
        expect(find.text('Chemistry'), findsOneWidget);
        expect(find.text('Biology'), findsOneWidget);
        expect(find.text('Account & Security'), findsAtLeastNWidgets(1));
        expect(find.text('Reset Password'), findsOneWidget);
        expect(find.text('Log Out'), findsOneWidget);
        expect(find.text('HIDDEN_TEMP_PASSWORD'), findsNothing);

        if (size.width >= 600) {
          expect(find.byType(StudentWebShell), findsOneWidget);
          expect(find.byType(StudentDashboardHeader), findsOneWidget);
          expect(find.byType(StudentDesktopSidebar), findsOneWidget);
          expect(find.byType(StudentBottomNavigation), findsNothing);
          expect(find.byType(StudentLogoutButton), findsNothing);
          expect(find.text('Profile Information'), findsNothing);
        } else {
          expect(find.byType(StudentDashboardHeader), findsNothing);
          expect(find.byType(StudentDesktopSidebar), findsNothing);
          expect(find.byType(StudentBottomNavigation), findsOneWidget);
          expect(find.byType(StudentLogoutButton), findsOneWidget);
        }
        expect(find.byType(BottomNavigationBar), findsNothing);
        expect(find.byType(Dialog), findsNothing);
        expect(
          errors,
          isEmpty,
          reason: 'Unexpected FlutterError at ${size.width}x${size.height}',
        );
      }
    },
  );

  testWidgets(
    'Math subjects, omitted subjects when profile null, skeleton, reset password, logout & back navigation',
    (tester) async {
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      // 1. Skeleton during loading
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      final completer = Completer<AppUser?>();
      await tester.pumpWidget(
        MaterialApp(
          home: StudentProfileScreen(
            loadProfileOverride: () => completer.future,
            onResetPasswordOverride: () {},
            onLogoutOverride: () {},
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(StudentProfileSkeleton), findsOneWidget);

      completer.complete(mathStudent);
      await tester.pumpAndSettle();
      expect(find.text('Mathematics'), findsOneWidget);
      expect(find.text('Biology'), findsNothing);

      // 2. Omitted EnrolledSubjectsSection when no profile/subjects exist
      await tester.pumpWidget(
        MaterialApp(
          home: StudentProfileScreen(
            key: UniqueKey(),
            name: 'Guest Student',
            institution: 'Tuition ACC',
            standardClass: '11',
            division: 'A',
            onResetPasswordOverride: () {},
            onLogoutOverride: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(EnrolledSubjectsSection), findsNothing);

      // 3. Reset Password, Log Out, and Mobile Back Navigation
      tester.view.physicalSize = const Size(390, 844);
      var resetCalled = false;
      var logoutCalled = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => StudentProfileScreen(
                        studentProfile: bioStudent,
                        onResetPasswordOverride: () => resetCalled = true,
                        onLogoutOverride: () => logoutCalled = true,
                      ),
                    ),
                  );
                },
                child: const Text('Open Profile'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Profile'));
      await tester.pumpAndSettle();
      expect(find.byType(StudentProfileScreen), findsOneWidget);

      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -320),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('profile_reset_password_row')),
      );
      await tester.pump();
      expect(resetCalled, isTrue);

      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -240),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('profile_logout_button')),
      );
      await tester.pump();
      expect(logoutCalled, isTrue);

      await tester.tap(find.byKey(const ValueKey('profile_mobile_back')));
      await tester.pumpAndSettle();
      expect(find.byType(StudentProfileScreen), findsNothing);
    },
  );
}
