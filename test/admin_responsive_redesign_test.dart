import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/core/theme/app_theme.dart';
import 'package:mcq_test_app/features/admin/screens/admin_create_teacher_screen.dart';
import 'package:mcq_test_app/features/admin/screens/admin_password_vault_screen.dart';
import 'package:mcq_test_app/features/admin/tabs/admin_analytics_tab.dart';
import 'package:mcq_test_app/features/admin/tabs/admin_students_tab.dart';
import 'package:mcq_test_app/features/admin/tabs/admin_teachers_tab.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_theme.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_arctic_background.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_arctic_header.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_desktop_header.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_desktop_sidebar.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_segmented_tab_bar.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_user_actions_menu.dart';
import 'package:mcq_test_app/features/admin/widgets/password_vault_components.dart';
import 'package:mcq_test_app/features/admin/widgets/student_card.dart';
import 'package:mcq_test_app/features/admin/widgets/student_list_card.dart';
import 'package:mcq_test_app/features/admin/widgets/teacher_card.dart';
import 'package:mcq_test_app/features/admin/widgets/teacher_form_components.dart';
import 'package:mcq_test_app/models/app_user.dart';
import 'package:mcq_test_app/models/teacher_assignment.dart';

void main() {
  const sampleStats = <String, dynamic>{
    'totalStudents': 230,
    'activeTeachers': 11,
    'publishedTests': 47,
    'totalAttempts': 226,
    'averageScore': 36.0,
    'performanceByGroup': [
      {
        'standard': 'Std 12',
        'medium': 'English',
        'fraction': 0.19,
        'attemptsCount': 25,
      },
      {
        'standard': 'Std 12',
        'medium': 'Gujarati',
        'fraction': 0.40,
        'attemptsCount': 142,
      },
      {
        'standard': 'Std 11',
        'medium': 'English',
        'fraction': 0.50,
        'attemptsCount': 7,
      },
      {
        'standard': 'Std 11',
        'medium': 'Gujarati',
        'fraction': 0.35,
        'attemptsCount': 2,
      },
    ],
  };

  final sampleTeachers = <AppUser>[
    AppUser(
      id: 't1',
      role: 'teacher',
      email: 'prof.patel@school.org',
      name: 'Prof. Patel',
      institution: 'Sharda Mandir',
      academicYear: '2026-2027',
      isActive: true,
    ),
  ];

  final sampleStudents = <AppUser>[
    AppUser(
      id: 's1',
      role: 'student',
      email: 'aarav.shah@student.org',
      name: 'Aarav Shah',
      studentClass: '12',
      division: 'A',
      rollNo: '1',
      studentGroup: 'Biology',
      medium: 'Gujarati',
      institution: 'Sharda Mandir',
      academicYear: '2026-2027',
      isActive: true,
    ),
  ];

  Future<void> pumpViewport(
    WidgetTester tester,
    Size size,
    Widget child,
  ) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.adminArcticTheme, home: child),
    );
    await tester.pump(const Duration(milliseconds: 550));
  }

  group('Centralized Arctic Ice Theme & Extension', () {
    test(
      'AdminArcticTheme configures ThemeExtension and Material 3 palette',
      () {
        final theme = AppTheme.adminArcticTheme;
        final tokens = theme.extension<AdminArcticTokens>();

        expect(tokens, isNotNull);
        expect(tokens!.sidebarBackground, AdminArcticPalette.deepArctic);
        expect(tokens.selectedSidebarBackground, AdminArcticPalette.iceBlue);
        expect(tokens.englishProgress, AdminArcticPalette.oceanBlue);
        expect(tokens.gujaratiProgress, AdminArcticPalette.arcticBlue);
        expect(tokens.progressTrack, AdminArcticPalette.frostWhite);
        expect(theme.colorScheme.primary, AdminArcticPalette.oceanBlue);
        expect(theme.colorScheme.secondary, AdminArcticPalette.arcticBlue);
      },
    );
  });

  group('Responsive Admin Shell across Mobile, Tablet, and Desktop viewports', () {
    const viewports = <Size>[
      // Mobile
      Size(320, 640),
      Size(360, 800),
      Size(390, 844),
      Size(412, 915),
      Size(430, 932),
      // Tablet
      Size(600, 960),
      Size(768, 1024),
      Size(820, 1180),
      Size(1024, 768),
      Size(1180, 820),
      // Desktop
      Size(1280, 720),
      Size(1366, 768),
      Size(1440, 900),
      Size(1920, 1080),
      Size(2560, 1440),
    ];

    for (final size in viewports) {
      testWidgets(
        'renders Analytics cleanly with zero overflow at ${size.width.toInt()}x${size.height.toInt()}',
        (tester) async {
          await pumpViewport(
            tester,
            size,
            _TestResponsiveAdminShell(
              stats: sampleStats,
              teachers: sampleTeachers,
              students: sampleStudents,
            ),
          );

          expect(tester.takeException(), isNull);
          expect(find.text('Overview'), findsOneWidget);
          expect(find.text('Performance'), findsOneWidget);
          expect(find.text('User Passwords & Vault'), findsOneWidget);
          expect(find.text('Study Materials & Lectures'), findsOneWidget);
        },
      );
    }

    testWidgets('preserves active tab when resizing from mobile to desktop', (
      tester,
    ) async {
      await pumpViewport(
        tester,
        const Size(390, 844),
        _TestResponsiveAdminShell(
          stats: sampleStats,
          teachers: sampleTeachers,
          students: sampleStudents,
        ),
      );

      // Switch to Teachers tab on mobile
      await tester.tap(find.text('Teachers').first);
      await tester.pumpAndSettle();
      expect(find.text('Prof. Patel'), findsOneWidget);

      // Resize viewport to Desktop 1440x900
      tester.view.physicalSize = const Size(1440, 900);
      await tester.pumpAndSettle();

      // Teachers tab remains active and shows DataTable on desktop
      expect(find.byType(DataTable), findsOneWidget);
      expect(find.text('Prof. Patel'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'switches instantly between Teachers and Students on desktop web with 250 students',
      (tester) async {
        final largeStudents = List<AppUser>.generate(
          250,
          (i) => AppUser(
            id: 's_$i',
            role: 'student',
            email: 'student$i@school.org',
            name: 'Student ${i + 1}',
            studentClass: i.isEven ? '12' : '11',
            division: 'A',
            rollNo: '${i + 1}',
            medium: i.isEven ? 'English' : 'Gujarati',
            institution: 'Sharda Mandir',
            isActive: true,
          ),
        );

        await pumpViewport(
          tester,
          const Size(1440, 900),
          _TestResponsiveAdminShell(
            stats: sampleStats,
            teachers: sampleTeachers,
            students: largeStudents,
          ),
        );

        // Tap Teachers in sidebar — switches in a single frame
        await tester.tap(find.text('Teachers').first);
        await tester.pump();
        expect(find.text('Prof. Patel'), findsOneWidget);

        // Tap Students in sidebar — switches in a single frame with paginated table (10 / page)
        await tester.tap(find.text('Students').first);
        await tester.pump();
        expect(find.byType(DataTable), findsOneWidget);
        expect(find.text('Showing 1–10 of 250 students'), findsOneWidget);

        // Sort by Roll No (Asc) so Student 1..Student 10 appear sequentially on page 1
        await tester.tap(find.byTooltip('Sort students'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Roll No (Asc)'));
        await tester.pumpAndSettle();
        expect(find.text('Student 1'), findsOneWidget);
        expect(find.text('Student 11'), findsNothing);

        // Navigate to page 2 via Next button
        await tester.ensureVisible(find.byTooltip('Next page'));
        await tester.tap(find.byTooltip('Next page'));
        await tester.pump();
        expect(find.text('Showing 11–20 of 250 students'), findsOneWidget);
        expect(find.text('Student 11'), findsOneWidget);

        // Switch rows per page to 25 (supports 10, 25, 50, 100)
        await tester.tap(find.byTooltip('Rows per page'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('25 / page'));
        await tester.pumpAndSettle();
        expect(find.text('Showing 1–25 of 250 students'), findsOneWidget);

        // Switch back to Teachers immediately
        await tester.tap(find.text('Teachers').first);
        await tester.pump();
        expect(find.text('Prof. Patel'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'TeacherCard and Desktop DataTable use 3-dot overflow menu for actions',
      (tester) async {
        var details = 0;
        var edited = 0;
        var reset = 0;
        bool? toggledTo;

        await pumpViewport(
          tester,
          const Size(320, 640),
          Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: TeacherCard(
                  teacher: sampleTeachers.first,
                  onViewDetails: () => details++,
                  onEdit: () => edited++,
                  onResetPassword: () => reset++,
                  onToggleStatus: (v) => toggledTo = v,
                ),
              ),
            ),
          ),
        );

        // Inline action buttons are hidden behind 3-dot menu
        expect(find.text('View Details'), findsNothing);
        expect(find.text('Edit Scope'), findsNothing);
        expect(find.text('Reset Password'), findsNothing);
        expect(find.text('Disable Teacher'), findsNothing);

        await tester.tap(find.byTooltip('Teacher actions'));
        await tester.pumpAndSettle();
        expect(find.text('View Details'), findsOneWidget);
        expect(find.text('Edit Scope'), findsOneWidget);
        expect(find.text('Reset Password'), findsOneWidget);
        expect(find.text('Disable Teacher'), findsOneWidget);

        await tester.tap(find.text('View Details'));
        await tester.pumpAndSettle();
        expect(details, 1);

        await tester.tap(find.byTooltip('Teacher actions'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Edit Scope'));
        await tester.pumpAndSettle();
        expect(edited, 1);

        await tester.tap(find.byTooltip('Teacher actions'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Reset Password'));
        await tester.pumpAndSettle();
        expect(reset, 1);

        await tester.tap(find.byTooltip('Teacher actions'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Disable Teacher'));
        await tester.pumpAndSettle();
        expect(toggledTo, isFalse);

        // Desktop web DataTable also shows AdminUserActionsMenu
        await pumpViewport(
          tester,
          const Size(1440, 900),
          Scaffold(
            body: AdminTeachersTab(
              teachers: sampleTeachers,
              isLoading: false,
              onRefresh: () async {},
            ),
          ),
        );

        expect(find.byType(AdminUserActionsMenu), findsOneWidget);
        await tester.tap(find.byTooltip('Teacher actions'));
        await tester.pumpAndSettle();
        expect(find.text('View Details'), findsOneWidget);
        expect(find.text('Edit Scope'), findsOneWidget);
        expect(find.text('Reset Password'), findsOneWidget);
        expect(find.text('Disable Teacher'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'StudentListCard and Desktop DataTable use 3-dot overflow menu and match layout',
      (tester) async {
        var detailsTapped = 0;
        var edited = 0;
        var reset = 0;
        bool? toggledTo;

        final tempPassStudent = AppUser(
          id: 's_temp',
          role: 'student',
          email: 'kirtandave12@gmail.com',
          name: 'Kirtan Dave',
          studentClass: '12',
          division: 'A',
          rollNo: '16',
          mustChangePassword: true,
          isActive: true,
        );

        await pumpViewport(
          tester,
          const Size(360, 800),
          Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: StudentListCard(
                  student: tempPassStudent,
                  onViewDetails: () => detailsTapped++,
                  onEdit: () => edited++,
                  onResetPassword: () => reset++,
                  onToggleStatus: (v) => toggledTo = v,
                ),
              ),
            ),
          ),
        );

        expect(find.text('Kirtan Dave'), findsOneWidget);
        expect(find.text('Roll #16'), findsOneWidget);
        expect(find.text('Temp Pass'), findsOneWidget);
        expect(find.text('kirtandave12@gmail.com'), findsOneWidget);
        expect(find.text('Active'), findsOneWidget);

        // Inline action buttons are hidden behind 3-dot menu
        expect(find.text('View Details'), findsNothing);
        expect(find.text('Edit Student'), findsNothing);
        expect(find.text('Reset Password'), findsNothing);
        expect(find.text('Disable Student'), findsNothing);

        await tester.tap(find.byTooltip('Student actions'));
        await tester.pumpAndSettle();
        expect(detailsTapped, 0);
        expect(find.text('View Details'), findsOneWidget);
        expect(find.text('Edit Student'), findsOneWidget);
        expect(find.text('Reset Password'), findsOneWidget);
        expect(find.text('Disable Student'), findsOneWidget);

        await tester.tap(find.text('View Details'));
        await tester.pumpAndSettle();
        expect(detailsTapped, 1);

        await tester.tap(find.byTooltip('Student actions'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Edit Student'));
        await tester.pumpAndSettle();
        expect(edited, 1);

        await tester.tap(find.byTooltip('Student actions'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Reset Password'));
        await tester.pumpAndSettle();
        expect(reset, 1);

        await tester.tap(find.byTooltip('Student actions'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Disable Student'));
        await tester.pumpAndSettle();
        expect(toggledTo, isFalse);

        // Disabled student without Temp Pass renders Disabled + Enable Student
        final disabledStudent = AppUser(
          id: 's_dis',
          role: 'student',
          email: 'disabled.student@school.org',
          name: 'Disabled Student',
          rollNo: '99',
          mustChangePassword: false,
          isActive: false,
        );
        await pumpViewport(
          tester,
          const Size(320, 640),
          Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: StudentCard(
                  student: disabledStudent,
                  onToggleStatus: (_) {},
                ),
              ),
            ),
          ),
        );
        expect(find.text('Temp Pass'), findsNothing);
        expect(find.text('Disabled'), findsOneWidget);
        await tester.tap(find.byTooltip('Student actions'));
        await tester.pumpAndSettle();
        expect(find.text('Enable Student'), findsOneWidget);

        // Tablet 2-column grid uses StudentListCard
        await pumpViewport(
          tester,
          const Size(768, 1024),
          Scaffold(
            body: AdminStudentsTab(
              students: sampleStudents,
              isLoading: false,
              onRefresh: () async {},
            ),
          ),
        );
        expect(find.byType(StudentListCard), findsOneWidget);

        // Desktop web DataTable maintains responsive table + AdminUserActionsMenu
        await pumpViewport(
          tester,
          const Size(1440, 900),
          Scaffold(
            body: AdminStudentsTab(
              students: sampleStudents,
              isLoading: false,
              onRefresh: () async {},
            ),
          ),
        );

        expect(find.byType(DataTable), findsOneWidget);
        expect(find.byType(AdminUserActionsMenu), findsOneWidget);
        await tester.tap(find.byTooltip('Student actions'));
        await tester.pumpAndSettle();
        expect(find.text('View Details'), findsOneWidget);
        expect(find.text('Edit Student'), findsOneWidget);
        expect(find.text('Reset Password'), findsOneWidget);
        expect(find.text('Disable Student'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    const directoryViewports = <Size>[
      Size(360, 800),
      Size(768, 1024),
      Size(1024, 768),
      Size(1366, 768),
      Size(1440, 900),
      Size(1920, 1080),
    ];

    for (final size in directoryViewports) {
      testWidgets(
        'Students directory renders cleanly without overflow at ${size.width.toInt()}x${size.height.toInt()}',
        (tester) async {
          await pumpViewport(
            tester,
            size,
            Scaffold(
              body: AdminStudentsTab(
                students: sampleStudents,
                isLoading: false,
                onRefresh: () async {},
              ),
            ),
          );

          expect(tester.takeException(), isNull);
          if (size.width >= 920) {
            expect(find.byType(DataTable), findsOneWidget);
            expect(find.text('Total Students'), findsOneWidget);
            expect(find.text('Active Students'), findsOneWidget);
            expect(find.text('Disabled Students'), findsOneWidget);
          } else {
            expect(find.byType(StudentListCard), findsOneWidget);
          }
        },
      );
    }

    testWidgets(
      'TeacherListCard eliminates unwanted vertical roll-number space below name',
      (tester) async {
        final teacherWithInst = AppUser(
          id: 't_inst',
          role: 'teacher',
          email: 'test@teacher.com',
          name: 'teacher',
          institution: 'Sharda Mandir',
          isActive: true,
        );
        final teacherNoBadges = AppUser(
          id: 't_plain',
          role: 'teacher',
          email: 'plain@teacher.com',
          name: 'Plain Teacher',
          isActive: true,
        );

        await pumpViewport(
          tester,
          const Size(390, 844),
          Scaffold(
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                TeacherListCard(
                  teacher: teacherWithInst,
                  onViewDetails: () {},
                  onEdit: () {},
                  onResetPassword: () {},
                  onToggleStatus: (_) {},
                ),
                const SizedBox(height: 12),
                TeacherListCard(
                  teacher: teacherNoBadges,
                  onViewDetails: () {},
                  onEdit: () {},
                  onResetPassword: () {},
                  onToggleStatus: (_) {},
                ),
              ],
            ),
          ),
        );

        final nameRect = tester.getRect(find.text('teacher'));
        final instRect = tester.getRect(find.text('Sharda Mandir'));
        expect(instRect.top - nameRect.bottom, lessThan(14.0));

        final plainNameRect = tester.getRect(find.text('Plain Teacher'));
        final plainEmailRect = tester.getRect(find.text('plain@teacher.com'));
        expect(plainEmailRect.top - plainNameRect.bottom, lessThan(14.0));
        expect(tester.takeException(), isNull);
      },
    );

    final matrixTeachers = <AppUser>[
      AppUser(
        id: 't1',
        role: 'teacher',
        email: 'patel@school.edu',
        name: 'Prof. Patel',
        institution: 'Sharda Mandir',
        academicYear: '2026-2027',
        mustChangePassword: true,
        isActive: true,
      ),
      AppUser(
        id: 't2',
        role: 'teacher',
        email: 'mehta@academy.edu',
        name: 'Ananya Mehta',
        institution: 'Tuition ACC',
        academicYear: '2025-2026',
        isActive: false,
      ),
    ];

    final matrixAssignments = <String, List<TeacherAssignment>>{
      't1': [
        TeacherAssignment(
          id: 'a1',
          teacherId: 't1',
          institution: 'Sharda Mandir',
          academicYear: '2026-2027',
          standard: '12',
          division: 'A',
          medium: 'English',
          subject: 'Physics',
        ),
      ],
      't2': [
        TeacherAssignment(
          id: 'a2',
          teacherId: 't2',
          institution: 'Tuition ACC',
          academicYear: '2025-2026',
          standard: '11',
          division: 'B',
          medium: 'Gujarati',
          subject: 'Biology',
        ),
      ],
    };

    for (final size in viewports) {
      testWidgets(
        'AdminTeachersTab matches Students layout cleanly at ${size.width.toInt()}x${size.height.toInt()}',
        (tester) async {
          await pumpViewport(
            tester,
            size,
            Scaffold(
              body: AdminTeachersTab(
                teachers: matrixTeachers,
                initialAssignments: matrixAssignments,
                isLoading: false,
                onRefresh: () async {},
              ),
            ),
          );

          expect(find.text('Total Teachers'), findsOneWidget);
          expect(find.text('Active Teachers'), findsOneWidget);
          expect(find.text('Disabled Teachers'), findsOneWidget);

          if (size.width >= 900) {
            expect(find.byType(DataTable), findsOneWidget);
            expect(find.text('Showing 1–2 of 2 teachers'), findsOneWidget);
            if (size.width >= 1180) {
              expect(find.text('Scope'), findsOneWidget);
            } else {
              expect(find.text('Scope'), findsNothing);
            }
          } else {
            expect(find.byType(TeacherListCard), findsNWidgets(2));
            expect(find.text('Filters'), findsOneWidget);
          }
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets(
      'AdminTeachersTab mobile Filters sheet applies and resets filters',
      (tester) async {
        await pumpViewport(
          tester,
          const Size(360, 800),
          Scaffold(
            body: AdminTeachersTab(
              teachers: matrixTeachers,
              initialAssignments: matrixAssignments,
              isLoading: false,
              onRefresh: () async {},
            ),
          ),
        );

        await tester.tap(find.text('Filters'));
        await tester.pumpAndSettle();
        expect(find.text('Reset Filters'), findsOneWidget);
        expect(find.text('Apply Filters'), findsOneWidget);
        expect(find.text('Physics'), findsOneWidget);

        await tester.tap(find.text('Physics'));
        await tester.pump();
        await tester.tap(find.text('Apply Filters'));
        await tester.pumpAndSettle();

        expect(find.text('1 of 2 teachers'), findsOneWidget);
        expect(find.text('Prof. Patel'), findsOneWidget);
        expect(find.text('Ananya Mehta'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'AdminArcticHeader shows 4 quick actions cleanly without overflow on narrow phones',
      (tester) async {
        for (final size in const [
          Size(320, 640),
          Size(360, 800),
          Size(390, 844),
        ]) {
          final vsync = const TestVSync();
          final controller = AnimationController(
            vsync: vsync,
            duration: const Duration(milliseconds: 800),
          );
          addTearDown(controller.dispose);

          await pumpViewport(
            tester,
            size,
            Scaffold(
              body: Column(
                children: [
                  AdminArcticHeader(
                    isLoading: false,
                    spinController: controller,
                    onRefresh: () {},
                    onSignOut: () {},
                    onAddTeacher: () {},
                    onOpenPasswordVault: () {},
                    onOpenGeminiKeys: () {},
                    onOpenInstitutions: () {},
                  ),
                ],
              ),
            ),
          );

          expect(find.text('Add Teacher'), findsOneWidget);
          expect(find.text('Password Vault'), findsOneWidget);
          expect(find.text('Gemini Keys'), findsOneWidget);
          expect(find.text('Institutes'), findsOneWidget);

          final addY = tester.getCenter(find.text('Add Teacher')).dy;
          final vaultY = tester.getCenter(find.text('Password Vault')).dy;
          final geminiY = tester.getCenter(find.text('Gemini Keys')).dy;
          final instY = tester.getCenter(find.text('Institutes')).dy;
          expect((addY - vaultY).abs(), lessThan(2.0));
          expect((addY - geminiY).abs(), lessThan(2.0));
          expect((addY - instY).abs(), lessThan(2.0));
          expect(
            tester.getRect(find.text('Gemini Keys')).right,
            lessThanOrEqualTo(size.width),
          );
          expect(
            tester.getRect(find.text('Institutes')).left,
            greaterThanOrEqualTo(size.width - 16),
          );

          await tester.drag(find.text('Password Vault'), const Offset(-160, 0));
          await tester.pumpAndSettle();
          expect(
            tester.getRect(find.text('Institutes')).right,
            lessThanOrEqualTo(size.width),
          );
          expect(find.byType(FloatingActionButton), findsNothing);
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets(
      'Teachers section shows Add Teacher FAB on mobile and CTA in empty state',
      (tester) async {
        await pumpViewport(
          tester,
          const Size(390, 844),
          _TestResponsiveAdminShell(
            stats: sampleStats,
            teachers: sampleTeachers,
            students: sampleStudents,
          ),
        );

        expect(find.byType(FloatingActionButton), findsNothing);

        await tester.tap(find.text('Teachers').first);
        await tester.pumpAndSettle();

        expect(find.byType(FloatingActionButton), findsOneWidget);
        expect(tester.takeException(), isNull);

        await pumpViewport(
          tester,
          const Size(390, 844),
          Scaffold(
            body: AdminTeachersTab(
              teachers: const [],
              isLoading: false,
              onRefresh: () async {},
              onAddTeacher: () {},
            ),
          ),
        );

        expect(find.text('Add Teacher'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    const addTeacherViewports = <Size>[
      Size(320, 640),
      Size(360, 800),
      Size(390, 844),
      Size(768, 1024),
      Size(1024, 768),
      Size(1366, 768),
      Size(1920, 1080),
    ];

    for (final size in addTeacherViewports) {
      testWidgets(
        'AdminCreateTeacherScreen renders cleanly with zero overflow at ${size.width.toInt()}x${size.height.toInt()}',
        (tester) async {
          await pumpViewport(tester, size, const AdminCreateTeacherScreen());

          expect(find.text('Add Teacher & Scope'), findsOneWidget);
          expect(
            find.text('Create teacher account and assign permissions'),
            findsOneWidget,
          );
          expect(find.text('Teacher Account Details'), findsOneWidget);
          expect(find.text('Assign Teaching Scopes'), findsOneWidget);
          expect(
            find.text('Must be a unique email address not already registered.'),
            findsOneWidget,
          );
          expect(
            find.text('Create Teacher & Assign Permissions'),
            findsOneWidget,
          );

          final isMobile = size.width < 600;
          if (isMobile) {
            expect(find.text('Cancel'), findsNothing);
          } else {
            expect(find.text('Cancel'), findsOneWidget);
          }

          if (size.width >= 900) {
            final accountRect = tester.getRect(
              find.byType(TeacherAccountDetailsCard),
            );
            final scopeRect = tester.getRect(find.byType(TeachingScopeCard));
            expect(accountRect.right, lessThanOrEqualTo(scopeRect.left));
          }

          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets(
      'AdminCreateTeacherScreen supports password controls, dynamic divisions, validation, and resize state',
      (tester) async {
        await pumpViewport(
          tester,
          const Size(390, 844),
          const AdminCreateTeacherScreen(),
        );

        // Password toggle, copy, and regenerate
        final pwFieldFinder = find.byType(TextFormField).at(2);
        final initialPw = tester
            .widget<TextFormField>(pwFieldFinder)
            .controller!
            .text;
        expect(initialPw.length, 8);
        expect(
          tester
              .widget<TextField>(
                find.descendant(
                  of: pwFieldFinder,
                  matching: find.byType(TextField),
                ),
              )
              .obscureText,
          isFalse,
        );

        await tester.tap(find.byTooltip('Hide password'));
        await tester.pump();
        expect(
          tester
              .widget<TextField>(
                find.descendant(
                  of: pwFieldFinder,
                  matching: find.byType(TextField),
                ),
              )
              .obscureText,
          isTrue,
        );

        await tester.tap(find.byTooltip('Copy password'));
        await tester.pump();
        expect(find.text('Password copied to clipboard'), findsOneWidget);

        await tester.tap(find.byTooltip('Regenerate password'));
        await tester.pump();
        final regeneratedPw = tester
            .widget<TextFormField>(pwFieldFinder)
            .controller!
            .text;
        expect(regeneratedPw.length, 8);

        // Dynamic institution -> division mapping
        expect(
          find.text('Please select an institution above to choose divisions'),
          findsOneWidget,
        );
        await tester.ensureVisible(find.text('Sharda Mandir'));
        await tester.tap(find.text('Sharda Mandir'));
        await tester.pumpAndSettle();
        expect(
          find.text('Please select an institution above to choose divisions'),
          findsNothing,
        );
        expect(find.text('Div A'), findsWidgets);
        expect(find.text('Div B'), findsWidgets);
        expect(find.text('Div C'), findsWidgets);

        await tester.ensureVisible(find.text('Tuition ACC'));
        await tester.tap(find.text('Tuition ACC'));
        await tester.pumpAndSettle();
        expect(find.text('Div A'), findsNothing);
        expect(find.text('ACC'), findsWidgets);
        await tester.tap(find.text('ACC').first);
        await tester.pump();

        // Enter account values and test resize preservation
        await tester.ensureVisible(find.byType(TextFormField).first);
        await tester.enterText(find.byType(TextFormField).first, 'Dr. Meera');
        await tester.enterText(
          find.byType(TextFormField).at(1),
          'invalid-email',
        );

        // Validation catches invalid email cleanly
        await tester.tap(find.text('Create Teacher & Assign Permissions'));
        await tester.pumpAndSettle();
        expect(
          find.text(
            'Please enter a valid email address (e.g. teacher@school.org).',
          ),
          findsOneWidget,
        );

        // Fix email, then resize Mobile -> Desktop Web and confirm state persists
        await tester.enterText(
          find.byType(TextFormField).at(1),
          'meera@school.org',
        );
        await tester.pump();

        tester.view.physicalSize = const Size(1366, 768);
        await tester.pumpAndSettle();

        expect(
          tester
              .widget<TextFormField>(find.byType(TextFormField).first)
              .controller!
              .text,
          'Dr. Meera',
        );
        expect(
          tester
              .widget<TextFormField>(find.byType(TextFormField).at(1))
              .controller!
              .text,
          'meera@school.org',
        );
        expect(find.text('ACC'), findsWidgets);
        expect(find.text('Div A'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    final vaultUsers = <AppUser>[
      AppUser(
        id: 'v_s1',
        role: 'student',
        email: 'aarav.shah@student.org',
        name: 'Aarav Shah',
        rollNo: '14',
        temporaryPassword: 'Tmp8xKp2',
        mustChangePassword: true,
        isActive: true,
      ),
      AppUser(
        id: 'v_t1',
        role: 'teacher',
        email: 'patel@school.edu',
        name: 'Prof. Patel',
        mustChangePassword: false,
        isActive: true,
      ),
      AppUser(
        id: 'v_a1',
        role: 'admin',
        email: 'admin@mcqpro.org',
        name: 'Root Admin',
        mustChangePassword: false,
        isActive: true,
      ),
    ];

    const vaultViewports = <Size>[
      Size(320, 640),
      Size(360, 800),
      Size(390, 844),
      Size(768, 1024),
      Size(1024, 768),
      Size(1366, 768),
      Size(1440, 900),
      Size(1920, 1080),
    ];

    for (final size in vaultViewports) {
      testWidgets(
        'AdminPasswordVaultScreen renders cleanly without leaking passwords at ${size.width.toInt()}x${size.height.toInt()}',
        (tester) async {
          await pumpViewport(
            tester,
            size,
            AdminPasswordVaultScreen(initialUsers: vaultUsers),
          );

          expect(find.text('User Passwords & Vault'), findsOneWidget);
          expect(find.text('Admin Password Vault'), findsOneWidget);
          expect(find.text('Total Users'), findsOneWidget);
          expect(find.text('Students'), findsOneWidget);
          expect(find.text('Teachers'), findsOneWidget);
          expect(find.text('Admins'), findsOneWidget);

          // Never expose stored plaintext password directly in lists or table rows
          expect(find.text('Tmp8xKp2'), findsNothing);

          if (size.width >= 600) {
            expect(find.byType(AdminDesktopSidebar), findsOneWidget);
            expect(find.text('Password Vault'), findsWidgets);
          } else {
            expect(find.byType(ArcticWaveHeader), findsOneWidget);
            expect(find.text('Admins (1)'), findsOneWidget);
          }

          if (size.width >= 900) {
            expect(find.byType(DataTable), findsOneWidget);
            expect(find.text('Showing 1–3 of 3 users'), findsOneWidget);
          } else {
            expect(find.byType(PasswordVaultUserCard), findsNWidgets(3));
          }

          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets(
      'AdminPasswordVaultScreen filters, searches safely, masks credentials, and preserves state on resize',
      (tester) async {
        await pumpViewport(
          tester,
          const Size(360, 800),
          AdminPasswordVaultScreen(initialUsers: vaultUsers),
        );

        // Searching by plaintext temp password must NOT match or leak credentials
        await tester.enterText(find.byType(TextField).first, 'Tmp8xKp2');
        await tester.pump();
        expect(find.text('No matching accounts found'), findsOneWidget);
        await tester.enterText(find.byType(TextField).first, '');
        await tester.pump();

        // Admins filter is accessible on Mobile
        await tester.tap(find.text('Admins (1)'));
        await tester.pump();
        expect(find.text('Root Admin'), findsOneWidget);
        expect(find.text('Aarav Shah'), findsNothing);

        // Resize Mobile -> Desktop Web preserves active Admin filter & user list
        tester.view.physicalSize = const Size(1366, 768);
        await tester.pumpAndSettle();
        expect(find.byType(DataTable), findsOneWidget);
        expect(find.text('Root Admin'), findsOneWidget);
        expect(find.text('Aarav Shah'), findsNothing);

        // Reset filters and open masked Temp Credential dialog
        await tester.tap(find.text('Reset Filters'));
        await tester.pumpAndSettle();
        expect(find.text('Aarav Shah'), findsOneWidget);

        await tester.tap(find.byTooltip('Password actions'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('View Temp Credentials'));
        await tester.pumpAndSettle();
        expect(find.text('••••••••••••'), findsOneWidget);
        expect(find.text('Tmp8xKp2'), findsNothing);
        await tester.tap(find.byTooltip('Show password'));
        await tester.pump();
        expect(find.text('Tmp8xKp2'), findsOneWidget);
        await tester.tap(find.text('Close'));
        await tester.pumpAndSettle();

        // Desktop Reset Password dialog
        await tester.tap(find.text('Change Password').first);
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsOneWidget);
        expect(find.byTooltip('Generate Password'), findsOneWidget);
        expect(find.text('Cancel'), findsOneWidget);
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
      },
    );
  });
}

class _TestResponsiveAdminShell extends StatefulWidget {
  const _TestResponsiveAdminShell({
    required this.stats,
    required this.teachers,
    required this.students,
  });

  final Map<String, dynamic> stats;
  final List<AppUser> teachers;
  final List<AppUser> students;

  @override
  State<_TestResponsiveAdminShell> createState() =>
      _TestResponsiveAdminShellState();
}

class _TestResponsiveAdminShellState extends State<_TestResponsiveAdminShell>
    with TickerProviderStateMixin {
  late TabController _tabController;
  late AnimationController _spinController;
  final GlobalKey _tabViewKey = GlobalKey();
  final ValueNotifier<int> _selectedTabNotifier = ValueNotifier<int>(0);
  bool _isMobile = true;
  bool? _userCollapsed;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(_onTabChanged);
    _spinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
  }

  void _onTabChanged() {
    if (_selectedTabNotifier.value != _tabController.index) {
      _selectedTabNotifier.value = _tabController.index;
    }
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    _selectedTabNotifier.dispose();
    _spinController.dispose();
    super.dispose();
  }

  void _selectTab(int i) {
    if (_tabController.index == i) return;
    if (_isMobile) {
      _tabController.animateTo(i);
    } else {
      _tabController.index = i;
    }
  }

  List<Widget> _buildChildren() => [
    AdminAnalyticsTab(
      key: const PageStorageKey('t_analytics'),
      stats: widget.stats,
      onRefresh: () async {},
      onSelectTab: _selectTab,
    ),
    AdminTeachersTab(
      key: const PageStorageKey('t_teachers'),
      teachers: widget.teachers,
      isLoading: false,
      onRefresh: () async {},
      onAddTeacher: () {},
    ),
    AdminStudentsTab(
      key: const PageStorageKey('t_students'),
      students: widget.students,
      isLoading: false,
      onRefresh: () async {},
    ),
  ];

  Widget _buildTabBarView() {
    return TabBarView(
      key: _tabViewKey,
      controller: _tabController,
      physics: const BouncingScrollPhysics(),
      children: _buildChildren(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final isMobile = AdminBreakpoints.isMobile(width);
        _isMobile = isMobile;
        final isDesktop = AdminBreakpoints.isDesktop(width);
        final collapsed = _userCollapsed ?? !isDesktop;

        return Scaffold(
          backgroundColor: AdminArcticPalette.pageBackgroundTop,
          body: isMobile
              ? Column(
                  children: [
                    AdminArcticHeader(
                      isLoading: false,
                      spinController: _spinController,
                      onRefresh: () {},
                      onSignOut: () {},
                      onAddTeacher: () {},
                      onOpenPasswordVault: () {},
                      onOpenGeminiKeys: () {},
                    ),
                    Expanded(
                      child: AdminArcticBackground(
                        child: Column(
                          children: [
                            AdminSegmentedTabBar(controller: _tabController),
                            Expanded(child: _buildTabBarView()),
                          ],
                        ),
                      ),
                    ),
                  ],
                )
              : Row(
                  children: [
                    ValueListenableBuilder<int>(
                      valueListenable: _selectedTabNotifier,
                      builder: (context, selectedIndex, _) =>
                          AdminDesktopSidebar(
                            selectedTabIndex: selectedIndex,
                            collapsed: collapsed,
                            onSelectTab: _selectTab,
                            onOpenPasswordVault: () {},
                            onOpenMaterials: () {},
                            onOpenGeminiKeys: () {},
                          ),
                    ),
                    Expanded(
                      child: AdminArcticBackground(
                        constrainContent: false,
                        showHeaderWaves: true,
                        child: Column(
                          children: [
                            AdminDesktopHeader(
                              isSidebarCollapsed: collapsed,
                              isLoading: false,
                              spinController: _spinController,
                              onToggleSidebar: () {
                                setState(() => _userCollapsed = !collapsed);
                              },
                              onAddTeacher: () {},
                              onRefresh: () {},
                              onSignOut: () {},
                            ),
                            Expanded(
                              child: Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth:
                                        AdminBreakpoints.desktopContentMax,
                                  ),
                                  child: ValueListenableBuilder<int>(
                                    valueListenable: _selectedTabNotifier,
                                    builder: (context, selectedIndex, _) =>
                                        IndexedStack(
                                          index: selectedIndex,
                                          children: _buildChildren(),
                                        ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
          floatingActionButton: isMobile
              ? ValueListenableBuilder<int>(
                  valueListenable: _selectedTabNotifier,
                  builder: (context, selectedIndex, _) => selectedIndex == 1
                      ? FloatingActionButton.extended(
                          key: const ValueKey('test-fab-add-teacher'),
                          onPressed: () {},
                          icon: const Icon(AppIcons.personAdd),
                          label: const Text('Add Teacher'),
                          backgroundColor: AdminArcticPalette.oceanBlue,
                          foregroundColor: Colors.white,
                        )
                      : const SizedBox.shrink(),
                )
              : null,
        );
      },
    );
  }
}
