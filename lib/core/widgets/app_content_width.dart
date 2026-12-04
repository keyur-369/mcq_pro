import 'package:flutter/material.dart';
import 'package:mcq_test_app/core/theme/app_tokens.dart';

/// Caps content width and centres it on large screens.
///
/// The app was built phone-first with no breakpoints, so on web and desktop
/// every screen stretched the full window width: 1400px-wide list rows and
/// text lines, with stat tiles stranded in whitespace. Wrap a screen's
/// scrollable body in this and it stays a comfortable reading width on any
/// display while remaining edge-to-edge on a phone.
///
/// ```dart
/// AppContentWidth(
///   child: Column(children: [...]),
/// )
/// ```
class AppContentWidth extends StatelessWidget {
  const AppContentWidth({
    super.key,
    required this.child,
    this.maxWidth = AppBreakpoints.contentMax,
    this.gutter,
    this.applyGutter = true,
  });

  final Widget child;

  /// Defaults to [AppBreakpoints.contentMax]; pass [AppBreakpoints.formMax]
  /// for single-column forms and auth screens.
  final double maxWidth;

  /// Horizontal padding. Defaults to a viewport-aware gutter.
  final double? gutter;

  /// Set false when the child supplies its own horizontal padding.
  final bool applyGutter;

  @override
  Widget build(BuildContext context) {
    final pad = gutter ?? AppBreakpoints.gutter(context);

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: applyGutter
            ? Padding(
                padding: EdgeInsets.symmetric(horizontal: pad),
                child: child,
              )
            : child,
      ),
    );
  }
}

/// Lays children out in one column on a phone and a responsive grid above it,
/// so dashboard tiles stop being a lonely row of three on a wide screen.
class AppResponsiveGrid extends StatelessWidget {
  const AppResponsiveGrid({
    super.key,
    required this.children,
    this.spacing = AppSpace.md,
    this.minTileWidth = 240,
  });

  final List<Widget> children;
  final double spacing;
  final double minTileWidth;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        var columns = (width / minTileWidth).floor();
        if (columns < 1) columns = 1;
        if (columns > children.length) columns = children.length;
        if (columns < 1) return const SizedBox.shrink();

        final tileWidth = (width - spacing * (columns - 1)) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final child in children)
              SizedBox(width: tileWidth, child: child),
          ],
        );
      },
    );
  }
}

/// A fixed-column grid whose tiles are a set height, not a set shape.
///
/// `GridView.count`'s `childAspectRatio` derives height from width, which on a
/// phone is fine and on a desktop window is not: a two-column grid at ratio
/// 1.3 gives ~140px tiles at 390px wide and over 320px tiles at 860px wide.
/// Tiles holding an icon, a title and a subtitle do not want to grow with the
/// window — anything between the icon and the label (usually a `Spacer`)
/// stretches, leaving a dead gap down the middle of the card.
///
/// This takes the height directly and computes the ratio from the measured
/// width instead, so tiles stay the same height on every screen.
class AppFixedHeightGrid extends StatelessWidget {
  const AppFixedHeightGrid({
    super.key,
    required this.children,
    required this.tileHeight,
    this.columns = 2,
    this.spacing = AppSpace.md,
    this.padding = EdgeInsets.zero,
  });

  final List<Widget> children;

  /// The height every tile gets, at any viewport width.
  final double tileHeight;

  final int columns;
  final double spacing;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final totalSpacing = spacing * (columns - 1);
        final tileWidth = (constraints.maxWidth - totalSpacing) / columns;

        return GridView.count(
          padding: padding,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: columns,
          crossAxisSpacing: spacing,
          mainAxisSpacing: spacing,
          // Guard the degenerate case: a zero or negative width would make the
          // ratio zero or negative, which GridView asserts on.
          childAspectRatio: tileWidth <= 0 ? 1 : tileWidth / tileHeight,
          children: children,
        );
      },
    );
  }
}
