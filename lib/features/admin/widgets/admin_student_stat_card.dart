import 'package:flutter/material.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_user_statistics_card.dart';

enum AdminStudentStatKind { total, active, disabled }

/// Reusable Arctic Ice KPI card for the Students directory header,
/// delegating to the shared [AdminUserStatisticsCard].
class AdminStudentStatCard extends StatelessWidget {
  const AdminStudentStatCard({
    super.key,
    required this.kind,
    required this.value,
  });

  final AdminStudentStatKind kind;
  final int value;

  @override
  Widget build(BuildContext context) {
    final mapped = switch (kind) {
      AdminStudentStatKind.total => AdminUserStatStateKind.total,
      AdminStudentStatKind.active => AdminUserStatStateKind.active,
      AdminStudentStatKind.disabled => AdminUserStatStateKind.disabled,
    };

    return AdminUserStatisticsCard(
      role: AdminUserStatRole.student,
      kind: mapped,
      value: value,
    );
  }
}
