import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mcq_test_app/features/auth/screens/change_password_screen.dart';
import 'package:mcq_test_app/features/auth/screens/login_screen.dart';
import 'package:mcq_test_app/features/auth/screens/signup_screen.dart';
import 'package:mcq_test_app/features/auth/widgets/login_arctic_components.dart';
import 'package:mcq_test_app/models/app_user.dart';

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

  Future<void> pumpLogin(
    WidgetTester tester,
    Size size, {
    LoginAuthenticateCallback? authenticateOverride,
    LoginDestinationBuilder? destinationBuilderOverride,
  }) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: LoginScreen(
            authenticateOverride: authenticateOverride,
            destinationBuilderOverride: destinationBuilderOverride,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  AppUser userFor({required String role, bool mustChangePassword = false}) {
    return AppUser(
      id: 'u-$role-$mustChangePassword',
      role: role,
      email: '$role@mcqpro.edu',
      name: 'Test $role',
      mustChangePassword: mustChangePassword,
      isActive: true,
    );
  }

  group('Responsive LoginScreen Design & Layout', () {
    for (final size in allViewports) {
      testWidgets(
        'renders cleanly without overflow or social/purple clutter at ${size.width.toInt()}x${size.height.toInt()}',
        (tester) async {
          await pumpLogin(tester, size);

          expect(find.byType(McqProArcticLogo), findsOneWidget);
          expect(find.text('MCQ Pro'), findsOneWidget);
          expect(find.text('Online Learning Platform'), findsOneWidget);
          expect(find.text('Welcome Back'), findsOneWidget);
          expect(find.text('Log in to continue learning'), findsOneWidget);
          expect(find.text('Email address'), findsOneWidget);
          expect(find.text('Password'), findsOneWidget);
          expect(find.text('Log In'), findsOneWidget);
          expect(find.text('New to MCQ Pro?'), findsOneWidget);
          expect(find.text('Create Account'), findsOneWidget);

          // Strict auth-only restrictions
          expect(find.textContaining('Google'), findsNothing);
          expect(find.textContaining('Forgot'), findsNothing);
          expect(find.textContaining('Remember'), findsNothing);

          if (size.width >= 1024) {
            expect(find.byType(LoginBrandingPanel), findsOneWidget);
            expect(find.text('MCQ Practice & Tests'), findsOneWidget);
            expect(find.text('Study Materials'), findsOneWidget);
            expect(find.text('Track Your Progress'), findsOneWidget);

            final brandRect = tester.getRect(find.byType(LoginBrandingPanel));
            final cardRect = tester.getRect(find.byType(LoginFormCard));
            expect(brandRect.right, lessThanOrEqualTo(cardRect.left));
          } else {
            expect(find.byType(LoginBrandingPanel), findsNothing);
            expect(find.text('MCQ Practice & Tests'), findsNothing);
          }

          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets('remains scrollable without overflow when keyboard opens on mobile', (
      tester,
    ) async {
      await pumpLogin(tester, const Size(360, 800));
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Log In'));
      await tester.pumpAndSettle();
      expect(find.text('Log In'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Login Form Validation, Visibility & Resize Persistence', () {
    testWidgets('validates empty/malformed email and short/empty password', (
      tester,
    ) async {
      await pumpLogin(tester, const Size(390, 844));

      await tester.tap(find.text('Log In'));
      await tester.pump();
      expect(find.text('Please enter your email address'), findsOneWidget);
      expect(find.text('Please enter your password'), findsOneWidget);

      await tester.enterText(
        find.byType(TextFormField).first,
        'invalid-email',
      );
      await tester.enterText(find.byType(TextFormField).at(1), '123');
      await tester.tap(find.text('Log In'));
      await tester.pump();
      expect(find.text('Please enter a valid email address'), findsOneWidget);
      expect(
        find.text('Password must be at least 6 characters'),
        findsOneWidget,
      );
    });

    testWidgets(
      'toggles password visibility and preserves entered fields across Mobile/Tablet/Desktop resize',
      (tester) async {
        await pumpLogin(tester, const Size(390, 844));

        final emailField = find.byType(TextFormField).first;
        final pwField = find.byType(TextFormField).at(1);

        expect(
          tester
              .widget<TextField>(
                find.descendant(of: pwField, matching: find.byType(TextField)),
              )
              .obscureText,
          isTrue,
        );

        await tester.enterText(emailField, 'student@mcqpro.edu');
        await tester.enterText(pwField, 'secret123');
        await tester.tap(find.byTooltip('Show password'));
        await tester.pump();

        expect(
          tester
              .widget<TextField>(
                find.descendant(of: pwField, matching: find.byType(TextField)),
              )
              .obscureText,
          isFalse,
        );

        // Resize Mobile -> Desktop Split -> Portrait Tablet
        tester.view.physicalSize = const Size(1366, 768);
        await tester.pumpAndSettle();
        expect(find.byType(LoginBrandingPanel), findsOneWidget);
        expect(
          tester.widget<TextFormField>(emailField).controller!.text,
          'student@mcqpro.edu',
        );
        expect(
          tester.widget<TextFormField>(pwField).controller!.text,
          'secret123',
        );

        tester.view.physicalSize = const Size(768, 1024);
        await tester.pumpAndSettle();
        expect(find.byType(LoginBrandingPanel), findsNothing);
        expect(
          tester.widget<TextFormField>(emailField).controller!.text,
          'student@mcqpro.edu',
        );
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Authentication Flow, Errors & Role Redirection', () {
    testWidgets('shows loading state and guards against duplicate submissions', (
      tester,
    ) async {
      final completer = Completer<AppUser>();
      var calls = 0;

      await pumpLogin(
        tester,
        const Size(1366, 768),
        authenticateOverride: (email, pw) {
          calls++;
          return completer.future;
        },
        destinationBuilderOverride: (role, _) =>
            Scaffold(body: Text('Dashboard:$role')),
      );

      await tester.enterText(
        find.byType(TextFormField).first,
        'admin@mcqpro.edu',
      );
      await tester.enterText(find.byType(TextFormField).at(1), 'secret123');
      await tester.tap(find.text('Log In'));
      await tester.pump();

      expect(find.byType(SpinKitThreeBounce), findsOneWidget);
      await tester.tap(find.byType(ArcticPrimaryButton));
      await tester.pump();
      expect(calls, 1);

      completer.complete(userFor(role: 'admin'));
      await tester.pumpAndSettle();
      expect(find.text('Dashboard:admin'), findsOneWidget);
    });

    testWidgets('shows readable snackbar on invalid login credentials', (
      tester,
    ) async {
      await pumpLogin(
        tester,
        const Size(390, 844),
        authenticateOverride: (_, _) async {
          throw 'invalid_login_credentials';
        },
      );

      await tester.enterText(
        find.byType(TextFormField).first,
        'user@mcqpro.edu',
      );
      await tester.enterText(find.byType(TextFormField).at(1), 'wrongpass');
      await tester.tap(find.text('Log In'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Invalid email or password. Please verify your credentials or check with the administrator.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('redirects Admin, Teacher, and Student roles cleanly', (
      tester,
    ) async {
      for (final role in const ['admin', 'teacher', 'student']) {
        await pumpLogin(
          tester,
          const Size(1024, 768),
          authenticateOverride: (_, _) async => userFor(role: role),
          destinationBuilderOverride: (resolvedRole, _) =>
              Scaffold(body: Text('Home:$resolvedRole')),
        );

        await tester.enterText(
          find.byType(TextFormField).first,
          '$role@mcqpro.edu',
        );
        await tester.enterText(find.byType(TextFormField).at(1), 'secret123');
        await tester.tap(find.text('Log In'));
        await tester.pumpAndSettle();

        expect(find.text('Home:$role'), findsOneWidget);
      }
    });

    testWidgets(
      'redirects first-time Teacher or Student to ChangePasswordScreen when mustChangePassword is true',
      (tester) async {
        for (final role in const ['teacher', 'student']) {
          await pumpLogin(
            tester,
            const Size(390, 844),
            authenticateOverride: (_, _) async =>
                userFor(role: role, mustChangePassword: true),
          );

          await tester.enterText(
            find.byType(TextFormField).first,
            '$role@mcqpro.edu',
          );
          await tester.enterText(
            find.byType(TextFormField).at(1),
            'TempPass1',
          );
          await tester.tap(find.text('Log In'));
          await tester.pumpAndSettle();

          expect(find.byType(ChangePasswordScreen), findsOneWidget);
        }
      },
    );

    testWidgets('Create Account opens SignupScreen', (tester) async {
      await pumpLogin(tester, const Size(390, 844));
      await tester.tap(find.text('Create Account'));
      await tester.pumpAndSettle();

      expect(find.byType(SignupScreen), findsOneWidget);
    });
  });
}
