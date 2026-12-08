import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mcq_test_app/features/auth/screens/splash_screen.dart';
import 'package:mcq_test_app/features/auth/widgets/login_arctic_components.dart';
import 'package:mcq_test_app/features/auth/widgets/splash_arctic_components.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  const requiredViewports = <Size>[
    Size(360, 800),
    Size(390, 844),
    Size(412, 915),
    Size(768, 1024),
    Size(1024, 768),
    Size(1440, 900),
    Size(1920, 1080),
    // Landscape phone check
    Size(800, 360),
  ];

  Future<void> pumpSplash(
    WidgetTester tester,
    Size size, {
    Future<SplashResolution> Function()? authResolver,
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
          home: SplashScreen(
            authResolverOverride:
                authResolver ??
                () async {
                  await Future<void>.delayed(const Duration(seconds: 5));
                  return const SplashResolution(
                    destination: Scaffold(body: Text('DestinationReached')),
                  );
                },
          ),
        ),
      ),
    );
  }

  group('Responsive Viewport & Zero-Overflow Checks', () {
    for (final size in requiredViewports) {
      testWidgets(
        'renders cleanly without overflow at ${size.width.toInt()}x${size.height.toInt()}',
        (tester) async {
          final authCompleter = Completer<SplashResolution>();
          await pumpSplash(
            tester,
            size,
            authResolver: () => authCompleter.future,
          );

          await tester.pump(const Duration(milliseconds: 2250));
          expect(tester.takeException(), isNull);
          expect(find.byType(McqProArcticLogo), findsOneWidget);
          expect(find.text('MCQ PRO'), findsOneWidget);
          expect(find.text('Smart Tests. Strong Outcomes.'), findsOneWidget);
          expect(find.text('Preparing your workspace...'), findsOneWidget);

          authCompleter.complete(
            const SplashResolution(
              destination: Scaffold(body: Text('Destination')),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 560));
          await tester.pump(const Duration(milliseconds: 420));
          expect(find.text('Destination'), findsOneWidget);
        },
      );
    }
  });

  group('Phase Choreography, Slow Network, Resize, and Reduced Motion', () {
    testWidgets('plays coordinated typing phases and slow network wait cleanly', (
      tester,
    ) async {
      final authCompleter = Completer<SplashResolution>();
      await pumpSplash(
        tester,
        const Size(1440, 900),
        authResolver: () => authCompleter.future,
      );

      // Phase 2 (Logo zooms in around 700ms)
      await tester.pump(const Duration(milliseconds: 700));
      expect(tester.takeException(), isNull);
      expect(find.byType(McqProArcticLogo), findsOneWidget);

      // Phase 3 (Typing animation mid-stream at 1400ms)
      await tester.pump(const Duration(milliseconds: 700));
      expect(find.byType(SplashTypingTitle), findsOneWidget);

      // Completed entrance (2250ms) while network still slow
      await tester.pump(const Duration(milliseconds: 850));
      expect(find.text('Smart Tests. Strong Outcomes.'), findsOneWidget);
      expect(find.text('Preparing your workspace...'), findsOneWidget);

      // Continues smoothly without navigating early
      await tester.pump(const Duration(milliseconds: 1200));
      expect(find.byType(SplashScreen), findsOneWidget);

      // Complete auth -> circular reveal exit + single navigation
      authCompleter.complete(
        const SplashResolution(
          destination: Scaffold(body: Text('AdminDestination')),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 560));
      await tester.pump(const Duration(milliseconds: 420));
      expect(find.text('AdminDestination'), findsOneWidget);
      expect(find.byType(SplashScreen), findsNothing);
    });

    testWidgets('resizing desktop window adapts layout without restarting intro', (
      tester,
    ) async {
      final authCompleter = Completer<SplashResolution>();
      await pumpSplash(
        tester,
        const Size(1920, 1080),
        authResolver: () => authCompleter.future,
      );

      await tester.pump(const Duration(milliseconds: 2250));
      expect(find.text('Smart Tests. Strong Outcomes.'), findsOneWidget);

      // Resize window across breakpoints
      tester.view.physicalSize = const Size(1024, 768);
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('Smart Tests. Strong Outcomes.'), findsOneWidget);

      tester.view.physicalSize = const Size(390, 844);
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('Smart Tests. Strong Outcomes.'), findsOneWidget);

      authCompleter.complete(
        const SplashResolution(
          destination: Scaffold(body: Text('ResizedDestination')),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 560));
      await tester.pump(const Duration(milliseconds: 420));
      expect(find.text('ResizedDestination'), findsOneWidget);
    });

    testWidgets('reduced motion skips continuous animations and exits cleanly', (
      tester,
    ) async {
      await pumpSplash(
        tester,
        const Size(390, 844),
        disableAnimations: true,
        authResolver: () async => const SplashResolution(
          destination: Scaffold(body: Text('ReducedMotionDest')),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('ReducedMotionDest'), findsOneWidget);
    });

    testWidgets('auth failure falls back cleanly without uncaught errors', (
      tester,
    ) async {
      await pumpSplash(
        tester,
        const Size(1280, 800),
        authResolver: () async => throw Exception('Auth check failed'),
      );

      await tester.pump(const Duration(milliseconds: 2300));
      await tester.pump(const Duration(milliseconds: 560));
      await tester.pump(const Duration(milliseconds: 420));
      expect(tester.takeException(), isNull);
    });
  });
}
