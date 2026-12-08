import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mcq_test_app/features/admin/screens/admin_gemini_keys_screen.dart';
import 'package:mcq_test_app/features/admin/widgets/ai_keys_components.dart';
import 'package:mcq_test_app/models/api_key.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  const requiredViewports = <Size>[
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

  List<ApiKey> sampleKeys() {
    return [
      ApiKey(
        id: 'k-gpt',
        name: 'ChatGPT',
        key: 'sk-proj1234567890abcdefghijklmnop47cA',
        isActive: true,
        createdAt: DateTime(2026, 12, 1),
        tokensUsed: 710000,
      ),
      ApiKey(
        id: 'k-gem-9',
        name: 'Gemini Key 9',
        key: 'AQ.Ab8R9999888877776666555544442_sg',
        isActive: true,
        createdAt: DateTime(2026, 12, 2),
        tokensUsed: 4190000,
      ),
      ApiKey(
        id: 'k-gem-8',
        name: 'Gemini Key 8',
        key: 'AIzaSyFakeKeyEight1234567890IhMA',
        isActive: false,
        createdAt: DateTime(2026, 12, 3),
        tokensUsed: 0,
      ),
      ApiKey(
        id: 'k-other',
        name: 'Custom Provider Very Long Label Name For Overflow Check',
        key: 'custom-secret-key-alpha-beta-9876',
        isActive: true,
        createdAt: DateTime(2026, 12, 4),
        tokensUsed: 0,
      ),
    ];
  }

  Future<void> pumpScreen(
    WidgetTester tester,
    Size size, {
    List<ApiKey>? keys,
    Future<List<ApiKey>> Function()? loadKeysOverride,
    Future<void> Function(String name, String key, {bool isActive})?
    addKeyOverride,
    Future<void> Function({
      required String id,
      required String name,
      required String key,
      required bool isActive,
    })?
    updateKeyOverride,
    Future<void> Function(String id, bool isActive)? toggleStatusOverride,
    Future<void> Function(String id)? deleteKeyOverride,
    Future<bool> Function(String apiKey)? verifyKeyOverride,
  }) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);

    final data = keys ?? sampleKeys();

    await tester.pumpWidget(
      MaterialApp(
        home: AdminGeminiKeysScreen(
          loadKeysOverride: loadKeysOverride ?? () async => data,
          addKeyOverride: addKeyOverride ?? (_, _, {isActive = true}) async {},
          updateKeyOverride:
              updateKeyOverride ??
              ({
                required id,
                required name,
                required key,
                required isActive,
              }) async {},
          toggleStatusOverride: toggleStatusOverride ?? (_, _) async {},
          deleteKeyOverride: deleteKeyOverride ?? (_) async {},
          verifyKeyOverride: verifyKeyOverride ?? (_) async => true,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('Responsive Viewport & Zero-Overflow Verification', () {
    for (final size in requiredViewports) {
      testWidgets(
        'renders cleanly without overflow at ${size.width.toInt()}x${size.height.toInt()}',
        (tester) async {
          await pumpScreen(tester, size);

          expect(tester.takeException(), isNull);
          expect(find.text('AI Keys'), findsOneWidget);
          expect(find.text('Total Keys'), findsOneWidget);
          expect(find.text('Active Keys'), findsOneWidget);
          expect(find.text('Total Tokens'), findsOneWidget);
          expect(find.text('4.9M'), findsOneWidget);

          // Provider-neutral naming check
          expect(find.text('Gemini AI Keys'), findsNothing);
          expect(find.text('Add Gemini Key'), findsNothing);
          expect(find.byType(FloatingActionButton), findsNothing);

          // Masked credentials by default
          expect(find.textContaining('sk-proj••••••••47cA'), findsOneWidget);
          expect(
            find.text('sk-proj1234567890abcdefghijklmnop47cA'),
            findsNothing,
          );

          if (size.width >= 1024) {
            expect(find.byType(AiKeyDesktopTable), findsOneWidget);
            expect(find.byType(AiKeyMobileCard), findsNothing);
            expect(find.text('MCQ Pro'), findsOneWidget);
            expect(find.text('Admin'), findsOneWidget);
          } else {
            expect(find.byType(AiKeyDesktopTable), findsNothing);
            expect(find.byType(AiKeyMobileCard), findsNWidgets(4));
          }
        },
      );
    }
  });

  group('Functional Interactions', () {
    testWidgets('search filters by key name and provider name', (tester) async {
      await pumpScreen(tester, const Size(1440, 900));

      final searchField = find.byType(TextField).first;
      await tester.enterText(searchField, 'chatgpt');
      await tester.pumpAndSettle();

      expect(find.text('sk-proj••••••••47cA'), findsOneWidget);
      expect(find.text('Gemini Key 9'), findsNothing);

      await tester.enterText(searchField, 'gemini');
      await tester.pumpAndSettle();

      expect(find.text('Gemini Key 9'), findsOneWidget);
      expect(find.text('Gemini Key 8'), findsOneWidget);
      expect(find.text('sk-proj••••••••47cA'), findsNothing);
    });

    testWidgets('status filter chips narrow keys properly', (tester) async {
      await pumpScreen(tester, const Size(390, 844));

      await tester.tap(find.text('Inactive (1)'));
      await tester.pumpAndSettle();

      expect(find.text('Gemini Key 8'), findsOneWidget);
      expect(find.text('Gemini Key 9'), findsNothing);

      await tester.tap(find.text('Active (3)'));
      await tester.pumpAndSettle();

      expect(find.text('Gemini Key 9'), findsOneWidget);
      expect(find.text('Gemini Key 8'), findsNothing);
    });

    testWidgets('reveal toggle reveals and re-masks secret credential', (
      tester,
    ) async {
      await pumpScreen(tester, const Size(1280, 800));

      expect(
        find.text('sk-proj1234567890abcdefghijklmnop47cA'),
        findsNothing,
      );

      final revealButtons = find.byTooltip('Reveal Key');
      await tester.tap(revealButtons.first);
      await tester.pumpAndSettle();

      expect(
        find.text('sk-proj1234567890abcdefghijklmnop47cA'),
        findsOneWidget,
      );

      await tester.tap(find.byTooltip('Hide Key').first);
      await tester.pumpAndSettle();

      expect(
        find.text('sk-proj1234567890abcdefghijklmnop47cA'),
        findsNothing,
      );
    });

    testWidgets('test key action invokes verifier and updates status badge', (
      tester,
    ) async {
      final verifiedInputs = <String>[];
      await pumpScreen(
        tester,
        const Size(1280, 800),
        verifyKeyOverride: (key) async {
          verifiedInputs.add(key);
          return !key.contains('Fake');
        },
      );

      final testButtons = find.text('Test Key');
      await tester.tap(testButtons.first);
      await tester.pumpAndSettle();

      expect(
        verifiedInputs,
        contains('sk-proj1234567890abcdefghijklmnop47cA'),
      );
      expect(find.text('Working'), findsOneWidget);
    });

    testWidgets('toggle switch updates key status via callback', (
      tester,
    ) async {
      final toggled = <(String, bool)>[];
      await pumpScreen(
        tester,
        const Size(1440, 900),
        toggleStatusOverride: (id, active) async {
          toggled.add((id, active));
        },
      );

      await tester.tap(find.byType(Switch).first);
      await tester.pumpAndSettle();

      expect(toggled, contains(('k-gpt', false)));
    });

    testWidgets('delete dialog confirms before deleting key', (tester) async {
      final deletedIds = <String>[];
      await pumpScreen(
        tester,
        const Size(1440, 900),
        deleteKeyOverride: (id) async {
          deletedIds.add(id);
        },
      );

      await tester.tap(find.byTooltip('Delete Key').first);
      await tester.pumpAndSettle();

      expect(find.text('Delete AI Key?'), findsOneWidget);
      await tester.tap(find.widgetWithText(ElevatedButton, 'Delete'));
      await tester.pumpAndSettle();

      expect(deletedIds, equals(['k-gpt']));
    });

    testWidgets('empty and error states display appropriate recovery actions', (
      tester,
    ) async {
      await pumpScreen(tester, const Size(1280, 800), keys: const []);
      expect(find.text('No AI Keys Found'), findsOneWidget);

      await pumpScreen(
        tester,
        const Size(390, 844),
        loadKeysOverride: () async => throw Exception('Network offline'),
      );
      expect(find.text('Unable to Load AI Keys'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
    });

    testWidgets(
      'add and edit AI key dialogs submit on desktop modal and mobile sheet',
      (tester) async {
        String? addedName;
        String? addedKey;
        String? updatedId;
        String? updatedName;

        // Desktop centered modal
        await pumpScreen(
          tester,
          const Size(1440, 900),
          addKeyOverride: (name, key, {isActive = true}) async {
            addedName = name;
            addedKey = key;
          },
          updateKeyOverride: ({
            required id,
            required name,
            required key,
            required isActive,
          }) async {
            updatedId = id;
            updatedName = name;
          },
        );

        await tester.tap(find.text('Add AI Key').first);
        await tester.pumpAndSettle();

        expect(find.byType(Dialog), findsOneWidget);
        expect(find.byType(AiKeyFormDialog), findsOneWidget);

        await tester.enterText(
          find.widgetWithText(TextFormField, 'AI Key 5'),
          'OpenAI Prod',
        );
        await tester.enterText(
          find.byType(TextFormField).at(1),
          'sk-proj999988887777test',
        );
        await tester.tap(find.widgetWithText(ElevatedButton, 'Add AI Key'));
        await tester.pumpAndSettle();

        expect(addedName, equals('OpenAI Prod'));
        expect(addedKey, equals('sk-proj999988887777test'));

        // Mobile bottom sheet edit flow
        await pumpScreen(
          tester,
          const Size(390, 844),
          updateKeyOverride: ({
            required id,
            required name,
            required key,
            required isActive,
          }) async {
            updatedId = id;
            updatedName = name;
          },
        );

        await tester.tap(find.byTooltip('Edit Key').first);
        await tester.pumpAndSettle();

        expect(find.text('Edit AI Key'), findsOneWidget);
        expect(find.byType(AiKeyFormDialog), findsOneWidget);

        await tester.enterText(
          find.widgetWithText(TextFormField, 'ChatGPT'),
          'ChatGPT Primary',
        );
        await tester.tap(find.widgetWithText(ElevatedButton, 'Save AI Key'));
        await tester.pumpAndSettle();

        expect(updatedId, equals('k-gpt'));
        expect(updatedName, equals('ChatGPT Primary'));
      },
    );
  });
}
