import 'package:flutter/material.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';

/// Shared Arctic Ice Active/Disabled status badge used in Teacher & Student
/// cards and Web tables.
class AdminUserStatusBadge extends StatelessWidget {
  const AdminUserStatusBadge({
    super.key,
    required this.isActive,
    this.compact = false,
  });

  final bool isActive;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final color = isActive
        ? AdminArcticPalette.success
        : AdminArcticPalette.error;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: compact ? 9 : 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            isActive ? 'Active' : 'Disabled',
            style: TextStyle(
              color: color,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Shared Arctic Ice amber badge indicating a temporary password must be changed.
class AdminTempPassBadge extends StatelessWidget {
  const AdminTempPassBadge({
    super.key,
    this.label = 'Temp Pass',
    this.showKeyIcon = false,
  });

  final String label;
  final bool showKeyIcon;

  static const Color _amberBg = Color(0xFFFEF3C7);
  static const Color _amberFg = Color(0xFFB45309);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: _amberBg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showKeyIcon) ...[
            const Icon(AppIcons.key, size: 12.5, color: _amberFg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: _amberFg,
            ),
          ),
        ],
      ),
    );
  }
}
