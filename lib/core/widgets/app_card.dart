import 'package:flutter/material.dart';
import 'package:mcq_test_app/core/constants/app_colors.dart';
import 'package:mcq_test_app/core/theme/app_tokens.dart';

/// The app's standard surface.
///
/// Flat by design: a hairline border defines the edge. It previously stacked
/// two shadows, one of them brand-tinted, which is the look that dated the UI.
/// Pass [elevated] for the rare surface that must float above a busy
/// background; it still gets a single neutral shadow, never a coloured glow.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.onTap,
    this.color,
    this.elevated = false,
    this.radius = AppRadius.lg,
    this.borderColor,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final Color? color;

  /// Adds one soft neutral shadow. Use sparingly.
  final bool elevated;

  final double radius;

  /// Overrides the hairline, e.g. to tint a selected or errored card.
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(radius);

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: elevated ? AppShadow.subtle : AppShadow.none,
      ),
      child: Material(
        color: color ?? AppColors.surface,
        borderRadius: borderRadius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: borderRadius,
          child: Container(
            padding: padding ?? const EdgeInsets.all(AppSpace.lg),
            decoration: BoxDecoration(
              borderRadius: borderRadius,
              border: Border.all(
                color: borderColor ?? AppColors.border,
                width: 1,
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
