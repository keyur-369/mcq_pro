import 'package:flutter/material.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/core/theme/app_text_styles.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_arctic_card.dart';
import 'package:mcq_test_app/models/app_user.dart';

class StudentCard extends StatelessWidget {
  final AppUser student;
  final ValueChanged<bool>? onToggleStatus;
  final VoidCallback? onViewDetails;
  final VoidCallback? onResetPassword;
  final VoidCallback? onEdit;

  const StudentCard({
    super.key,
    required this.student,
    this.onToggleStatus,
    this.onViewDetails,
    this.onResetPassword,
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final displayName =
        (student.name != null && student.name!.trim().isNotEmpty)
        ? student.name!.trim()
        : 'Student';
    final initial = displayName.isNotEmpty ? displayName[0].toUpperCase() : 'S';
    final rollNo = student.rollNo ?? '-';

    return AdminArcticCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      onTap: onViewDetails,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Avatar
              CircleAvatar(
                radius: 22,
                backgroundColor: student.isActive
                    ? AdminArcticPalette.frostWhite
                    : const Color(0xFFEFF4F7),
                child: Text(
                  initial,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: student.isActive
                        ? AdminArcticPalette.oceanBlue
                        : AdminArcticPalette.textMuted,
                  ),
                ),
              ),
              const SizedBox(width: 14),

              // Student Info: Name, Roll Number, Email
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
                        const SizedBox(width: 8),
                        // Roll Number Badge
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AdminArcticPalette.frostWhite,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: AdminArcticPalette.iceBlue,
                            ),
                          ),
                          child: Text(
                            'Roll #$rollNo',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AdminArcticPalette.oceanBlue,
                            ),
                          ),
                        ),
                        if (student.mustChangePassword) ...[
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
                      student.email,
                      style: AppTextStyles.supporting,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),

              // Active / Disabled Badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: student.isActive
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
                        color: student.isActive
                            ? AdminArcticPalette.success
                            : AdminArcticPalette.error,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      student.isActive ? 'Active' : 'Disabled',
                      style: TextStyle(
                        color: student.isActive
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

          const SizedBox(height: 10),
          const Divider(height: 1, color: AdminArcticPalette.cardBorder),
          const SizedBox(height: 6),

          // Actions: Edit, Reset Pass, Details, Disable / Enable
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
                  label: const Text('Edit'),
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
              if (onResetPassword != null)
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
              if (onViewDetails != null)
                TextButton.icon(
                  onPressed: onViewDetails,
                  icon: const Icon(AppIcons.infoOutline, size: 15),
                  label: const Text('Details'),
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
                onPressed: () => onToggleStatus?.call(!student.isActive),
                icon: Icon(
                  student.isActive
                      ? AppIcons.block
                      : AppIcons.checkCircleOutline,
                  size: 15,
                ),
                label: Text(student.isActive ? 'Disable' : 'Enable'),
                style: TextButton.styleFrom(
                  foregroundColor: student.isActive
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
