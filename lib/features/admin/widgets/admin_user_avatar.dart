import 'package:flutter/material.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';

/// Shared Arctic Ice initials avatar for Admin Teachers & Students cards and tables.
class AdminUserAvatar extends StatelessWidget {
  const AdminUserAvatar({
    super.key,
    required this.name,
    required this.fallbackInitial,
    this.isActive = true,
    this.size = 48.0,
    this.borderRadius = 14.0,
    this.isCircular = false,
  });

  final String? name;
  final String fallbackInitial;
  final bool isActive;
  final double size;
  final double borderRadius;
  final bool isCircular;

  @override
  Widget build(BuildContext context) {
    final trimmed = name?.trim() ?? '';
    final initial = trimmed.isNotEmpty
        ? trimmed[0].toUpperCase()
        : fallbackInitial;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: isActive ? const Color(0xFFD5F1FC) : const Color(0xFFEFF4F7),
        shape: isCircular ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: isCircular ? null : BorderRadius.circular(borderRadius),
      ),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: TextStyle(
          fontSize: size * 0.41,
          fontWeight: FontWeight.w800,
          color: isActive
              ? AdminArcticPalette.deepArctic
              : AdminArcticPalette.textMuted,
        ),
      ),
    );
  }
}
