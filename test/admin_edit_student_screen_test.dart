import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/features/admin/screens/admin_edit_student_screen.dart';
import 'package:mcq_test_app/features/admin/widgets/edit_student_components.dart';
import 'package:mcq_test_app/models/app_user.dart';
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

  AppUser sampleStudent({
    String id = '12345678-abcd-efgh',
    String name = 'Aatreya Pandya',
    String email = 'shivaaypandya79@gmail.com',
    String rollNo = '179',
    String studentClass = '12',
    String division = 'ACC',
    String medium = 'English',
    String group = 'Biology',
    String institution = 'Tuition ACC',
    String academicYear = '2026-2027',
    bool isActive = true,
  }) {
    return AppUser(
      id: id,
      role: 'student',
      name: name,
      email: email,
      rollNo: rollNo,
      studentClass: studentClass,
      division: division,
      medium: medium,
      studentGroup: group,
      institution: institution,
      academicYear: academicYear,
      isActive: isActive,
    );
  }

  Future<void> pumpEditScreen(
    WidgetTester tester,
    Size size, {
    AppUser? student,
    EditStudentUpdateCallback? updateStudentOverride,
    Future<void> Function({
      required String userId,
      required String email,
      required String newPassword,
      required bool mustChangePassword,
    })?
    resetPasswordOverride,
    Future<int?> Function(int)? pickYearOverride,
    bool withPreviousRoute = false,
  }) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);

    final screen = AdminEditStudentScreen(
      student: student ?? sampleStudent(),
      loadInstitutionsOverride: () async =>
          InstitutionConfig.defaultInstitutions,
      updateStudentOverride: updateStudentOverride,
      resetPasswordOverride: resetPasswordOverride,
      pickYearOverride: pickYearOverride,
    );

    if (withPreviousRoute) {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () async {
                    final res = await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(builder: (_) => screen),
                    );
                    if (context.mounted && res == true) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Returned:true')),
                      );
                    }
                  },
                  child: const Text('Edit Student'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Edit Student'));
      await tester.pumpAndSettle();
    } else {
      await tester.pumpWidget(MaterialApp(home: screen));
      await tester.pumpAndSettle();
    }
  }

  group('Responsive Layout & Zero Overflow Across Viewports', () {
    for (final size in allViewports) {
      testWidgets(
        'renders cleanly without overflow at ${size.width.toInt()}x${size.height.toInt()}',
        (tester) async {
          await pumpEditScreen(tester, size);

          expect(find.text('Edit Student Data'), findsOneWidget);
          expect(find.byType(StudentProfileSummaryCard), findsOneWidget);
          expect(find.byType(PersonalIdentityCard), findsOneWidget);
          expect(find.byType(AcademicEnrollmentCard), findsOneWidget);
          expect(find.byType(AccountControlsCard), findsOneWidget);

          // Preserved discreet Student ID caption alongside Roll & Status
          expect(find.text('Student ID: 12345678...'), findsOneWidget);
          expect(find.text('Roll #179'), findsOneWidget);
          expect(find.text('Active'), findsOneWidget);

          // Read-only email check
          final emailField = tester.widget<TextFormField>(
            find.byType(TextFormField).at(2),
          );
          expect(emailField.enabled, isFalse);

          if (size.width >= 1024) {
            expect(find.byType(StudentAcademicSummary), findsOneWidget);
            expect(find.byType(StudentEditDesktopActions), findsOneWidget);
            expect(find.byType(StudentEditActionBar), findsNothing);
            final leftRect = tester.getRect(
              find.byType(StudentProfileSummaryCard),
            );
            final rightRect = tester.getRect(find.byType(PersonalIdentityCard));
            expect(leftRect.right, lessThanOrEqualTo(rightRect.left));

            if (size.height >= 900) {
              final actionsRect = tester.getRect(
                find.byType(StudentEditDesktopActions),
              );
              expect(actionsRect.bottom, lessThanOrEqualTo(size.height));
            }
          } else {
            expect(find.byType(StudentAcademicSummary), findsNothing);
            if (size.width < 600) {
              expect(find.byType(StudentEditActionBar), findsOneWidget);
              expect(find.byType(StudentEditDesktopActions), findsNothing);
              // Mobile: Personal expanded by default; Academic & Account collapsed
              expect(find.text('Student Full Name *'), findsOneWidget);
              expect(find.text('Institution / School *'), findsNothing);
              expect(find.text('Student Account is Active'), findsNothing);
            } else {
              expect(find.byType(StudentEditDesktopActions), findsOneWidget);
              expect(find.byType(StudentEditActionBar), findsNothing);
            }
          }

          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets('handles mobile keyboard cleanly without overflow', (
      tester,
    ) async {
      await pumpEditScreen(tester, const Size(360, 800));
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Roll Number *'));
      await tester.pumpAndSettle();
      expect(find.text('Roll Number *'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Form Fields, Academic Dependencies, Live Summary & Validation', () {
    testWidgets(
      'reflects live unsaved edits in Desktop summary, switches Institution divisions, and uses Calendar',
      (tester) async {
        var savedCalls = 0;
        await pumpEditScreen(
          tester,
          const Size(1366, 768),
          updateStudentOverride: ({
            required studentId,
            required name,
            required studentClass,
            required division,
            required medium,
            required studentGroup,
            required rollNo,
            required institution,
            required academicYear,
            isActive,
          }) async {
            savedCalls++;
          },
          pickYearOverride: (_) async => 2029,
        );

        await tester.enterText(find.byType(TextFormField).at(0), 'Riya Patel');
        await tester.enterText(find.byType(TextFormField).at(1), '205');
        await tester.pump();

        expect(find.text('Riya Patel'), findsWidgets);
        expect(find.text('Roll #205'), findsOneWidget);

        // Institution Tuition ACC -> Sharda Mandir updates Division to Div A
        await tester.tap(find.text('Tuition ACC').last);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Sharda Mandir').last);
        await tester.pumpAndSettle();
        expect(find.text('Div A'), findsWidgets);

        // Switch Medium & Group
        await tester.tap(find.text('English Medium').last);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Gujarati Medium').last);
        await tester.pumpAndSettle();
        expect(find.text('Gujarati Medium'), findsWidgets);

        await tester.tap(find.text('Biology (Group B / Medical)'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Math (Group A / Engineering)').last);
        await tester.pumpAndSettle();
        expect(find.text('Math Group'), findsOneWidget);

        // Calendar icon selects 2029-2030
        await tester.tap(find.byIcon(AppIcons.dateRange));
        await tester.pumpAndSettle();
        expect(find.text('2029-2030'), findsWidgets);

        // No auto-save happened while editing
        expect(savedCalls, 0);
      },
    );

    testWidgets(
      'displays validation errors cleanly on mobile empty Name and Roll Number',
      (tester) async {
        await pumpEditScreen(tester, const Size(390, 844));

        await tester.enterText(find.byType(TextFormField).at(0), '');
        await tester.enterText(find.byType(TextFormField).at(1), '');

        await tester.tap(find.text('Save Student Data'));
        await tester.pumpAndSettle();

        expect(find.text('Please enter the student\'s name'), findsOneWidget);
        expect(find.text('Please enter a roll number'), findsOneWidget);
      },
    );

    testWidgets(
      'expands mobile Academic & Account Controls sections and preserves unsaved state across resize',
      (tester) async {
        await pumpEditScreen(tester, const Size(390, 844));

        await tester.enterText(find.byType(TextFormField).at(0), 'Kiran Desai');

        await tester.ensureVisible(find.text('Academic & Class Enrollment'));
        await tester.tap(find.text('Academic & Class Enrollment'));
        await tester.pumpAndSettle();
        expect(find.text('Institution / School *'), findsOneWidget);

        await tester.ensureVisible(find.text('Account Controls & Status'));
        await tester.tap(find.text('Account Controls & Status'));
        await tester.pumpAndSettle();
        expect(find.text('Student Account is Active'), findsOneWidget);

        // Disable switch
        await tester.tap(find.byType(Switch));
        await tester.pumpAndSettle();
        expect(find.text('Student Account is Disabled'), findsOneWidget);
        expect(find.text('Disabled'), findsOneWidget);

        // Resize Mobile -> Desktop
        tester.view.physicalSize = const Size(1440, 900);
        await tester.pumpAndSettle();

        expect(
          tester
              .widget<TextFormField>(find.byType(TextFormField).at(0))
              .controller!
              .text,
          'Kiran Desai',
        );
        expect(find.text('Disabled'), findsOneWidget);
        expect(find.text('Student Account is Disabled'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Password Reset, Save, Duplicate Guard & Cancel Actions', () {
    testWidgets(
      'triggers Reset Password dialog from header or Temporary Password card',
      (tester) async {
        String? resetEmail;
        String? resetPass;

        await pumpEditScreen(
          tester,
          const Size(1366, 768),
          resetPasswordOverride: ({
            required userId,
            required email,
            required newPassword,
            required mustChangePassword,
          }) async {
            resetEmail = email;
            resetPass = newPassword;
          },
        );

        await tester.tap(find.text('Reset Pass'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Reset Password:'), findsOneWidget);
        await tester.tap(find.text('Reset & Copy'));
        await tester.pumpAndSettle();

        expect(resetEmail, 'shivaaypandya79@gmail.com');
        expect(resetPass, '123456');
      },
    );

    testWidgets(
      'guards duplicate Save taps, submits updated payload, and Cancel discards cleanly',
      (tester) async {
        final completer = Completer<void>();
        var saveCalls = 0;
        String? savedName;
        String? savedRoll;
        bool? savedActive;

        await pumpEditScreen(
          tester,
          const Size(1024, 768),
          withPreviousRoute: true,
          updateStudentOverride: ({
            required studentId,
            required name,
            required studentClass,
            required division,
            required medium,
            required studentGroup,
            required rollNo,
            required institution,
            required academicYear,
            isActive,
          }) {
            saveCalls++;
            savedName = name;
            savedRoll = rollNo;
            savedActive = isActive;
            return completer.future;
          },
        );

        await tester.enterText(find.byType(TextFormField).at(0), 'Dev Mehta');
        await tester.enterText(find.byType(TextFormField).at(1), '88');
        await tester.ensureVisible(find.byType(Switch));
        await tester.tap(find.byType(Switch));
        await tester.pump();

        await tester.ensureVisible(find.text('Save Student Data'));
        await tester.tap(find.text('Save Student Data'));
        await tester.pump();
        expect(find.byType(SpinKitThreeBounce), findsOneWidget);

        // Second tap ignored while saving
        await tester.tap(find.byType(SpinKitThreeBounce));
        await tester.pump();
        expect(saveCalls, 1);

        expect(savedName, 'Dev Mehta');
        expect(savedRoll, '88');
        expect(savedActive, isFalse);

        completer.complete();
        await tester.pumpAndSettle();
        expect(find.text('Edit Student'), findsOneWidget);
        expect(find.text('Returned:true'), findsOneWidget);

        // Re-open and test Cancel doesn't save
        await tester.tap(find.text('Edit Student'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(find.text('Edit Student'), findsOneWidget);
        expect(saveCalls, 1);
      },
    );
  });
}
