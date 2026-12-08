import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mcq_test_app/core/services/supabase_service.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/features/admin/screens/admin_gemini_keys_screen.dart';
import 'package:mcq_test_app/features/admin/screens/admin_institutions_screen.dart';
import 'package:mcq_test_app/features/admin/screens/admin_password_vault_screen.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_theme.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_arctic_background.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_arctic_card.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_desktop_sidebar.dart';
import 'package:mcq_test_app/features/admin/widgets/responsive_admin_data_table.dart';
import 'package:mcq_test_app/features/admin/widgets/study_material_card.dart';
import 'package:mcq_test_app/features/admin/widgets/study_material_filter_toolbar.dart';
import 'package:mcq_test_app/features/admin/widgets/study_material_filters.dart';
import 'package:mcq_test_app/models/study_material.dart';
import 'package:url_launcher/url_launcher.dart';

class AdminMaterialsScreen extends StatefulWidget {
  const AdminMaterialsScreen({
    super.key,
    this.initialSidebarCollapsed,
    this.returnToVault = false,
  });

  final bool? initialSidebarCollapsed;
  final bool returnToVault;

  @override
  State<AdminMaterialsScreen> createState() => _AdminMaterialsScreenState();
}

class _AdminMaterialsScreenState extends State<AdminMaterialsScreen> {
  static const _pageSizes = [10, 25, 50, 100];

  final _supabase = SupabaseService();
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  final _resultsHeading = GlobalKey();

  List<StudyMaterial> _materials = [];
  var _options = materialScopeOptions(const []);
  MaterialFilters _filters = const MaterialFilters();
  MaterialSort _sort = MaterialSort.newest;
  int _page = 0;
  int _pageSize = 10;
  bool _isLoading = true;
  bool _loadFailed = false;
  bool? _sidebarCollapsed;
  Future<void>? _pendingLoad;

  String get _query => _searchController.text.trim().toLowerCase();

  @override
  void initState() {
    super.initState();
    _sidebarCollapsed = widget.initialSidebarCollapsed;
    _loadMaterials();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadMaterials() {
    return _pendingLoad ??= _fetchMaterials().whenComplete(
      () => _pendingLoad = null,
    );
  }

  Future<void> _fetchMaterials() async {
    setState(() {
      _isLoading = true;
      _loadFailed = false;
    });
    try {
      final materials = await _supabase.getAllStudyMaterials();
      if (!mounted) return;
      setState(() {
        _materials = materials;
        _options = materialScopeOptions(materials);
        _page = math.min(
          _page,
          math.max(0, (_count(_filters) - 1) ~/ _pageSize),
        );
        _isLoading = false;
      });
    } catch (error) {
      debugPrint('Unable to load Admin study materials: $error');
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadFailed = true;
      });
    }
  }

  int _count(MaterialFilters filters) {
    final query = _query;
    return _materials
        .where((material) => filters.matches(material, query))
        .length;
  }

  void _setFilters(MaterialFilters filters) => setState(() {
    _filters = filters;
    _page = 0;
  });

  void _clearFilters() {
    _searchController.clear();
    _setFilters(const MaterialFilters());
  }

  Future<void> _showFilters() async {
    final filters = await showStudyMaterialFilterSheet(
      context,
      filters: _filters,
      options: _options,
      countMatches: _count,
    );
    if (mounted && filters != null) _setFilters(filters);
  }

  Future<void> _copyLink(StudyMaterial material) async {
    try {
      await Clipboard.setData(ClipboardData(text: material.url.trim()));
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Link copied')));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Could not copy the link')));
    }
  }

  void _showDetails(StudyMaterial material) {
    showDialog<void>(
      context: context,
      builder: (context) => AdminArcticThemeScope(
        child: AlertDialog(
          title: Text(material.title),
          scrollable: true,
          content: SizedBox(
            width: 480,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                StudyMaterialMetadata(material: material),
                const SizedBox(height: 12),
                Text(
                  material.teacherName,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                if (material.description?.trim() case final String notes
                    when notes.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: SelectableText(notes),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
            FilledButton.icon(
              onPressed: () => _openLink(material),
              icon: const Icon(Icons.open_in_new_rounded, size: 16),
              label: const Text('Open Link'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openVault() async {
    if (widget.returnToVault) {
      Navigator.pop(context);
      return;
    }
    final tab = await Navigator.push<int>(
      context,
      MaterialPageRoute(
        builder: (_) => const AdminPasswordVaultScreen(returnToMaterials: true),
      ),
    );
    if (mounted && tab != null) Navigator.pop(context, tab);
  }

  void _goToPage(int page) {
    setState(() => _page = page);
    final heading = _resultsHeading.currentContext;
    if (heading != null) {
      Scrollable.ensureVisible(
        heading,
        duration: const Duration(milliseconds: 180),
      );
    }
  }

  Future<void> _openLink(StudyMaterial material) async {
    var rawUrl = material.url.trim();
    if (!rawUrl.startsWith('http://') && !rawUrl.startsWith('https://')) {
      rawUrl = 'https://$rawUrl';
    }

    final uri = Uri.tryParse(rawUrl);
    if (uri == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Invalid link URL'),
          backgroundColor: AdminArcticPalette.error,
        ),
      );
      return;
    }

    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        await Clipboard.setData(ClipboardData(text: rawUrl));
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Could not open automatically. Link copied!'),
              backgroundColor: AdminArcticPalette.oceanBlue,
            ),
          );
        }
      }
    } catch (e) {
      await Clipboard.setData(ClipboardData(text: rawUrl));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Link copied to clipboard: $rawUrl'),
            backgroundColor: AdminArcticPalette.oceanBlue,
          ),
        );
      }
    }
  }

  Future<void> _deleteMaterial(StudyMaterial material) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AdminArcticThemeScope(
        child: AlertDialog(
          title: const Text('Delete Study Material?'),
          content: Text(
            'Are you sure you want to permanently remove "${material.title}" uploaded by ${material.teacherName}? Students will lose access immediately.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AdminArcticPalette.error,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true && mounted) {
      try {
        await _supabase.deleteStudyMaterial(material.id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Material deleted successfully'),
              backgroundColor: AdminArcticPalette.success,
            ),
          );
          await _loadMaterials();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to delete: $e'),
              backgroundColor: AdminArcticPalette.error,
            ),
          );
        }
      }
    }
  }

  void _showEditDialog(StudyMaterial material) {
    final titleController = TextEditingController(text: material.title);
    final descController = TextEditingController(
      text: material.description ?? '',
    );
    final urlController = TextEditingController(text: material.url);

    showDialog(
      context: context,
      builder: (ctx) => AdminArcticThemeScope(
        child: AlertDialog(
          title: const Text('Edit Study Material'),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: titleController,
                    decoration: const InputDecoration(labelText: 'Title *'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: urlController,
                    decoration: const InputDecoration(labelText: 'URL Link *'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: descController,
                    decoration: const InputDecoration(
                      labelText: 'Description (Optional)',
                    ),
                    maxLines: 2,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final newTitle = titleController.text.trim();
                final newUrl = urlController.text.trim();
                if (newTitle.isEmpty || newUrl.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Title and URL cannot be empty'),
                    ),
                  );
                  return;
                }

                final updated = material.copyWith(
                  title: newTitle,
                  url: newUrl,
                  description: descController.text.trim(),
                  updatedAt: DateTime.now(),
                );

                try {
                  await _supabase.updateStudyMaterial(updated);
                  if (!ctx.mounted || !mounted) return;
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Material updated'),
                      backgroundColor: AdminArcticPalette.success,
                    ),
                  );
                  _loadMaterials();
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Failed to update: $e'),
                        backgroundColor: AdminArcticPalette.error,
                      ),
                    );
                  }
                }
              },
              child: const Text('Save Changes'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final query = _query;
    final filtered =
        _materials
            .where((material) => _filters.matches(material, query))
            .toList()
          ..sort(_sort.compare);

    return AdminArcticThemeScope(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final mobile = AdminBreakpoints.isMobile(width);
          final desktop = AdminBreakpoints.isDesktop(width);
          final collapsed = _sidebarCollapsed ?? !desktop;
          final refresh = IconButton(
            icon: const Icon(AppIcons.refresh),
            tooltip: 'Refresh',
            onPressed: _isLoading ? null : _loadMaterials,
          );
          return Scaffold(
            backgroundColor: AdminArcticPalette.pageBackgroundTop,
            appBar: mobile
                ? AppBar(
                    automaticallyImplyLeading: false,
                    leading: BackButton(
                      onPressed: () => Navigator.maybePop(context),
                    ),
                    titleSpacing: 0,
                    backgroundColor: AdminArcticPalette.deepArctic,
                    foregroundColor: Colors.white,
                    systemOverlayStyle: SystemUiOverlayStyle.light,
                    toolbarHeight: 64,
                    title: const Text(
                      'Manage Study Materials',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    actions: [refresh],
                  )
                : null,
            body: Row(
              children: [
                if (!mobile)
                  AdminDesktopSidebar(
                    selectedTabIndex: -1,
                    selectedSecondaryIndex: 1,
                    collapsed: collapsed,
                    onSelectTab: (tab) => Navigator.pop(context, tab),
                    onOpenPasswordVault: _openVault,
                    onOpenMaterials: () {},
                    onOpenGeminiKeys: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const AdminGeminiKeysScreen(),
                      ),
                    ),
                    onOpenInstitutions: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const AdminInstitutionsScreen(),
                      ),
                    ),
                  ),
                Expanded(
                  child: AdminArcticBackground(
                    showHeaderWaves: !mobile,
                    child: SafeArea(
                      top: !mobile,
                      child: Column(
                        children: [
                          if (!mobile)
                            Padding(
                              padding: EdgeInsets.fromLTRB(
                                desktop ? 24 : 16,
                                14,
                                desktop ? 24 : 16,
                                8,
                              ),
                              child: Row(
                                children: [
                                  IconButton(
                                    onPressed: () => setState(
                                      () => _sidebarCollapsed = !collapsed,
                                    ),
                                    tooltip: collapsed
                                        ? 'Expand sidebar'
                                        : 'Collapse sidebar',
                                    icon: Icon(
                                      collapsed
                                          ? Icons.menu_open_rounded
                                          : Icons.menu_rounded,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Manage Study Materials',
                                          style: Theme.of(context)
                                              .textTheme
                                              .headlineSmall
                                              ?.copyWith(
                                                fontWeight: FontWeight.w800,
                                                color: AdminArcticPalette
                                                    .deepArctic,
                                              ),
                                        ),
                                        const Text(
                                          'Manage and organize teacher-shared academic resources.',
                                          style: TextStyle(
                                            color: AdminArcticPalette
                                                .textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  refresh,
                                ],
                              ),
                            ),
                          Expanded(
                            child: LayoutBuilder(
                              builder: (context, inner) => _buildLibrary(
                                filtered,
                                width: inner.maxWidth,
                                padding: desktop ? 24 : 16,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildLibrary(
    List<StudyMaterial> filtered, {
    required double width,
    required double padding,
  }) {
    final contentWidth = width - padding * 2;
    final columns = contentWidth >= 1200 ? 3 : (contentWidth >= 690 ? 2 : 1);
    final pageCount = math.max(
      1,
      (filtered.length + _pageSize - 1) ~/ _pageSize,
    );
    final start = _page * _pageSize;
    final end = math.min(start + _pageSize, filtered.length);
    final itemCount = _isLoading
        ? columns * 3
        : (_loadFailed ? 0 : end - start);

    return RefreshIndicator(
      onRefresh: _loadMaterials,
      child: CustomScrollView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(padding, 14, padding, 12),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!_loadFailed) ...[
                    StudyMaterialStatisticsGrid(
                      materials: _materials,
                      loading: _isLoading,
                    ),
                    const SizedBox(height: 16),
                  ],
                  StudyMaterialFilterToolbar(
                    searchController: _searchController,
                    onSearchChanged: () => setState(() => _page = 0),
                    filters: _filters,
                    options: _options,
                    onFiltersChanged: _setFilters,
                    onAdvancedFilters: _showFilters,
                  ),
                  if (!_isLoading && !_loadFailed) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      key: _resultsHeading,
                      spacing: 12,
                      runSpacing: 6,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text.rich(
                          TextSpan(
                            text: 'All Study Materials',
                            children: [
                              TextSpan(
                                text: '  (${filtered.length})',
                                style: const TextStyle(
                                  color: AdminArcticPalette.oceanBlue,
                                ),
                              ),
                            ],
                          ),
                          style: const TextStyle(
                            color: AdminArcticPalette.deepArctic,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        _buildSort(),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (_loadFailed || (!_isLoading && filtered.isEmpty))
            SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: padding),
              sliver: SliverToBoxAdapter(child: _buildStatus()),
            ),
          if (itemCount > 0)
            SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: padding),
              sliver: SliverList.builder(
                itemCount: (itemCount + columns - 1) ~/ columns,
                itemBuilder: (context, row) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var column = 0; column < columns; column++) ...[
                        if (column > 0) const SizedBox(width: 12),
                        Expanded(
                          child: row * columns + column >= itemCount
                              ? const SizedBox.shrink()
                              : _isLoading
                              ? const StudyMaterialSkeleton()
                              : _buildCard(
                                  filtered[start + row * columns + column],
                                ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          if (!_isLoading && !_loadFailed && filtered.isNotEmpty)
            SliverPadding(
              padding: EdgeInsets.fromLTRB(padding, 0, padding, 20),
              sliver: SliverToBoxAdapter(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: AdminPaginationFooter(
                    start: start + 1,
                    end: end,
                    total: filtered.length,
                    itemLabel: 'materials',
                    currentPage: _page,
                    pageCount: pageCount,
                    rowsPerPage: _pageSize,
                    rowsPerPageOptions: _pageSizes,
                    compact: contentWidth < 540,
                    onRowsPerPageChanged: (size) {
                      setState(() => _pageSize = size);
                      _goToPage(0);
                    },
                    onPageChanged: _goToPage,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSort() {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AdminArcticPalette.cardBorder),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<MaterialSort>(
            value: _sort,
            icon: const Icon(Icons.expand_more_rounded, size: 20),
            items: [
              for (final sort in MaterialSort.values)
                DropdownMenuItem(value: sort, child: Text(sort.label)),
            ],
            onChanged: (sort) {
              if (sort == null) return;
              setState(() {
                _sort = sort;
                _page = 0;
              });
            },
          ),
        ),
      ),
    );
  }

  Widget _buildStatus() {
    final hasFilters = _filters.count > 0 || _query.isNotEmpty;
    return AdminArcticCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              height: 76,
              width: 76,
              decoration: const BoxDecoration(
                color: AdminArcticPalette.frostWhite,
                shape: BoxShape.circle,
              ),
              child: Icon(
                _loadFailed
                    ? Icons.cloud_off_outlined
                    : Icons.auto_stories_outlined,
                color: AdminArcticPalette.oceanBlue,
                size: 36,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            _loadFailed
                ? 'Could not load study materials'
                : 'No Study Materials Found',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AdminArcticPalette.deepArctic,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _loadFailed
                ? 'Check your connection and try again.'
                : hasFilters
                ? 'Try a different search or clear your filters.'
                : 'Teacher-shared resources will appear here.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AdminArcticPalette.textSecondary),
          ),
          if (_loadFailed || hasFilters) ...[
            const SizedBox(height: 12),
            Center(
              child: OutlinedButton(
                onPressed: _loadFailed ? _loadMaterials : _clearFilters,
                child: Text(_loadFailed ? 'Retry' : 'Clear Filters'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCard(StudyMaterial material) {
    return StudyMaterialCard(
      key: ValueKey(material.id),
      material: material,
      onOpen: () => _openLink(material),
      onDetails: () => _showDetails(material),
      onEdit: () => _showEditDialog(material),
      onCopy: () => _copyLink(material),
      onDelete: () => _deleteMaterial(material),
    );
  }
}
