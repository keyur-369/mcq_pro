import 'package:flutter/material.dart';
import 'package:mcq_test_app/core/constants/app_colors.dart';
import 'package:mcq_test_app/core/theme/app_tokens.dart';

/// A consistent "nothing here yet" panel.
///
/// Every list in the app grew its own empty state, each with slightly
/// different icon sizes, copy weights and spacing. Empty states are the first
/// thing a new student or teacher sees, so they are worth getting right in one
/// place: an icon in a soft tinted circle, a short headline, a line of
/// guidance, and optionally the action that resolves the emptiness.
///
/// Headlines say what is missing; [message] says what to do about it.
class AppEmptyState extends StatelessWidget {
  const AppEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
    this.compact = false,
    this.tone = AppColors.primary,
  });

  final IconData icon;
  final String title;

  /// One line of guidance. Tell the reader what to do next.
  final String? message;

  /// Usually a FilledButton or TextButton that resolves the empty state.
  final Widget? action;

  /// Tighter padding, for an empty state inside a card rather than a page.
  final bool compact;

  /// Icon tint. Use a warning or error colour when the emptiness is a problem.
  final Color tone;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpace.xl,
        vertical: compact ? AppSpace.xl : AppSpace.xxl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: compact ? 52 : 64,
            height: compact ? 52 : 64,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: tone.withValues(alpha: 0.10),
            ),
            child: Icon(icon, size: compact ? 24 : 30, color: tone),
          ),
          SizedBox(height: compact ? AppSpace.md : AppSpace.lg),
          Text(title, style: text.titleMedium, textAlign: TextAlign.center),
          if (message != null) ...[
            const SizedBox(height: AppSpace.xs),
            Text(message!, style: text.bodySmall, textAlign: TextAlign.center),
          ],
          if (action != null) ...[
            SizedBox(height: compact ? AppSpace.md : AppSpace.lg),
            action!,
          ],
        ],
      ),
    );
  }
}

/// A placeholder shown while a list loads, shaped like the content to come.
///
/// Spinners on a blank page make a screen feel slower than it is; a skeleton
/// that matches the eventual layout reads as faster and avoids the jump when
/// content arrives.
class AppListSkeleton extends StatefulWidget {
  const AppListSkeleton({super.key, this.rows = 3, this.rowHeight = 76});

  final int rows;
  final double rowHeight;

  @override
  State<AppListSkeleton> createState() => _AppListSkeletonState();
}

class _AppListSkeletonState extends State<AppListSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final alpha = 0.04 + (_controller.value * 0.05);
        return Column(
          children: [
            for (int i = 0; i < widget.rows; i++)
              Padding(
                padding: EdgeInsets.only(
                  bottom: i == widget.rows - 1 ? 0 : AppSpace.md,
                ),
                child: Container(
                  height: widget.rowHeight,
                  decoration: BoxDecoration(
                    color: AppColors.textPrimary.withValues(alpha: alpha),
                    borderRadius: AppRadius.lgAll,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
