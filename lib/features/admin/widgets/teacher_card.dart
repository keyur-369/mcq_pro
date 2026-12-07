import 'package:flutter/material.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_user_actions_menu.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_user_badges.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_user_list_card.dart';
import 'package:mcq_test_app/models/app_user.dart';
import 'package:mcq_test_app/models/teacher_assignment.dart';

/// Compact, responsive Arctic Ice card representing a registered teacher
/// on Mobile and Tablet viewports, visually unified with [StudentListCard].
class TeacherListCard extends StatelessWidget {
  const TeacherListCard({
    super.key,
    required this.teacher,
    this.assignments = const [],
    this.onViewDetails,
    this.onResetPassword,
    this.onToggleStatus,
    this.onEdit,
  });

  final AppUser teacher;
  final List<TeacherAssignment> assignments;
  final VoidCallback? onViewDetails;
  final VoidCallback? onResetPassword;
  final ValueChanged<bool>? onToggleStatus;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final displayName =
        (teacher.name != null && teacher.name!.trim().isNotEmpty)
        ? teacher.name!.trim()
        : 'Teacher';

    final institution = (teacher.institution ?? '').trim();
    final subjects = assignments
        .map((a) => a.subject.trim())
        .where((s) => s.isNotEmpty)
        .toSet()
        .toList();

    final badges = <Widget>[
      if (institution.isNotEmpty)
        _TeacherMetaPill(icon: AppIcons.institution, label: institution),
      if (subjects.isNotEmpty)
        _TeacherMetaPill(
          icon: AppIcons.menuBook,
          label: subjects.length > 2
              ? '${subjects.take(2).join(', ')} +${subjects.length - 2}'
              : subjects.join(', '),
        ),
      if (teacher.mustChangePassword)
        const AdminTempPassBadge(showKeyIcon: true),
    ];

    return AdminUserListCard(
      displayName: displayName,
      email: teacher.email,
      fallbackInitial: 'T',
      isActive: teacher.isActive,
      nameMaxLines: 2,
      emailMaxLines: 2,
      onTap: onViewDetails,
      badges: badges,
      actionMenu: AdminUserActionsMenu(
        isActive: teacher.isActive,
        tooltip: 'Teacher actions',
        detailsLabel: 'View Details',
        editLabel: 'Edit Scope',
        resetPasswordLabel: 'Reset Password',
        disableLabel: 'Disable Teacher',
        enableLabel: 'Enable Teacher',
        onViewDetails: onViewDetails,
        onEdit: onEdit,
        onResetPassword: onResetPassword,
        onToggleStatus: onToggleStatus,
      ),
    );
  }
}

/// Backward-compatible wrapper delegating to [TeacherListCard].
class TeacherCard extends StatelessWidget {
  final AppUser teacher;
  final List<TeacherAssignment> assignments;
  final VoidCallback? onViewDetails;
  final VoidCallback? onResetPassword;
  final ValueChanged<bool>? onToggleStatus;
  final VoidCallback? onEdit;

  const TeacherCard({
    super.key,
    required this.teacher,
    this.assignments = const [],
    this.onViewDetails,
    this.onResetPassword,
    this.onToggleStatus,
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return TeacherListCard(
      teacher: teacher,
      assignments: assignments,
      onViewDetails: onViewDetails,
      onResetPassword: onResetPassword,
      onToggleStatus: onToggleStatus,
      onEdit: onEdit,
    );
  }
}

class _TeacherMetaPill extends StatelessWidget {
  const _TeacherMetaPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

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
          Icon(icon, size: 12.5, color: AdminArcticPalette.oceanBlue),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: AdminArcticPalette.deepArctic,
                fontFamilyFallback: AdminArcticPalette.fontFallback,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
