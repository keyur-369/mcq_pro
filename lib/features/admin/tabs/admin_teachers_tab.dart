import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mcq_test_app/core/services/supabase_service.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/core/theme/app_text_styles.dart';
import 'package:mcq_test_app/features/admin/screens/admin_create_teacher_screen.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_theme.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_arctic_card.dart';
import 'package:mcq_test_app/features/admin/widgets/responsive_admin_data_table.dart';
import 'package:mcq_test_app/features/admin/widgets/responsive_admin_paged_grid.dart';
import 'package:mcq_test_app/features/admin/widgets/teacher_card.dart';
import 'package:mcq_test_app/models/app_user.dart';

class AdminTeachersTab extends StatefulWidget {
  final List<AppUser> teachers;
  final bool isLoading;
  final String? errorMessage;
  final Future<void> Function() onRefresh;

  const AdminTeachersTab({
    super.key,
    required this.teachers,
    required this.isLoading,
    this.errorMessage,
    required this.onRefresh,
  });

  @override
  State<AdminTeachersTab> createState() => _AdminTeachersTabState();
}

class _AdminTeachersTabState extends State<AdminTeachersTab>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  static const String _storageQueryKey = 'admin_teachers_search_query';
  static const String _storageStatusKey = 'admin_teachers_filter_status';

  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  String _filterStatus = 'all'; // 'all', 'active', 'disabled'
  int _activeCount = 0;
  List<AppUser> _filteredCache = const [];
  final _supabase = SupabaseService();

  @override
  void initState() {
    super.initState();
    _recomputeMetrics();
    _recomputeFiltered();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bucket = PageStorage.maybeOf(context);
    if (bucket != null) {
      final savedQuery = bucket.readState(context, identifier: _storageQueryKey);
      if (savedQuery is String && savedQuery != _searchController.text) {
        _searchController.text = savedQuery;
      }
      final savedStatus =
          bucket.readState(context, identifier: _storageStatusKey);
      if (savedStatus is String) {
        _filterStatus = savedStatus;
      }
      _recomputeFiltered();
    }
  }

  @override
  void didUpdateWidget(AdminTeachersTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(widget.teachers, oldWidget.teachers)) {
      _recomputeMetrics();
      _recomputeFiltered();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _recomputeMetrics() {
    var active = 0;
    for (final t in widget.teachers) {
      if (t.isActive) active++;
    }
    _activeCount = active;
  }

  void _recomputeFiltered() {
    final query = _searchController.text.trim().toLowerCase();
    _filteredCache = widget.teachers.where((t) {
      if (_filterStatus == 'active' && !t.isActive) return false;
      if (_filterStatus == 'disabled' && t.isActive) return false;

      if (query.isEmpty) return true;
      final name = (t.name ?? '').toLowerCase();
      final email = t.email.toLowerCase();
      final inst = (t.institution ?? '').toLowerCase();
      return name.contains(query) ||
          email.contains(query) ||
          inst.contains(query);
    }).toList();
  }

  void _onSearchChanged(String value) {
    PageStorage.maybeOf(
      context,
    )?.writeState(context, value, identifier: _storageQueryKey);
    setState(_recomputeFiltered);
  }

  void _onFilterStatusChanged(String value) {
    PageStorage.maybeOf(
      context,
    )?.writeState(context, value, identifier: _storageStatusKey);
    setState(() {
      _filterStatus = value;
      _recomputeFiltered();
    });
  }

  void _showResetPasswordDialog(AppUser teacher) {
    final passController = TextEditingController(text: 'Pass@1234');
    showDialog(
      context: context,
      builder: (ctx) => AdminArcticThemeScope(
        child: AlertDialog(
          title: Text('Reset Password: ${teacher.name ?? teacher.email}'),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Enter a temporary password. The teacher will be prompted to change it upon next login:',
                  style: AppTextStyles.supporting,
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: passController,
                        decoration: const InputDecoration(
                          labelText: 'Temporary Password',
                          prefixIcon: Icon(AppIcons.lockOutline),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    IconButton(
                      icon: const Icon(
                        AppIcons.copy,
                        color: AdminArcticPalette.oceanBlue,
                      ),
                      tooltip: 'Copy',
                      onPressed: () {
                        Clipboard.setData(
                          ClipboardData(text: passController.text.trim()),
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Password copied to clipboard'),
                            duration: Duration(seconds: 2),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AdminArcticPalette.oceanBlue,
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                Navigator.pop(ctx);
                final newPass = passController.text.trim();
                try {
                  await _supabase.resetTeacherPassword(teacher.id, newPass);
                  Clipboard.setData(
                    ClipboardData(
                      text:
                          'Email: ${teacher.email}\nTemporary Password: $newPass',
                    ),
                  );

                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Password reset! Copied ${teacher.email} credentials to clipboard.',
                        ),
                        backgroundColor: AdminArcticPalette.success,
                        duration: const Duration(seconds: 4),
                      ),
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Error resetting password: $e'),
                        backgroundColor: AdminArcticPalette.error,
                      ),
                    );
                  }
                }
              },
              child: const Text('Reset'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _toggleTeacherStatus(AppUser teacher, bool newStatus) async {
    try {
      await _supabase.setTeacherStatus(teacher.id, newStatus);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${teacher.name ?? teacher.email} is now ${newStatus ? "Active" : "Disabled"}',
            ),
            backgroundColor: newStatus
                ? AdminArcticPalette.success
                : AdminArcticPalette.warning,
          ),
        );
      }
      widget.onRefresh();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update status: $e'),
            backgroundColor: AdminArcticPalette.error,
          ),
        );
      }
    }
  }

  Future<void> _openEditTeacher(AppUser teacher) async {
    final updated = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AdminCreateTeacherScreen(teacher: teacher),
      ),
    );
    if (updated == true) widget.onRefresh();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    if (widget.isLoading && widget.teachers.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AdminArcticPalette.oceanBlue),
      );
    }

    if (widget.errorMessage != null && widget.teachers.isEmpty) {
      return RefreshIndicator(
        onRefresh: widget.onRefresh,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    AppIcons.errorOutline,
                    size: 56,
                    color: AdminArcticPalette.error,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Failed to load teachers',
                    style: AppTextStyles.screenTitle,
                  ),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Text(
                      widget.errorMessage!,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.supporting,
                    ),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AdminArcticPalette.oceanBlue,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: widget.onRefresh,
                    icon: const Icon(AppIcons.refresh),
                    label: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final filtered = _filteredCache;
    final activeCount = _activeCount;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final isMobile = width < AdminBreakpoints.mobileMax;
        final useTable = width >= 900;
        final useTwoColumns = !useTable && width >= 640;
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
                isMobile ? 84 : 32,
              ),
              children: [
                // Overview Header Badge
                AdminArcticCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  radius: 14,
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AdminArcticPalette.frostWhite,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          AppIcons.verifiedUser,
                          color: AdminArcticPalette.oceanBlue,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Total Teachers: ${widget.teachers.length}  •  Active: $activeCount  •  Disabled: ${widget.teachers.length - activeCount}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                            color: AdminArcticPalette.textPrimary,
                            fontFamilyFallback: AdminArcticPalette.fontFallback,
                          ),
                        ),
                      ),
                      IconButton(
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 34,
                          minHeight: 34,
                        ),
                        icon: const Icon(
                          AppIcons.refresh,
                          size: 18,
                          color: AdminArcticPalette.oceanBlue,
                        ),
                        tooltip: 'Refresh Teachers',
                        onPressed: widget.onRefresh,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Responsive Search + Filter Toolbar
                if (width >= 760)
                  Row(
                    children: [
                      Expanded(child: _buildSearchField()),
                      const SizedBox(width: 12),
                      _buildFilterChipsRow(),
                    ],
                  )
                else ...[
                  _buildSearchField(),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    child: _buildFilterChipsRow(),
                  ),
                ],
                const SizedBox(height: 16),

                // Empty States & Content
                if (widget.teachers.isEmpty)
                  _buildEmptyCard(
                    icon: AppIcons.peopleOutline,
                    title: 'No teachers registered yet',
                    subtitle:
                        'Use "Add Teacher" to create and register a new teacher.',
                  )
                else if (filtered.isEmpty)
                  _buildEmptyCard(
                    icon: AppIcons.searchOff,
                    title: 'No matching teachers found',
                    subtitle: 'Try adjusting your search query or filter chips.',
                  )
                else if (useTable)
                  _buildTeachersDataTable(filtered)
                else if (useTwoColumns)
                  _buildTwoColumnGrid(
                    filtered,
                    width - horizontalPadding * 2,
                  )
                else
                  ...filtered.map(
                    (teacher) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: TeacherCard(
                        teacher: teacher,
                        onResetPassword: () =>
                            _showResetPasswordDialog(teacher),
                        onToggleStatus: (newStatus) =>
                            _toggleTeacherStatus(teacher, newStatus),
                        onEdit: () => _openEditTeacher(teacher),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      onChanged: _onSearchChanged,
      decoration: InputDecoration(
        hintText: 'Search teacher by name, email, or institution...',
        hintStyle: const TextStyle(
          fontSize: 13,
          color: AdminArcticPalette.textMuted,
        ),
        prefixIcon: const Icon(
          AppIcons.search,
          size: 20,
          color: AdminArcticPalette.textSecondary,
        ),
        suffixIcon: _searchController.text.isNotEmpty
            ? IconButton(
                icon: const Icon(AppIcons.clear, size: 18),
                onPressed: () {
                  _searchController.clear();
                  _onSearchChanged('');
                },
              )
            : null,
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
      ),
    );
  }

  Widget _buildFilterChipsRow() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildFilterChip('all', 'All (${widget.teachers.length})'),
        const SizedBox(width: 8),
        _buildFilterChip('active', 'Active ($_activeCount)'),
        const SizedBox(width: 8),
        _buildFilterChip(
          'disabled',
          'Disabled (${widget.teachers.length - _activeCount})',
        ),
      ],
    );
  }

  Widget _buildTwoColumnGrid(List<AppUser> items, double availableWidth) {
    return ResponsiveAdminPagedGrid(
      itemCount: items.length,
      availableWidth: availableWidth,
      itemBuilder: (context, index) {
        final teacher = items[index];
        return TeacherCard(
          teacher: teacher,
          onResetPassword: () => _showResetPasswordDialog(teacher),
          onToggleStatus: (newStatus) =>
              _toggleTeacherStatus(teacher, newStatus),
          onEdit: () => _openEditTeacher(teacher),
        );
      },
    );
  }

  Widget _buildTeachersDataTable(List<AppUser> teachers) {
    return ResponsiveAdminDataTable.builder(
      minTableWidth: 820,
      enableTextSelection: true,
      columns: const [
        DataColumn(label: Text('Teacher')),
        DataColumn(label: Text('Email')),
        DataColumn(label: Text('Institution')),
        DataColumn(label: Text('Academic Year')),
        DataColumn(label: Text('Status')),
        DataColumn(label: Text('Actions')),
      ],
      itemCount: teachers.length,
      rowBuilder: (context, index) => _buildTeacherRow(teachers[index]),
    );
  }

  DataRow _buildTeacherRow(AppUser teacher) {
    final displayName =
        (teacher.name != null && teacher.name!.trim().isNotEmpty)
        ? teacher.name!.trim()
        : 'Teacher';
    final initial = displayName[0].toUpperCase();

    return DataRow(
      cells: [
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 17,
                backgroundColor: teacher.isActive
                    ? AdminArcticPalette.frostWhite
                    : const Color(0xFFEFF4F7),
                child: Text(
                  initial,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: teacher.isActive
                        ? AdminArcticPalette.oceanBlue
                        : AdminArcticPalette.textMuted,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 180),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                        color: AdminArcticPalette.textPrimary,
                        fontFamilyFallback: AdminArcticPalette.fontFallback,
                      ),
                    ),
                    if (teacher.mustChangePassword)
                      const Text(
                        'Temp Password',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: AdminArcticPalette.warning,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        DataCell(
          Text(
            teacher.email,
            style: const TextStyle(
              fontSize: 13,
              color: AdminArcticPalette.textSecondary,
            ),
          ),
        ),
        DataCell(
          Text(
            (teacher.institution ?? '').isNotEmpty
                ? teacher.institution!
                : '—',
            style: const TextStyle(
              fontSize: 13,
              color: AdminArcticPalette.textPrimary,
            ),
          ),
        ),
        DataCell(
          Text(
            (teacher.academicYear ?? '').isNotEmpty
                ? teacher.academicYear!
                : '—',
            style: const TextStyle(
              fontSize: 13,
              color: AdminArcticPalette.textSecondary,
            ),
          ),
        ),
        DataCell(_StatusPill(isActive: teacher.isActive)),
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextButton.icon(
                onPressed: () => _openEditTeacher(teacher),
                icon: const Icon(AppIcons.editOutline, size: 15),
                label: const Text('Edit'),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: Size.zero,
                ),
              ),
              TextButton.icon(
                onPressed: () => _showResetPasswordDialog(teacher),
                icon: const Icon(AppIcons.lockReset, size: 15),
                label: const Text('Reset'),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: Size.zero,
                ),
              ),
              TextButton.icon(
                onPressed: () =>
                    _toggleTeacherStatus(teacher, !teacher.isActive),
                icon: Icon(
                  teacher.isActive
                      ? AppIcons.block
                      : AppIcons.checkCircleOutline,
                  size: 15,
                ),
                label: Text(teacher.isActive ? 'Disable' : 'Enable'),
                style: TextButton.styleFrom(
                  foregroundColor: teacher.isActive
                      ? AdminArcticPalette.error
                      : AdminArcticPalette.success,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: Size.zero,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyCard({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return AdminArcticCard(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 54, color: AdminArcticPalette.textMuted),
          const SizedBox(height: 14),
          Text(
            title,
            style: const TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w800,
              color: AdminArcticPalette.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12.5,
              color: AdminArcticPalette.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String value, String label) {
    final isSelected = _filterStatus == value;
    return ChoiceChip(
      label: Text(label),
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
        color: isSelected ? Colors.white : AdminArcticPalette.textPrimary,
      ),
      selected: isSelected,
      selectedColor: AdminArcticPalette.oceanBlue,
      backgroundColor: AdminArcticPalette.cardSurface,
      checkmarkColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isSelected
              ? AdminArcticPalette.oceanBlue
              : AdminArcticPalette.cardBorder,
        ),
      ),
      onSelected: (selected) {
        if (selected) _onFilterStatusChanged(value);
      },
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.isActive});

  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final color = isActive
        ? AdminArcticPalette.success
        : AdminArcticPalette.error;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            isActive ? 'Active' : 'Disabled',
            style: TextStyle(
              color: color,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
