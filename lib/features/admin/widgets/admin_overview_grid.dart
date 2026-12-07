import 'package:flutter/material.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_overview_card.dart';

/// Responsive KPI overview grid:
/// - 4 cards in 1 row when width >= 820px (Desktop & Landscape Tablet)
/// - 2 x 2 grid when width < 820px (Mobile & Portrait Tablet)
class AdminOverviewGrid extends StatelessWidget {
  const AdminOverviewGrid({
    super.key,
    required this.totalStudents,
    required this.activeTeachers,
    required this.publishedTests,
    required this.totalAttempts,
    this.onTapStudents,
    this.onTapTeachers,
  });

  final int totalStudents;
  final int activeTeachers;
  final int publishedTests;
  final int totalAttempts;
  final VoidCallback? onTapStudents;
  final VoidCallback? onTapTeachers;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final useFourColumns = constraints.maxWidth >= 820;
        final gap = useFourColumns ? 16.0 : 12.0;

        final studentsCard = AdminOverviewCard(
          label: 'Students',
          value: '$totalStudents',
          icon: AppIcons.school,
          badgeBackgroundColor: AdminArcticPalette.studentsBadgeBg,
          badgeIconColor: AdminArcticPalette.studentsBadgeIcon,
          illustrationType: AdminOverviewIllustrationType.students,
          onTap: onTapStudents,
        );

        final teachersCard = AdminOverviewCard(
          label: 'Active Teachers',
          value: '$activeTeachers',
          icon: AppIcons.badge,
          badgeBackgroundColor: AdminArcticPalette.teachersBadgeBg,
          badgeIconColor: AdminArcticPalette.teachersBadgeIcon,
          illustrationType: AdminOverviewIllustrationType.teachers,
          onTap: onTapTeachers,
        );

        final testsCard = AdminOverviewCard(
          label: 'Published Tests',
          value: '$publishedTests',
          icon: AppIcons.assignmentDone,
          badgeBackgroundColor: AdminArcticPalette.testsBadgeBg,
          badgeIconColor: AdminArcticPalette.testsBadgeIcon,
          illustrationType: AdminOverviewIllustrationType.tests,
        );

        final attemptsCard = AdminOverviewCard(
          label: 'Total Attempts',
          value: '$totalAttempts',
          icon: AppIcons.analytics,
          badgeBackgroundColor: AdminArcticPalette.attemptsBadgeBg,
          badgeIconColor: AdminArcticPalette.attemptsBadgeIcon,
          illustrationType: AdminOverviewIllustrationType.attempts,
        );

        if (useFourColumns) {
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: studentsCard),
                SizedBox(width: gap),
                Expanded(child: teachersCard),
                SizedBox(width: gap),
                Expanded(child: testsCard),
                SizedBox(width: gap),
                Expanded(child: attemptsCard),
              ],
            ),
          );
        }

        return Column(
          children: [
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: studentsCard),
                  SizedBox(width: gap),
                  Expanded(child: teachersCard),
                ],
              ),
            ),
            SizedBox(height: gap),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: testsCard),
                  SizedBox(width: gap),
                  Expanded(child: attemptsCard),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
