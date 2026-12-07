import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:mcq_test_app/core/services/supabase_service.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/core/theme/app_text_styles.dart';
import 'package:mcq_test_app/core/widgets/animated_page.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_theme.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_arctic_background.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_arctic_card.dart';
import 'package:mcq_test_app/models/study_material.dart';
import 'package:url_launcher/url_launcher.dart';

class AdminMaterialsScreen extends StatefulWidget {
  const AdminMaterialsScreen({super.key});

  @override
  State<AdminMaterialsScreen> createState() => _AdminMaterialsScreenState();
}

class _AdminMaterialsScreenState extends State<AdminMaterialsScreen> {
  final _supabase = SupabaseService();
  final TextEditingController _searchController = TextEditingController();

  List<StudyMaterial> _materials = [];
  bool _isLoading = true;

  String _selectedSubject = 'all';
  String _selectedType = 'all'; // 'all', 'youtube', 'drive'
  String _selectedStandard = 'all'; // 'all', '11', '12'
  final String _selectedInstitution = 'all'; // 'all', 'Sharda Mandir', 'Tuition ACC'

  @override
  void initState() {
    super.initState();
    _loadMaterials();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadMaterials() async {
    setState(() => _isLoading = true);
    try {
      final list = await _supabase.getAllStudyMaterials();
      if (mounted) {
        setState(() {
          _materials = list;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load study materials: $e'),
            backgroundColor: AdminArcticPalette.error,
          ),
        );
      }
    }
  }

  List<StudyMaterial> get _filteredMaterials {
    final query = _searchController.text.trim().toLowerCase();
    return _materials.where((m) {
      if (_selectedSubject != 'all' &&
          m.subject.toLowerCase() != _selectedSubject.toLowerCase()) {
        return false;
      }
      if (_selectedType == 'youtube' && !m.isYouTube) {
        return false;
      }
      if (_selectedType == 'drive' && !m.isDrive) {
        return false;
      }
      if (_selectedStandard != 'all' && m.standard != _selectedStandard) {
        return false;
      }
      if (_selectedInstitution != 'all') {
        final isAcc = _selectedInstitution.toLowerCase().contains('acc');
        final mAcc = m.institution.toLowerCase().contains('acc');
        if (isAcc != mAcc) return false;
      }

      if (query.isNotEmpty) {
        final title = m.title.toLowerCase();
        final desc = (m.description ?? '').toLowerCase();
        final teacher = m.teacherName.toLowerCase();
        final sub = m.subject.toLowerCase();
        if (!title.contains(query) &&
            !desc.contains(query) &&
            !teacher.contains(query) &&
            !sub.contains(query)) {
          return false;
        }
      }
      return true;
    }).toList();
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

    if (confirmed == true) {
      try {
        await _supabase.deleteStudyMaterial(material.id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Material deleted successfully'),
              backgroundColor: AdminArcticPalette.success,
            ),
          );
        }
        _loadMaterials();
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
                  description: descController.text.trim().isEmpty
                      ? null
                      : descController.text.trim(),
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
    final filtered = _filteredMaterials;
    final subjects = ['all', 'Physics', 'Chemistry', 'Biology', 'Mathematics'];

    return AdminArcticThemeScope(
      child: Scaffold(
        backgroundColor: AdminArcticPalette.pageBackgroundTop,
        appBar: AppBar(
          title: const Text('Manage Study Materials'),
          actions: [
            IconButton(
              icon: const Icon(AppIcons.refresh),
              tooltip: 'Refresh',
              onPressed: _loadMaterials,
            ),
          ],
        ),
        body: AdminArcticBackground(
          child: AnimatedPage(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final isWide = width >= 840;
                final hPad = width < AdminBreakpoints.mobileMax ? 16.0 : 24.0;

                return Column(
                  children: [
                    // Filters Bar
                    Padding(
                      padding: EdgeInsets.fromLTRB(hPad, 16, hPad, 8),
                      child: Column(
                        children: [
                          TextField(
                            controller: _searchController,
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                              hintText: 'Search title, teacher, or notes...',
                              prefixIcon: const Icon(AppIcons.search),
                              suffixIcon: _searchController.text.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(
                                        AppIcons.clear,
                                        size: 20,
                                      ),
                                      onPressed: () {
                                        _searchController.clear();
                                        setState(() {});
                                      },
                                    )
                                  : null,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          // Type & Standard filter row
                          Align(
                            alignment: Alignment.centerLeft,
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  ChoiceChip(
                                    label: const Text('All Types'),
                                    selected: _selectedType == 'all',
                                    onSelected: (val) {
                                      if (val) {
                                        setState(() => _selectedType = 'all');
                                      }
                                    },
                                  ),
                                  const SizedBox(width: 8),
                                  ChoiceChip(
                                    avatar: const Icon(
                                      AppIcons.playCircleFill,
                                      color: Colors.red,
                                      size: 18,
                                    ),
                                    label: const Text('YouTube'),
                                    selected: _selectedType == 'youtube',
                                    selectedColor:
                                        Colors.red.withValues(alpha: 0.18),
                                    onSelected: (val) {
                                      if (val) {
                                        setState(
                                          () => _selectedType = 'youtube',
                                        );
                                      }
                                    },
                                  ),
                                  const SizedBox(width: 8),
                                  ChoiceChip(
                                    avatar: const Icon(
                                      AppIcons.cloudDone,
                                      color: AdminArcticPalette.arcticBlue,
                                      size: 18,
                                    ),
                                    label: const Text('Google Drive'),
                                    selected: _selectedType == 'drive',
                                    selectedColor: AdminArcticPalette.arcticBlue
                                        .withValues(alpha: 0.18),
                                    onSelected: (val) {
                                      if (val) {
                                        setState(() => _selectedType = 'drive');
                                      }
                                    },
                                  ),
                                  const SizedBox(width: 14),
                                  ChoiceChip(
                                    label: const Text('All Standards'),
                                    selected: _selectedStandard == 'all',
                                    onSelected: (val) {
                                      if (val) {
                                        setState(
                                          () => _selectedStandard = 'all',
                                        );
                                      }
                                    },
                                  ),
                                  const SizedBox(width: 8),
                                  ChoiceChip(
                                    label: const Text('Std 11'),
                                    selected: _selectedStandard == '11',
                                    onSelected: (val) {
                                      if (val) {
                                        setState(
                                          () => _selectedStandard = '11',
                                        );
                                      }
                                    },
                                  ),
                                  const SizedBox(width: 8),
                                  ChoiceChip(
                                    label: const Text('Std 12'),
                                    selected: _selectedStandard == '12',
                                    onSelected: (val) {
                                      if (val) {
                                        setState(
                                          () => _selectedStandard = '12',
                                        );
                                      }
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          // Subject filters
                          Align(
                            alignment: Alignment.centerLeft,
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: subjects.map((sub) {
                                  final isSelected =
                                      _selectedSubject.toLowerCase() ==
                                      sub.toLowerCase();
                                  return Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: FilterChip(
                                      label: Text(
                                        sub == 'all' ? 'All Subjects' : sub,
                                      ),
                                      selected: isSelected,
                                      onSelected: (val) {
                                        setState(() {
                                          _selectedSubject = val ? sub : 'all';
                                        });
                                      },
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Materials List / Responsive Grid
                    Expanded(
                      child: _isLoading
                          ? const Center(
                              child: SpinKitFadingCircle(
                                color: AdminArcticPalette.oceanBlue,
                                size: 44,
                              ),
                            )
                          : filtered.isEmpty
                          ? _buildEmptyState()
                          : RefreshIndicator(
                              onRefresh: _loadMaterials,
                              color: AdminArcticPalette.oceanBlue,
                              child: isWide
                                  ? Scrollbar(
                                      child: SingleChildScrollView(
                                        physics:
                                            const AlwaysScrollableScrollPhysics(),
                                        padding: EdgeInsets.all(hPad),
                                        child: Builder(
                                          builder: (context) {
                                            final tileWidth =
                                                (width - hPad * 2 - 12) / 2;
                                            return Wrap(
                                              spacing: 12,
                                              runSpacing: 12,
                                              children: filtered
                                                  .map(
                                                    (m) => SizedBox(
                                                      width: tileWidth,
                                                      child: _buildMaterialCard(
                                                        m,
                                                      ),
                                                    ),
                                                  )
                                                  .toList(),
                                            );
                                          },
                                        ),
                                      ),
                                    )
                                  : ListView.separated(
                                      padding: EdgeInsets.all(hPad),
                                      itemCount: filtered.length,
                                      separatorBuilder: (_, _) =>
                                          const SizedBox(height: 12),
                                      itemBuilder: (ctx, index) {
                                        return _buildMaterialCard(
                                          filtered[index],
                                        );
                                      },
                                    ),
                            ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMaterialCard(StudyMaterial material) {
    Color typeColor = AdminArcticPalette.oceanBlue;
    IconData typeIcon = AppIcons.link;
    String typeLabel = 'Resource Link';

    if (material.isYouTube) {
      typeColor = Colors.red;
      typeIcon = AppIcons.playCircleFill;
      typeLabel = 'YouTube Video';
    } else if (material.isDrive) {
      typeColor = AdminArcticPalette.arcticBlue;
      typeIcon = AppIcons.cloudDone;
      typeLabel = 'Google Drive File';
    }

    return AdminArcticCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: typeColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(typeIcon, color: typeColor, size: 26),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(material.title, style: AppTextStyles.cardTitleBold),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        _tag(material.subject, AdminArcticPalette.oceanBlue),
                        _tag(
                          material.scopeDisplay,
                          AdminArcticPalette.oceanBlue,
                        ),
                        _tag(
                          material.institution,
                          AdminArcticPalette.arcticBlue,
                        ),
                        Text(
                          typeLabel,
                          style: TextStyle(
                            color: typeColor,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                icon: const Icon(AppIcons.moreVert),
                onSelected: (val) {
                  if (val == 'open') _openLink(material);
                  if (val == 'edit') _showEditDialog(material);
                  if (val == 'delete') _deleteMaterial(material);
                },
                itemBuilder: (ctx) => [
                  const PopupMenuItem(
                    value: 'open',
                    child: Row(
                      children: [
                        Icon(AppIcons.openInNew, size: 18),
                        SizedBox(width: 8),
                        Text('Open / Test Link'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(AppIcons.edit, size: 18),
                        SizedBox(width: 8),
                        Text('Edit Material'),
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
                          color: AdminArcticPalette.error,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Delete Material',
                          style: TextStyle(color: AdminArcticPalette.error),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (material.description != null &&
              material.description!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              material.description!,
              style: const TextStyle(
                fontSize: 13,
                color: AdminArcticPalette.textSecondary,
                height: 1.35,
              ),
            ),
          ],
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      AppIcons.person,
                      size: 14,
                      color: AdminArcticPalette.textSecondary,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        'Teacher: ${material.teacherName}',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AdminArcticPalette.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                onPressed: () => _openLink(material),
                icon: Icon(
                  material.isYouTube ? AppIcons.playArrow : AppIcons.openInNew,
                  size: 16,
                ),
                label: Text(material.isYouTube ? 'Watch Video' : 'Open Link'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: typeColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  textStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  elevation: 0,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _tag(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: AdminArcticPalette.frostWhite,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                AppIcons.menuBook,
                size: 54,
                color: AdminArcticPalette.oceanBlue,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'No Study Materials Found',
              style: AppTextStyles.screenTitle,
            ),
            const SizedBox(height: 8),
            const Text(
              'No study materials have been uploaded yet or no records match your current search filters.',
              textAlign: TextAlign.center,
              style: AppTextStyles.supporting,
            ),
          ],
        ),
      ),
    );
  }
}
