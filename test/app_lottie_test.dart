import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lottie/lottie.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/core/widgets/app_lottie.dart';

/// The celebration animation is hand-authored JSON rather than an export from
/// a design tool, so "it is a real Lottie that parses" is worth asserting:
/// a malformed file would show nothing at all on the result screen.
void main() {
  group('celebrate.json', () {
    final file = File('asset/lottie/celebrate.json');

    test('exists and is registered for bundling', () {
      expect(file.existsSync(), isTrue);

      // A bare `- asset/` in pubspec covers files directly in asset/, not its
      // subfolders, so the lottie folder needs its own entry or the asset
      // silently will not ship.
      final pubspec = File('pubspec.yaml').readAsStringSync();
      expect(pubspec, contains('- asset/lottie/'));
    });

    test('parses as a Lottie composition', () async {
      final bytes = await file.readAsBytes();
      final composition = await LottieComposition.fromBytes(bytes);

      expect(composition.duration, greaterThan(Duration.zero));
      expect(composition.endFrame, greaterThan(composition.startFrame));
    });

    test('animates all three rings across its full duration', () {
      final doc = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
      final layers = doc['layers'] as List<dynamic>;

      expect(layers, hasLength(3), reason: 'coral, teal and gold rings');

      // Each ring is staggered and each scales up: a ring with a static
      // transform would render as a frozen circle.
      final delays = <num>[];
      for (final layer in layers.cast<Map<String, dynamic>>()) {
        final scale =
            (layer['ks'] as Map<String, dynamic>)['s'] as Map<String, dynamic>;
        expect(scale['a'], 1, reason: 'scale must be animated');

        final keys = (scale['k'] as List<dynamic>).cast<Map<String, dynamic>>();
        expect(keys.length, greaterThanOrEqualTo(2));
        delays.add(keys.first['t'] as num);

        final from = (keys.first['s'] as List<dynamic>).first as num;
        final to = (keys.last['s'] as List<dynamic>).first as num;
        expect(to, greaterThan(from), reason: 'rings expand outward');
      }

      expect(delays.toSet(), hasLength(3), reason: 'rings are staggered');
      expect(doc['fr'], 60);
    });
  });

  group('AppLottie', () {
    testWidgets('falls back to the icon when the animation is missing', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AppLottie(
              name: 'definitely-not-a-real-animation',
              fallbackIcon: AppIcons.trophy,
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // A missing asset must degrade to the icon, never to an empty gap.
      expect(find.byIcon(AppIcons.trophy), findsOneWidget);
    });

    testWidgets('reserves its declared size', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: AppLottie(
                name: 'celebrate',
                fallbackIcon: AppIcons.trophy,
                size: 136,
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(tester.getSize(find.byType(AppLottie)), const Size(136, 136));
    });
  });
}
