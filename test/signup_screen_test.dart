import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/features/auth/screens/signup_screen.dart';
import 'package:mcq_test_app/features/auth/widgets/login_arctic_components.dart';
import 'package:mcq_test_app/features/auth/widgets/registration_arctic_components.dart';
import 'package:mcq_test_app/models/institution_config.dart';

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

  Future<void> pumpSignup(
    WidgetTester tester,
    Size size, {
    SignupLoadInstitutionsCallback? loadInstitutionsOverride,
    SignupSubmitCallback? submitSignupOverride,
    bool withPreviousRoute = false,
  }) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);

    final screen = SignupScreen(
      loadInstitutionsOverride:
          loadInstitutionsOverride ??
          () async => InstitutionConfig.defaultInstitutions,
      submitSignupOverride: submitSignupOverride,
    );

    if (withPreviousRoute) {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => screen),
                  ),
                  child: const Text('Open Registration'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open Registration'));
      await tester.pumpAndSettle();
    } else {
      await tester.pumpWidget(MaterialApp(home: screen));
      await tester.pumpAndSettle();
    }
  }

  group('Responsive SignupScreen Design & Layout', () {
    for (final size in allViewports) {
      testWidgets(
        'renders cleanly without overflow or truncation at ${size.width.toInt()}x${size.height.toInt()}',
        (tester) async {
          await pumpSignup(tester, size);

          expect(find.text('Student Registration'), findsOneWidget);
          expect(
            find.text(
              'Enroll with your class and get an automatic roll number',
            ),
            findsOneWidget,
          );
          expect(find.text('Full Name'), findsOneWidget);
          expect(find.text('Email Address'), findsOneWidget);
          expect(find.text('Password'), findsOneWidget);
          expect(find.text('Confirm Password'), findsOneWidget);

          expect(find.text('Institution'), findsOneWidget);
          expect(find.text('Standard'), findsOneWidget);
          expect(find.text('Division'), findsOneWidget);
          expect(find.text('Medium'), findsOneWidget);
          expect(find.textContaining('Sharda M...'), findsNothing);
          expect(find.textContaining('Stand...'), findsNothing);

          expect(find.text('Subjects & Stream Selection'), findsOneWidget);
          expect(find.text('Physics'), findsOneWidget);
          expect(find.text('Chemistry'), findsOneWidget);
          expect(find.text('Default'), findsNWidgets(2));
          expect(find.text('Biology'), findsOneWidget);
          expect(find.text('Math'), findsOneWidget);
          expect(
            find.textContaining('Physics, Chemistry, Biology', findRichText: true),
            findsOneWidget,
          );
          expect(
            find.text(
              'Your official Roll Number will be generated automatically upon registration.',
            ),
            findsOneWidget,
          );
          expect(find.text('Complete Registration'), findsOneWidget);
          expect(find.text('Already registered?'), findsOneWidget);
          expect(find.text('Sign In'), findsOneWidget);

          // Auth restrictions: email+password student registration only
          expect(find.textContaining('Google'), findsNothing);
          expect(find.textContaining('OTP'), findsNothing);

          final isSplit =
              size.width >= 1200 || (size.width >= 960 && size.width > size.height);
          if (isSplit) {
            expect(find.byType(RegistrationBrandingPanel), findsOneWidget);
            expect(find.byType(McqProArcticLogo), findsOneWidget);
            expect(find.text('Create Your Student Account'), findsOneWidget);
            expect(
              find.text('Get an Automatic Roll Number'),
              findsOneWidget,
            );

            final brandRect = tester.getRect(
              find.byType(RegistrationBrandingPanel),
            );
            final cardRect = tester.getRect(find.byType(RegistrationFormCard));
            expect(brandRect.right, lessThanOrEqualTo(cardRect.left));

            if (size.width >= 1366 && size.height >= 768) {
              final submitRect = tester.getRect(
                find.text('Complete Registration'),
              );
              final signInRect = tester.getRect(find.text('Sign In'));
              expect(submitRect.bottom, lessThanOrEqualTo(size.height));
              expect(signInRect.bottom, lessThanOrEqualTo(size.height));
            }
          } else {
            expect(find.byType(RegistrationBrandingPanel), findsNothing);
            if (size.width < 600) {
              expect(find.byIcon(AppIcons.backChevron), findsNothing);
            }
          }

          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets(
      'remains scrollable without overflow when mobile keyboard opens',
      (tester) async {
        await pumpSignup(tester, const Size(360, 800));
        tester.view.viewInsets = const FakeViewPadding(bottom: 300);
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Complete Registration'));
        await tester.pumpAndSettle();
        expect(find.text('Complete Registration'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Validation, Password Toggles, Academic Dependencies & Subjects', () {
    testWidgets(
      'validates required fields, email format, password length, and mismatch',
      (tester) async {
        await pumpSignup(tester, const Size(1366, 768));

        await tester.tap(find.text('Complete Registration'));
        await tester.pump();
        expect(find.text('Please enter your full name'), findsOneWidget);
        expect(find.text('Please enter your email address'), findsOneWidget);
        expect(find.text('Please enter a password'), findsOneWidget);
        expect(find.text('Please confirm your password'), findsOneWidget);

        await tester.enterText(find.byType(TextFormField).at(0), 'Aarav Shah');
        await tester.enterText(find.byType(TextFormField).at(1), 'bad-email');
        await tester.enterText(find.byType(TextFormField).at(2), '123');
        await tester.enterText(find.byType(TextFormField).at(3), '456');
        await tester.tap(find.text('Complete Registration'));
        await tester.pump();

        expect(find.text('Please enter a valid email address'), findsOneWidget);
        expect(
          find.text('Password must be at least 6 characters'),
          findsOneWidget,
        );
        expect(find.text('Passwords do not match'), findsOneWidget);
      },
    );

    testWidgets(
      'toggles Password and Confirm Password visibility independently',
      (tester) async {
        await pumpSignup(tester, const Size(390, 844));

        final pwFinder = find.descendant(
          of: find.byType(TextFormField).at(2),
          matching: find.byType(TextField),
        );
        final confirmFinder = find.descendant(
          of: find.byType(TextFormField).at(3),
          matching: find.byType(TextField),
        );

        expect(tester.widget<TextField>(pwFinder).obscureText, isTrue);
        expect(tester.widget<TextField>(confirmFinder).obscureText, isTrue);

        await tester.tap(find.byTooltip('Show password').first);
        await tester.pump();

        expect(tester.widget<TextField>(pwFinder).obscureText, isFalse);
        expect(tester.widget<TextField>(confirmFinder).obscureText, isTrue);

        await tester.tap(find.byTooltip('Show password').first);
        await tester.pump();

        expect(tester.widget<TextField>(pwFinder).obscureText, isFalse);
        expect(tester.widget<TextField>(confirmFinder).obscureText, isFalse);
      },
    );

    testWidgets(
      'updates division dynamically when Institution changes and keeps single elective summary',
      (tester) async {
        await pumpSignup(tester, const Size(1440, 900));

        // Switch Institution: Sharda Mandir -> Tuition ACC
        await tester.tap(find.text('Sharda Mandir'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Tuition ACC').last);
        await tester.pumpAndSettle();

        expect(find.text('ACC'), findsOneWidget);

        // Toggle Elective subject Biology -> Math -> Biology
        expect(
          find.textContaining('Physics, Chemistry, Biology', findRichText: true),
          findsOneWidget,
        );
        await tester.tap(find.text('Math'));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Physics, Chemistry, Math', findRichText: true),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'preserves entered form inputs, dropdown selections, and elective across resize',
      (tester) async {
        await pumpSignup(tester, const Size(390, 844));

        await tester.enterText(find.byType(TextFormField).at(0), 'Priya Patel');
        await tester.enterText(
          find.byType(TextFormField).at(1),
          'priya@student.edu',
        );
        await tester.enterText(find.byType(TextFormField).at(2), 'StrongPass1');
        await tester.enterText(find.byType(TextFormField).at(3), 'StrongPass1');

        await tester.ensureVisible(find.text('Math'));
        await tester.tap(find.text('Math'));
        await tester.pumpAndSettle();

        // Mobile -> Tablet Portrait -> Desktop Split
        tester.view.physicalSize = const Size(768, 1024);
        await tester.pumpAndSettle();
        expect(find.byType(RegistrationBrandingPanel), findsNothing);

        tester.view.physicalSize = const Size(1366, 768);
        await tester.pumpAndSettle();
        expect(find.byType(RegistrationBrandingPanel), findsOneWidget);

        expect(
          tester.widget<TextFormField>(find.byType(TextFormField).at(0)).controller!.text,
          'Priya Patel',
        );
        expect(
          tester.widget<TextFormField>(find.byType(TextFormField).at(1)).controller!.text,
          'priya@student.edu',
        );
        expect(
          tester.widget<TextFormField>(find.byType(TextFormField).at(2)).controller!.text,
          'StrongPass1',
        );
        expect(
          tester.widget<TextFormField>(find.byType(TextFormField).at(3)).controller!.text,
          'StrongPass1',
        );
        expect(
          find.textContaining('Physics, Chemistry, Math', findRichText: true),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Registration Submission, Loading Guard & Navigation', () {
    testWidgets(
      'guards against duplicate submits, passes exact academic fields, and opens approval dialog',
      (tester) async {
        final completer = Completer<List<String>>();
        var calls = 0;
        String? capturedInstitution;
        String? capturedClass;
        String? capturedDivision;
        String? capturedMedium;
        String? capturedGroup;

        await pumpSignup(
          tester,
          const Size(1440, 900),
          withPreviousRoute: true,
          submitSignupOverride: ({
            required email,
            required password,
            required name,
            required studentClass,
            required division,
            required medium,
            studentGroup,
            institution = 'Sharda Mandir',
            academicYear = '2026-2027',
          }) {
            calls++;
            capturedInstitution = institution;
            capturedClass = studentClass;
            capturedDivision = division;
            capturedMedium = medium;
            capturedGroup = studentGroup;
            return completer.future;
          },
        );

        await tester.enterText(find.byType(TextFormField).at(0), 'Rohan Mehta');
        await tester.enterText(
          find.byType(TextFormField).at(1),
          'rohan@mcqpro.edu',
        );
        await tester.enterText(find.byType(TextFormField).at(2), 'Pass1234');
        await tester.enterText(find.byType(TextFormField).at(3), 'Pass1234');

        // Select Institution -> Tuition ACC, Standard -> Std 12, Medium -> Gujarati, Math
        await tester.tap(find.text('Sharda Mandir'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Tuition ACC').last);
        await tester.pumpAndSettle();

        await tester.tap(find.text('Std 11'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Std 12').last);
        await tester.pumpAndSettle();

        await tester.tap(find.text('English'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Gujarati').last);
        await tester.pumpAndSettle();

        await tester.tap(find.text('Math'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Complete Registration'));
        await tester.pump();
        expect(find.byType(SpinKitThreeBounce), findsOneWidget);

        await tester.tap(find.byType(ArcticPrimaryButton));
        await tester.pump();
        expect(calls, 1);

        expect(capturedInstitution, 'Tuition ACC');
        expect(capturedClass, '12');
        expect(capturedDivision, 'ACC');
        expect(capturedMedium, 'Gujarati');
        expect(capturedGroup, 'Math');

        completer.complete(const ['Prof. Verma']);
        await tester.pumpAndSettle();

        expect(find.text('Request Sent for Approval'), findsOneWidget);
        expect(find.textContaining('Prof. Verma'), findsOneWidget);

        await tester.tap(find.text('Back to Login'));
        await tester.pumpAndSettle();
        expect(find.text('Open Registration'), findsOneWidget);
      },
    );

    testWidgets(
      'displays readable error snackbar and Sign In navigates back',
      (tester) async {
        await pumpSignup(
          tester,
          const Size(390, 844),
          withPreviousRoute: true,
          submitSignupOverride: ({
            required email,
            required password,
            required name,
            required studentClass,
            required division,
            required medium,
            studentGroup,
            institution = 'Sharda Mandir',
            academicYear = '2026-2027',
          }) async {
            throw Exception('user_already_exists');
          },
        );

        await tester.enterText(find.byType(TextFormField).at(0), 'Dev Joshi');
        await tester.enterText(
          find.byType(TextFormField).at(1),
          'existing@mcqpro.edu',
        );
        await tester.enterText(find.byType(TextFormField).at(2), 'Pass1234');
        await tester.enterText(find.byType(TextFormField).at(3), 'Pass1234');

        await tester.ensureVisible(find.text('Complete Registration'));
        await tester.tap(find.text('Complete Registration'));
        await tester.pumpAndSettle();

        expect(
          find.text(
            'An account with this email address already exists. Please sign in or use another email.',
          ),
          findsOneWidget,
        );

        await tester.ensureVisible(find.text('Sign In'));
        await tester.tap(find.text('Sign In'));
        await tester.pumpAndSettle();
        expect(find.text('Open Registration'), findsOneWidget);
      },
    );
  });
}
