import 'package:flutter/material.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';

/// Modern segmented pill tab control for Analytics, Teachers, and Students.
///
/// Active segment uses dark Ocean/Deep Arctic blue with white label/icon;
/// inactive track/states use Frost/Ice light blue with Ocean Blue typography.
class AdminSegmentedTabBar extends StatelessWidget {
  const AdminSegmentedTabBar({
    super.key,
    required this.controller,
  });

  final TabController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(
        AdminArcticPalette.screenPadding,
        12,
        AdminArcticPalette.screenPadding,
        6,
      ),
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AdminArcticPalette.frostWhite,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.9),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: AdminArcticPalette.deepArctic.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: TabBar(
        controller: controller,
        isScrollable: false,
        tabAlignment: TabAlignment.fill,
        dividerColor: Colors.transparent,
        indicatorSize: TabBarIndicatorSize.tab,
        indicatorPadding: EdgeInsets.zero,
        indicator: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AdminArcticPalette.oceanBlue,
              AdminArcticPalette.deepArctic,
            ],
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: AdminArcticPalette.oceanBlue.withValues(alpha: 0.25),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        labelColor: Colors.white,
        unselectedLabelColor: AdminArcticPalette.oceanBlue,
        labelStyle: const TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 13,
          fontFamilyFallback: AdminArcticPalette.fontFallback,
        ),
        unselectedLabelStyle: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 13,
          fontFamilyFallback: AdminArcticPalette.fontFallback,
        ),
        labelPadding: EdgeInsets.zero,
        overlayColor: WidgetStateProperty.all(Colors.transparent),
        tabs: const [
          _SegmentedTab(icon: AppIcons.analytics, label: 'Analytics'),
          _SegmentedTab(icon: AppIcons.peopleAlt, label: 'Teachers'),
          _SegmentedTab(icon: AppIcons.school, label: 'Students'),
        ],
      ),
    );
  }
}

class _SegmentedTab extends StatelessWidget {
  const _SegmentedTab({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Tab(
      height: 40,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16),
              const SizedBox(width: 6),
              Text(label, maxLines: 1),
            ],
          ),
        ),
      ),
    );
  }
}
