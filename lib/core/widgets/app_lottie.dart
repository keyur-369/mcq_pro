import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:mcq_test_app/core/constants/app_colors.dart';

/// A Lottie animation that degrades to an icon instead of a blank hole.
///
/// Lottie is used here rather than GIFs: the files are a few kilobytes of
/// vector JSON, stay sharp at any size, carry real transparency over the
/// cream background, and can be recoloured in code. A GIF of the same moment
/// would be an order of magnitude larger, soft on a high-density screen, and
/// would show a matte edge on anything but the exact background it was
/// exported against.
///
/// Animations ship in `asset/lottie/`. If one is missing or fails to parse
/// the widget shows [fallbackIcon], so a bad or absent asset degrades to the
/// icon-only state the app had before rather than an empty gap.
class AppLottie extends StatelessWidget {
  const AppLottie({
    super.key,
    required this.name,
    required this.fallbackIcon,
    this.size = 120,
    this.repeat = false,
    this.tone = AppColors.primaryLight,
    this.semanticLabel,
  });

  /// File stem under `asset/lottie/`, without the `.json`.
  final String name;

  /// Shown if the animation is missing or cannot be parsed.
  final IconData fallbackIcon;

  final double size;
  final bool repeat;

  /// Tint for the fallback icon. The animation keeps its authored colours.
  final Color tone;

  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final fallback = Icon(fallbackIcon, size: size * 0.5, color: tone);

    return SizedBox(
      width: size,
      height: size,
      child: Semantics(
        label: semanticLabel,
        excludeSemantics: semanticLabel != null,
        child: Lottie.asset(
          'asset/lottie/$name.json',
          width: size,
          height: size,
          repeat: repeat,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) => Center(child: fallback),
        ),
      ),
    );
  }
}
