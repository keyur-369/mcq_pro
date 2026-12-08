import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/features/student/widgets/student_dashboard_components.dart';
import 'package:mcq_test_app/models/study_material.dart';

/// Identifies PDF resources when already detectable from existing model URL/type.
bool isPdfMaterial(StudyMaterial material) {
  final lowerUrl = material.url.trim().toLowerCase();
  final lowerType = material.materialType.trim().toLowerCase();
  return !material.isYouTube &&
      !material.isDrive &&
      (lowerType == 'pdf' ||
          lowerUrl.endsWith('.pdf') ||
          lowerUrl.contains('.pdf?'));
}

/// Top educational header for Study Materials (`Desktop/Tablet` horizontal banner
/// or `Mobile` compact dark navy app bar + centered banner).
class StudentMaterialsHeader extends StatelessWidget {
  const StudentMaterialsHeader({
    super.key,
    required this.isMobile,
    required this.isDesktop,
    required this.isLoading,
    required this.studentInitial,
    required this.upcomingCount,
    required this.unreadCount,
    required this.onBack,
    required this.onRefresh,
    required this.onSelectSection,
    required this.onOpenNotifications,
    required this.onOpenProfile,
    this.includeTopBar = true,
    this.maxWidth = 1360,
  });

  final bool isMobile;
  final bool isDesktop;
  final bool isLoading;
  final String studentInitial;
  final int upcomingCount;
  final int unreadCount;
  final VoidCallback onBack;
  final VoidCallback onRefresh;
  final bool includeTopBar;
  final ValueChanged<StudentNavSection> onSelectSection;
  final VoidCallback onOpenNotifications;
  final VoidCallback onOpenProfile;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    if (isMobile) {
      return Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [
              StudentArcticPalette.primaryNavy,
              StudentArcticPalette.primaryBlue,
              Color(0xFF0E4A65),
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: StudentArcticPalette.primaryNavy.withValues(alpha: 0.16),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: SafeArea(
          bottom: false,
          child: SizedBox(
            height: 56,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Row(
                children: [
                  IconButton(
                    onPressed: onBack,
                    color: Colors.white,
                    icon: const Icon(AppIcons.arrowBack, size: 22),
                  ),
                  const Expanded(
                    child: Text(
                      'Study Materials & Links',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                        fontFamilyFallback: StudentArcticPalette.fontFallback,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: isLoading ? null : onRefresh,
                    color: Colors.white,
                    icon: const Icon(AppIcons.refresh, size: 21),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (includeTopBar)
          StudentDashboardHeader(
            isMobile: false,
            isDesktop: isDesktop,
            maxWidth: maxWidth,
            activeSection: StudentNavSection.materials,
            studentInitial: studentInitial,
            upcomingCount: upcomingCount,
            unreadCount: unreadCount,
            onSelectSection: onSelectSection,
            onOpenNotifications: onOpenNotifications,
            onOpenProfile: onOpenProfile,
          ),
        Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                includeTopBar ? (isDesktop ? 28 : 20) : 0,
                includeTopBar ? 16 : 2,
                includeTopBar ? (isDesktop ? 28 : 20) : 0,
                10,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: StudentArcticPalette.lightCyan,
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(
                        color: StudentArcticPalette.cardBorder,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      AppIcons.menuBook,
                      size: 22,
                      color: StudentArcticPalette.tealAccent,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Study Materials & Links',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: isDesktop ? 24 : 21,
                            fontWeight: FontWeight.w800,
                            color: StudentArcticPalette.primaryText,
                            letterSpacing: -0.35,
                            fontFamilyFallback:
                                StudentArcticPalette.fontFallback,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Access notes, videos and learning resources shared by your teachers.',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                            color: StudentArcticPalette.secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Tooltip(
                    message: 'Refresh Materials',
                    child: Material(
                      color: StudentArcticPalette.cardBackground,
                      borderRadius: BorderRadius.circular(11),
                      child: InkWell(
                        onTap: isLoading ? null : onRefresh,
                        borderRadius: BorderRadius.circular(11),
                        mouseCursor: SystemMouseCursors.click,
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(11),
                            border: Border.all(
                              color: StudentArcticPalette.cardBorder,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            AppIcons.refresh,
                            size: 19,
                            color: isLoading
                                ? StudentArcticPalette.secondaryText.withValues(
                                    alpha: 0.45,
                                  )
                                : StudentArcticPalette.primaryBlue,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (isDesktop) ...[
                    const SizedBox(width: 18),
                    const SizedBox(
                      width: 158,
                      height: 70,
                      child: RepaintBoundary(
                        child: CustomPaint(
                          painter: _LaptopBooksVectorPainter(),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Search bar for filtering study materials by title, notes, teacher, or subject.
class MaterialsSearchField extends StatelessWidget {
  const MaterialsSearchField({
    super.key,
    required this.controller,
    required this.onChanged,
    required this.onClear,
    this.isMobile = false,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final bool isMobile;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: isMobile ? 44 : 46,
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        style: const TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
          color: StudentArcticPalette.primaryText,
          fontFamilyFallback: StudentArcticPalette.fontFallback,
        ),
        decoration: InputDecoration(
          hintText: 'Search notes, topics, or teacher...',
          hintStyle: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
            color: StudentArcticPalette.secondaryText,
          ),
          filled: true,
          fillColor: StudentArcticPalette.cardBackground,
          prefixIcon: Icon(
            AppIcons.search,
            size: 18,
            color: isMobile
                ? StudentArcticPalette.primaryNavy
                : StudentArcticPalette.secondaryText,
          ),
          suffixIcon: controller.text.isNotEmpty
              ? IconButton(
                  tooltip: 'Clear search',
                  icon: const Icon(AppIcons.clear, size: 18),
                  color: StudentArcticPalette.secondaryText,
                  onPressed: onClear,
                )
              : null,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 10,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(
              color: StudentArcticPalette.cardBorder,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(
              color: StudentArcticPalette.primaryBlue,
              width: 1.5,
            ),
          ),
        ),
      ),
    );
  }
}

/// Filter pills for material types (`All Links`, `YouTube`, `Drive`, `Other Links`).
class MaterialTypeFilters extends StatelessWidget {
  const MaterialTypeFilters({
    super.key,
    required this.selectedType,
    required this.onChanged,
    required this.isMobile,
  });

  final String selectedType;
  final ValueChanged<String> onChanged;
  final bool isMobile;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _ArcticMaterialFilterChip(
          label: 'All Links',
          selected: selectedType == 'all',
          compact: isMobile,
          leading: selectedType == 'all'
              ? const Icon(AppIcons.check, size: 14, color: Colors.white)
              : null,
          onTap: () => onChanged('all'),
        ),
        _ArcticMaterialFilterChip(
          label: isMobile ? 'YouTube' : 'YouTube Videos',
          selected: selectedType == 'youtube',
          compact: isMobile,
          leading: const _YouTubeMiniBadge(size: 15),
          onTap: () => onChanged('youtube'),
        ),
        _ArcticMaterialFilterChip(
          label: isMobile ? 'Drive' : 'Drive Links',
          selected: selectedType == 'drive',
          compact: isMobile,
          leading: const SizedBox(
            width: 14,
            height: 14,
            child: CustomPaint(painter: _GoogleDriveLogoPainter()),
          ),
          onTap: () => onChanged('drive'),
        ),
        _ArcticMaterialFilterChip(
          label: isMobile ? 'Other' : 'Other Links',
          selected: selectedType == 'link',
          compact: isMobile,
          leading: Icon(
            AppIcons.link,
            size: 14,
            color: selectedType == 'link'
                ? Colors.white
                : StudentArcticPalette.tealAccent,
          ),
          onTap: () => onChanged('link'),
        ),
      ],
    );
  }
}

/// Filter pills for applicable academic subjects (`All Subjects`, `Physics`, etc.).
class SubjectFilters extends StatelessWidget {
  const SubjectFilters({
    super.key,
    required this.subjects,
    required this.selectedSubject,
    required this.onChanged,
    required this.isMobile,
  });

  final List<String> subjects;
  final String selectedSubject;
  final ValueChanged<String> onChanged;
  final bool isMobile;

  IconData? _iconForSubject(String sub) {
    final lower = sub.toLowerCase();
    if (lower == 'all') return null;
    if (lower.contains('bio')) return AppIcons.eco;
    if (lower.contains('math')) return AppIcons.calculate;
    return AppIcons.scienceOutline;
  }

  String _displayLabel(String sub) {
    if (sub == 'all') return 'All Subjects';
    if (sub.toLowerCase() == 'mathematics') return 'Math';
    return sub;
  }

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final sub in subjects)
          Builder(
            builder: (context) {
              final selected =
                  selectedSubject.toLowerCase() == sub.toLowerCase();
              final iconData = _iconForSubject(sub);

              return _ArcticMaterialFilterChip(
                label: _displayLabel(sub),
                selected: selected,
                compact: isMobile,
                leading: selected
                    ? const Icon(AppIcons.check, size: 14, color: Colors.white)
                    : iconData != null
                    ? Icon(
                        iconData,
                        size: 14,
                        color: sub.toLowerCase().contains('bio')
                            ? StudentArcticPalette.successGreen
                            : StudentArcticPalette.primaryBlue,
                      )
                    : null,
                onTap: () => onChanged(selected && sub != 'all' ? 'all' : sub),
              );
            },
          ),
      ],
    );
  }
}

class _ArcticMaterialFilterChip extends StatefulWidget {
  const _ArcticMaterialFilterChip({
    required this.label,
    required this.selected,
    required this.compact,
    required this.onTap,
    this.leading,
  });

  final String label;
  final bool selected;
  final bool compact;
  final VoidCallback onTap;
  final Widget? leading;

  @override
  State<_ArcticMaterialFilterChip> createState() =>
      _ArcticMaterialFilterChipState();
}

class _ArcticMaterialFilterChipState extends State<_ArcticMaterialFilterChip> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final bg = widget.selected
        ? StudentArcticPalette.primaryNavy
        : _hovered
        ? StudentArcticPalette.softBlue
        : StudentArcticPalette.cardBackground;

    final border = widget.selected
        ? StudentArcticPalette.primaryNavy
        : StudentArcticPalette.cardBorder;

    final fg = widget.selected
        ? Colors.white
        : StudentArcticPalette.primaryText;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(999),
          mouseCursor: SystemMouseCursors.click,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: EdgeInsets.symmetric(
              horizontal: widget.compact ? 11 : 14,
              vertical: widget.compact ? 7 : 8,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.leading != null) ...[
                  widget.leading!,
                  const SizedBox(width: 6),
                ],
                Text(
                  widget.label,
                  style: TextStyle(
                    fontSize: widget.compact ? 12 : 13,
                    fontWeight: widget.selected
                        ? FontWeight.w700
                        : FontWeight.w600,
                    color: fg,
                    fontFamilyFallback: StudentArcticPalette.fontFallback,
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

/// Interactive Arctic Study Material card displaying provider icon, title,
/// subject & teacher metadata, optional notes, badge, and external link action.
class StudentMaterialCard extends StatefulWidget {
  const StudentMaterialCard({
    super.key,
    required this.material,
    required this.onTap,
    this.isMobile = false,
  });

  final StudyMaterial material;
  final VoidCallback onTap;
  final bool isMobile;

  @override
  State<StudentMaterialCard> createState() => _StudentMaterialCardState();
}

class _StudentMaterialCardState extends State<StudentMaterialCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final m = widget.material;
    final isYt = m.isYouTube;
    final isDrive = m.isDrive;
    final isPdf = isPdfMaterial(m);

    late final Color iconContainerBg;
    late final Color badgeBg;
    late final Color badgeFg;
    late final String badgeText;
    late final Widget iconWidget;

    if (isYt) {
      iconContainerBg = const Color(0xFFFFEDED);
      badgeBg = StudentArcticPalette.lightCyan;
      badgeFg = StudentArcticPalette.primaryBlue;
      badgeText = 'Video';
      iconWidget = const _YouTubeMiniBadge(size: 24);
    } else if (isDrive) {
      iconContainerBg = const Color(0xFFEAF3FF);
      badgeBg = StudentArcticPalette.lightCyan;
      badgeFg = StudentArcticPalette.tealAccent;
      badgeText = 'Drive';
      iconWidget = const SizedBox(
        width: 24,
        height: 24,
        child: CustomPaint(painter: _GoogleDriveLogoPainter()),
      );
    } else if (isPdf) {
      iconContainerBg = StudentArcticPalette.errorBackground;
      badgeBg = StudentArcticPalette.errorBackground;
      badgeFg = StudentArcticPalette.errorRed;
      badgeText = 'PDF';
      iconWidget = const Icon(
        AppIcons.pdf,
        size: 23,
        color: StudentArcticPalette.errorRed,
      );
    } else {
      iconContainerBg = StudentArcticPalette.lightCyan;
      badgeBg = const Color(0xFFF1F5F9);
      badgeFg = StudentArcticPalette.primaryBlue;
      badgeText = 'Link';
      iconWidget = const Icon(
        AppIcons.link,
        size: 22,
        color: StudentArcticPalette.tealAccent,
      );
    }

    final hasDesc = m.description != null && m.description!.trim().isNotEmpty;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        decoration: BoxDecoration(
          color: _hovered
              ? StudentArcticPalette.softBlue
              : StudentArcticPalette.cardBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: _hovered
                ? StudentArcticPalette.tealAccent.withValues(alpha: 0.45)
                : StudentArcticPalette.cardBorder,
          ),
          boxShadow: StudentArcticPalette.cardShadow,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(16),
            mouseCursor: SystemMouseCursors.click,
            child: Padding(
              padding: EdgeInsets.all(widget.isMobile ? 13 : 15),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: widget.isMobile ? 42 : 46,
                    height: widget.isMobile ? 42 : 46,
                    decoration: BoxDecoration(
                      color: iconContainerBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: iconWidget,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          m.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: widget.isMobile ? 14 : 15,
                            fontWeight: FontWeight.w700,
                            color: StudentArcticPalette.primaryText,
                            height: 1.25,
                            fontFamilyFallback:
                                StudentArcticPalette.fontFallback,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${m.subject} \u2022 By ${m.teacherName}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: StudentArcticPalette.secondaryText,
                            fontFamilyFallback:
                                StudentArcticPalette.fontFallback,
                          ),
                        ),
                        if (hasDesc) ...[
                          const SizedBox(height: 4),
                          Text(
                            m.description!.trim(),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: StudentArcticPalette.secondaryText,
                              height: 1.3,
                              fontFamilyFallback:
                                  StudentArcticPalette.fontFallback,
                            ),
                          ),
                        ],
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 2.5,
                          ),
                          decoration: BoxDecoration(
                            color: badgeBg,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            badgeText,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: badgeFg,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Tooltip(
                    message: m.isYouTube ? 'Watch Video' : 'Open Link',
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: StudentArcticPalette.softBlue,
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(
                          color: StudentArcticPalette.cardBorder.withValues(
                            alpha: 0.7,
                          ),
                        ),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        AppIcons.openInNew,
                        size: 16,
                        color: StudentArcticPalette.primaryBlue,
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
}

/// Responsive layout grid showing 1 column on Mobile/narrow Tablet,
/// 2 columns on wide Tablet/Desktop, and 3 columns on ultra-wide Desktop (`>= 1560px`).
class MaterialsResponsiveGrid extends StatelessWidget {
  const MaterialsResponsiveGrid({
    super.key,
    required this.materials,
    required this.availableWidth,
    required this.isMobile,
    required this.onTapMaterial,
  });

  final List<StudyMaterial> materials;
  final double availableWidth;
  final bool isMobile;
  final ValueChanged<StudyMaterial> onTapMaterial;

  @override
  Widget build(BuildContext context) {
    final columns = isMobile || availableWidth < 720
        ? 1
        : (availableWidth >= 1560 ? 3 : 2);

    if (columns == 1) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (int i = 0; i < materials.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            StudentMaterialCard(
              key: ValueKey('mat-${materials[i].id}-$i'),
              material: materials[i],
              isMobile: isMobile,
              onTap: () => onTapMaterial(materials[i]),
            ),
          ],
        ],
      );
    }

    const spacing = 14.0;
    final tileWidth = (availableWidth - spacing * (columns - 1)) / columns;

    return Wrap(
      spacing: spacing,
      runSpacing: spacing,
      children: [
        for (int i = 0; i < materials.length; i++)
          SizedBox(
            width: tileWidth,
            child: StudentMaterialCard(
              key: ValueKey('mat-${materials[i].id}-$i'),
              material: materials[i],
              isMobile: false,
              onTap: () => onTapMaterial(materials[i]),
            ),
          ),
      ],
    );
  }
}

/// Arctic Ice loading skeleton cards shaped like the responsive grid.
class MaterialsLoadingSkeleton extends StatelessWidget {
  const MaterialsLoadingSkeleton({
    super.key,
    required this.availableWidth,
    required this.isMobile,
  });

  final double availableWidth;
  final bool isMobile;

  @override
  Widget build(BuildContext context) {
    final columns = isMobile || availableWidth < 720
        ? 1
        : (availableWidth >= 1560 ? 3 : 2);
    final count = columns == 1 ? 3 : (columns == 2 ? 4 : 6);
    const spacing = 14.0;
    final tileWidth = columns == 1
        ? availableWidth
        : (availableWidth - spacing * (columns - 1)) / columns;

    return Wrap(
      spacing: spacing,
      runSpacing: 12,
      children: [
        for (int i = 0; i < count; i++)
          SizedBox(
            width: tileWidth,
            child: Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: StudentArcticPalette.cardBackground,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: StudentArcticPalette.cardBorder),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: StudentArcticPalette.lightCyan.withValues(
                        alpha: 0.72,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          height: 14,
                          width: 170,
                          decoration: BoxDecoration(
                            color: StudentArcticPalette.lightCyan,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        const SizedBox(height: 7),
                        Container(
                          height: 11,
                          width: 115,
                          decoration: BoxDecoration(
                            color: StudentArcticPalette.softBlue,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          height: 18,
                          width: 52,
                          decoration: BoxDecoration(
                            color: StudentArcticPalette.lightCyan.withValues(
                              alpha: 0.65,
                            ),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Centered Arctic empty state distinguishing zero authorized DB records
/// from zero search/filter matches.
class MaterialsEmptyState extends StatelessWidget {
  const MaterialsEmptyState({
    super.key,
    required this.hasAnyMaterials,
    required this.onRefresh,
    required this.onClearFilters,
  });

  final bool hasAnyMaterials;
  final VoidCallback onRefresh;
  final VoidCallback onClearFilters;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 34),
      decoration: BoxDecoration(
        color: StudentArcticPalette.cardBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: StudentArcticPalette.cardBorder),
        boxShadow: StudentArcticPalette.cardShadow,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: const BoxDecoration(
              color: StudentArcticPalette.lightCyan,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(
              hasAnyMaterials ? AppIcons.searchOff : AppIcons.folderOpen,
              size: 28,
              color: StudentArcticPalette.primaryBlue,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            hasAnyMaterials
                ? 'No matching materials'
                : 'No study materials yet',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: StudentArcticPalette.primaryText,
              fontFamilyFallback: StudentArcticPalette.fontFallback,
            ),
          ),
          const SizedBox(height: 6),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Text(
              hasAnyMaterials
                  ? 'Try changing your search or selected filters.'
                  : 'When your teachers share notes, revision PDFs or lecture videos for your class, they will appear here.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: StudentArcticPalette.secondaryText,
                height: 1.4,
              ),
            ),
          ),
          const SizedBox(height: 18),
          if (hasAnyMaterials)
            OutlinedButton.icon(
              onPressed: onClearFilters,
              icon: const Icon(AppIcons.filterOff, size: 17),
              label: const Text(
                'Clear Filters',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: StudentArcticPalette.primaryBlue,
                side: const BorderSide(color: StudentArcticPalette.cardBorder),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(11),
                ),
              ),
            )
          else
            ElevatedButton.icon(
              onPressed: onRefresh,
              icon: const Icon(AppIcons.refresh, size: 17),
              label: const Text(
                'Refresh',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: StudentArcticPalette.primaryBlue,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(11),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _YouTubeMiniBadge extends StatelessWidget {
  const _YouTubeMiniBadge({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size * 0.72,
      decoration: BoxDecoration(
        color: const Color(0xFFFF0000),
        borderRadius: BorderRadius.circular(size * 0.22),
      ),
      alignment: Alignment.center,
      child: Icon(
        Icons.play_arrow_rounded,
        size: size * 0.62,
        color: Colors.white,
      ),
    );
  }
}

class _GoogleDriveLogoPainter extends CustomPainter {
  const _GoogleDriveLogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Green left ribbon
    final green = Path()
      ..moveTo(w * 0.34, h * 0.10)
      ..lineTo(w * 0.05, h * 0.64)
      ..lineTo(w * 0.21, h * 0.88)
      ..lineTo(w * 0.50, h * 0.34)
      ..close();
    canvas.drawPath(green, Paint()..color = const Color(0xFF0F9D58));

    // Yellow right ribbon
    final yellow = Path()
      ..moveTo(w * 0.34, h * 0.10)
      ..lineTo(w * 0.66, h * 0.10)
      ..lineTo(w * 0.95, h * 0.64)
      ..lineTo(w * 0.64, h * 0.64)
      ..close();
    canvas.drawPath(yellow, Paint()..color = const Color(0xFFF4B400));

    // Blue bottom bar
    final blue = Path()
      ..moveTo(w * 0.34, h * 0.64)
      ..lineTo(w * 0.95, h * 0.64)
      ..lineTo(w * 0.79, h * 0.88)
      ..lineTo(w * 0.21, h * 0.88)
      ..close();
    canvas.drawPath(blue, Paint()..color = const Color(0xFF4285F4));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _LaptopBooksVectorPainter extends CustomPainter {
  const _LaptopBooksVectorPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Soft leaf accents on left and right
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.16, h * 0.66),
        width: w * 0.14,
        height: h * 0.42,
      ),
      Paint()..color = StudentArcticPalette.cyanAccent.withValues(alpha: 0.35),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.84, h * 0.64),
        width: w * 0.14,
        height: h * 0.42,
      ),
      Paint()..color = StudentArcticPalette.cyanAccent.withValues(alpha: 0.30),
    );

    // Laptop screen & keyboard deck
    final screenRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.36, h * 0.10, w * 0.46, h * 0.64),
      Radius.circular(h * 0.08),
    );
    canvas.drawRRect(
      screenRect,
      Paint()..color = StudentArcticPalette.primaryBlue,
    );
    final innerScreen = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.39, h * 0.15, w * 0.40, h * 0.52),
      Radius.circular(h * 0.05),
    );
    canvas.drawRRect(
      innerScreen,
      Paint()..color = StudentArcticPalette.lightCyan,
    );

    // Subtle play circle on laptop screen
    final center = Offset(w * 0.59, h * 0.41);
    final r = math.min(w, h) * 0.16;
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..color = StudentArcticPalette.tealAccent.withValues(alpha: 0.25)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    final playPath = Path()
      ..moveTo(center.dx - r * 0.26, center.dy - r * 0.38)
      ..lineTo(center.dx + r * 0.42, center.dy)
      ..lineTo(center.dx - r * 0.26, center.dy + r * 0.38)
      ..close();
    canvas.drawPath(
      playPath,
      Paint()..color = StudentArcticPalette.primaryBlue,
    );

    // Laptop base
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.30, h * 0.74, w * 0.56, h * 0.12),
        Radius.circular(h * 0.05),
      ),
      Paint()..color = StudentArcticPalette.primaryNavy,
    );

    // Stack of books beside laptop
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.12, h * 0.74, w * 0.30, h * 0.14),
        Radius.circular(h * 0.04),
      ),
      Paint()..color = StudentArcticPalette.tealAccent,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.14, h * 0.58, w * 0.28, h * 0.14),
        Radius.circular(h * 0.04),
      ),
      Paint()..color = StudentArcticPalette.warningAmber,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
