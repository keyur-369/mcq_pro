import 'package:flutter/material.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_arctic_card.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_overview_card.dart';
import 'package:mcq_test_app/features/admin/widgets/study_material_filters.dart';
import 'package:mcq_test_app/models/study_material.dart';

class StudyMaterialStatisticsGrid extends StatelessWidget {
  const StudyMaterialStatisticsGrid({
    super.key,
    required this.materials,
    required this.loading,
  });

  final List<StudyMaterial> materials;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final totals = <StudyResourceType, int>{};
    for (final material in materials) {
      totals.update(
        StudyResourceType.of(material),
        (count) => count + 1,
        ifAbsent: () => 1,
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 720 ? 4 : 2;
        const gap = 12.0;
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
        final height = 80 + MediaQuery.textScalerOf(context).scale(40);
        Widget tile(Widget child) =>
            SizedBox(width: width, height: height, child: child);
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: loading
              ? List.generate(
                  4,
                  (_) => tile(const StudyMaterialSkeleton(compact: true)),
                )
              : [
                  tile(
                    AdminOverviewCard(
                      label: 'Total Materials',
                      value: '${materials.length}',
                      icon: Icons.library_books_outlined,
                      badgeBackgroundColor: AdminArcticPalette.frostWhite,
                      badgeIconColor: AdminArcticPalette.oceanBlue,
                    ),
                  ),
                  for (final type in StudyResourceType.values)
                    tile(
                      AdminOverviewCard(
                        label: type.statLabel,
                        value: '${totals[type] ?? 0}',
                        icon: type.icon,
                        iconWidget: StudyMaterialTypeIcon(type: type, size: 20),
                        badgeBackgroundColor: _resourceBackground(type),
                        badgeIconColor: AdminArcticPalette.oceanBlue,
                      ),
                    ),
                ],
        );
      },
    );
  }
}

Color _resourceBackground(StudyResourceType type) => switch (type) {
  StudyResourceType.youtube => const Color(0xFFFFECEC),
  StudyResourceType.drive => const Color(0xFFE8F7EE),
  StudyResourceType.other => AdminArcticPalette.frostWhite,
};

class StudyMaterialTypeIcon extends StatelessWidget {
  const StudyMaterialTypeIcon({super.key, required this.type, this.size = 23});

  final StudyResourceType type;
  final double size;

  @override
  Widget build(BuildContext context) {
    return switch (type) {
      StudyResourceType.youtube => Icon(
        type.icon,
        color: const Color(0xFFD71920),
        size: size,
      ),
      StudyResourceType.drive => CustomPaint(
        size: Size.square(size),
        painter: const _DriveMark(),
      ),
      StudyResourceType.other => Icon(
        type.icon,
        color: AdminArcticPalette.oceanBlue,
        size: size,
      ),
    };
  }
}

class _DriveMark extends CustomPainter {
  const _DriveMark();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    canvas.translate(0, 1);
    void polygon(Color color, List<Offset> vertices) {
      canvas.drawPath(
        Path()..addPolygon(vertices, true),
        Paint()..color = color,
      );
    }

    polygon(const Color(0xFF0F9D58), const [
      Offset(8, 1),
      Offset(11, 6.25),
      Offset(3, 20),
      Offset(0, 15),
    ]);
    polygon(const Color(0xFFFFCD40), const [
      Offset(8, 1),
      Offset(15, 1),
      Offset(23, 14.8),
      Offset(16, 14.8),
    ]);
    polygon(const Color(0xFF4285F4), const [
      Offset(6.05, 14.8),
      Offset(23, 14.8),
      Offset(20, 20),
      Offset(3, 20),
    ]);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _DriveMark oldDelegate) => false;
}

class StudyMaterialMetadata extends StatelessWidget {
  const StudyMaterialMetadata({super.key, required this.material});

  final StudyMaterial material;

  @override
  Widget build(BuildContext context) {
    final type = StudyResourceType.of(material);
    final group = material.studentGroup.trim().toLowerCase();
    final subject = material.subject.trim().toLowerCase();
    final distinctGroup =
        group.isNotEmpty &&
        group != 'all' &&
        group != subject &&
        !(group == 'math' && subject == 'mathematics');
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final scope in const [
          MaterialScope.subject,
          MaterialScope.standard,
          MaterialScope.division,
          MaterialScope.medium,
          MaterialScope.group,
          MaterialScope.institution,
        ])
          if ((scope != MaterialScope.group || distinctGroup) &&
              scope.value(material).isNotEmpty)
            _MetadataBadge(
              label: scope.display(scope.value(material)),
              tooltip: scope.label,
              color: scope == MaterialScope.subject
                  ? AdminArcticPalette.frostWhite
                  : AdminArcticPalette.innerPanelSurface,
            ),
        if (material.isTargetedToSpecificStudents)
          _MetadataBadge(
            label: '${material.assignedStudentIds!.length} selected students',
          ),
        _MetadataBadge(
          label: type == StudyResourceType.other ? 'External link' : type.label,
          color: _resourceBackground(type),
        ),
      ],
    );
  }
}

class _MetadataBadge extends StatelessWidget {
  const _MetadataBadge({
    required this.label,
    this.tooltip,
    this.color = AdminArcticPalette.innerPanelSurface,
  });

  final String label;
  final String? tooltip;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip == null ? label : '$tooltip: $label',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AdminArcticPalette.cardBorder),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Text(
            label,
            style: const TextStyle(
              color: AdminArcticPalette.oceanBlue,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class StudyMaterialCard extends StatelessWidget {
  const StudyMaterialCard({
    super.key,
    required this.material,
    required this.onOpen,
    required this.onDetails,
    required this.onEdit,
    required this.onCopy,
    required this.onDelete,
  });

  final StudyMaterial material;
  final VoidCallback onOpen;
  final VoidCallback onDetails;
  final VoidCallback onEdit;
  final VoidCallback onCopy;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final type = StudyResourceType.of(material);
    final notes = material.description?.trim() ?? '';
    return AdminArcticCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _resourceBackground(type),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: StudyMaterialTypeIcon(type: type),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Text(
                    material.title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: AdminArcticPalette.deepArctic,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              _MaterialActionsMenu(
                actions: [
                  (Icons.open_in_new_rounded, 'Open Link', onOpen),
                  (AppIcons.infoOutline, 'View Details', onDetails),
                  (AppIcons.editOutline, 'Edit Material', onEdit),
                  (Icons.content_copy_rounded, 'Copy Link', onCopy),
                  (Icons.delete_outline_rounded, 'Delete Material', onDelete),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          StudyMaterialMetadata(material: material),
          if (notes.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              notes,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AdminArcticPalette.textSecondary,
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: 10),
          const Divider(height: 1, color: AdminArcticPalette.cardBorder),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, constraints) {
              final teacher = Row(
                children: [
                  const Icon(
                    Icons.person_outline_rounded,
                    size: 18,
                    color: AdminArcticPalette.oceanBlue,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      material.teacherName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AdminArcticPalette.textSecondary,
                      ),
                    ),
                  ),
                ],
              );
              final open = FilledButton.icon(
                onPressed: onOpen,
                style: FilledButton.styleFrom(
                  backgroundColor: AdminArcticPalette.oceanBlue,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(0, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.open_in_new_rounded, size: 16),
                label: const Text('Open Link'),
              );
              if (constraints.maxWidth < 272 ||
                  MediaQuery.textScalerOf(context).scale(14) > 20) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [teacher, const SizedBox(height: 6), open],
                );
              }
              return Row(
                children: [
                  Expanded(child: teacher),
                  const SizedBox(width: 10),
                  open,
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _MaterialActionsMenu extends StatelessWidget {
  const _MaterialActionsMenu({required this.actions});

  final List<(IconData, String, VoidCallback)> actions;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<VoidCallback>(
      tooltip: 'Material actions',
      position: PopupMenuPosition.under,
      offset: const Offset(0, 6),
      color: AdminArcticPalette.cardSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AdminArcticPalette.cardBorder),
      ),
      onSelected: (action) => action(),
      itemBuilder: (context) => [
        for (final (icon, label, action) in actions.take(4))
          _item(icon, label, action),
        const PopupMenuDivider(height: 8),
        _item(
          actions.last.$1,
          actions.last.$2,
          actions.last.$3,
          destructive: true,
        ),
      ],
      child: Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AdminArcticPalette.frostWhite,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AdminArcticPalette.cardBorder),
        ),
        child: const Icon(
          AppIcons.moreVert,
          size: 18,
          color: AdminArcticPalette.oceanBlue,
        ),
      ),
    );
  }

  PopupMenuItem<VoidCallback> _item(
    IconData icon,
    String label,
    VoidCallback action, {
    bool destructive = false,
  }) {
    final color = destructive
        ? AdminArcticPalette.error
        : AdminArcticPalette.oceanBlue;
    return PopupMenuItem<VoidCallback>(
      value: action,
      height: 42,
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: destructive
                  ? color.withValues(alpha: 0.12)
                  : AdminArcticPalette.frostWhite,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 16, color: color),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              label,
              style: TextStyle(color: color, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class StudyMaterialSkeleton extends StatelessWidget {
  const StudyMaterialSkeleton({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    Widget bar(double width, double height) => FractionallySizedBox(
      widthFactor: width,
      alignment: Alignment.centerLeft,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: AdminArcticPalette.frostWhite,
          borderRadius: BorderRadius.circular(7),
        ),
      ),
    );
    return AdminArcticCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          bar(compact ? 0.28 : 0.65, 26),
          const SizedBox(height: 11),
          bar(compact ? 0.72 : 0.85, 12),
          if (!compact) ...[
            const SizedBox(height: 12),
            bar(0.6, 12),
            const SizedBox(height: 18),
            bar(0.38, 34),
          ],
        ],
      ),
    );
  }
}
