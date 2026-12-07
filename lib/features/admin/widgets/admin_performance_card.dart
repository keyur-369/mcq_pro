import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_arctic_card.dart';

/// Performance analytics card showing average percentage per standard & medium
/// with English (#104E6F), Gujarati (#1E7EA0), Frost track (#E6F8FF),
/// attempt counts, and color legend.
///
/// Supports both:
/// - Compact card layout (Mobile, Image 1)
/// - Panel-wrapped layout with integrated header + inner box (Desktop/Tablet, Image 2)
class AdminPerformanceCard extends StatelessWidget {
  const AdminPerformanceCard({
    super.key,
    required this.performanceGroups,
    this.includeHeaderInCard = false,
  });

  final List<Map<String, dynamic>> performanceGroups;
  final bool includeHeaderInCard;

  @override
  Widget build(BuildContext context) {
    final rowsAndLegend = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (int i = 0; i < performanceGroups.length; i++) ...[
          _PerformanceGroupRow(
            standard: performanceGroups[i]['standard']?.toString() ?? 'Std 12',
            medium: performanceGroups[i]['medium']?.toString() ?? 'English',
            fraction: ((performanceGroups[i]['fraction'] as num?)?.toDouble() ??
                    0.0)
                .clamp(0.0, 1.0),
            attemptsCount:
                (performanceGroups[i]['attemptsCount'] as num?)?.toInt() ?? 0,
          ),
          if (i < performanceGroups.length - 1) const SizedBox(height: 16),
        ],
        const SizedBox(height: 18),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 24,
          runSpacing: 8,
          children: const [
            _LegendItem(
              color: AdminArcticPalette.englishBar,
              label: 'English',
            ),
            _LegendItem(
              color: AdminArcticPalette.gujaratiBar,
              label: 'Gujarati',
            ),
          ],
        ),
      ],
    );

    if (!includeHeaderInCard) {
      return AdminArcticCard(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        child: rowsAndLegend,
      );
    }

    return AdminArcticCard(
      padding: const EdgeInsets.all(20),
      radius: AdminArcticPalette.panelRadius,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                AppIcons.analytics,
                size: 22,
                color: AdminArcticPalette.oceanBlue,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Performance',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AdminArcticPalette.textPrimary,
                        height: 1.15,
                        fontFamilyFallback: AdminArcticPalette.fontFallback,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Average score by standard and medium',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AdminArcticPalette.textSecondary,
                        fontWeight: FontWeight.w500,
                        fontFamilyFallback: AdminArcticPalette.fontFallback,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
            decoration: BoxDecoration(
              color: AdminArcticPalette.innerPanelSurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AdminArcticPalette.innerPanelBorder),
            ),
            child: rowsAndLegend,
          ),
        ],
      ),
    );
  }
}

class _PerformanceGroupRow extends StatelessWidget {
  const _PerformanceGroupRow({
    required this.standard,
    required this.medium,
    required this.fraction,
    required this.attemptsCount,
  });

  final String standard;
  final String medium;
  final double fraction;
  final int attemptsCount;

  @override
  Widget build(BuildContext context) {
    final isGujarati = medium.toLowerCase().contains('guj');
    final barColor = isGujarati
        ? AdminArcticPalette.gujaratiBar
        : AdminArcticPalette.englishBar;
    final badgeBg = isGujarati
        ? const Color(0xFFD9F3F7)
        : AdminArcticPalette.frostWhite;
    final pct = (fraction * 100).round();
    final attemptsText = attemptsCount > 0
        ? '$attemptsCount ${attemptsCount == 1 ? 'attempt' : 'attempts'}'
        : 'No attempts';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Flexible(
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    standard,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                      color: AdminArcticPalette.textPrimary,
                      fontFamilyFallback: AdminArcticPalette.fontFallback,
                    ),
                  ),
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
                      medium,
                      style: TextStyle(
                        color: barColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        fontFamilyFallback: AdminArcticPalette.fontFallback,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Flexible(
                    child: Text(
                      attemptsText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: AdminArcticPalette.textMuted,
                        fontWeight: FontWeight.w500,
                        fontStyle: attemptsCount > 0
                            ? FontStyle.normal
                            : FontStyle.italic,
                        fontFamilyFallback: AdminArcticPalette.fontFallback,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  ConstrainedBox(
                    constraints: const BoxConstraints(minWidth: 36),
                    child: Text(
                      '$pct%',
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                        color: AdminArcticPalette.textPrimary,
                        fontFamilyFallback: AdminArcticPalette.fontFallback,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        _ArcticProgressBar(fraction: fraction, barColor: barColor),
      ],
    );
  }
}

class _ArcticProgressBar extends StatelessWidget {
  const _ArcticProgressBar({
    required this.fraction,
    required this.barColor,
  });

  final double fraction;
  final Color barColor;

  static const double _barHeight = 9.0;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: _barHeight,
      width: double.infinity,
      decoration: BoxDecoration(
        color: AdminArcticPalette.progressTrack,
        borderRadius: BorderRadius.circular(999),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final maxWidth = constraints.maxWidth;
          return TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: fraction),
            duration: const Duration(milliseconds: 450),
            curve: Curves.easeOutCubic,
            builder: (context, animatedValue, _) {
              if (animatedValue <= 0 || maxWidth <= 0) {
                return const SizedBox.shrink();
              }
              final fillWidth = math
                  .max(_barHeight, maxWidth * animatedValue)
                  .clamp(0.0, maxWidth);
              return Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  width: fillWidth,
                  height: _barHeight,
                  decoration: BoxDecoration(
                    color: barColor,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 7),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: AdminArcticPalette.textPrimary,
            fontFamilyFallback: AdminArcticPalette.fontFallback,
          ),
        ),
      ],
    );
  }
}
