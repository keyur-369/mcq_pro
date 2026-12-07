import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';

/// Lazy-paginated 2-column card wrap for Tablet Web viewbands (`>= 640px`)
/// so large user directories never build hundreds of offscreen cards at once.
class ResponsiveAdminPagedGrid extends StatefulWidget {
  const ResponsiveAdminPagedGrid({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    required this.availableWidth,
    this.spacing = 12.0,
    this.pageSize = 24,
  }) : assert(itemCount >= 0);

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final double availableWidth;
  final double spacing;
  final int pageSize;

  @override
  State<ResponsiveAdminPagedGrid> createState() =>
      _ResponsiveAdminPagedGridState();
}

class _ResponsiveAdminPagedGridState extends State<ResponsiveAdminPagedGrid> {
  int _page = 0;

  @override
  void didUpdateWidget(ResponsiveAdminPagedGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.itemCount != oldWidget.itemCount) {
      _clampPage();
    }
  }

  void _clampPage() {
    if (widget.itemCount <= widget.pageSize) {
      _page = 0;
      return;
    }
    final pageCount = (widget.itemCount / widget.pageSize).ceil();
    if (_page >= pageCount) {
      _page = math.max(0, pageCount - 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tileWidth = (widget.availableWidth - widget.spacing) / 2;
    final pageCount = widget.itemCount == 0
        ? 1
        : (widget.itemCount / widget.pageSize).ceil();
    final safePage = _page.clamp(0, pageCount - 1);
    final start = safePage * widget.pageSize;
    final end = math.min(start + widget.pageSize, widget.itemCount);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: widget.spacing,
          runSpacing: widget.spacing,
          children: [
            for (int i = start; i < end; i++)
              SizedBox(
                width: tileWidth,
                child: widget.itemBuilder(context, i),
              ),
          ],
        ),
        if (widget.itemCount > widget.pageSize) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AdminArcticPalette.cardSurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AdminArcticPalette.cardBorder),
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 6,
              children: [
                Text(
                  'Showing ${start + 1}–$end of ${widget.itemCount}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AdminArcticPalette.textSecondary,
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      onPressed: safePage > 0
                          ? () => setState(() => _page = safePage - 1)
                          : null,
                      tooltip: 'Previous page',
                      icon: const Icon(Icons.chevron_left_rounded),
                    ),
                    Text(
                      'Page ${safePage + 1} / $pageCount',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AdminArcticPalette.textPrimary,
                      ),
                    ),
                    IconButton(
                      onPressed: safePage < pageCount - 1
                          ? () => setState(() => _page = safePage + 1)
                          : null,
                      tooltip: 'Next page',
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
