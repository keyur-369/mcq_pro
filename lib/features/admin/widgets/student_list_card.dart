import 'package:flutter/material.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_user_actions_menu.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_user_badges.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_user_list_card.dart';
import 'package:mcq_test_app/models/app_user.dart';

/// Compact, responsive Arctic Ice card representing an enrolled student row
/// on Mobile and Tablet viewports, built on [AdminUserListCard].
class StudentListCard extends StatelessWidget {
  const StudentListCard({
    super.key,
    required this.student,
    this.onToggleStatus,
    this.onViewDetails,
    this.onResetPassword,
    this.onEdit,
  });

  final AppUser student;
  final ValueChanged<bool>? onToggleStatus;
  final VoidCallback? onViewDetails;
  final VoidCallback? onResetPassword;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final displayName =
        (student.name != null && student.name!.trim().isNotEmpty)
        ? student.name!.trim()
        : 'Student';
    final rollNo = (student.rollNo != null && student.rollNo!.trim().isNotEmpty)
        ? student.rollNo!.trim()
        : '-';

    return AdminUserListCard(
      displayName: displayName,
      email: student.email,
      fallbackInitial: 'S',
      isActive: student.isActive,
      onTap: onViewDetails,
      badges: [
        _RollNumberPill(rollNo: rollNo),
        if (student.mustChangePassword) const AdminTempPassBadge(showKeyIcon: true),
      ],
      actionMenu: AdminUserActionsMenu(
        isActive: student.isActive,
        tooltip: 'Student actions',
        detailsLabel: 'View Details',
        editLabel: 'Edit Student',
        resetPasswordLabel: 'Reset Password',
        disableLabel: 'Disable Student',
        enableLabel: 'Enable Student',
        onViewDetails: onViewDetails,
        onEdit: onEdit,
        onResetPassword: onResetPassword,
        onToggleStatus: onToggleStatus,
      ),
    );
  }
}

class _RollNumberPill extends StatelessWidget {
  const _RollNumberPill({required this.rollNo});

  final String rollNo;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFFDCF4FC),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            AppIcons.badgeOutline,
            size: 13,
            color: AdminArcticPalette.oceanBlue,
          ),
          const SizedBox(width: 5),
          Text(
            'Roll #$rollNo',
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: AdminArcticPalette.deepArctic,
            ),
          ),
        ],
      ),
    );
  }
}
