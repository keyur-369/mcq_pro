import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';

typedef IndexedDataRowBuilder = DataRow Function(BuildContext context, int index);

/// Responsive Arctic Ice DataTable wrapper with horizontal scrollbars and
/// optional lazy pagination for Desktop and Landscape Tablet web views.
class ResponsiveAdminDataTable extends StatefulWidget {
  const ResponsiveAdminDataTable({
    super.key,
    required this.columns,
    required List<DataRow> rows,
    this.minTableWidth = 820,
    this.paginate = true,
    this.initialRowsPerPage = 25,
    this.rowsPerPageOptions = const [25, 50, 100],
    this.enableTextSelection = false,
  }) : _rows = rows,
       _itemCount = null,
       _rowBuilder = null;

  /// Lazily constructs only the visible page's [DataRow]s so large datasets
  /// render in a single frame on Flutter Web.
  const ResponsiveAdminDataTable.builder({
    super.key,
    required this.columns,
    required int itemCount,
    required IndexedDataRowBuilder rowBuilder,
    this.minTableWidth = 820,
    this.paginate = true,
    this.initialRowsPerPage = 25,
    this.rowsPerPageOptions = const [25, 50, 100],
    this.enableTextSelection = false,
  }) : assert(itemCount >= 0),
       _rows = null,
       _itemCount = itemCount,
       _rowBuilder = rowBuilder;

  final List<DataColumn> columns;
  final List<DataRow>? _rows;
  final int? _itemCount;
  final IndexedDataRowBuilder? _rowBuilder;
  final double minTableWidth;
  final bool paginate;
  final int initialRowsPerPage;
  final List<int> rowsPerPageOptions;
  final bool enableTextSelection;

  @override
  State<ResponsiveAdminDataTable> createState() =>
      _ResponsiveAdminDataTableState();
}

class _ResponsiveAdminDataTableState extends State<ResponsiveAdminDataTable> {
  final ScrollController _horizontalController = ScrollController();
  late int _rowsPerPage;
  int _currentPage = 0;

  int get _totalCount => widget._rows?.length ?? widget._itemCount ?? 0;

  @override
  void initState() {
    super.initState();
    _rowsPerPage = widget.initialRowsPerPage;
  }

  @override
  void didUpdateWidget(ResponsiveAdminDataTable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialRowsPerPage != oldWidget.initialRowsPerPage) {
      _rowsPerPage = widget.initialRowsPerPage;
    }
    _clampCurrentPage();
  }

  void _clampCurrentPage() {
    if (!widget.paginate || _rowsPerPage <= 0 || _totalCount == 0) {
      _currentPage = 0;
      return;
    }
    final pageCount = (_totalCount / _rowsPerPage).ceil();
    if (_currentPage >= pageCount) {
      _currentPage = math.max(0, pageCount - 1);
    }
  }

  @override
  void dispose() {
    _horizontalController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AdminArcticPalette.panelRadius);
    final total = _totalCount;
    final showPagination = widget.paginate && total > _rowsPerPage;
    final pageCount = (!widget.paginate || total == 0)
        ? 1
        : (total / _rowsPerPage).ceil();
    final safePage = _currentPage.clamp(0, pageCount - 1);
    final startIndex = widget.paginate ? safePage * _rowsPerPage : 0;
    final endIndex = widget.paginate
        ? math.min(startIndex + _rowsPerPage, total)
        : total;

    final visibleRows = widget._rows != null
        ? widget._rows!.sublist(startIndex, endIndex)
        : List<DataRow>.generate(
            endIndex - startIndex,
            (offset) => widget._rowBuilder!(context, startIndex + offset),
            growable: false,
          );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AdminArcticPalette.cardSurface,
        borderRadius: radius,
        border: Border.all(color: AdminArcticPalette.cardBorder),
        boxShadow: AdminArcticPalette.cardShadow,
      ),
      child: ClipRRect(
        borderRadius: radius,
        clipBehavior: Clip.hardEdge,
        child: Material(
          type: MaterialType.transparency,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final tableWidth = constraints.maxWidth > widget.minTableWidth
                      ? constraints.maxWidth
                      : widget.minTableWidth;

                  Widget table = DataTable(
                    showCheckboxColumn: false,
                    dataRowMinHeight: 62,
                    dataRowMaxHeight: 74,
                    headingRowHeight: 48,
                    horizontalMargin: 18,
                    columnSpacing: 20,
                    columns: widget.columns,
                    rows: visibleRows,
                  );

                  if (widget.enableTextSelection) {
                    table = SelectionArea(child: table);
                  }

                  return Scrollbar(
                    controller: _horizontalController,
                    thumbVisibility: tableWidth > constraints.maxWidth,
                    child: SingleChildScrollView(
                      controller: _horizontalController,
                      scrollDirection: Axis.horizontal,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minWidth: tableWidth),
                        child: table,
                      ),
                    ),
                  );
                },
              ),
              if (showPagination)
                _TablePaginationBar(
                  start: startIndex + 1,
                  end: endIndex,
                  total: total,
                  currentPage: safePage,
                  pageCount: pageCount,
                  rowsPerPage: _rowsPerPage,
                  rowsPerPageOptions: widget.rowsPerPageOptions,
                  onRowsPerPageChanged: (value) {
                    setState(() {
                      _rowsPerPage = value;
                      _currentPage = 0;
                    });
                  },
                  onPageChanged: (page) {
                    setState(() => _currentPage = page);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TablePaginationBar extends StatelessWidget {
  const _TablePaginationBar({
    required this.start,
    required this.end,
    required this.total,
    required this.currentPage,
    required this.pageCount,
    required this.rowsPerPage,
    required this.rowsPerPageOptions,
    required this.onRowsPerPageChanged,
    required this.onPageChanged,
  });

  final int start;
  final int end;
  final int total;
  final int currentPage;
  final int pageCount;
  final int rowsPerPage;
  final List<int> rowsPerPageOptions;
  final ValueChanged<int> onRowsPerPageChanged;
  final ValueChanged<int> onPageChanged;

  @override
  Widget build(BuildContext context) {
    final canPrev = currentPage > 0;
    final canNext = currentPage < pageCount - 1;

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AdminArcticPalette.frostWhite,
        border: Border(top: BorderSide(color: AdminArcticPalette.cardBorder)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 16,
          runSpacing: 8,
          children: [
            Text(
              'Showing $start–$end of $total',
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AdminArcticPalette.textSecondary,
              ),
            ),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 6,
              children: [
                if (rowsPerPageOptions.isNotEmpty)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Rows:',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AdminArcticPalette.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 6),
                      PopupMenuButton<int>(
                        tooltip: 'Rows per page',
                        onSelected: onRowsPerPageChanged,
                        itemBuilder: (_) => rowsPerPageOptions
                            .map(
                              (count) => PopupMenuItem<int>(
                                value: count,
                                height: 34,
                                child: Text(
                                  '$count / page',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: count == rowsPerPage
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: count == rowsPerPage
                                        ? AdminArcticPalette.oceanBlue
                                        : AdminArcticPalette.textPrimary,
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AdminArcticPalette.cardSurface,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: AdminArcticPalette.cardBorder,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '$rowsPerPage',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: AdminArcticPalette.textPrimary,
                                ),
                              ),
                              const SizedBox(width: 2),
                              const Icon(
                                AppIcons.arrowDropDown,
                                size: 16,
                                color: AdminArcticPalette.textSecondary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                Text(
                  'Page ${currentPage + 1} of $pageCount',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AdminArcticPalette.textPrimary,
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _PaginationIconButton(
                      icon: Icons.first_page_rounded,
                      tooltip: 'First page',
                      onPressed: canPrev ? () => onPageChanged(0) : null,
                    ),
                    const SizedBox(width: 4),
                    _PaginationIconButton(
                      icon: Icons.chevron_left_rounded,
                      tooltip: 'Previous page',
                      onPressed: canPrev
                          ? () => onPageChanged(currentPage - 1)
                          : null,
                    ),
                    const SizedBox(width: 4),
                    _PaginationIconButton(
                      icon: Icons.chevron_right_rounded,
                      tooltip: 'Next page',
                      onPressed: canNext
                          ? () => onPageChanged(currentPage + 1)
                          : null,
                    ),
                    const SizedBox(width: 4),
                    _PaginationIconButton(
                      icon: Icons.last_page_rounded,
                      tooltip: 'Last page',
                      onPressed: canNext
                          ? () => onPageChanged(pageCount - 1)
                          : null,
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PaginationIconButton extends StatelessWidget {
  const _PaginationIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
      style: IconButton.styleFrom(
        backgroundColor: enabled
            ? AdminArcticPalette.cardSurface
            : Colors.transparent,
        foregroundColor: enabled
            ? AdminArcticPalette.oceanBlue
            : AdminArcticPalette.textMuted,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(
            color: enabled
                ? AdminArcticPalette.cardBorder
                : AdminArcticPalette.cardBorder.withValues(alpha: 0.5),
          ),
        ),
      ),
      icon: Icon(icon, size: 18),
    );
  }
}
