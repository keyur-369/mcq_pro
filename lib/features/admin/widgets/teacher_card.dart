import 'package:flutter/material.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/core/theme/app_text_styles.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_arctic_card.dart';
import 'package:mcq_test_app/models/app_user.dart';

class TeacherCard extends StatelessWidget {
  final AppUser teacher;
  final VoidCallback? onResetPassword;
  final ValueChanged<bool>? onToggleStatus;
  final VoidCallback? onEdit;

  const TeacherCard({
    super.key,
    required this.teacher,
    this.onResetPassword,
    this.onToggleStatus,
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final displayName =
        (teacher.name != null && teacher.name!.trim().isNotEmpty)
        ? teacher.name!.trim()
        : 'Teacher';
    final initial = displayName.isNotEmpty ? displayName[0].toUpperCase() : 'T';

    return AdminArcticCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Avatar with active/inactive halo
              CircleAvatar(
                radius: 22,
                backgroundColor: teacher.isActive
                    ? AdminArcticPalette.frostWhite
                    : const Color(0xFFEFF4F7),
                child: Text(
                  initial,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: teacher.isActive
                        ? AdminArcticPalette.oceanBlue
                        : AdminArcticPalette.textMuted,
                  ),
                ),
              ),
              const SizedBox(width: 14),

              // Teacher Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            displayName,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: AdminArcticPalette.textPrimary,
                              fontFamilyFallback:
                                  AdminArcticPalette.fontFallback,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (teacher.mustChangePassword) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AdminArcticPalette.warning.withValues(
                                alpha: 0.15,
                              ),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'Temp Pass',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: AdminArcticPalette.warning,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      teacher.email,
                      style: AppTextStyles.supporting,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),

              // Active / Disabled Badge
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: teacher.isActive
                      ? AdminArcticPalette.success.withValues(alpha: 0.12)
                      : AdminArcticPalette.error.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: teacher.isActive
                            ? AdminArcticPalette.success
                            : AdminArcticPalette.error,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      teacher.isActive ? 'Active' : 'Disabled',
                      style: TextStyle(
                        color: teacher.isActive
                            ? AdminArcticPalette.success
                            : AdminArcticPalette.error,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),
          const Divider(height: 1, color: AdminArcticPalette.cardBorder),
          const SizedBox(height: 8),

          // Actions
          Wrap(
            alignment: WrapAlignment.end,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 4,
            runSpacing: 2,
            children: [
              if (onEdit != null)
                TextButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(AppIcons.editOutline, size: 15),
                  label: const Text('Edit Scope'),
                  style: TextButton.styleFrom(
                    foregroundColor: AdminArcticPalette.oceanBlue,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    visualDensity: VisualDensity.compact,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
              TextButton.icon(
                onPressed: onResetPassword,
                icon: const Icon(AppIcons.lockReset, size: 15),
                label: const Text('Reset Pass'),
                style: TextButton.styleFrom(
                  foregroundColor: AdminArcticPalette.oceanBlue,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  visualDensity: VisualDensity.compact,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
              TextButton.icon(
                onPressed: () => onToggleStatus?.call(!teacher.isActive),
                icon: Icon(
                  teacher.isActive
                      ? AppIcons.block
                      : AppIcons.checkCircleOutline,
                  size: 15,
                ),
                label: Text(teacher.isActive ? 'Disable' : 'Enable'),
                style: TextButton.styleFrom(
                  foregroundColor: teacher.isActive
                      ? AdminArcticPalette.error
                      : AdminArcticPalette.success,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  visualDensity: VisualDensity.compact,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
