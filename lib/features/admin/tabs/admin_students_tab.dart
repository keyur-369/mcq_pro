import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mcq_test_app/core/services/supabase_service.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/core/theme/app_text_styles.dart';
import 'package:mcq_test_app/features/admin/screens/admin_edit_student_screen.dart';
import 'package:mcq_test_app/features/admin/screens/admin_student_details_screen.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_theme.dart';
import 'package:mcq_test_app/features/admin/widgets/responsive_admin_data_table.dart';
import 'package:mcq_test_app/features/admin/widgets/responsive_admin_paged_grid.dart';
import 'package:mcq_test_app/features/admin/widgets/student_card.dart';
import 'package:mcq_test_app/models/app_user.dart';

class AdminStudentsTab extends StatefulWidget {
  final List<AppUser> students;
  final bool isLoading;
  final String? errorMessage;
  final Future<void> Function() onRefresh;

  const AdminStudentsTab({
    super.key,
    required this.students,
    required this.isLoading,
    this.errorMessage,
    required this.onRefresh,
  });

  @override
  State<AdminStudentsTab> createState() => _AdminStudentsTabState();
}

class _AdminStudentsTabState extends State<AdminStudentsTab>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  static const String _storageQueryKey = 'admin_students_search_query';
  static const String _storageStatusKey = 'admin_students_filter_status';
  static const String _storageClassKey = 'admin_students_filter_class';
  static const String _storageMediumKey = 'admin_students_filter_medium';

  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  String _filterStatus = 'all'; // 'all', 'active', 'disabled'
  String _filterClass = 'all'; // 'all', '11', '12'
  String _filterMedium = 'all'; // 'all', 'English', 'Gujarati'
  int _activeCount = 0;
  int _std11Count = 0;
  int _std12Count = 0;
  bool _hasDuplicateRolls = false;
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
      if (savedStatus is String) _filterStatus = savedStatus;
      final savedClass = bucket.readState(context, identifier: _storageClassKey);
      if (savedClass is String) _filterClass = savedClass;
      final savedMedium =
          bucket.readState(context, identifier: _storageMediumKey);
      if (savedMedium is String) _filterMedium = savedMedium;
      _recomputeFiltered();
    }
  }

  @override
  void didUpdateWidget(AdminStudentsTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(widget.students, oldWidget.students)) {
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

  // ───────────────────────── Logic (unchanged) ─────────────────────────

  void _recomputeMetrics() {
    var active = 0;
    var std11 = 0;
    var std12 = 0;
    var hasDupes = false;
    final seenRolls = <String>{};

    for (final s in widget.students) {
      if (s.isActive) active++;
      if (s.studentClass == '11') {
        std11++;
      } else if (s.studentClass == '12') {
        std12++;
      }
      if (!hasDupes) {
        final r = s.rollNo?.trim() ?? '';
        if (r.isNotEmpty && !seenRolls.add(r)) {
          hasDupes = true;
        }
      }
    }

    _activeCount = active;
    _std11Count = std11;
    _std12Count = std12;
    _hasDuplicateRolls = hasDupes;
  }

  void _recomputeFiltered() {
    final query = _searchController.text.trim().toLowerCase();
    _filteredCache = widget.students.where((s) {
      if (_filterStatus == 'active' && !s.isActive) return false;
      if (_filterStatus == 'disabled' && s.isActive) return false;

      if (_filterClass != 'all' && s.studentClass != _filterClass) return false;

      if (_filterMedium != 'all' &&
          (s.medium ?? '').toLowerCase() != _filterMedium.toLowerCase()) {
        return false;
      }

      if (query.isEmpty) return true;
      final name = (s.name ?? '').toLowerCase();
      final email = s.email.toLowerCase();
      final roll = (s.rollNo ?? '').toLowerCase();
      final div = (s.division ?? '').toLowerCase();

      return name.contains(query) ||
          email.contains(query) ||
          roll.contains(query) ||
          div.contains(query);
    }).toList();
  }

  void _onSearchChanged(String value) {
    PageStorage.maybeOf(
      context,
    )?.writeState(context, value, identifier: _storageQueryKey);
    setState(_recomputeFiltered);
  }

  void _setFilterStatus(String value) {
    PageStorage.maybeOf(
      context,
    )?.writeState(context, value, identifier: _storageStatusKey);
    setState(() {
      _filterStatus = value;
      _recomputeFiltered();
    });
  }

  void _setFilterClass(String value) {
    PageStorage.maybeOf(
      context,
    )?.writeState(context, value, identifier: _storageClassKey);
    setState(() {
      _filterClass = value;
      _recomputeFiltered();
    });
  }

  void _setFilterMedium(String value) {
    PageStorage.maybeOf(
      context,
    )?.writeState(context, value, identifier: _storageMediumKey);
    setState(() {
      _filterMedium = value;
      _recomputeFiltered();
    });
  }

  int get _activeFilterCount =>
      (_filterStatus != 'all' ? 1 : 0) +
      (_filterClass != 'all' ? 1 : 0) +
      (_filterMedium != 'all' ? 1 : 0);

  void _clearAllFilters() {
    _searchController.clear();
    final bucket = PageStorage.maybeOf(context);
    bucket?.writeState(context, '', identifier: _storageQueryKey);
    bucket?.writeState(context, 'all', identifier: _storageStatusKey);
    bucket?.writeState(context, 'all', identifier: _storageClassKey);
    bucket?.writeState(context, 'all', identifier: _storageMediumKey);
    setState(() {
      _filterStatus = 'all';
      _filterClass = 'all';
      _filterMedium = 'all';
      _recomputeFiltered();
    });
  }

  bool _isFixingRolls = false;

  Future<void> _handleFixDuplicateRolls() async {
    setState(() => _isFixingRolls = true);
    try {
      final fixed = await _supabase.repairDuplicateStudentRollNumbers();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              fixed > 0
                  ? 'Successfully renumbered $fixed students with unique roll numbers!'
                  : 'All roll numbers verified and updated.',
            ),
            backgroundColor: AdminArcticPalette.success,
          ),
        );
      }
      widget.onRefresh();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to renumber students: $e'),
            backgroundColor: AdminArcticPalette.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isFixingRolls = false);
      }
    }
  }

  Future<void> _toggleStudentStatus(AppUser student, bool newStatus) async {
    try {
      await _supabase.setStudentStatus(student.id, newStatus);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${student.name ?? student.email} is now ${newStatus ? "Active" : "Disabled"}',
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
            content: Text('Failed to update student status: $e'),
            backgroundColor: AdminArcticPalette.error,
          ),
        );
      }
    }
  }

  void _showResetPasswordDialog(AppUser student) {
    final passController = TextEditingController(text: '123456');
    showDialog(
      context: context,
      builder: (ctx) => AdminArcticThemeScope(
        child: AlertDialog(
          title: Text('Reset Password: ${student.name ?? student.email}'),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Enter a temporary password. The student will be prompted to set a new password upon login:',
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
                  await _supabase.adminSetUserPassword(
                    userId: student.id,
                    email: student.email,
                    newPassword: newPass,
                    mustChangePassword: true,
                  );
                  Clipboard.setData(
                    ClipboardData(
                      text:
                          'Email: ${student.email}\nTemporary Password: $newPass',
                    ),
                  );

                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Password reset! Copied ${student.email} credentials to clipboard.',
                        ),
                        backgroundColor: AdminArcticPalette.success,
                        duration: const Duration(seconds: 4),
                      ),
                    );
                  }
                  widget.onRefresh();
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
              child: const Text('Reset & Copy'),
            ),
          ],
        ),
      ),
    );
  }

  // ───────────────────────── Student Details Screen ─────────────────────────

  Future<void> _editStudent(AppUser student) async {
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => AdminEditStudentScreen(student: student),
      ),
    );
    if (updated == true) {
      widget.onRefresh();
    }
  }

  void _showStudentDetails(AppUser student) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AdminStudentDetailsScreen(
          student: student,
          onStatusChanged: (newStatus) {
            _toggleStudentStatus(student, newStatus);
          },
          onResetPassword: () {
            _showResetPasswordDialog(student);
          },
        ),
      ),
    ).then((_) {
      widget.onRefresh();
    });
  }

  // ───────────────────────── Build ─────────────────────────

  @override
  Widget build(BuildContext context) {
    super.build(context);

    if (widget.isLoading && widget.students.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(
          color: AdminArcticPalette.oceanBlue,
        ),
      );
    }

    if (widget.errorMessage != null && widget.students.isEmpty) {
      return _buildErrorState();
    }

    final filtered = _filteredCache;
    final total = widget.students.length;
    final active = _activeCount;
    final disabled = total - active;
    final std11 = _std11Count;
    final std12 = _std12Count;
    final hasQuery = _searchController.text.trim().isNotEmpty;
    final isFiltering = hasQuery || _activeFilterCount > 0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final isMobile = width < AdminBreakpoints.mobileMax;
        final useTable = width >= 920;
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
                isMobile ? 80 : 32,
              ),
              children: [
                // ── Summary tiles ──
                Row(
                  children: [
                    Expanded(
                      child: _StatTile(
                        label: 'Total',
                        value: '$total',
                        icon: AppIcons.groups,
                        color: AdminArcticPalette.oceanBlue,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _StatTile(
                        label: 'Active',
                        value: '$active',
                        icon: AppIcons.checkCircle,
                        color: AdminArcticPalette.success,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _StatTile(
                        label: 'Disabled',
                        value: '$disabled',
                        icon: AppIcons.block,
                        color: AdminArcticPalette.error,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // ── Search & Filter Bar ──
                if (width >= 840)
                  Row(
                    children: [
                      Expanded(child: _buildSearchField(hasQuery)),
                      const SizedBox(width: 12),
                      _buildMinimalFilterBar(
                        total: total,
                        active: active,
                        disabled: disabled,
                        std11: std11,
                        std12: std12,
                        isFiltering: isFiltering,
                      ),
                    ],
                  )
                else ...[
                  _buildSearchField(hasQuery),
                  const SizedBox(height: 12),
                  _buildMinimalFilterBar(
                    total: total,
                    active: active,
                    disabled: disabled,
                    std11: std11,
                    std12: std12,
                    isFiltering: isFiltering,
                  ),
                ],
                const SizedBox(height: 14),

                // ── Result header ──
                if (widget.students.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: [
                        Text(
                          isFiltering
                              ? '${filtered.length} of $total students'
                              : 'All students ($total)',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AdminArcticPalette.textPrimary,
                            fontFamilyFallback: AdminArcticPalette.fontFallback,
                          ),
                        ),
                        const Spacer(),
                        InkWell(
                          onTap: widget.onRefresh,
                          borderRadius: BorderRadius.circular(20),
                          child: const Padding(
                            padding: EdgeInsets.all(6),
                            child: Icon(
                              AppIcons.refresh,
                              size: 20,
                              color: AdminArcticPalette.oceanBlue,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                if (_hasDuplicateRolls)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                      decoration: BoxDecoration(
                        color: AdminArcticPalette.warning.withValues(
                          alpha: 0.12,
                        ),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AdminArcticPalette.warning.withValues(
                            alpha: 0.4,
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            AppIcons.warning,
                            color: AdminArcticPalette.warning,
                            size: 22,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Duplicate roll numbers detected',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: AdminArcticPalette.textPrimary,
                                  ),
                                ),
                                Text(
                                  'Multiple students share the same roll number. Tap to renumber sequentially (1, 2, 3...).',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: AdminArcticPalette.textSecondary
                                        .withValues(alpha: 0.9),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: _isFixingRolls
                                ? null
                                : _handleFixDuplicateRolls,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AdminArcticPalette.warning,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              elevation: 0,
                            ),
                            child: _isFixingRolls
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text(
                                    'Fix Rolls',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ),

                // ── List / Table / Grid / Empty states ──
                if (widget.students.isEmpty)
                  _buildEmptyState(
                    icon: AppIcons.personAddAlt,
                    title: 'No students yet',
                    message:
                        'Students who register on the Student Registration screen will show up here automatically.',
                  )
                else if (filtered.isEmpty)
                  _buildEmptyState(
                    icon: AppIcons.searchOff,
                    title: 'No matching students',
                    message: 'Try a different search or clear the filters.',
                    actionLabel: 'Clear filters',
                    onAction: _clearAllFilters,
                  )
                else if (useTable)
                  _buildStudentsDataTable(filtered)
                else if (useTwoColumns)
                  _buildTwoColumnGrid(
                    filtered,
                    width - horizontalPadding * 2,
                  )
                else
                  ...filtered.map(
                    (student) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: StudentCard(
                        student: student,
                        onToggleStatus: (newStatus) =>
                            _toggleStudentStatus(student, newStatus),
                        onViewDetails: () => _showStudentDetails(student),
                        onResetPassword: () =>
                            _showResetPasswordDialog(student),
                        onEdit: () => _editStudent(student),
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

  Widget _buildSearchField(bool hasQuery) {
    return TextField(
      controller: _searchController,
      onChanged: _onSearchChanged,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: 'Search name, email, roll no, division',
        hintStyle: const TextStyle(
          fontSize: 13.5,
          color: AdminArcticPalette.textMuted,
        ),
        prefixIcon: const Icon(
          AppIcons.search,
          size: 22,
          color: AdminArcticPalette.textSecondary,
        ),
        suffixIcon: hasQuery
            ? IconButton(
                icon: const Icon(AppIcons.close, size: 18),
                onPressed: () {
                  _searchController.clear();
                  _onSearchChanged('');
                },
              )
            : null,
        contentPadding: const EdgeInsets.symmetric(vertical: 13),
      ),
    );
  }

  Widget _buildTwoColumnGrid(List<AppUser> items, double availableWidth) {
    return ResponsiveAdminPagedGrid(
      itemCount: items.length,
      availableWidth: availableWidth,
      itemBuilder: (context, index) {
        final student = items[index];
        return StudentCard(
          student: student,
          onToggleStatus: (newStatus) =>
              _toggleStudentStatus(student, newStatus),
          onViewDetails: () => _showStudentDetails(student),
          onResetPassword: () => _showResetPasswordDialog(student),
          onEdit: () => _editStudent(student),
        );
      },
    );
  }

  Widget _buildStudentsDataTable(List<AppUser> students) {
    return ResponsiveAdminDataTable.builder(
      minTableWidth: 960,
      enableTextSelection: true,
      columns: const [
        DataColumn(label: Text('Student')),
        DataColumn(label: Text('Roll No')),
        DataColumn(label: Text('Class / Div')),
        DataColumn(label: Text('Medium / Group')),
        DataColumn(label: Text('Institution')),
        DataColumn(label: Text('Status')),
        DataColumn(label: Text('Actions')),
      ],
      itemCount: students.length,
      rowBuilder: (context, index) => _buildStudentRow(students[index]),
    );
  }

  DataRow _buildStudentRow(AppUser student) {
    final displayName =
        (student.name != null && student.name!.trim().isNotEmpty)
        ? student.name!.trim()
        : 'Student';
    final initial = displayName[0].toUpperCase();
    final rollNo = student.rollNo ?? '-';

    return DataRow(
      onSelectChanged: (_) => _showStudentDetails(student),
      cells: [
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 17,
                backgroundColor: student.isActive
                    ? AdminArcticPalette.frostWhite
                    : const Color(0xFFEFF4F7),
                child: Text(
                  initial,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: student.isActive
                        ? AdminArcticPalette.oceanBlue
                        : AdminArcticPalette.textMuted,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 190),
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
                    Text(
                      student.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AdminArcticPalette.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        DataCell(
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AdminArcticPalette.frostWhite,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AdminArcticPalette.iceBlue),
            ),
            child: Text(
              'Roll #$rollNo',
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: AdminArcticPalette.oceanBlue,
              ),
            ),
          ),
        ),
        DataCell(
          Text(
            'Std ${student.studentClass ?? '-'} • Div ${student.division ?? '-'}',
            style: const TextStyle(
              fontSize: 13,
              color: AdminArcticPalette.textPrimary,
            ),
          ),
        ),
        DataCell(
          Text(
            '${student.medium ?? '-'}${(student.studentGroup ?? '').isNotEmpty ? ' • ${student.studentGroup}' : ''}',
            style: const TextStyle(
              fontSize: 13,
              color: AdminArcticPalette.textSecondary,
              fontFamilyFallback: AdminArcticPalette.fontFallback,
            ),
          ),
        ),
        DataCell(
          Text(
            (student.institution ?? '').isNotEmpty ? student.institution! : '—',
            style: const TextStyle(
              fontSize: 13,
              color: AdminArcticPalette.textPrimary,
            ),
          ),
        ),
        DataCell(
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color:
                  (student.isActive
                          ? AdminArcticPalette.success
                          : AdminArcticPalette.error)
                      .withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              student.isActive ? 'Active' : 'Disabled',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: student.isActive
                    ? AdminArcticPalette.success
                    : AdminArcticPalette.error,
              ),
            ),
          ),
        ),
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(AppIcons.infoOutline, size: 17),
                tooltip: 'Details',
                color: AdminArcticPalette.oceanBlue,
                onPressed: () => _showStudentDetails(student),
              ),
              IconButton(
                icon: const Icon(AppIcons.editOutline, size: 17),
                tooltip: 'Edit',
                color: AdminArcticPalette.oceanBlue,
                onPressed: () => _editStudent(student),
              ),
              IconButton(
                icon: const Icon(AppIcons.lockReset, size: 17),
                tooltip: 'Reset Password',
                color: AdminArcticPalette.oceanBlue,
                onPressed: () => _showResetPasswordDialog(student),
              ),
              IconButton(
                icon: Icon(
                  student.isActive
                      ? AppIcons.block
                      : AppIcons.checkCircleOutline,
                  size: 17,
                ),
                tooltip: student.isActive ? 'Disable' : 'Enable',
                color: student.isActive
                    ? AdminArcticPalette.error
                    : AdminArcticPalette.success,
                onPressed: () =>
                    _toggleStudentStatus(student, !student.isActive),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ───────────────────────── Pieces ─────────────────────────

  Widget _buildMinimalFilterBar({
    required int total,
    required int active,
    required int disabled,
    required int std11,
    required int std12,
    required bool isFiltering,
  }) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: [
          // 1. Filter button with active count
          _buildFilterButton(
            total: total,
            active: active,
            disabled: disabled,
            std11: std11,
            std12: std12,
          ),
          const SizedBox(width: 8),

          // 2. Status Dropdown Pill
          _buildFilterDropdownPill(
            label: 'Status',
            currentValue: _filterStatus,
            displayValue: _filterStatus == 'all'
                ? null
                : (_filterStatus == 'active' ? 'Active' : 'Disabled'),
            items: [
              _FilterOption('all', 'All Status ($total)'),
              _FilterOption('active', 'Active ($active)'),
              _FilterOption('disabled', 'Disabled ($disabled)'),
            ],
            onSelected: _setFilterStatus,
          ),
          const SizedBox(width: 8),

          // 3. Class Dropdown Pill
          _buildFilterDropdownPill(
            label: 'Class',
            currentValue: _filterClass,
            displayValue: _filterClass == 'all' ? null : 'Std $_filterClass',
            items: [
              const _FilterOption('all', 'All Classes'),
              _FilterOption('11', 'Std 11 ($std11)'),
              _FilterOption('12', 'Std 12 ($std12)'),
            ],
            onSelected: _setFilterClass,
          ),
          const SizedBox(width: 8),

          // 4. Medium Dropdown Pill
          _buildFilterDropdownPill(
            label: 'Medium',
            currentValue: _filterMedium,
            displayValue: _filterMedium == 'all' ? null : _filterMedium,
            items: const [
              _FilterOption('all', 'All Mediums'),
              _FilterOption('English', 'English'),
              _FilterOption('Gujarati', 'Gujarati'),
            ],
            onSelected: _setFilterMedium,
          ),

          // 5. Reset button if filtering
          if (isFiltering) ...[
            const SizedBox(width: 8),
            _buildClearFiltersPill(),
          ],
        ],
      ),
    );
  }

  Widget _buildFilterButton({
    required int total,
    required int active,
    required int disabled,
    required int std11,
    required int std12,
  }) {
    final count = _activeFilterCount;
    final isActive = count > 0;
    return InkWell(
      onTap: () => _showFilterBottomSheet(
        total: total,
        active: active,
        disabled: disabled,
        std11: std11,
        std12: std12,
      ),
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7.5),
        decoration: BoxDecoration(
          color: isActive
              ? AdminArcticPalette.oceanBlue
              : AdminArcticPalette.cardSurface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isActive
                ? AdminArcticPalette.oceanBlue
                : AdminArcticPalette.cardBorder,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              AppIcons.tune,
              size: 15,
              color: isActive ? Colors.white : AdminArcticPalette.textPrimary,
            ),
            const SizedBox(width: 5),
            Text(
              'Filters',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: isActive ? Colors.white : AdminArcticPalette.textPrimary,
              ),
            ),
            if (isActive) ...[
              const SizedBox(width: 5),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$count',
                  style: const TextStyle(
                    color: AdminArcticPalette.oceanBlue,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildFilterDropdownPill({
    required String label,
    required String currentValue,
    required String? displayValue,
    required List<_FilterOption> items,
    required ValueChanged<String> onSelected,
  }) {
    final isActive = currentValue != 'all';
    final title = isActive ? '$label: $displayValue' : label;

    return Theme(
      data: Theme.of(context).copyWith(
        popupMenuTheme: PopupMenuThemeData(
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: AdminArcticPalette.cardBorder),
          ),
          elevation: 6,
        ),
      ),
      child: PopupMenuButton<String>(
        onSelected: onSelected,
        tooltip: 'Filter by $label',
        position: PopupMenuPosition.under,
        offset: const Offset(0, 6),
        itemBuilder: (ctx) => items.map((item) {
          final isItemSelected = item.value == currentValue;
          return PopupMenuItem<String>(
            value: item.value,
            height: 38,
            child: Row(
              children: [
                Icon(
                  isItemSelected
                      ? AppIcons.checkCircle
                      : AppIcons.radioUnchecked,
                  size: 16,
                  color: isItemSelected
                      ? AdminArcticPalette.oceanBlue
                      : AdminArcticPalette.textMuted,
                ),
                const SizedBox(width: 8),
                Text(
                  item.label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isItemSelected
                        ? FontWeight.w700
                        : FontWeight.w500,
                    color: isItemSelected
                        ? AdminArcticPalette.oceanBlue
                        : AdminArcticPalette.textPrimary,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7.5),
          decoration: BoxDecoration(
            color: isActive
                ? AdminArcticPalette.frostWhite
                : AdminArcticPalette.cardSurface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isActive
                  ? AdminArcticPalette.arcticBlue.withValues(alpha: 0.45)
                  : AdminArcticPalette.cardBorder,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
                  color: isActive
                      ? AdminArcticPalette.oceanBlue
                      : AdminArcticPalette.textSecondary,
                ),
              ),
              const SizedBox(width: 3),
              Icon(
                AppIcons.arrowDropDown,
                size: 16,
                color: isActive
                    ? AdminArcticPalette.oceanBlue
                    : AdminArcticPalette.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildClearFiltersPill() {
    return InkWell(
      onTap: _clearAllFilters,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7.5),
        decoration: BoxDecoration(
          color: AdminArcticPalette.frostWhite,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AdminArcticPalette.cardBorder),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              AppIcons.close,
              size: 14,
              color: AdminArcticPalette.textSecondary,
            ),
            SizedBox(width: 4),
            Text(
              'Reset',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AdminArcticPalette.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showFilterBottomSheet({
    required int total,
    required int active,
    required int disabled,
    required int std11,
    required int std12,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => AdminArcticThemeScope(
        child: StatefulBuilder(
          builder: (ctx, setSheetState) {
          return Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 30),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: SafeArea(
                  top: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: AdminArcticPalette.cardBorder,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Filter Students',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AdminArcticPalette.textPrimary,
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              _clearAllFilters();
                              setSheetState(() {});
                              Navigator.pop(ctx);
                            },
                            child: const Text('Reset All'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Account Status',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                          color: AdminArcticPalette.textSecondary,
                        ),
                      ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      _sheetChip('All', _filterStatus == 'all', () {
                        _setFilterStatus('all');
                        setSheetState(() {});
                      }),
                      _sheetChip(
                        'Active ($active)',
                        _filterStatus == 'active',
                        () {
                          _setFilterStatus('active');
                          setSheetState(() {});
                        },
                      ),
                      _sheetChip(
                        'Disabled ($disabled)',
                        _filterStatus == 'disabled',
                        () {
                          _setFilterStatus('disabled');
                          setSheetState(() {});
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Class / Standard',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: AdminArcticPalette.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      _sheetChip('All', _filterClass == 'all', () {
                        _setFilterClass('all');
                        setSheetState(() {});
                      }),
                      _sheetChip('Std 11 ($std11)', _filterClass == '11', () {
                        _setFilterClass('11');
                        setSheetState(() {});
                      }),
                      _sheetChip('Std 12 ($std12)', _filterClass == '12', () {
                        _setFilterClass('12');
                        setSheetState(() {});
                      }),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Medium',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: AdminArcticPalette.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      _sheetChip('All', _filterMedium == 'all', () {
                        _setFilterMedium('all');
                        setSheetState(() {});
                      }),
                      _sheetChip('English', _filterMedium == 'English', () {
                        _setFilterMedium('English');
                        setSheetState(() {});
                      }),
                      _sheetChip('Gujarati', _filterMedium == 'Gujarati', () {
                        _setFilterMedium('Gujarati');
                        setSheetState(() {});
                      }),
                    ],
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AdminArcticPalette.oceanBlue,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () => Navigator.pop(ctx),
                      child: Text(
                        'Show ${_filteredCache.length} Students',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            ),
          ),
        );
        },
        ),
      ),
    );
  }

  Widget _sheetChip(String label, bool isSelected, VoidCallback onTap) {
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => onTap(),
      selectedColor: AdminArcticPalette.oceanBlue,
      backgroundColor: AdminArcticPalette.frostWhite,
      showCheckmark: false,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : AdminArcticPalette.textPrimary,
        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
        fontSize: 12.5,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: isSelected
              ? AdminArcticPalette.oceanBlue
              : AdminArcticPalette.cardBorder,
        ),
      ),
    );
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String message,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 28),
      decoration: BoxDecoration(
        color: AdminArcticPalette.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AdminArcticPalette.cardBorder),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: const BoxDecoration(
              color: AdminArcticPalette.frostWhite,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 36, color: AdminArcticPalette.oceanBlue),
          ),
          const SizedBox(height: 16),
          Text(title, style: AppTextStyles.sectionTitle),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.4,
              color: AdminArcticPalette.textSecondary,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: onAction,
              style: OutlinedButton.styleFrom(
                foregroundColor: AdminArcticPalette.oceanBlue,
                side: const BorderSide(color: AdminArcticPalette.oceanBlue),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(actionLabel),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return RefreshIndicator(
      onRefresh: widget.onRefresh,
      color: AdminArcticPalette.oceanBlue,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: [
          const SizedBox(height: 40),
          Container(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 28),
            decoration: BoxDecoration(
              color: AdminArcticPalette.cardSurface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AdminArcticPalette.cardBorder),
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AdminArcticPalette.error.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    AppIcons.cloudOff,
                    size: 36,
                    color: AdminArcticPalette.error,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  "Couldn't load students",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AdminArcticPalette.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  widget.errorMessage!,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.supportingMid,
                ),
                const SizedBox(height: 20),
                SizedBox(
                  height: 46,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AdminArcticPalette.oceanBlue,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: widget.onRefresh,
                    icon: const Icon(AppIcons.refresh, size: 18),
                    label: const Text('Try again'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ───────────────────────── Small widgets & models ─────────────────────────

class _FilterOption {
  final String value;
  final String label;
  const _FilterOption(this.value, this.label);
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      decoration: BoxDecoration(
        color: AdminArcticPalette.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.22)),
        boxShadow: AdminArcticPalette.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 24,
                height: 1,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AdminArcticPalette.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
