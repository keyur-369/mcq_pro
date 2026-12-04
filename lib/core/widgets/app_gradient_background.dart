import 'package:flutter/material.dart';
import 'package:mcq_test_app/core/constants/app_colors.dart';
import 'package:mcq_test_app/core/theme/app_tokens.dart';
import 'package:mcq_test_app/core/widgets/app_content_width.dart';

/// Full-bleed page background, used as the `body:` of nearly every screen.
///
/// The gradient still fills the window, but the content inside is now capped
/// and centred. The app was written phone-first with no breakpoints, so on web
/// and desktop every screen stretched the full window width — 1400px-wide list
/// rows and text lines. Capping here fixes all 28 screens that use this widget
/// at once.
///
/// Pass `constrainContent: false` for a screen that genuinely needs edge-to-edge
/// children, or [maxContentWidth] to narrow it (forms read better around
/// [AppBreakpoints.formMax]).
class AppGradientBackground extends StatelessWidget {
  const AppGradientBackground({
    super.key,
    required this.child,
    this.constrainContent = true,
    this.maxContentWidth = AppBreakpoints.contentMax,
  });

  final Widget child;

  /// Centre and cap the child's width on large screens. Defaults to true.
  final bool constrainContent;

  final double maxContentWidth;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.background, AppColors.primarySoft],
        ),
      ),
      child: constrainContent
          ? AppContentWidth(
              maxWidth: maxContentWidth,
              applyGutter: false,
              child: child,
            )
          : child,
    );
  }
}
