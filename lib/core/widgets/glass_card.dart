import 'package:flutter/material.dart';
import 'package:mcq_test_app/core/constants/app_colors.dart';
import 'package:mcq_test_app/core/theme/app_tokens.dart';

/// A flat content surface, shared by the dashboards and the create-test flow.
///
/// Three near-identical copies of this widget used to live in
/// `student_dashboard.dart`, `teacher_dashboard.dart` and
/// `create_test_screen.dart` (the last one carried a TODO asking for exactly
/// this consolidation). Each rendered frosted glass: two shadows, one of them
/// brand-tinted, a four-stop gradient "glass edge", a `BackdropFilter` and an
/// inner gradient wash. That look dated the app, and the blur cost a GPU pass
/// per card — expensive on the low-end Android phones most students use.
///
/// The constructor keeps the union of all three old APIs so existing call
/// sites compile unchanged. [blur] is accepted and ignored; [tint] becomes a
/// gentle surface wash rather than a glass colour.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpace.lg),
    this.radius = AppRadius.lg,
    this.blur = 0,
    this.tint,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  /// Retained for call-site compatibility; no longer used.
  final double blur;

  /// Optional soft background wash, e.g. to mark a status or warning card.
  final Color? tint;

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final br = BorderRadius.circular(radius);
    final surface = tint == null
        ? AppColors.surface
        : Color.alphaBlend(tint!.withValues(alpha: 0.06), AppColors.surface);
    // On the cream ground a white card already separates by value, so an
    // untinted card takes the softer hairline: the stronger one read as a box
    // drawn around the content. A tinted card keeps the stronger edge, since
    // the tint is carrying a status and should be legible as one.
    final border = tint == null
        ? AppColors.borderLight
        : Color.alphaBlend(tint!.withValues(alpha: 0.22), AppColors.border);

    return Material(
      color: surface,
      borderRadius: br,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: br,
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: br,
            border: Border.all(color: border, width: 1),
          ),
          child: child,
        ),
      ),
    );
  }
}
