import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mcq_test_app/core/services/supabase_service.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/features/teacher/screens/teacher_add_edit_material_screen.dart';
import 'package:mcq_test_app/features/teacher/theme/teacher_arctic_palette.dart';
import 'package:mcq_test_app/features/teacher/widgets/teacher_arctic_components.dart';
import 'package:mcq_test_app/models/study_material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Displays Teacher's Study Materials & Links in the Arctic Ice design system.
///
/// Supports Desktop Grid/List toggle, `+ Add Material` header CTA on Web,
/// floating Primary Blue FAB on Mobile, search, resource type & subject filters,
/// truncated copyable URLs, Open Resource, and Edit/Delete actions.
class TeacherMaterialsScreen extends StatefulWidget {
  final bool skipInitialLoad;
  final List<StudyMaterial>? initialMaterials;
  final VoidCallback? onBack;

  const TeacherMaterialsScreen({
    super.key,
    this.skipInitialLoad = false,
    this.initialMaterials,
    this.onBack,
  });

  @override
  State<TeacherMaterialsScreen> createState() => _TeacherMaterialsScreenState();
}

class _TeacherMaterialsScreenState extends State<TeacherMaterialsScreen> {
  final _supabase = SupabaseService();
  final TextEditingController _searchController = TextEditingController();

  List<StudyMaterial> _materials = [];
  bool _isLoading = true;
  String _selectedSubject = 'all';
  String _selectedType = 'all'; // 'all', 'youtube', 'drive'
  String _searchQuery = '';
  bool _isGridView = true;

  @override
  void initState() {
    super.initState();
    if (widget.skipInitialLoad) {
      _materials = widget.initialMaterials ?? const [];
      _isLoading = false;
    } else {
      _loadMaterials();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadMaterials() async {
    if (widget.skipInitialLoad) return;
    setState(() => _isLoading = true);
    try {
      final user = _supabase.currentUser;
      if (user != null) {
        final list = await _supabase.getTeacherMaterials(user.id);
        if (mounted) {
          setState(() {
            _materials = list;
            _isLoading = false;
          });
        }
      } else {
        if (mounted) setState(() => _isLoading = false);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        showTeacherToast(context, 'Failed to load materials: $e', isError: true);
      }
    }
  }

  List<StudyMaterial> get _filteredMaterials {
    return _materials.where((m) {
      if (_selectedSubject != 'all' &&
          m.subject.toLowerCase() != _selectedSubject.toLowerCase()) {
        return false;
      }
      if (_selectedType == 'youtube' && !m.isYouTube) return false;
      if (_selectedType == 'drive' && !m.isDrive) return false;
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final matchTitle = m.title.toLowerCase().contains(q);
        final matchDesc = (m.description ?? '').toLowerCase().contains(q);
        final matchSub = m.subject.toLowerCase().contains(q);
        if (!matchTitle && !matchDesc && !matchSub) return false;
      }
      return true;
    }).toList();
  }

  Future<void> _openLink(String urlString) async {
    var raw = urlString.trim();
    if (raw.isEmpty) return;
    if (!raw.startsWith('http://') && !raw.startsWith('https://')) {
      raw = 'https://$raw';
    }
    final uri = Uri.tryParse(raw);
    if (uri == null) {
      showTeacherToast(context, 'Invalid URL', isError: true);
      return;
    }
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        showTeacherToast(context, 'Could not open link in browser', isError: true);
      }
    } catch (e) {
      if (mounted) {
        showTeacherToast(context, 'Error opening link: $e', isError: true);
      }
    }
  }

  Future<void> _deleteMaterial(StudyMaterial material) async {
    final confirm = await TeacherConfirmDialog.show(
      context,
      icon: AppIcons.deleteOutline,
      title: 'Delete Study Material?',
      message:
          'Are you sure you want to delete "${material.title}"? Students will no longer see this resource.',
      confirmLabel: 'Delete',
      destructive: true,
    );

    if (confirm && mounted) {
      try {
        await _supabase.deleteStudyMaterial(material.id);
        if (mounted) {
          showTeacherToast(context, 'Study material deleted', isSuccess: true);
          _loadMaterials();
        }
      } catch (e) {
        if (mounted) {
          showTeacherToast(context, 'Delete failed: $e', isError: true);
        }
      }
    }
  }

  Future<void> _navigateAddEdit([StudyMaterial? material]) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TeacherAddEditMaterialScreen(
          material: material,
          initialMaterialType:
              material == null && _selectedType == 'youtube' ? 'youtube' : null,
        ),
      ),
    );
    if (result == true && mounted) {
      _loadMaterials();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isWide =
        MediaQuery.sizeOf(context).width >= TeacherArcticPalette.mobileMaxWidth;

    return TeacherPageScaffold(
      title: 'Study Materials',
      subtitle: 'Manage and share learning resources with your students',
      headerIcon: AppIcons.autoStories,
      onBack: widget.onBack,
      onRefresh: widget.skipInitialLoad ? null : _loadMaterials,
      actions: [
        if (isWide)
          ElevatedButton.icon(
            onPressed: () => _navigateAddEdit(),
            style: ElevatedButton.styleFrom(
              backgroundColor: TeacherArcticPalette.primaryBlue,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(11),
              ),
            ),
            icon: const Icon(AppIcons.add, size: 17),
            label: const Text(
              'Add Material',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
          ),
      ],
      floatingActionButton: isWide
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _navigateAddEdit(),
              backgroundColor: TeacherArcticPalette.primaryBlue,
              foregroundColor: Colors.white,
              icon: const Icon(AppIcons.add),
              label: const Text(
                'Add Material',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isTabletUp = constraints.maxWidth >= 600;
          final filtered = _filteredMaterials;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.symmetric(horizontal: isTabletUp ? 0 : 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!isTabletUp) const SizedBox(height: 12),
                    _buildSearchAndFilters(
                      showViewToggle: constraints.maxWidth >= 720,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: TeacherArcticPalette.s12),
              Expanded(
                child: _isLoading
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: TeacherArcticPalette.primaryTeal,
                        ),
                      )
                    : filtered.isEmpty
                    ? Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: isTabletUp ? 0 : 16,
                        ),
                        child: TeacherEmptyStatePanel(
                          icon: AppIcons.videoLibraryOutline,
                          title: _materials.isEmpty
                              ? 'No study materials yet'
                              : 'No matching resources',
                          message: _materials.isEmpty
                              ? 'Share Drive documents, question banks or YouTube lectures with your assigned students.'
                              : 'Try adjusting your search or filter selections.',
                          actionLabel: _materials.isEmpty
                              ? 'Add Study Material'
                              : null,
                          onAction: _materials.isEmpty
                              ? () => _navigateAddEdit()
                              : null,
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadMaterials,
                        color: TeacherArcticPalette.primaryTeal,
                        child: _isGridView && constraints.maxWidth >= 720
                            ? GridView.builder(
                                padding: const EdgeInsets.only(bottom: 24),
                                itemCount: filtered.length,
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount:
                                          constraints.maxWidth >= 1120 ? 3 : 2,
                                      crossAxisSpacing: 14,
                                      mainAxisSpacing: 14,
                                      mainAxisExtent: 230,
                                    ),
                                itemBuilder: (context, index) =>
                                    _buildMaterialCard(filtered[index]),
                              )
                            : ListView.separated(
                                padding: EdgeInsets.fromLTRB(
                                  isTabletUp ? 0 : 16,
                                  0,
                                  isTabletUp ? 0 : 16,
                                  88,
                                ),
                                itemCount: filtered.length,
                                separatorBuilder: (context, index) =>
                                    const SizedBox(height: 12),
                                itemBuilder: (context, index) =>
                                    _buildMaterialCard(filtered[index]),
                              ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSearchAndFilters({required bool showViewToggle}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: TeacherArcticPalette.cardBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: TeacherArcticPalette.cardBorder),
        boxShadow: TeacherArcticPalette.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  onChanged: (val) => setState(() => _searchQuery = val.trim()),
                  decoration: TeacherArcticPalette.inputDecoration(
                    hintText: 'Search materials by title, subject, or topic...',
                    prefixIcon: AppIcons.search,
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close_rounded, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                  ),
                ),
              ),
              if (showViewToggle) ...[
                const SizedBox(width: 10),
                Container(
                  decoration: BoxDecoration(
                    color: TeacherArcticPalette.softSurface,
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: TeacherArcticPalette.cardBorder),
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: 'Grid View',
                        onPressed: () => setState(() => _isGridView = true),
                        icon: Icon(
                          AppIcons.gridView,
                          size: 19,
                          color: _isGridView
                              ? TeacherArcticPalette.primaryTeal
                              : TeacherArcticPalette.secondaryText,
                        ),
                      ),
                      IconButton(
                        tooltip: 'List View',
                        onPressed: () => setState(() => _isGridView = false),
                        icon: Icon(
                          AppIcons.checklist,
                          size: 19,
                          color: !_isGridView
                              ? TeacherArcticPalette.primaryTeal
                              : TeacherArcticPalette.secondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                TeacherChoiceChip(
                  label: 'All Types',
                  selected: _selectedType == 'all',
                  onTap: () => setState(() => _selectedType = 'all'),
                ),
                const SizedBox(width: 8),
                TeacherChoiceChip(
                  label: 'YouTube',
                  icon: AppIcons.playCircleFill,
                  accentColor: TeacherArcticPalette.youtubeRed,
                  selected: _selectedType == 'youtube',
                  onTap: () => setState(() => _selectedType = 'youtube'),
                ),
                const SizedBox(width: 8),
                TeacherChoiceChip(
                  label: 'Google Drive',
                  icon: AppIcons.addToDrive,
                  accentColor: TeacherArcticPalette.driveGreen,
                  selected: _selectedType == 'drive',
                  onTap: () => setState(() => _selectedType = 'drive'),
                ),
                const SizedBox(width: 14),
                const SizedBox(
                  height: 20,
                  child: VerticalDivider(
                    color: TeacherArcticPalette.cardBorder,
                  ),
                ),
                const SizedBox(width: 8),
                TeacherChoiceChip(
                  label: 'All Subjects',
                  selected: _selectedSubject == 'all',
                  onTap: () => setState(() => _selectedSubject = 'all'),
                ),
                const SizedBox(width: 8),
                for (final sub in ['Physics', 'Chemistry', 'Biology', 'Math'])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: TeacherChoiceChip(
                      label: sub,
                      selected: _selectedSubject == sub,
                      onTap: () => setState(() => _selectedSubject = sub),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMaterialCard(StudyMaterial material) {
    Color typeColor = TeacherArcticPalette.primaryTeal;
    IconData typeIcon = AppIcons.link;

    if (material.isYouTube) {
      typeColor = TeacherArcticPalette.youtubeRed;
      typeIcon = AppIcons.playCircleFill;
    } else if (material.isDrive) {
      typeColor = TeacherArcticPalette.driveGreen;
      typeIcon = AppIcons.addToDrive;
    }

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: TeacherArcticPalette.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: TeacherArcticPalette.cardBorder),
        boxShadow: TeacherArcticPalette.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              TeacherStatusBadge(
                icon: typeIcon,
                label: material.typeDisplay,
                foreground: typeColor,
                background: typeColor.withValues(alpha: 0.1),
              ),
              const SizedBox(width: 8),
              TeacherStatusBadge(
                label: material.subject,
                foreground: TeacherArcticPalette.primaryBlue,
                background: TeacherArcticPalette.lightCyan,
              ),
              const Spacer(),
              PopupMenuButton<String>(
                icon: const Icon(
                  AppIcons.moreVert,
                  size: 19,
                  color: TeacherArcticPalette.secondaryText,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                onSelected: (val) {
                  if (val == 'edit') {
                    _navigateAddEdit(material);
                  } else if (val == 'delete') {
                    _deleteMaterial(material);
                  }
                },
                itemBuilder: (ctx) => [
                  const PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(AppIcons.editOutline, size: 18),
                        SizedBox(width: 8),
                        Text('Edit Details'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(
                          AppIcons.deleteOutline,
                          size: 18,
                          color: TeacherArcticPalette.errorRed,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Delete Material',
                          style: TextStyle(
                            color: TeacherArcticPalette.errorRed,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            material.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w800,
              color: TeacherArcticPalette.primaryText,
            ),
          ),
          if (material.description != null &&
              material.description!.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              material.description!.trim(),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12.5,
                color: TeacherArcticPalette.secondaryText,
                height: 1.35,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(
                AppIcons.schoolOutline,
                size: 14,
                color: TeacherArcticPalette.secondaryText,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  material.scopeDisplay,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: TeacherArcticPalette.secondaryText,
                  ),
                ),
              ),
            ],
          ),
          const Spacer(),
          const Divider(height: 14, color: TeacherArcticPalette.rowDivider),
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: material.url));
                    showTeacherToast(
                      context,
                      'Link copied to clipboard!',
                      isSuccess: true,
                    );
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 5,
                      horizontal: 4,
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          AppIcons.copy,
                          size: 14,
                          color: TeacherArcticPalette.secondaryText,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            material.url,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: TeacherArcticPalette.secondaryText,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                onPressed: () => _openLink(material.url),
                icon: const Icon(AppIcons.openInNew, size: 14),
                label: const Text('Open'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: typeColor,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  minimumSize: const Size(0, 34),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
