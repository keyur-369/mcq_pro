import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mcq_test_app/features/admin/screens/admin_materials_screen.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_theme.dart';
import 'package:mcq_test_app/features/admin/widgets/study_material_card.dart';
import 'package:mcq_test_app/models/study_material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _surfaces = [
  Size(320, 640),
  Size(360, 800),
  Size(390, 844),
  Size(768, 1024),
  Size(1024, 768),
  Size(1366, 768),
  Size(1440, 900),
  Size(1920, 1080),
];
const _capture = bool.fromEnvironment('CAPTURE_STUDY_MATERIALS');
const _captureKey = ValueKey('capture-materials');
const _teacher = 'Dr. Priya Shah';
const _longTitle =
    'Electromagnetic induction and alternating current — revision problems and worked examples';
const _longTeacher = 'Professor Ananya Subramanian Ramanathan';
const _notes =
    'Practice problems for the final revision session. '
    'Work through each example before checking the model answers. '
    'Bring your remaining questions to the next lesson.';

StudyMaterial _record(int index) {
  final (type, url) = switch (index % 3) {
    0 => ('youtube', 'https://youtu.be/sample'),
    1 => ('link', 'https://docs.google.com/document/d/sample'),
    _ => ('link', 'resources.example.com/worksheet'),
  };
  return StudyMaterial(
    id: 'material-$index',
    teacherId: 'teacher-${index % 2}',
    teacherName: index.isEven ? _teacher : _longTeacher,
    title: switch (index) {
      10 => _longTitle,
      11 => 'Chemical bonding · practice worksheet',
      12 => 'Cell structure and function · video lesson',
      _ => 'Resource ${index.toString().padLeft(2, '0')}',
    },
    description: index == 10 ? _notes : 'Chapter notes and practice questions.',
    materialType: type,
    url: url,
    subject: index.isEven ? 'Physics' : 'Chemistry',
    standard: index.isEven ? '12' : '11',
    division: index.isEven ? 'A' : 'ACC',
    medium: index.isEven ? 'English' : 'Gujarati',
    studentGroup: index.isEven ? 'Biology' : 'Mathematics',
    institution: index.isEven ? 'Sharda Mandir' : 'Tuition ACC',
    assignedStudentIds: index == 10 ? ['one', 'two'] : null,
    createdAt: DateTime.utc(2026, 10, index + 1),
  );
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  late List<Map<String, dynamic>> records;
  late List<http.Request> requests;
  late List<String> openedLinks;
  Completer<void>? holdFetch;
  var failFetch = false;

  setUpAll(() async {
    // Provide deterministic fonts without requesting Google Fonts over the network.
    final font = ByteData.sublistView(
      File('asset/NotoSansGujarati.ttf').readAsBytesSync(),
    );
    final manifest = const StandardMessageCodec().encodeMessage({
      for (final variant in [
        'Regular',
        'Medium',
        'SemiBold',
        'Bold',
        'ExtraBold',
      ])
        'Inter-$variant.ttf': [
          {'asset': 'Inter-$variant.ttf'},
        ],
    });
    binding.defaultBinaryMessenger.setMockMessageHandler('flutter/assets', (
      message,
    ) async {
      final path = utf8.decode(message!.buffer.asUint8List());
      if (path == 'AssetManifest.bin') return manifest;
      if (path.startsWith('Inter-')) return font;
      final file = File('build/unit_test_assets/$path');
      return file.existsSync()
          ? ByteData.sublistView(file.readAsBytesSync())
          : null;
    });
    for (final (family, path) in [
      ('MaterialIcons', 'fonts/MaterialIcons-Regular.otf'),
      ('PhosphorBold', 'asset/fonts/Phosphor-Bold.ttf'),
    ]) {
      final loader = FontLoader(family)..addFont(rootBundle.load(path));
      await loader.load();
    }
    GoogleFonts.config.allowRuntimeFetching = false;
    AdminArcticThemeScope.themeData;
    await GoogleFonts.pendingFonts();

    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/shared_preferences'),
      (_) async => <String, Object>{},
    );
    await Supabase.initialize(
      url: 'https://fixture.example.com',
      publishableKey: 'fixture-key',
      accessToken: () async => 'fixture-token',
      httpClient: MockClient((request) async {
        expect(request.url.path, '/rest/v1/study_materials');
        requests.add(request);
        final params = request.url.queryParameters;
        switch (request.method) {
          case 'GET':
            if (holdFetch case final pending?) await pending.future;
            if (failFetch) {
              return http.Response(
                '{"message":"Unavailable"}',
                400,
                request: request,
              );
            }
            final offset = int.parse(params['offset']!);
            final limit = int.parse(params['limit']!);
            return http.Response(
              jsonEncode(records.skip(offset).take(limit).toList()),
              200,
              request: request,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          case 'PATCH':
            final index = records.indexWhere(
              (row) => params['id'] == 'eq.${row['id']}',
            );
            records[index] = jsonDecode(request.body) as Map<String, dynamic>;
            return http.Response('', 204, request: request);
          case 'DELETE':
            records.removeWhere((row) => params['id'] == 'eq.${row['id']}');
            return http.Response('', 204, request: request);
          default:
            return http.Response('', 405, request: request);
        }
      }),
    );
  });

  setUp(() {
    records = List.generate(13, (index) => _record(12 - index).toMap());
    requests = [];
    openedLinks = [];
    holdFetch = null;
    failFetch = false;
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/url_launcher'),
      (call) async {
        expect(call.method, 'launch');
        openedLinks.add((call.arguments as Map)['url'] as String);
        return true;
      },
    );
  });

  Future<void> pumpScreen(WidgetTester tester, Size size) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const RepaintBoundary(
        key: _captureKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          home: AdminMaterialsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  final libraryScroll = find.descendant(
    of: find.byType(CustomScrollView),
    matching: find.byWidgetPredicate(
      (widget) =>
          widget is Scrollable && widget.axisDirection == AxisDirection.down,
    ),
  );

  Future<void> capture(WidgetTester tester, String name) async {
    if (!_capture) return;
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(_captureKey),
    );
    final picture = boundary.toImageSync();
    await tester.runAsync(() async {
      final bytes = await picture.toByteData(format: ui.ImageByteFormat.png);
      final file = File('build/study-materials-screenshots/$name.png');
      await file.parent.create(recursive: true);
      await file.writeAsBytes(bytes!.buffer.asUint8List());
    });
    picture.dispose();
  }

  for (final surface in _surfaces) {
    testWidgets(
      'Study materials fits ${surface.width.toInt()} × ${surface.height.toInt()}',
      (tester) async {
        await pumpScreen(tester, surface);

        expect(find.text('Manage Study Materials'), findsOneWidget);
        for (final label in [
          'Total Materials',
          'YouTube Links',
          'Google Drive Files',
          'Other Links',
          'All Types',
          'YouTube',
          'Google Drive',
        ]) {
          expect(find.text(label), findsWidgets, reason: label);
        }
        expect(find.text('All Study Materials  (13)'), findsOneWidget);
        expect(find.text('13'), findsOneWidget);
        expect(find.text('5'), findsOneWidget);
        expect(find.text('4'), findsNWidgets(2));
        expect(find.text('Add Material'), findsNothing);
        expect(tester.takeException(), isNull);
        if (_capture && const [390, 1024, 1440].contains(surface.width)) {
          await capture(
            tester,
            '${surface.width.toInt()}x${surface.height.toInt()}',
          );
        }

        final advanced = surface.width >= 900
            ? find.text('Advanced Filters')
            : find.byTooltip('Advanced Filters');
        await tester.tap(advanced);
        await tester.pumpAndSettle();
        expect(find.text('Clear All'), findsOneWidget);
        expect(find.text('Apply Filters'), findsOneWidget);
        expect(find.text('0 selected · 13 materials'), findsOneWidget);
        if (surface.width == 390) await capture(tester, '390x844-filters');
        await tester.tap(find.text('Apply Filters'));
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.text(_longTitle),
          190,
          scrollable: libraryScroll,
        );
        expect(find.text(_longTitle), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'searches notes and teachers, filters, sorts, paginates and keeps state when resized',
    (tester) async {
      await pumpScreen(tester, const Size(1440, 900));
      final search = find.byType(TextField);
      await tester.enterText(search, 'remaining questions');
      await tester.pumpAndSettle();
      expect(find.text('All Study Materials  (1)'), findsOneWidget);
      expect(find.text(_longTitle), findsOneWidget);

      await tester.enterText(search, 'ananya');
      await tester.pumpAndSettle();
      expect(find.text('All Study Materials  (6)'), findsOneWidget);
      await tester.tap(find.text('YouTube').first);
      await tester.pumpAndSettle();
      expect(find.text('All Study Materials  (2)'), findsOneWidget);
      await tester.tap(find.text('Advanced Filters (1)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('All Standards').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Standard 12').last);
      await tester.pumpAndSettle();
      expect(find.text('2 selected · 0 materials'), findsOneWidget);
      await tester.tap(find.text('Apply Filters'));
      await tester.pumpAndSettle();
      expect(find.text('No Study Materials Found'), findsOneWidget);
      await tester.tap(find.text('Clear Filters'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Newest First'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Oldest First').last);
      await tester.pumpAndSettle();
      expect(find.text('Resource 00'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byTooltip('Next page'),
        400,
        scrollable: libraryScroll,
      );
      expect(find.text('Showing 1–10 of 13 materials'), findsOneWidget);
      await tester.tap(find.byTooltip('Next page'));
      await tester.pumpAndSettle();
      expect(find.text('Resource 00'), findsNothing);
      expect(find.text(_longTitle), findsOneWidget);

      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Page 2 / 2'),
        250,
        scrollable: libraryScroll,
      );
      expect(find.text('Showing 11–13 of 13 materials'), findsOneWidget);
      expect(requests, hasLength(1));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'opens all resource types and uses existing edit and confirmed delete requests',
    (tester) async {
      await pumpScreen(tester, const Size(1920, 1080));
      final cards = find.byType(StudyMaterialCard);
      for (var index = 0; index < 3; index++) {
        final button = find.descendant(
          of: cards.at(index),
          matching: find.text('Open Link'),
        );
        await tester.ensureVisible(button);
        await tester.tap(button);
        await tester.pumpAndSettle();
      }
      expect(openedLinks, [
        'https://youtu.be/sample',
        'https://resources.example.com/worksheet',
        'https://docs.google.com/document/d/sample',
      ]);

      Future<void> chooseAction(String action) async {
        tester
            .widget<CustomScrollView>(find.byType(CustomScrollView))
            .controller!
            .jumpTo(0);
        await tester.pumpAndSettle();
        final menu = find.descendant(
          of: cards.first,
          matching: find.byTooltip('Material actions'),
        );
        await tester.tap(menu);
        await tester.pumpAndSettle();
        await tester.tap(find.text(action));
        await tester.pumpAndSettle();
      }

      await chooseAction('View Details');
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      await chooseAction('Edit Material');
      await tester.enterText(
        find.widgetWithText(TextField, 'Title *'),
        'Updated resource',
      );
      await tester.tap(find.text('Save Changes'));
      await tester.pumpAndSettle();
      expect(find.text('Updated resource'), findsOneWidget);
      expect(
        requests
            .where((request) => request.method == 'PATCH')
            .single
            .url
            .queryParameters['id'],
        'eq.material-12',
      );

      await chooseAction('Delete Material');
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(requests.where((request) => request.method == 'DELETE'), isEmpty);
      await chooseAction('Delete Material');
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('All Study Materials  (12)'), findsOneWidget);
      expect(
        requests
            .where((request) => request.method == 'DELETE')
            .single
            .url
            .queryParameters['id'],
        'eq.material-12',
      );
    },
  );

  testWidgets('shows a loading skeleton, fetch error and recoverable retry', (
    tester,
  ) async {
    holdFetch = Completer<void>();
    failFetch = true;
    await pumpScreen(tester, const Size(390, 844));
    expect(find.byType(StudyMaterialSkeleton), findsWidgets);
    expect(find.text('No Study Materials Found'), findsNothing);
    holdFetch!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Could not load study materials'), findsOneWidget);
    failFetch = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('All Study Materials  (13)'), findsOneWidget);
    expect(requests, hasLength(2));
  });

  testWidgets(
    'fetches past the first Supabase batch and counts complete results',
    (tester) async {
      records = List.generate(501, (index) => {'id': '$index'});
      await pumpScreen(tester, const Size(1440, 900));
      expect(requests.map((request) => request.url.queryParameters['offset']), [
        '0',
        '500',
      ]);
      expect(find.text('All Study Materials  (501)'), findsOneWidget);
    },
  );
}
