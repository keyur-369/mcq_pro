import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mcq_test_app/core/constants/app_colors.dart';
import 'package:mcq_test_app/core/theme/app_theme.dart';
import 'package:mcq_test_app/core/theme/app_tokens.dart';
import 'package:mcq_test_app/core/widgets/app_card.dart';
import 'package:mcq_test_app/core/widgets/app_content_width.dart';
import 'package:mcq_test_app/core/widgets/app_empty_state.dart';
import 'package:mcq_test_app/core/widgets/app_gradient_background.dart';
import 'package:mcq_test_app/core/widgets/glass_card.dart';

/// These widgets became load-bearing during the UI refactor — `GlassCard`
/// alone backs 48 call sites and `AppGradientBackground` is the `body:` of
/// nearly every screen — so their contracts are pinned here.
void main() {
  /// Resizes the test view, not just MediaQuery. Wrapping a widget in
  /// `MediaQuery` does not change the layout constraints it receives: the
  /// surface stays 800x600 and every breakpoint assertion silently reads 800.
  Future<void> pumpAt(
    WidgetTester tester,
    Widget child, {
    Size size = const Size(400, 800),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(body: child),
      ),
    );
  }

  /// Every shadow on the rendered surfaces, flattened.
  List<BoxShadow> shadowsIn(WidgetTester tester) {
    return tester
        .widgetList<Container>(find.byType(Container))
        .map((c) => c.decoration)
        .whereType<BoxDecoration>()
        .expand((d) => d.boxShadow ?? const <BoxShadow>[])
        .toList();
  }

  group('AppCard', () {
    testWidgets('renders its child and is flat by default', (tester) async {
      await pumpAt(tester, const AppCard(child: Text('content')));

      expect(find.text('content'), findsOneWidget);
      expect(
        shadowsIn(tester),
        isEmpty,
        reason: 'the hairline border carries the edge, not a shadow',
      );
    });

    testWidgets('elevated adds exactly one barely-there shadow', (
      tester,
    ) async {
      await pumpAt(
        tester,
        const AppCard(elevated: true, child: Text('content')),
      );

      final shadows = shadowsIn(tester);
      expect(shadows, hasLength(1), reason: 'it used to stack two');

      // The old look was a brand-tinted glow. The token is slate-900 at low
      // alpha: a near-black that reads as depth, not as colour.
      final c = shadows.single.color;
      expect(c.a, lessThanOrEqualTo(0.1));
      expect(
        [c.r, c.g, c.b].reduce((a, b) => a > b ? a : b),
        lessThan(0.2),
        reason: 'must be a near-black, not a saturated glow',
      );
      expect(
        c.b,
        isNot(AppColors.primary.b),
        reason: 'never the indigo brand hue',
      );
    });

    testWidgets('fires onTap', (tester) async {
      var taps = 0;
      await pumpAt(
        tester,
        AppCard(onTap: () => taps++, child: const Text('tap me')),
      );

      await tester.tap(find.text('tap me'));
      expect(taps, 1);
    });
  });

  group('GlassCard', () {
    testWidgets('renders its child and accepts the legacy blur argument', (
      tester,
    ) async {
      // `blur` is retained purely so the pre-existing call sites compile.
      await pumpAt(
        tester,
        const GlassCard(blur: 24, child: Text('still here')),
      );

      expect(find.text('still here'), findsOneWidget);
      expect(
        find.byType(BackdropFilter),
        findsNothing,
        reason: 'the frosted glass is gone; blur is accepted and ignored',
      );
    });

    testWidgets('tint shifts the surface without going translucent', (
      tester,
    ) async {
      await pumpAt(
        tester,
        const GlassCard(tint: AppColors.warning, child: Text('warn')),
      );

      final material = tester.widget<Material>(
        find
            .ancestor(of: find.text('warn'), matching: find.byType(Material))
            .first,
      );
      expect(material.color, isNot(AppColors.surface));
      expect(material.color!.a, 1.0, reason: 'surfaces stay opaque');
    });

    testWidgets('fires onTap', (tester) async {
      var taps = 0;
      await pumpAt(
        tester,
        GlassCard(onTap: () => taps++, child: const Text('tap me')),
      );

      await tester.tap(find.text('tap me'));
      expect(taps, 1);
    });
  });

  group('AppEmptyState', () {
    testWidgets('shows icon, title, message and action', (tester) async {
      await pumpAt(
        tester,
        AppEmptyState(
          icon: Icons.inbox_rounded,
          title: 'Nothing yet',
          message: 'Come back later.',
          action: FilledButton(onPressed: () {}, child: const Text('Do it')),
        ),
      );

      expect(find.byIcon(Icons.inbox_rounded), findsOneWidget);
      expect(find.text('Nothing yet'), findsOneWidget);
      expect(find.text('Come back later.'), findsOneWidget);
      expect(find.text('Do it'), findsOneWidget);
    });

    testWidgets('message and action are optional', (tester) async {
      await pumpAt(
        tester,
        const AppEmptyState(icon: Icons.inbox_rounded, title: 'Empty'),
      );

      expect(find.text('Empty'), findsOneWidget);
      expect(find.byType(FilledButton), findsNothing);
    });

    testWidgets('compact renders a smaller icon badge', (tester) async {
      Future<double> badgeWidth({required bool compact}) async {
        await pumpAt(
          tester,
          AppEmptyState(
            compact: compact,
            icon: Icons.inbox_rounded,
            title: 'Empty',
          ),
        );
        return tester
            .getSize(
              find
                  .ancestor(
                    of: find.byIcon(Icons.inbox_rounded),
                    matching: find.byType(Container),
                  )
                  .first,
            )
            .width;
      }

      expect(
        await badgeWidth(compact: true),
        lessThan(await badgeWidth(compact: false)),
      );
    });
  });

  group('AppContentWidth', () {
    const key = Key('content');

    testWidgets('caps content on a wide viewport', (tester) async {
      await pumpAt(
        tester,
        const AppContentWidth(
          applyGutter: false,
          child: SizedBox.expand(key: key),
        ),
        size: const Size(1600, 900),
      );

      expect(tester.getSize(find.byKey(key)).width, AppBreakpoints.contentMax);
    });

    testWidgets('fills a narrow viewport', (tester) async {
      await pumpAt(
        tester,
        const AppContentWidth(
          applyGutter: false,
          child: SizedBox.expand(key: key),
        ),
        size: const Size(380, 800),
      );

      expect(tester.getSize(find.byKey(key)).width, 380);
    });

    testWidgets('gutter widens past the compact breakpoint', (tester) async {
      Future<double> contentWidth(double viewport) async {
        await pumpAt(
          tester,
          const AppContentWidth(child: SizedBox.expand(key: key)),
          size: Size(viewport, 900),
        );
        return tester.getSize(find.byKey(key)).width;
      }

      // Below the breakpoint the gutter is AppSpace.lg, above it AppSpace.xl.
      expect(await contentWidth(500), 500 - AppSpace.lg * 2);
      expect(await contentWidth(700), 700 - AppSpace.xl * 2);
    });
  });

  group('AppGradientBackground', () {
    const key = Key('page');

    testWidgets('constrains page content by default', (tester) async {
      await pumpAt(
        tester,
        const AppGradientBackground(child: SizedBox.expand(key: key)),
        size: const Size(1600, 900),
      );

      expect(
        tester.getSize(find.byKey(key)).width,
        AppBreakpoints.contentMax,
        reason: 'this is what makes every screen responsive at once',
      );
    });

    testWidgets('constrainContent: false opts out', (tester) async {
      await pumpAt(
        tester,
        const AppGradientBackground(
          constrainContent: false,
          child: SizedBox.expand(key: key),
        ),
        size: const Size(1600, 900),
      );

      expect(tester.getSize(find.byKey(key)).width, 1600);
    });

    testWidgets('leaves a phone edge-to-edge', (tester) async {
      await pumpAt(
        tester,
        const AppGradientBackground(child: SizedBox.expand(key: key)),
        size: const Size(390, 844),
      );

      expect(tester.getSize(find.byKey(key)).width, 390);
    });
  });

  group('AppFixedHeightGrid', () {
    Widget tile(int i) => SizedBox.expand(key: Key('tile$i'));

    testWidgets('keeps tile height constant as the viewport widens', (
      tester,
    ) async {
      Future<Size> tileSize(double viewport) async {
        await pumpAt(
          tester,
          AppFixedHeightGrid(
            tileHeight: 118,
            spacing: 10,
            children: [for (var i = 0; i < 4; i++) tile(i)],
          ),
          size: Size(viewport, 900),
        );
        return tester.getSize(find.byKey(const Key('tile0')));
      }

      // This is the whole point: GridView.count's childAspectRatio would make
      // the phone tile ~140px and the desktop tile ~320px.
      final phone = await tileSize(390);
      final desktop = await tileSize(1200);

      // closeTo, not equals: the height round-trips through an aspect ratio,
      // so it lands at 117.99999999999999 rather than exactly 118.
      expect(phone.height, closeTo(118, 0.01));
      expect(desktop.height, closeTo(118, 0.01));
      expect(
        desktop.width,
        greaterThan(phone.width),
        reason: 'width still tracks the viewport; only height is pinned',
      );
    });

    testWidgets('divides the row into the requested columns', (tester) async {
      await pumpAt(
        tester,
        AppFixedHeightGrid(
          tileHeight: 80,
          spacing: 10,
          columns: 2,
          children: [for (var i = 0; i < 4; i++) tile(i)],
        ),
        size: const Size(410, 900),
      );

      // (410 - 10 spacing) / 2 columns
      expect(tester.getSize(find.byKey(const Key('tile0'))).width, 200);
    });

    testWidgets('renders every child', (tester) async {
      await pumpAt(
        tester,
        AppFixedHeightGrid(
          tileHeight: 60,
          children: [for (var i = 0; i < 4; i++) tile(i)],
        ),
        size: const Size(400, 900),
      );

      for (var i = 0; i < 4; i++) {
        expect(find.byKey(Key('tile$i')), findsOneWidget);
      }
    });

    testWidgets('survives a zero-width parent without asserting', (
      tester,
    ) async {
      // A collapsed parent would otherwise hand GridView a ratio of zero,
      // which it asserts on.
      await pumpAt(
        tester,
        SizedBox(
          width: 0,
          child: AppFixedHeightGrid(tileHeight: 60, children: [tile(0)]),
        ),
      );

      expect(tester.takeException(), isNull);
    });
  });
}
