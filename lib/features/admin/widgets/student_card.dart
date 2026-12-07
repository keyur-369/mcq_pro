import 'package:flutter/material.dart';
import 'package:mcq_test_app/features/admin/widgets/student_list_card.dart';
import 'package:mcq_test_app/models/app_user.dart';

/// Backward-compatible wrapper delegating to [StudentListCard].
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
    return StudentListCard(
      student: student,
      onToggleStatus: onToggleStatus,
      onViewDetails: onViewDetails,
      onResetPassword: onResetPassword,
      onEdit: onEdit,
    );
  }
}
