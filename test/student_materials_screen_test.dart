import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mcq_test_app/features/student/screens/student_materials_screen.dart';
import 'package:mcq_test_app/features/student/widgets/student_dashboard_components.dart';
import 'package:mcq_test_app/features/student/widgets/student_materials_components.dart';
import 'package:mcq_test_app/models/study_material.dart';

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

  List<StudyMaterial> sampleMaterials() {
    return [
      StudyMaterial(
        id: 'm-1',
        teacherId: 't-1',
        teacherName: 'Priyank Shah',
        title: 'Gravitation - Full Chapter Revision Notes and Solved Examples',
        description: 'Key derivations and practice worksheet.',
        materialType: 'youtube',
        url: 'https://www.youtube.com/watch?v=gravitation123',
        subject: 'Physics',
        standard: '12',
        division: 'ACC',
        medium: 'English',
        studentGroup: 'Biology',
        institution: 'Tuition ACC',
      ),
      StudyMaterial(
        id: 'm-2',
        teacherId: 't-2',
        teacherName: 'Dr. Kiranbhai Venkataramanaswamy Deshmukh',
        title: 'રસાયણશાસ્ત્ર: રાસાયણિક બંધન અને આણ્વીય રચના નોટ્સ',
        description: 'Drive folder with lecture slides.',
        materialType: 'drive',
        url: 'https://drive.google.com/file/d/bond123',
        subject: 'Chemistry',
        standard: '12',
        division: 'ACC',
        medium: 'English',
        studentGroup: 'Biology',
        institution: 'Tuition ACC',
      ),
      StudyMaterial(
        id: 'm-3',
        teacherId: 't-1',
        teacherName: 'Priyank Shah',
        title: 'Cell: Structure and Function - Reference Portal Link',
        materialType: 'link',
        url: 'https://ncert.nic.in/textbook.php',
        subject: 'Biology',
        standard: '12',
        division: 'ACC',
        medium: 'English',
        studentGroup: 'Biology',
        institution: 'Tuition ACC',
      ),
    ];
  }

  Future<void> pumpMaterials(
    WidgetTester tester,
    Size size, {
    String studentGroup = 'Biology',
    Future<List<StudyMaterial>> Function()? loadMaterialsOverride,
    Future<bool> Function(Uri uri)? openUrlOverride,
    bool disableAnimations = false,
  }) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(
          size: size,
          disableAnimations: disableAnimations,
        ),
        child: MaterialApp(
          home: StudentMaterialsScreen(
            standard: '12',
            medium: 'English',
            division: 'ACC',
            studentGroup: studentGroup,
            studentName: 'Aatreya Pandya',
            studentInitial: 'A',
            institution: 'Tuition ACC',
            loadMaterialsOverride:
                loadMaterialsOverride ?? () async => sampleMaterials(),
            openUrlOverride: openUrlOverride,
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
          await pumpMaterials(tester, size);

          expect(tester.takeException(), isNull);
          expect(find.byType(StudentMaterialsHeader), findsOneWidget);
          expect(find.byType(MaterialsSearchField), findsOneWidget);
          expect(find.byType(MaterialTypeFilters), findsOneWidget);
          expect(find.byType(SubjectFilters), findsOneWidget);
          expect(find.byType(MaterialsResponsiveGrid), findsOneWidget);
          expect(find.byType(StudentMaterialCard), findsNWidgets(3));
          expect(find.text('Study Materials & Links'), findsWidgets);

          if (size.width >= 600) {
            expect(find.byType(StudentDashboardHeader), findsOneWidget);
            expect(find.byType(StudentDesktopSidebar), findsOneWidget);
            expect(find.byType(StudentBottomNavigation), findsNothing);
            expect(
              find.text(
                'Access notes, videos and learning resources shared by your teachers.',
              ),
              findsOneWidget,
            );
          } else {
            expect(find.byType(StudentDashboardHeader), findsNothing);
            expect(find.byType(StudentDesktopSidebar), findsNothing);
            expect(find.byType(StudentBottomNavigation), findsOneWidget);
            expect(
              find.text(
                'Access notes, videos and learning resources shared by your teachers.',
              ),
              findsNothing,
            );
          }
        },
      );
    }
  });

  group('Filtering, Search, Opening, Empty, and Error States', () {
    testWidgets('filters by material type, subject, and search query', (
      tester,
    ) async {
      await pumpMaterials(tester, const Size(1440, 900));

      // Student group 'Biology' excludes Mathematics chip
      expect(find.text('Biology'), findsWidgets);
      expect(find.text('Math'), findsNothing);

      // Type filter: YouTube Videos
      await tester.tap(find.text('YouTube Videos'));
      await tester.pumpAndSettle();
      expect(find.byType(StudentMaterialCard), findsOneWidget);
      expect(find.textContaining('Gravitation'), findsOneWidget);

      // Reset to All Links, then filter by Chemistry
      await tester.tap(find.text('All Links'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Chemistry').first);
      await tester.pumpAndSettle();
      expect(find.byType(StudentMaterialCard), findsOneWidget);
      expect(find.textContaining('રાસાયણિક બંધન'), findsOneWidget);

      // Reset to All Subjects and search by teacher name
      await tester.tap(find.text('All Subjects'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Kiranbhai');
      await tester.pumpAndSettle();
      expect(find.byType(StudentMaterialCard), findsOneWidget);

      // Search with zero matches displays filtered empty state + Clear Filters
      await tester.enterText(find.byType(TextField), 'nonexistent-topic');
      await tester.pumpAndSettle();
      expect(find.text('No matching materials'), findsOneWidget);
      await tester.tap(find.text('Clear Filters'));
      await tester.pumpAndSettle();
      expect(find.byType(StudentMaterialCard), findsNWidgets(3));
    });

    testWidgets('tapping material card opens formatted URL', (tester) async {
      Uri? launched;
      await pumpMaterials(
        tester,
        const Size(390, 844),
        openUrlOverride: (uri) async {
          launched = uri;
          return true;
        },
      );

      await tester.tap(find.textContaining('Gravitation').first);
      await tester.pumpAndSettle();
      expect(
        launched?.toString(),
        equals('https://www.youtube.com/watch?v=gravitation123'),
      );
    });

    testWidgets('displays authorized empty state and error retry state', (
      tester,
    ) async {
      await pumpMaterials(
        tester,
        const Size(1280, 800),
        loadMaterialsOverride: () async => const [],
      );
      expect(find.text('No study materials yet'), findsOneWidget);
      expect(find.text('Refresh'), findsOneWidget);

      final completer = Completer<List<StudyMaterial>>();
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(size: Size(390, 844)),
          child: MaterialApp(
            home: StudentMaterialsScreen(
              standard: '12',
              medium: 'English',
              division: 'ACC',
              studentGroup: 'Biology',
              loadMaterialsOverride: () => completer.future,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 260));
      expect(find.byType(MaterialsLoadingSkeleton), findsOneWidget);

      completer.completeError(Exception('Network offline'));
      await tester.pumpAndSettle();
      expect(find.text('Unable to Load Study Materials'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
    });
  });
}
