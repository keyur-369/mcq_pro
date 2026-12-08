import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';

typedef IndexedDataRowBuilder =
    DataRow Function(BuildContext context, int index);

/// Responsive Arctic Ice DataTable wrapper with horizontal scrollbars and
/// lazy pagination for Desktop and Landscape Tablet web views.
class ResponsiveAdminDataTable extends StatefulWidget {
  const ResponsiveAdminDataTable({
    super.key,
    required this.columns,
    required List<DataRow> rows,
    this.minTableWidth = 820,
    this.paginate = true,
    this.alwaysShowPagination = false,
    this.initialRowsPerPage = 25,
    this.rowsPerPageOptions = const [10, 25, 50, 100],
    this.enableTextSelection = false,
    this.itemLabel = 'items',
    this.dataRowMinHeight = 54,
    this.dataRowMaxHeight = 62,
    this.headingRowHeight = 46,
    this.sortColumnIndex,
    this.sortAscending = true,
    this.resetPageKey,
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
    this.alwaysShowPagination = false,
    this.initialRowsPerPage = 25,
    this.rowsPerPageOptions = const [10, 25, 50, 100],
    this.enableTextSelection = false,
    this.itemLabel = 'items',
    this.dataRowMinHeight = 54,
    this.dataRowMaxHeight = 62,
    this.headingRowHeight = 46,
    this.sortColumnIndex,
    this.sortAscending = true,
    this.resetPageKey,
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
  final bool alwaysShowPagination;
  final int initialRowsPerPage;
  final List<int> rowsPerPageOptions;
  final bool enableTextSelection;
  final String itemLabel;
  final double dataRowMinHeight;
  final double dataRowMaxHeight;
  final double headingRowHeight;
  final int? sortColumnIndex;
  final bool sortAscending;
  final Object? resetPageKey;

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
    if (widget.resetPageKey != oldWidget.resetPageKey) {
      _currentPage = 0;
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
    final showPagination =
        widget.paginate &&
        total > 0 &&
        (widget.alwaysShowPagination || total > _rowsPerPage);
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
                    sortColumnIndex: widget.sortColumnIndex,
                    sortAscending: widget.sortAscending,
                    dataRowMinHeight: widget.dataRowMinHeight,
                    dataRowMaxHeight: widget.dataRowMaxHeight,
                    headingRowHeight: widget.headingRowHeight,
                    horizontalMargin: 18,
                    columnSpacing: 18,
                    dividerThickness: 1,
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
                AdminPaginationFooter(
                  start: startIndex + 1,
                  end: endIndex,
                  total: total,
                  itemLabel: widget.itemLabel,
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

class AdminPaginationFooter extends StatelessWidget {
  const AdminPaginationFooter({
    super.key,
    this.compact = false,
    required this.start,
    required this.end,
    required this.total,
    required this.itemLabel,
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
  final String itemLabel;
  final int currentPage;
  final int pageCount;
  final int rowsPerPage;
  final List<int> rowsPerPageOptions;
  final ValueChanged<int> onRowsPerPageChanged;
  final ValueChanged<int> onPageChanged;

  final bool compact;

  List<int> _visiblePageTokens() {
    if (pageCount <= 7) {
      return List<int>.generate(pageCount, (i) => i);
    }
    if (currentPage <= 3) {
      return [0, 1, 2, 3, 4, -1, pageCount - 1];
    }
    if (currentPage >= pageCount - 4) {
      return [
        0,
        -1,
        pageCount - 5,
        pageCount - 4,
        pageCount - 3,
        pageCount - 2,
        pageCount - 1,
      ];
    }
    return [
      0,
      -1,
      currentPage - 1,
      currentPage,
      currentPage + 1,
      -1,
      pageCount - 1,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final canPrev = currentPage > 0;
    final canNext = currentPage < pageCount - 1;
    final pageTokens = _visiblePageTokens();

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AdminArcticPalette.cardSurface,
        border: Border(top: BorderSide(color: AdminArcticPalette.cardBorder)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 16,
          runSpacing: 10,
          children: [
            Text(
              'Showing $start–$end of $total $itemLabel',
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AdminArcticPalette.textSecondary,
              ),
            ),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                if (rowsPerPageOptions.isNotEmpty)
                  _RowsPerPageSelector(
                    rowsPerPage: rowsPerPage,
                    options: rowsPerPageOptions,
                    onSelected: onRowsPerPageChanged,
                  ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _PaginationNavButton(
                      icon: Icons.chevron_left_rounded,
                      tooltip: 'Previous page',
                      onPressed: canPrev
                          ? () => onPageChanged(currentPage - 1)
                          : null,
                    ),
                    const SizedBox(width: 6),
                    if (compact)
                      Text('Page ${currentPage + 1} / $pageCount')
                    else
                      for (int i = 0; i < pageTokens.length; i++) ...[
                        if (i > 0) const SizedBox(width: 4),
                        if (pageTokens[i] == -1)
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 4),
                            child: Text(
                              '…',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AdminArcticPalette.textSecondary,
                              ),
                            ),
                          )
                        else
                          _PageNumberPill(
                            pageNumber: pageTokens[i] + 1,
                            selected: pageTokens[i] == currentPage,
                            onTap: () => onPageChanged(pageTokens[i]),
                          ),
                      ],
                    const SizedBox(width: 6),
                    _PaginationNavButton(
                      icon: Icons.chevron_right_rounded,
                      tooltip: 'Next page',
                      onPressed: canNext
                          ? () => onPageChanged(currentPage + 1)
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

class _RowsPerPageSelector extends StatelessWidget {
  const _RowsPerPageSelector({
    required this.rowsPerPage,
    required this.options,
    required this.onSelected,
  });

  final int rowsPerPage;
  final List<int> options;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Row(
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
          onSelected: onSelected,
          itemBuilder: (_) => options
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
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AdminArcticPalette.frostWhite,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AdminArcticPalette.cardBorder),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$rowsPerPage',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AdminArcticPalette.deepArctic,
                  ),
                ),
                const SizedBox(width: 2),
                const Icon(
                  AppIcons.arrowDropDown,
                  size: 16,
                  color: AdminArcticPalette.oceanBlue,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _PageNumberPill extends StatelessWidget {
  const _PageNumberPill({
    required this.pageNumber,
    required this.selected,
    required this.onTap,
  });

  final int pageNumber;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? AdminArcticPalette.oceanBlue
          : AdminArcticPalette.cardSurface,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        hoverColor: AdminArcticPalette.frostWhite,
        child: Container(
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: selected
                  ? AdminArcticPalette.oceanBlue
                  : AdminArcticPalette.cardBorder,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            '$pageNumber',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : AdminArcticPalette.deepArctic,
            ),
          ),
        ),
      ),
    );
  }
}

class _PaginationNavButton extends StatelessWidget {
  const _PaginationNavButton({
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
        backgroundColor: AdminArcticPalette.cardSurface,
        foregroundColor: enabled
            ? AdminArcticPalette.deepArctic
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
