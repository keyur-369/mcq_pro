import 'package:flutter/material.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/features/admin/screens/admin_materials_screen.dart';
import 'package:mcq_test_app/features/admin/screens/admin_password_vault_screen.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_arctic_card.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_overview_grid.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_performance_card.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_shortcut_card.dart';

class AdminAnalyticsTab extends StatefulWidget {
  final Map<String, dynamic> stats;
  final Future<void> Function() onRefresh;
  final ValueChanged<int>? onSelectTab;
  final VoidCallback? onOpenMaterials;

  const AdminAnalyticsTab({
    super.key,
    required this.stats,
    required this.onRefresh,
    this.onSelectTab,
    this.onOpenMaterials,
  });

  @override
  State<AdminAnalyticsTab> createState() => _AdminAnalyticsTabState();
}

class _AdminAnalyticsTabState extends State<AdminAnalyticsTab>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _openPasswordVault() async {
    final selectedTab = await Navigator.push<int>(
      context,
      MaterialPageRoute(builder: (_) => const AdminPasswordVaultScreen()),
    );
    if (mounted && selectedTab != null) {
      widget.onSelectTab?.call(selectedTab);
    }
  }

  Future<void> _openMaterials() async {
    if (widget.onOpenMaterials case final callback?) {
      callback();
      return;
    }
    final selectedTab = await Navigator.push<int>(
      context,
      MaterialPageRoute(builder: (_) => const AdminMaterialsScreen()),
    );
    if (mounted && selectedTab != null) widget.onSelectTab?.call(selectedTab);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    final totalStudents = (widget.stats['totalStudents'] as num?)?.toInt() ?? 0;
    final activeTeachers =
        (widget.stats['activeTeachers'] as num?)?.toInt() ?? 0;
    final publishedTests =
        (widget.stats['publishedTests'] as num?)?.toInt() ?? 0;
    final totalAttempts = (widget.stats['totalAttempts'] as num?)?.toInt() ?? 0;

    final rawGroups = widget.stats['performanceByGroup'];
    final List<Map<String, dynamic>> performanceGroups =
        (rawGroups is List && rawGroups.isNotEmpty)
        ? rawGroups.map((e) => Map<String, dynamic>.from(e as Map)).toList()
        : const [
            {
              'standard': 'Std 12',
              'medium': 'English',
              'fraction': 0.0,
              'attemptsCount': 0,
            },
            {
              'standard': 'Std 12',
              'medium': 'Gujarati',
              'fraction': 0.0,
              'attemptsCount': 0,
            },
            {
              'standard': 'Std 11',
              'medium': 'English',
              'fraction': 0.0,
              'attemptsCount': 0,
            },
            {
              'standard': 'Std 11',
              'medium': 'Gujarati',
              'fraction': 0.0,
              'attemptsCount': 0,
            },
          ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final isMobile = width < AdminBreakpoints.mobileMax;
        final useSideBySideMain = width >= 820;
        final horizontalPadding = isMobile
            ? AdminArcticPalette.screenPaddingMobile
            : AdminArcticPalette.screenPaddingDesktop;

        return RefreshIndicator(
          onRefresh: widget.onRefresh,
          color: AdminArcticPalette.oceanBlue,
          backgroundColor: AdminArcticPalette.cardSurface,
          child: Scrollbar(
            controller: _scrollController,
            child: ListView(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                isMobile ? 10 : 8,
                horizontalPadding,
                32,
              ),
              children: [
                _buildSectionHeader(
                  title: 'Overview',
                  subtitle: 'Platform activity at a glance',
                  large: !isMobile,
                ),
                SizedBox(height: isMobile ? 10 : 14),

                AdminOverviewGrid(
                  totalStudents: totalStudents,
                  activeTeachers: activeTeachers,
                  publishedTests: publishedTests,
                  totalAttempts: totalAttempts,
                  onTapStudents: widget.onSelectTab != null
                      ? () => widget.onSelectTab!(2)
                      : null,
                  onTapTeachers: widget.onSelectTab != null
                      ? () => widget.onSelectTab!(1)
                      : null,
                ),

                SizedBox(height: isMobile ? 14 : 20),

                if (isMobile) ...[
                  // Mobile stacked shortcuts -> Performance section (Image 1)
                  _buildVaultShortcut(),
                  const SizedBox(height: 10),
                  _buildMaterialsShortcut(),
                  const SizedBox(height: 18),
                  _buildSectionHeader(
                    title: 'Performance',
                    subtitle: 'Average score by standard and medium',
                    leadingIcon: AppIcons.analytics,
                  ),
                  const SizedBox(height: 10),
                  AdminPerformanceCard(performanceGroups: performanceGroups),
                ] else if (useSideBySideMain) ...[
                  // Desktop & Landscape Tablet 60/40 split (Image 2)
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          flex: 6,
                          child: AdminPerformanceCard(
                            performanceGroups: performanceGroups,
                            includeHeaderInCard: true,
                          ),
                        ),
                        const SizedBox(width: 20),
                        Expanded(
                          flex: 4,
                          child: _buildManagementPanel(),
                        ),
                      ],
                    ),
                  ),
                ] else ...[
                  // Portrait Tablet stacked panels
                  AdminPerformanceCard(
                    performanceGroups: performanceGroups,
                    includeHeaderInCard: true,
                  ),
                  const SizedBox(height: 16),
                  _buildManagementPanel(),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildManagementPanel() {
    return AdminArcticCard(
      padding: const EdgeInsets.all(20),
      radius: AdminArcticPalette.panelRadius,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Management',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AdminArcticPalette.textPrimary,
              height: 1.15,
              fontFamilyFallback: AdminArcticPalette.fontFallback,
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'Quick access to key tools',
            style: TextStyle(
              fontSize: 12.5,
              color: AdminArcticPalette.textSecondary,
              fontWeight: FontWeight.w500,
              fontFamilyFallback: AdminArcticPalette.fontFallback,
            ),
          ),
          const SizedBox(height: 16),
          _buildVaultShortcut(),
          const SizedBox(height: 12),
          _buildMaterialsShortcut(),
        ],
      ),
    );
  }

  Widget _buildVaultShortcut() {
    return AdminShortcutCard(
      title: 'User Passwords & Vault',
      description:
          'Look up passwords or reissue login access for students & teachers',
      icon: AppIcons.vpnKey,
      iconBackgroundColor: AdminArcticPalette.vaultBadgeBg,
      iconColor: AdminArcticPalette.vaultBadgeIcon,
      onTap: _openPasswordVault,
    );
  }

  Widget _buildMaterialsShortcut() {
    return AdminShortcutCard(
      title: 'Study Materials & Lectures',
      description:
          'Manage, view, edit & delete all teacher-shared Drive & YouTube links',
      icon: AppIcons.menuBook,
      iconBackgroundColor: AdminArcticPalette.materialsBadgeBg,
      iconColor: AdminArcticPalette.materialsBadgeIcon,
      onTap: _openMaterials,
    );
  }

  Widget _buildSectionHeader({
    required String title,
    required String subtitle,
    IconData? leadingIcon,
    bool large = false,
  }) {
    final textColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: large ? 19 : 17,
            fontWeight: FontWeight.w800,
            color: AdminArcticPalette.textPrimary,
            height: 1.15,
            fontFamilyFallback: AdminArcticPalette.fontFallback,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          subtitle,
          style: TextStyle(
            fontSize: large ? 13 : 12.5,
            color: AdminArcticPalette.textSecondary,
            fontWeight: FontWeight.w500,
            fontFamilyFallback: AdminArcticPalette.fontFallback,
          ),
        ),
      ],
    );

    if (leadingIcon == null) return textColumn;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(leadingIcon, size: 22, color: AdminArcticPalette.oceanBlue),
        const SizedBox(width: 10),
        Expanded(child: textColumn),
      ],
    );
  }
}
