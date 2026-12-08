import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/core/theme/app_text_styles.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_arctic_card.dart';
import 'package:mcq_test_app/features/admin/widgets/student_progress_chart.dart';
import 'package:mcq_test_app/models/app_user.dart';
import 'package:mcq_test_app/models/test.dart';

/// Resolves an appropriate Phosphor icon for a school science/math subject.
IconData studentSubjectIcon(String subject) {
  final s = subject.trim().toLowerCase();
  if (s.contains('phys')) return AppIcons.bolt;
  if (s.contains('chem')) return AppIcons.science;
  if (s.contains('bio')) return AppIcons.biotech;
  if (s.contains('math')) return AppIcons.calculate;
  return AppIcons.menuBook;
}

/// Consistent section header row used across Student Details cards.
class StudentDetailsSectionHeader extends StatelessWidget {
  const StudentDetailsSectionHeader({
    super.key,
    required this.icon,
    required this.title,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AdminArcticPalette.frostWhite,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AdminArcticPalette.segmentedBorder),
          ),
          child: Icon(icon, color: AdminArcticPalette.oceanBlue, size: 18),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.cardTitle.copyWith(
              color: AdminArcticPalette.deepArctic,
            ),
          ),
        ),
        ?trailing,
      ],
    );
  }
}

/// Dark Arctic student summary card with status dot, editable roll chip, and actions.
class StudentProfileCard extends StatelessWidget {
  const StudentProfileCard({
    super.key,
    required this.student,
    required this.onEditRollNumber,
    required this.onResetPassword,
    required this.onToggleStatus,
    required this.onEditStudent,
    this.isMobile = false,
  });

  final AppUser student;
  final VoidCallback onEditRollNumber;
  final VoidCallback onResetPassword;
  final VoidCallback onToggleStatus;
  final VoidCallback onEditStudent;
  final bool isMobile;

  @override
  Widget build(BuildContext context) {
    final active = student.isActive;
    final displayName =
        (student.name != null && student.name!.trim().isNotEmpty)
        ? student.name!.trim()
        : 'Student';
    final initial = displayName.isNotEmpty ? displayName[0].toUpperCase() : 'S';
    final rollText = (student.rollNo != null && student.rollNo!.trim().isNotEmpty)
        ? student.rollNo!.trim()
        : '-';

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            AdminArcticPalette.deepArctic,
            AdminArcticPalette.oceanBlue,
            Color(0xFF176684),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(isMobile ? 18 : 20),
        boxShadow: [
          BoxShadow(
            color: AdminArcticPalette.deepArctic.withValues(alpha: 0.16),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: EdgeInsets.all(isMobile ? 16 : 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(2.5),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.24),
                ),
                child: CircleAvatar(
                  radius: isMobile ? 25 : 28,
                  backgroundColor: Colors.white,
                  child: Text(
                    initial,
                    style: TextStyle(
                      fontSize: isMobile ? 21 : 23,
                      fontWeight: FontWeight.w800,
                      color: active
                          ? AdminArcticPalette.deepArctic
                          : AdminArcticPalette.textMuted,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: isMobile ? 18 : 19.5,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        height: 1.2,
                        fontFamilyFallback: AdminArcticPalette.fontFallback,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      student.email,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Colors.white.withValues(alpha: 0.86),
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _ProfilePillChip(
                icon: AppIcons.badgeOutline,
                text: 'Roll #$rollText',
                trailingIcon: AppIcons.edit,
                onTap: onEditRollNumber,
              ),
              _ProfileStatusPill(isActive: active),
              if (student.mustChangePassword)
                const _ProfilePillChip(
                  icon: AppIcons.key,
                  text: 'Temp password',
                ),
            ],
          ),
          const SizedBox(height: 16),
          StudentAccountActions(
            isActive: active,
            onResetPassword: onResetPassword,
            onToggleStatus: onToggleStatus,
            onEditStudent: onEditStudent,
          ),
        ],
      ),
    );
  }
}

class _ProfilePillChip extends StatelessWidget {
  const _ProfilePillChip({
    required this.icon,
    required this.text,
    this.trailingIcon,
    this.onTap,
  });

  final IconData icon;
  final String text;
  final IconData? trailingIcon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final pill = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5.5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13.5, color: Colors.white),
          const SizedBox(width: 5),
          Text(
            text,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          if (trailingIcon != null) ...[
            const SizedBox(width: 5),
            Icon(
              trailingIcon,
              size: 12,
              color: Colors.white.withValues(alpha: 0.9),
            ),
          ],
        ],
      ),
    );

    if (onTap == null) return pill;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: pill,
      ),
    );
  }
}

class _ProfileStatusPill extends StatelessWidget {
  const _ProfileStatusPill({required this.isActive});

  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final dotColor = isActive
        ? const Color(0xFF4ADE80)
        : const Color(0xFFF87171);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5.5),
      decoration: BoxDecoration(
        color: (isActive ? AdminArcticPalette.success : AdminArcticPalette.error)
            .withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: (isActive ? AdminArcticPalette.success : AdminArcticPalette.error)
              .withValues(alpha: 0.5),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: dotColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            isActive ? 'Active' : 'Disabled',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

/// Account management actions inside [StudentProfileCard].
class StudentAccountActions extends StatelessWidget {
  const StudentAccountActions({
    super.key,
    required this.isActive,
    required this.onResetPassword,
    required this.onToggleStatus,
    required this.onEditStudent,
  });

  final bool isActive;
  final VoidCallback onResetPassword;
  final VoidCallback onToggleStatus;
  final VoidCallback onEditStudent;

  @override
  Widget build(BuildContext context) {
    final resetBtn = OutlinedButton.icon(
      onPressed: onResetPassword,
      icon: const Icon(AppIcons.lockOutline, size: 17),
      label: const FittedBox(
        fit: BoxFit.scaleDown,
        child: Text('Reset Password', maxLines: 1),
      ),
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 44),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.6)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );

    final statusBtn = ElevatedButton.icon(
      onPressed: onToggleStatus,
      icon: Icon(
        isActive ? AppIcons.block : AppIcons.checkCircleOutline,
        size: 17,
      ),
      label: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(isActive ? 'Disable' : 'Enable', maxLines: 1),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: isActive
            ? const Color(0xFFFFF5F5)
            : const Color(0xFFECFDF5),
        foregroundColor: isActive
            ? AdminArcticPalette.error
            : AdminArcticPalette.success,
        elevation: 0,
        minimumSize: const Size(0, 44),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 240) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  resetBtn,
                  const SizedBox(height: 8),
                  statusBtn,
                ],
              );
            }
            return Row(
              children: [
                Expanded(child: resetBtn),
                const SizedBox(width: 10),
                Expanded(child: statusBtn),
              ],
            );
          },
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: onEditStudent,
            icon: const Icon(AppIcons.edit, size: 17),
            label: const Text(
              'Edit Student Data',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white.withValues(alpha: 0.18),
              foregroundColor: Colors.white,
              elevation: 0,
              minimumSize: const Size(0, 44),
              side: BorderSide(color: Colors.white.withValues(alpha: 0.36)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            ),
          ),
        ),
      ],
    );
  }
}

/// Single academic metadata box allowing complete wrapping without truncation.
class AcademicInfoTile extends StatelessWidget {
  const AcademicInfoTile({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
      decoration: BoxDecoration(
        color: AdminArcticPalette.frostWhite.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AdminArcticPalette.cardBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(icon, size: 17, color: AdminArcticPalette.oceanBlue),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AdminArcticPalette.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 2,
                  softWrap: true,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AdminArcticPalette.deepArctic,
                    height: 1.25,
                    fontFamilyFallback: AdminArcticPalette.fontFallback,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact Arctic Ice pill badge displaying one enrolled student subject.
class EnrolledSubjectChip extends StatelessWidget {
  const EnrolledSubjectChip({super.key, required this.subject});

  final String subject;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: AdminArcticPalette.frostWhite,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AdminArcticPalette.segmentedBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            studentSubjectIcon(subject),
            size: 13.5,
            color: AdminArcticPalette.oceanBlue,
          ),
          const SizedBox(width: 6),
          Text(
            subject,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AdminArcticPalette.oceanBlue,
            ),
          ),
        ],
      ),
    );
  }
}

/// White Academic Profile & Enrolled Subjects card (optionally collapsible on Mobile).
class AcademicProfileCard extends StatelessWidget {
  const AcademicProfileCard({
    super.key,
    required this.student,
    required this.onEditStudent,
    this.collapsible = false,
    this.isExpanded = true,
    this.onToggleExpanded,
    this.isMobile = false,
  });

  final AppUser student;
  final VoidCallback onEditStudent;
  final bool collapsible;
  final bool isExpanded;
  final VoidCallback? onToggleExpanded;
  final bool isMobile;

  List<Widget> _buildTileList() {
    return [
      AcademicInfoTile(
        icon: AppIcons.classRoom,
        label: 'Standard',
        value: 'Std ${student.studentClass ?? "-"}',
      ),
      AcademicInfoTile(
        icon: AppIcons.groups,
        label: 'Division',
        value: 'Div ${student.division ?? "-"}',
      ),
      AcademicInfoTile(
        icon: AppIcons.translate,
        label: 'Medium',
        value: '${student.medium ?? "English"} Medium',
      ),
      if (student.studentGroup != null && student.studentGroup!.isNotEmpty)
        AcademicInfoTile(
          icon: AppIcons.scienceOutline,
          label: 'Group',
          value: student.studentGroup!,
        ),
      if (student.institution != null && student.institution!.isNotEmpty)
        AcademicInfoTile(
          icon: AppIcons.institutionOutline,
          label: 'Tuition / School',
          value: student.institution!,
        ),
      if (student.academicYear != null && student.academicYear!.isNotEmpty)
        AcademicInfoTile(
          icon: AppIcons.eventNote,
          label: 'Academic Year',
          value: student.academicYear!,
        ),
    ];
  }

  Widget _buildBody() {
    final tiles = _buildTileList();
    final subjects = student.enrolledSubjects;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            final twoColumns = constraints.maxWidth >= 250;
            if (!twoColumns) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (int i = 0; i < tiles.length; i++) ...[
                    tiles[i],
                    if (i < tiles.length - 1) const SizedBox(height: 10),
                  ],
                ],
              );
            }

            final rows = <Widget>[];
            for (int i = 0; i < tiles.length; i += 2) {
              final left = tiles[i];
              final right = i + 1 < tiles.length ? tiles[i + 1] : null;
              rows.add(
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: left),
                      const SizedBox(width: 10),
                      Expanded(child: right ?? const SizedBox.shrink()),
                    ],
                  ),
                ),
              );
              if (i + 2 < tiles.length) {
                rows.add(const SizedBox(height: 10));
              }
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: rows,
            );
          },
        ),
        if (subjects.isNotEmpty) ...[
          const SizedBox(height: 16),
          const Row(
            children: [
              Icon(
                AppIcons.menuBook,
                size: 16,
                color: AdminArcticPalette.oceanBlue,
              ),
              SizedBox(width: 7),
              Text(
                'Enrolled Subjects',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: AdminArcticPalette.deepArctic,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final sub in subjects) EnrolledSubjectChip(subject: sub),
            ],
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final editButton = IconButton(
      icon: const Icon(
        AppIcons.editOutline,
        size: 19,
        color: AdminArcticPalette.oceanBlue,
      ),
      tooltip: 'Edit Student Data',
      onPressed: onEditStudent,
      constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
      visualDensity: VisualDensity.compact,
    );

    final header = StudentDetailsSectionHeader(
      icon: AppIcons.school,
      title: 'Academic Profile',
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!collapsible || isExpanded) editButton,
          if (collapsible) ...[
            const SizedBox(width: 4),
            AnimatedRotation(
              turns: isExpanded ? 0.25 : 0.0,
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              child: const Icon(
                AppIcons.chevronRight,
                size: 22,
                color: AdminArcticPalette.oceanBlue,
              ),
            ),
          ],
        ],
      ),
    );

    return AdminArcticCard(
      radius: isMobile ? 18 : 20,
      padding: EdgeInsets.all(isMobile ? 14 : 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (collapsible)
            InkWell(
              onTap: onToggleExpanded,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: header,
              ),
            )
          else
            header,
          if (!collapsible || isExpanded) _buildBody(),
        ],
      ),
    );
  }
}

/// Circular & horizontal completion progress bar synchronized to the same completion ratio.
class TestCompletionIndicator extends StatelessWidget {
  const TestCompletionIndicator({
    super.key,
    required this.completion,
    required this.completionPct,
    required this.attemptedCount,
    required this.eligibleCount,
    required this.pendingCount,
    required this.headline,
    required this.subtitle,
    required this.headlineColor,
    required this.isMobile,
  });

  final double completion;
  final int completionPct;
  final int attemptedCount;
  final int eligibleCount;
  final int pendingCount;
  final String headline;
  final String subtitle;
  final Color headlineColor;
  final bool isMobile;

  @override
  Widget build(BuildContext context) {
    final activeArcColor = eligibleCount > 0 && completion >= 1.0
        ? AdminArcticPalette.success
        : AdminArcticPalette.oceanBlue;

    final ring = SizedBox(
      width: isMobile ? 74 : 84,
      height: isMobile ? 74 : 84,
      child: Stack(
        alignment: Alignment.center,
        children: [
          const SizedBox.expand(
            child: CircularProgressIndicator(
              value: 1,
              strokeWidth: 7.5,
              valueColor: AlwaysStoppedAnimation<Color>(
                AdminArcticPalette.frostWhite,
              ),
            ),
          ),
          SizedBox.expand(
            child: CircularProgressIndicator(
              value: completion,
              strokeWidth: 7.5,
              strokeCap: StrokeCap.round,
              valueColor: AlwaysStoppedAnimation<Color>(activeArcColor),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$completionPct%',
                style: TextStyle(
                  fontSize: isMobile ? 16 : 18,
                  fontWeight: FontWeight.w800,
                  color: AdminArcticPalette.deepArctic,
                  height: 1.05,
                ),
              ),
              const Text(
                'done',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: AdminArcticPalette.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            ring,
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    headline,
                    style: TextStyle(
                      fontSize: isMobile ? 17 : 19,
                      fontWeight: FontWeight.w800,
                      color: headlineColor,
                      height: 1.2,
                      fontFamilyFallback: AdminArcticPalette.fontFallback,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AdminArcticPalette.textSecondary,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            const Text(
              'Completion Progress',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AdminArcticPalette.textSecondary,
              ),
            ),
            const Spacer(),
            Text(
              '$attemptedCount of $eligibleCount ($completionPct%)',
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: AdminArcticPalette.oceanBlue,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          height: 9,
          decoration: BoxDecoration(
            color: AdminArcticPalette.frostWhite,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: AdminArcticPalette.cardBorder),
          ),
          clipBehavior: Clip.antiAlias,
          child: Align(
            alignment: Alignment.centerLeft,
            child: completion <= 0
                ? const SizedBox.shrink()
                : FractionallySizedBox(
                    widthFactor: completion,
                    heightFactor: 1,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: eligibleCount > 0 && completion >= 1.0
                              ? const [
                                  AdminArcticPalette.success,
                                  Color(0xFF22C55E),
                                ]
                              : const [
                                  AdminArcticPalette.oceanBlue,
                                  AdminArcticPalette.arcticBlue,
                                ],
                        ),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}

/// Compact clickable metric card for Pending Tests, Attempted Tests, or Eligible Tests.
class TestMetricCard extends StatelessWidget {
  const TestMetricCard({
    super.key,
    required this.title,
    required this.value,
    required this.subtitle,
    required this.color,
    required this.icon,
    this.onTap,
  });

  final String title;
  final String value;
  final String subtitle;
  final Color color;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(14);

    return Material(
      color: color.withValues(alpha: 0.08),
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: color.withValues(alpha: 0.24)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Icon(icon, size: 17, color: color),
                  const Spacer(),
                  if (onTap != null)
                    Icon(
                      AppIcons.chevronRight,
                      size: 14,
                      color: color.withValues(alpha: 0.75),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                value,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: color,
                  height: 1.05,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                title,
                maxLines: 2,
                softWrap: true,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: AdminArcticPalette.deepArctic,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w500,
                  color: AdminArcticPalette.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Subject chip showing dynamic pending test count badge in amber.
class PendingSubjectChip extends StatelessWidget {
  const PendingSubjectChip({
    super.key,
    required this.subject,
    required this.count,
  });

  final String subject;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 5, 5, 5),
      decoration: BoxDecoration(
        color: AdminArcticPalette.warning.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AdminArcticPalette.warning.withValues(alpha: 0.28),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            subject,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AdminArcticPalette.deepArctic,
            ),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: AdminArcticPalette.warning,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '$count',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// White analytics card showing completion indicators, metric tiles, and pending subjects.
class TestAvailabilityCard extends StatelessWidget {
  const TestAvailabilityCard({
    super.key,
    required this.student,
    required this.attemptedCount,
    required this.pendingCount,
    required this.eligibleCount,
    required this.pendingBySubject,
    required this.onSelectPendingTab,
    required this.onSelectAttemptedTab,
    this.isMobile = false,
  });

  final AppUser student;
  final int attemptedCount;
  final int pendingCount;
  final int eligibleCount;
  final Map<String, int> pendingBySubject;
  final VoidCallback onSelectPendingTab;
  final VoidCallback onSelectAttemptedTab;
  final bool isMobile;

  @override
  Widget build(BuildContext context) {
    final completion = eligibleCount > 0
        ? (attemptedCount / eligibleCount).clamp(0.0, 1.0)
        : 0.0;
    final completionPct = (completion * 100).round();

    final firstName = (student.name ?? '').trim().split(' ').first;
    final who = firstName.isEmpty ? 'This student' : firstName;

    final String headline;
    final String subtitle;
    final Color headColor;
    if (eligibleCount == 0) {
      headline = 'No tests published yet';
      subtitle =
          'There are no published tests for Std ${student.studentClass ?? "-"} '
          '${student.division ?? ""} yet.';
      headColor = AdminArcticPalette.textSecondary;
    } else if (pendingCount == 0) {
      headline = 'All eligible tests completed';
      subtitle =
          '$who has attempted all $eligibleCount published tests for this class.';
      headColor = AdminArcticPalette.success;
    } else {
      headline = '$pendingCount test${pendingCount == 1 ? "" : "s"} pending';
      subtitle =
          '$who has attempted $attemptedCount of $eligibleCount tests available to Std '
          '${student.studentClass ?? "-"}'
          '${(student.division ?? "").isNotEmpty ? " • Div ${student.division}" : ""}.';
      headColor = const Color(0xFFD97706);
    }

    final pendingMetric = TestMetricCard(
      title: 'Pending Tests',
      value: '$pendingCount',
      subtitle: 'Not attempted',
      color: AdminArcticPalette.warning,
      icon: AppIcons.pendingActions,
      onTap: onSelectPendingTab,
    );

    final attemptedMetric = TestMetricCard(
      title: 'Attempted Tests',
      value: '$attemptedCount',
      subtitle: 'Completed',
      color: AdminArcticPalette.arcticBlue,
      icon: AppIcons.checkCircleOutline,
      onTap: onSelectAttemptedTab,
    );

    final eligibleMetric = TestMetricCard(
      title: 'Eligible Tests',
      value: '$eligibleCount',
      subtitle: 'Total for class',
      color: AdminArcticPalette.oceanBlue,
      icon: AppIcons.menuBook,
    );

    return AdminArcticCard(
      radius: isMobile ? 18 : 20,
      padding: EdgeInsets.all(isMobile ? 16 : 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const StudentDetailsSectionHeader(
            icon: AppIcons.assessment,
            title: 'Test Availability',
          ),
          const SizedBox(height: 16),
          TestCompletionIndicator(
            completion: completion,
            completionPct: completionPct,
            attemptedCount: attemptedCount,
            eligibleCount: eligibleCount,
            pendingCount: pendingCount,
            headline: headline,
            subtitle: subtitle,
            headlineColor: headColor,
            isMobile: isMobile,
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth >= 315) {
                return IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: pendingMetric),
                      const SizedBox(width: 10),
                      Expanded(child: attemptedMetric),
                      const SizedBox(width: 10),
                      Expanded(child: eligibleMetric),
                    ],
                  ),
                );
              }

              final twoColW = math.max(120.0, (constraints.maxWidth - 10) / 2);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(width: twoColW, child: pendingMetric),
                        const SizedBox(width: 10),
                        SizedBox(width: twoColW, child: attemptedMetric),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  eligibleMetric,
                ],
              );
            },
          ),
          if (pendingBySubject.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text(
              'Pending by Subject',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AdminArcticPalette.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: pendingBySubject.entries
                  .map(
                    (e) => PendingSubjectChip(subject: e.key, count: e.value),
                  )
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }
}

/// Performance Trend card wrapping [StudentProgressChart] with optional mobile expand/collapse.
class PerformanceTrendCard extends StatelessWidget {
  const PerformanceTrendCard({
    super.key,
    required this.dataPoints,
    this.collapsible = false,
    this.isExpanded = true,
    this.onToggleExpanded,
    this.isMobile = false,
  });

  final List<ProgressPoint> dataPoints;
  final bool collapsible;
  final bool isExpanded;
  final VoidCallback? onToggleExpanded;
  final bool isMobile;

  @override
  Widget build(BuildContext context) {
    final header = StudentDetailsSectionHeader(
      icon: AppIcons.showChart,
      title: 'Performance Trend',
      trailing: collapsible
          ? AnimatedRotation(
              turns: isExpanded ? 0.25 : 0.0,
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              child: const Icon(
                AppIcons.chevronRight,
                size: 22,
                color: AdminArcticPalette.oceanBlue,
              ),
            )
          : null,
    );

    return AdminArcticCard(
      radius: isMobile ? 18 : 20,
      padding: EdgeInsets.all(isMobile ? 14 : 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (collapsible)
            InkWell(
              onTap: onToggleExpanded,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: header,
              ),
            )
          else
            header,
          if (!collapsible || isExpanded) ...[
            const SizedBox(height: 14),
            StudentProgressChart(dataPoints: dataPoints, embedded: true),
          ],
        ],
      ),
    );
  }
}

/// Compact modern segmented toggle between Pending Tests and Attempted Tests.
class StudentTestSegmentedControl extends StatelessWidget {
  const StudentTestSegmentedControl({
    super.key,
    required this.selectedIndex,
    required this.pendingCount,
    required this.attemptedCount,
    required this.onSelectTab,
  });

  final int selectedIndex;
  final int pendingCount;
  final int attemptedCount;
  final ValueChanged<int> onSelectTab;

  @override
  Widget build(BuildContext context) {
    Widget buildSegment({
      required int index,
      required IconData icon,
      required String label,
      required int count,
      required Color activeBadgeBg,
    }) {
      final selected = selectedIndex == index;
      return Expanded(
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(11),
          child: InkWell(
            onTap: () => onSelectTab(index),
            borderRadius: BorderRadius.circular(11),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              decoration: BoxDecoration(
                color: selected
                    ? AdminArcticPalette.oceanBlue
                    : AdminArcticPalette.frostWhite,
                borderRadius: BorderRadius.circular(11),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      icon,
                      size: 16,
                      color: selected
                          ? Colors.white
                          : AdminArcticPalette.deepArctic,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      label,
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: selected
                            ? Colors.white
                            : AdminArcticPalette.deepArctic,
                        fontFamilyFallback: AdminArcticPalette.fontFallback,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? activeBadgeBg
                            : AdminArcticPalette.cardBorder.withValues(
                                alpha: 0.75,
                              ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$count',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: selected
                              ? Colors.white
                              : AdminArcticPalette.deepArctic,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AdminArcticPalette.frostWhite,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AdminArcticPalette.cardBorder),
      ),
      child: Row(
        children: [
          buildSegment(
            index: 0,
            icon: AppIcons.pendingActions,
            label: 'Pending Tests',
            count: pendingCount,
            activeBadgeBg: AdminArcticPalette.warning,
          ),
          const SizedBox(width: 4),
          buildSegment(
            index: 1,
            icon: AppIcons.taskAlt,
            label: 'Attempted Tests',
            count: attemptedCount,
            activeBadgeBg: Colors.white.withValues(alpha: 0.24),
          ),
        ],
      ),
    );
  }
}

/// Expandable subject group displaying test cards in a responsive 1-column or 2-column grid.
class ExpandableSubjectSection extends StatelessWidget {
  const ExpandableSubjectSection({
    super.key,
    required this.subject,
    required this.countLabel,
    required this.isExpanded,
    required this.onToggle,
    required this.children,
    this.isPending = true,
  });

  final String subject;
  final String countLabel;
  final bool isExpanded;
  final VoidCallback onToggle;
  final List<Widget> children;
  final bool isPending;

  @override
  Widget build(BuildContext context) {
    final countBg = isPending
        ? AdminArcticPalette.warning.withValues(alpha: 0.14)
        : AdminArcticPalette.frostWhite;
    final countFg = isPending
        ? const Color(0xFFB45309)
        : AdminArcticPalette.oceanBlue;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AdminArcticPalette.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AdminArcticPalette.cardBorder),
        boxShadow: AdminArcticPalette.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.vertical(
              top: const Radius.circular(16),
              bottom: Radius.circular(isExpanded ? 0 : 16),
            ),
            child: InkWell(
              onTap: onToggle,
              borderRadius: BorderRadius.vertical(
                top: const Radius.circular(16),
                bottom: Radius.circular(isExpanded ? 0 : 16),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: AdminArcticPalette.frostWhite,
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(
                          color: AdminArcticPalette.segmentedBorder,
                        ),
                      ),
                      child: Icon(
                        studentSubjectIcon(subject),
                        size: 16,
                        color: AdminArcticPalette.oceanBlue,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        subject,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: AdminArcticPalette.deepArctic,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3.5,
                      ),
                      decoration: BoxDecoration(
                        color: countBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        countLabel,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: countFg,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    AnimatedRotation(
                      turns: isExpanded ? 0.5 : 0.0,
                      duration: const Duration(milliseconds: 180),
                      curve: Curves.easeOutCubic,
                      child: const Icon(
                        AppIcons.arrowDropDown,
                        size: 20,
                        color: AdminArcticPalette.oceanBlue,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (isExpanded) ...[
            const Divider(
              height: 1,
              color: AdminArcticPalette.innerPanelBorder,
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final useTwoCols = constraints.maxWidth >= 560;
                  if (!useTwoCols) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (int i = 0; i < children.length; i++) ...[
                          children[i],
                          if (i < children.length - 1)
                            const SizedBox(height: 10),
                        ],
                      ],
                    );
                  }

                  final rows = <Widget>[];
                  for (int i = 0; i < children.length; i += 2) {
                    final left = children[i];
                    final right = i + 1 < children.length
                        ? children[i + 1]
                        : null;
                    rows.add(
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: left),
                            const SizedBox(width: 10),
                            Expanded(child: right ?? const SizedBox.shrink()),
                          ],
                        ),
                      ),
                    );
                    if (i + 2 < children.length) {
                      rows.add(const SizedBox(height: 10));
                    }
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: rows,
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Compact Arctic test card supporting both Pending and Attempted states.
class StudentTestCard extends StatelessWidget {
  const StudentTestCard.pending({
    super.key,
    required this.test,
  }) : isPending = true,
       score = 0,
       totalQuestions = 0,
       percentage = 0,
       submittedAt = null,
       subjectLabel = null,
       standardLabel = null,
       onTap = null,
       _topicOverride = null;

  const StudentTestCard.attempted({
    super.key,
    required this.subjectLabel,
    required this.standardLabel,
    required String topic,
    required this.score,
    required this.totalQuestions,
    required this.percentage,
    required this.submittedAt,
    required this.onTap,
    this.test,
  }) : isPending = false,
       _topicOverride = topic;

  final bool isPending;
  final Test? test;
  final String? subjectLabel;
  final String? standardLabel;
  final int score;
  final int totalQuestions;
  final double percentage;
  final DateTime? submittedAt;
  final VoidCallback? onTap;
  final String? _topicOverride;

  Color _scoreColor(double pct) {
    if (pct >= 75) return AdminArcticPalette.success;
    if (pct >= 40) return AdminArcticPalette.warning;
    return AdminArcticPalette.error;
  }

  @override
  Widget build(BuildContext context) {
    if (isPending && test != null) {
      return _buildPendingCard(test!);
    }
    return _buildAttemptedCard();
  }

  Widget _buildPendingCard(Test item) {
    return Container(
      decoration: BoxDecoration(
        color: AdminArcticPalette.innerPanelSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AdminArcticPalette.cardBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 4, color: AdminArcticPalette.warning),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(13),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                item.topic,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  color: AdminArcticPalette.deepArctic,
                                  height: 1.28,
                                  fontFamilyFallback:
                                      AdminArcticPalette.fontFallback,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3.5,
                              ),
                              decoration: BoxDecoration(
                                color: AdminArcticPalette.warning.withValues(
                                  alpha: 0.14,
                                ),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                'Pending',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFFB45309),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Std ${item.studentClass} • ${item.medium}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: AdminArcticPalette.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _MetaPill(
                          icon: AppIcons.timerOutline,
                          label: '${item.duration} mins',
                          color: AdminArcticPalette.textSecondary,
                        ),
                        _MetaPill(
                          icon: AppIcons.signalBars,
                          label: item.level,
                          color: AdminArcticPalette.textSecondary,
                        ),
                        if (item.testCode != null &&
                            item.testCode!.trim().isNotEmpty)
                          _MetaPill(
                            icon: AppIcons.tag,
                            label: item.testCode!.trim(),
                            color: AdminArcticPalette.oceanBlue,
                            bgColor: AdminArcticPalette.frostWhite,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAttemptedCard() {
    final topic = test?.topic ?? _topicOverride ?? 'MCQ Test';
    final sub = test?.subject ?? subjectLabel ?? 'General';
    final std = test?.studentClass ?? standardLabel ?? '11';
    final medium = test?.medium;
    final statusColor = _scoreColor(percentage);

    return Material(
      color: AdminArcticPalette.innerPanelSurface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        hoverColor: AdminArcticPalette.frostWhite.withValues(alpha: 0.7),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AdminArcticPalette.cardBorder),
          ),
          clipBehavior: Clip.antiAlias,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: 4, color: statusColor),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(13),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    topic,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                      color: AdminArcticPalette.deepArctic,
                                      height: 1.28,
                                      fontFamilyFallback:
                                          AdminArcticPalette.fontFallback,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    medium != null && medium.isNotEmpty
                                        ? '$sub • Std $std • $medium'
                                        : '$sub • Std $std',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w500,
                                      color: AdminArcticPalette.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: statusColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '${percentage.round()}% (${totalQuestions > 0 ? "$score/$totalQuestions" : "$score"})',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: statusColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (test != null)
                              _MetaPill(
                                icon: AppIcons.timerOutline,
                                label: '${test!.duration} mins',
                                color: AdminArcticPalette.textSecondary,
                              ),
                            if (test?.testCode != null &&
                                test!.testCode!.trim().isNotEmpty)
                              _MetaPill(
                                icon: AppIcons.tag,
                                label: test!.testCode!.trim(),
                                color: AdminArcticPalette.oceanBlue,
                                bgColor: AdminArcticPalette.frostWhite,
                              ),
                            if (submittedAt != null)
                              _MetaPill(
                                icon: AppIcons.schedule,
                                label: DateFormat('dd MMM yyyy').format(submittedAt!),
                                color: AdminArcticPalette.textSecondary,
                              ),
                            const _MetaPill(
                              icon: AppIcons.chevronRight,
                              label: 'Review',
                              color: AdminArcticPalette.oceanBlue,
                              bgColor: AdminArcticPalette.frostWhite,
                              iconTrailing: true,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({
    required this.icon,
    required this.label,
    required this.color,
    this.bgColor,
    this.iconTrailing = false,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color? bgColor;
  final bool iconTrailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor ?? color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: iconTrailing
            ? [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
                const SizedBox(width: 2),
                Icon(icon, size: 12.5, color: color),
              ]
            : [
                Icon(icon, size: 12, color: color),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ],
      ),
    );
  }
}
