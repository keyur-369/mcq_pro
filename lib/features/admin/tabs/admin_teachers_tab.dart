import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mcq_test_app/core/services/supabase_service.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/core/theme/app_text_styles.dart';
import 'package:mcq_test_app/features/admin/screens/admin_create_teacher_screen.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_theme.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_arctic_card.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_user_actions_menu.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_user_avatar.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_user_badges.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_user_filter_toolbar.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_user_statistics_card.dart';
import 'package:mcq_test_app/features/admin/widgets/responsive_admin_data_table.dart';
import 'package:mcq_test_app/features/admin/widgets/responsive_admin_paged_grid.dart';
import 'package:mcq_test_app/features/admin/widgets/teacher_card.dart';
import 'package:mcq_test_app/models/app_user.dart';
import 'package:mcq_test_app/models/teacher_assignment.dart';

enum TeacherSortOption { nameAsc, nameDesc, institutionAsc }

class AdminTeachersTab extends StatefulWidget {
  final List<AppUser> teachers;
  final bool isLoading;
  final String? errorMessage;
  final Future<void> Function() onRefresh;
  final Map<String, List<TeacherAssignment>>? initialAssignments;
  final VoidCallback? onAddTeacher;

  const AdminTeachersTab({
    super.key,
    required this.teachers,
    required this.isLoading,
    this.errorMessage,
    required this.onRefresh,
    this.initialAssignments,
    this.onAddTeacher,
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
  static const String _storageInstitutionKey = 'admin_teachers_filter_inst';
  static const String _storageStandardKey = 'admin_teachers_filter_std';
  static const String _storageDivisionKey = 'admin_teachers_filter_div';
  static const String _storageMediumKey = 'admin_teachers_filter_medium';
  static const String _storageSubjectKey = 'admin_teachers_filter_subject';
  static const String _storageYearKey = 'admin_teachers_filter_year';
  static const String _storageSortKey = 'admin_teachers_sort_option';

  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final _supabase = SupabaseService();

  String _filterStatus = 'all';
  String _filterInstitution = 'all';
  String _filterStandard = 'all';
  String _filterDivision = 'all';
  String _filterMedium = 'all';
  String _filterSubject = 'all';
  String _filterAcademicYear = 'all';
  TeacherSortOption _sortOption = TeacherSortOption.nameAsc;
  int _filterVersion = 0;

  int _activeCount = 0;
  List<AppUser> _filteredCache = const [];
  Map<String, List<TeacherAssignment>> _assignmentsByTeacher = const {};
  int _assignmentsRequestToken = 0;

  @override
  void initState() {
    super.initState();
    if (widget.initialAssignments != null) {
      _assignmentsByTeacher = widget.initialAssignments!;
    }
    _recomputeMetrics();
    _recomputeFiltered();
    if (widget.initialAssignments == null && widget.teachers.isNotEmpty) {
      _fetchAssignments();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bucket = PageStorage.maybeOf(context);
    if (bucket != null) {
      final savedQuery = bucket.readState(
        context,
        identifier: _storageQueryKey,
      );
      if (savedQuery is String && savedQuery != _searchController.text) {
        _searchController.text = savedQuery;
      }
      String readStr(String key, String fallback) {
        final v = bucket.readState(context, identifier: key);
        return v is String ? v : fallback;
      }

      _filterStatus = readStr(_storageStatusKey, 'all');
      _filterInstitution = readStr(_storageInstitutionKey, 'all');
      _filterStandard = readStr(_storageStandardKey, 'all');
      _filterDivision = readStr(_storageDivisionKey, 'all');
      _filterMedium = readStr(_storageMediumKey, 'all');
      _filterSubject = readStr(_storageSubjectKey, 'all');
      _filterAcademicYear = readStr(_storageYearKey, 'all');
      final savedSort = bucket.readState(context, identifier: _storageSortKey);
      if (savedSort is String) {
        for (final option in TeacherSortOption.values) {
          if (option.name == savedSort) {
            _sortOption = option;
            break;
          }
        }
      }
      _recomputeFiltered();
    }
  }

  @override
  void didUpdateWidget(AdminTeachersTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(widget.initialAssignments, oldWidget.initialAssignments) &&
        widget.initialAssignments != null) {
      _assignmentsByTeacher = widget.initialAssignments!;
      _recomputeFiltered();
    }
    if (!identical(widget.teachers, oldWidget.teachers)) {
      _recomputeMetrics();
      _recomputeFiltered();
      if (widget.initialAssignments == null && widget.teachers.isNotEmpty) {
        _fetchAssignments();
      }
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _fetchAssignments() async {
    final token = ++_assignmentsRequestToken;
    final ids = widget.teachers.map((t) => t.id).toList();
    final map = await _supabase.getTeacherAssignmentsMap(ids);
    if (!mounted || token != _assignmentsRequestToken || map.isEmpty) return;
    setState(() {
      _assignmentsByTeacher = map;
      _recomputeFiltered();
    });
  }

  void _recomputeMetrics() {
    var active = 0;
    for (final t in widget.teachers) {
      if (t.isActive) active++;
    }
    _activeCount = active;
  }

  List<TeacherAssignment> _assignmentsFor(AppUser teacher) =>
      _assignmentsByTeacher[teacher.id] ?? const [];

  bool _matchesScopeFilters(AppUser teacher) {
    final scopes = _assignmentsFor(teacher);

    if (_filterInstitution != 'all') {
      final target = _filterInstitution.toLowerCase();
      final userInst = (teacher.institution ?? '').trim().toLowerCase();
      final matchScope = scopes.any(
        (s) => s.institution.trim().toLowerCase() == target,
      );
      if (userInst != target && !matchScope) return false;
    }

    if (_filterAcademicYear != 'all') {
      final target = _filterAcademicYear.toLowerCase();
      final userYear = (teacher.academicYear ?? '').trim().toLowerCase();
      final matchScope = scopes.any(
        (s) => s.academicYear.trim().toLowerCase() == target,
      );
      if (userYear != target && !matchScope) return false;
    }

    if (_filterStandard != 'all') {
      if (!scopes.any((s) => s.standard.trim() == _filterStandard)) {
        return false;
      }
    }

    if (_filterDivision != 'all') {
      final target = _filterDivision.toLowerCase();
      if (!scopes.any((s) => s.division.trim().toLowerCase() == target)) {
        return false;
      }
    }

    if (_filterMedium != 'all') {
      final target = _filterMedium.toLowerCase();
      final userMedium = (teacher.medium ?? '').trim().toLowerCase();
      final matchScope = scopes.any(
        (s) => s.medium.trim().toLowerCase() == target,
      );
      if (userMedium != target && !matchScope) return false;
    }

    if (_filterSubject != 'all') {
      final target = _filterSubject.toLowerCase();
      if (!scopes.any((s) => s.subject.trim().toLowerCase() == target)) {
        return false;
      }
    }

    return true;
  }

  void _recomputeFiltered() {
    final query = _searchController.text.trim().toLowerCase();
    _filteredCache = widget.teachers.where((t) {
      if (_filterStatus == 'active' && !t.isActive) return false;
      if (_filterStatus == 'disabled' && t.isActive) return false;
      if (!_matchesScopeFilters(t)) return false;

      if (query.isEmpty) return true;
      final name = (t.name ?? '').toLowerCase();
      final email = t.email.toLowerCase();
      final inst = (t.institution ?? '').toLowerCase();
      final scopeMatch = _assignmentsFor(t).any(
        (s) =>
            s.subject.toLowerCase().contains(query) ||
            s.institution.toLowerCase().contains(query),
      );
      return name.contains(query) ||
          email.contains(query) ||
          inst.contains(query) ||
          scopeMatch;
    }).toList()..sort(_compareTeachers);
  }

  int _compareTeachers(AppUser a, AppUser b) {
    String nameOf(AppUser u) {
      final raw = u.name?.trim();
      if (raw != null && raw.isNotEmpty) return raw.toLowerCase();
      return u.email.trim().toLowerCase();
    }

    String instOf(AppUser u) => (u.institution ?? '').trim().toLowerCase();

    switch (_sortOption) {
      case TeacherSortOption.nameAsc:
        return nameOf(a).compareTo(nameOf(b));
      case TeacherSortOption.nameDesc:
        return nameOf(b).compareTo(nameOf(a));
      case TeacherSortOption.institutionAsc:
        final ia = instOf(a);
        final ib = instOf(b);
        if (ia.isEmpty && ib.isNotEmpty) return 1;
        if (ib.isEmpty && ia.isNotEmpty) return -1;
        final cmp = ia.compareTo(ib);
        return cmp != 0 ? cmp : nameOf(a).compareTo(nameOf(b));
    }
  }

  String _sortLabel(TeacherSortOption option) {
    switch (option) {
      case TeacherSortOption.nameAsc:
        return 'Name (A–Z)';
      case TeacherSortOption.nameDesc:
        return 'Name (Z–A)';
      case TeacherSortOption.institutionAsc:
        return 'Institution';
    }
  }

  void _writeStorage(String key, String value) {
    PageStorage.maybeOf(context)?.writeState(context, value, identifier: key);
  }

  void _onSearchChanged(String value) {
    _writeStorage(_storageQueryKey, value);
    setState(() {
      _filterVersion++;
      _recomputeFiltered();
    });
  }

  void _setFilterValue(String key, void Function() assign) {
    setState(() {
      assign();
      _filterVersion++;
      _recomputeFiltered();
    });
  }

  void _setSortOption(TeacherSortOption option) {
    _writeStorage(_storageSortKey, option.name);
    setState(() {
      _sortOption = option;
      _filterVersion++;
      _recomputeFiltered();
    });
  }

  int get _activeFilterCount =>
      (_filterStatus != 'all' ? 1 : 0) +
      (_filterInstitution != 'all' ? 1 : 0) +
      (_filterStandard != 'all' ? 1 : 0) +
      (_filterDivision != 'all' ? 1 : 0) +
      (_filterMedium != 'all' ? 1 : 0) +
      (_filterSubject != 'all' ? 1 : 0) +
      (_filterAcademicYear != 'all' ? 1 : 0);

  void _clearAllFilters() {
    _searchController.clear();
    _writeStorage(_storageQueryKey, '');
    _writeStorage(_storageStatusKey, 'all');
    _writeStorage(_storageInstitutionKey, 'all');
    _writeStorage(_storageStandardKey, 'all');
    _writeStorage(_storageDivisionKey, 'all');
    _writeStorage(_storageMediumKey, 'all');
    _writeStorage(_storageSubjectKey, 'all');
    _writeStorage(_storageYearKey, 'all');
    setState(() {
      _filterStatus = 'all';
      _filterInstitution = 'all';
      _filterStandard = 'all';
      _filterDivision = 'all';
      _filterMedium = 'all';
      _filterSubject = 'all';
      _filterAcademicYear = 'all';
      _filterVersion++;
      _recomputeFiltered();
    });
  }

  List<String> _distinctInstitutions() {
    final set = <String>{};
    for (final t in widget.teachers) {
      final inst = t.institution?.trim() ?? '';
      if (inst.isNotEmpty) set.add(inst);
      for (final a in _assignmentsFor(t)) {
        final sInst = a.institution.trim();
        if (sInst.isNotEmpty) set.add(sInst);
      }
    }
    return set.toList()..sort();
  }

  List<String> _distinctStandards() {
    final set = <String>{};
    for (final t in widget.teachers) {
      for (final a in _assignmentsFor(t)) {
        final std = a.standard.trim();
        if (std.isNotEmpty) set.add(std);
      }
    }
    return set.toList()..sort();
  }

  List<String> _distinctDivisions() {
    final set = <String>{};
    for (final t in widget.teachers) {
      for (final a in _assignmentsFor(t)) {
        final div = a.division.trim();
        if (div.isNotEmpty) set.add(div);
      }
    }
    return set.toList()..sort();
  }

  List<String> _distinctMediums() {
    final set = <String>{};
    for (final t in widget.teachers) {
      final m = t.medium?.trim() ?? '';
      if (m.isNotEmpty) set.add(m);
      for (final a in _assignmentsFor(t)) {
        final sm = a.medium.trim();
        if (sm.isNotEmpty) set.add(sm);
      }
    }
    if (set.isEmpty) {
      return const ['English', 'Gujarati'];
    }
    return set.toList()..sort();
  }

  List<String> _distinctSubjects() {
    final set = <String>{};
    for (final t in widget.teachers) {
      for (final a in _assignmentsFor(t)) {
        final sub = a.subject.trim();
        if (sub.isNotEmpty) set.add(sub);
      }
    }
    return set.toList()..sort();
  }

  List<String> _distinctAcademicYears() {
    final set = <String>{};
    for (final t in widget.teachers) {
      final y = t.academicYear?.trim() ?? '';
      if (y.isNotEmpty) set.add(y);
      for (final a in _assignmentsFor(t)) {
        final sy = a.academicYear.trim();
        if (sy.isNotEmpty) set.add(sy);
      }
    }
    return set.toList()..sort((a, b) => b.compareTo(a));
  }

  // ───────────────────────── Actions (preserved) ─────────────────────────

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

  Future<void> _showTeacherDetails(AppUser teacher) async {
    var assignments = _assignmentsFor(teacher);
    if (assignments.isEmpty && widget.initialAssignments == null) {
      try {
        assignments = await _supabase.getTeacherAssignments(teacher.id);
      } catch (_) {}
    }
    if (!mounted) return;

    final displayName =
        (teacher.name != null && teacher.name!.trim().isNotEmpty)
        ? teacher.name!.trim()
        : 'Teacher';
    final standards = assignments
        .map((a) => 'Std ${a.standard}')
        .toSet()
        .toList();
    final divisions = assignments
        .map((a) => a.division)
        .where((d) => d.trim().isNotEmpty)
        .toSet()
        .toList();
    final mediums = assignments
        .map((a) => a.medium)
        .where((m) => m.trim().isNotEmpty)
        .toSet()
        .toList();
    final subjects = assignments
        .map((a) => a.subject)
        .where((s) => s.trim().isNotEmpty)
        .toSet()
        .toList();

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => AdminArcticThemeScope(
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
              decoration: const BoxDecoration(
                color: AdminArcticPalette.cardSurface,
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
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        AdminUserAvatar(
                          name: displayName,
                          fallbackInitial: 'T',
                          isActive: teacher.isActive,
                          size: 48,
                          borderRadius: 14,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                displayName,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: AdminArcticPalette.deepArctic,
                                  fontFamilyFallback:
                                      AdminArcticPalette.fontFallback,
                                ),
                              ),
                              const SizedBox(height: 2),
                              SelectableText(
                                teacher.email,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AdminArcticPalette.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        AdminUserStatusBadge(isActive: teacher.isActive),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _DetailChip(
                          icon: AppIcons.institution,
                          label: (teacher.institution ?? '').isNotEmpty
                              ? teacher.institution!
                              : 'No institution',
                        ),
                        _DetailChip(
                          icon: AppIcons.calendarToday,
                          label: (teacher.academicYear ?? '').isNotEmpty
                              ? teacher.academicYear!
                              : 'No year set',
                        ),
                        if (teacher.mustChangePassword)
                          const AdminTempPassBadge(showKeyIcon: true),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Assigned Teaching Scopes',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AdminArcticPalette.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (assignments.isEmpty)
                      const Text(
                        'No subject scopes assigned yet.',
                        style: AppTextStyles.supporting,
                      )
                    else
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _ScopeLine('Standards', standards.join(', ')),
                          _ScopeLine('Divisions', divisions.join(', ')),
                          _ScopeLine('Mediums', mediums.join(', ')),
                          _ScopeLine('Subjects', subjects.join(', ')),
                        ],
                      ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text('Close'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              Navigator.pop(ctx);
                              _openEditTeacher(teacher);
                            },
                            icon: const Icon(AppIcons.editOutline, size: 17),
                            label: const Text('Edit Scope'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ───────────────────────── Build ─────────────────────────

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
    final total = widget.teachers.length;
    final active = _activeCount;
    final disabled = total - active;
    final hasQuery = _searchController.text.trim().isNotEmpty;
    final isFiltering = hasQuery || _activeFilterCount > 0;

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
                isMobile ? 88 : 32,
              ),
              children: [
                // ── Three Illustrated KPI Cards (matches Students section) ──
                AdminUserStatisticsGrid(
                  role: AdminUserStatRole.teacher,
                  total: total,
                  active: active,
                  disabled: disabled,
                  isMobile: isMobile,
                ),
                SizedBox(height: isMobile ? 14 : 18),

                // ── Search & Filter Toolbar ──
                AdminUserFilterToolbar(
                  availableWidth: width,
                  searchBar: AdminUserSearchBar(
                    controller: _searchController,
                    hintText:
                        'Search teacher by name, email, or institution...',
                    onChanged: _onSearchChanged,
                  ),
                  filterControls: _buildFilterControls(
                    total: total,
                    active: active,
                    disabled: disabled,
                    isFiltering: isFiltering,
                  ),
                ),
                const SizedBox(height: 14),

                // ── Result Count + Sort Control ──
                if (widget.teachers.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: AdminUserResultHeader(
                      title: isFiltering
                          ? '${filtered.length} of $total teachers'
                          : 'All teachers ($total)',
                      isMobile: isMobile,
                      sortControl: AdminSortPillDropdown<TeacherSortOption>(
                        tooltip: 'Sort teachers',
                        currentValue: _sortOption,
                        options: TeacherSortOption.values,
                        labelOf: _sortLabel,
                        onSelected: _setSortOption,
                      ),
                    ),
                  ),

                // ── Empty States / Table / Tablet Grid / Mobile Cards ──
                if (widget.teachers.isEmpty)
                  _buildEmptyCard(
                    icon: AppIcons.peopleOutline,
                    title: 'No teachers registered yet',
                    subtitle:
                        'Use "Add Teacher" to create and register a new teacher.',
                    actionLabel:
                        widget.onAddTeacher != null ? 'Add Teacher' : null,
                    onAction: widget.onAddTeacher,
                  )
                else if (filtered.isEmpty)
                  _buildEmptyCard(
                    icon: AppIcons.searchOff,
                    title: 'No matching teachers found',
                    subtitle:
                        'Try adjusting your search query or active filters.',
                    actionLabel: 'Reset Filters',
                    onAction: _clearAllFilters,
                  )
                else if (useTable)
                  _buildTeachersDataTable(
                    filtered,
                    showScopeColumn: width >= 1180,
                  )
                else if (useTwoColumns)
                  _buildTwoColumnGrid(filtered, width - horizontalPadding * 2)
                else
                  ...filtered.map(
                    (teacher) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: TeacherListCard(
                        teacher: teacher,
                        assignments: _assignmentsFor(teacher),
                        onViewDetails: () => _showTeacherDetails(teacher),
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

  List<Widget> _buildFilterControls({
    required int total,
    required int active,
    required int disabled,
    required bool isFiltering,
  }) {
    final institutions = _distinctInstitutions();
    final standards = _distinctStandards();
    final mediums = _distinctMediums();

    return [
      AdminFilterSheetButton(
        activeCount: _activeFilterCount,
        onTap: () => _showAdvancedFiltersSheet(
          total: total,
          active: active,
          disabled: disabled,
        ),
      ),
      AdminFilterPillDropdown(
        label: 'Status',
        currentValue: _filterStatus,
        displayValue: _filterStatus == 'all'
            ? null
            : (_filterStatus == 'active' ? 'Active' : 'Disabled'),
        items: [
          AdminFilterOption('all', 'All ($total)'),
          AdminFilterOption('active', 'Active ($active)'),
          AdminFilterOption('disabled', 'Disabled ($disabled)'),
        ],
        onSelected: (v) {
          _writeStorage(_storageStatusKey, v);
          _setFilterValue(_storageStatusKey, () => _filterStatus = v);
        },
      ),
      if (institutions.isNotEmpty)
        AdminFilterPillDropdown(
          label: 'Institution',
          currentValue: _filterInstitution,
          displayValue: _filterInstitution == 'all' ? null : _filterInstitution,
          items: [
            const AdminFilterOption('all', 'All Institutions'),
            for (final inst in institutions) AdminFilterOption(inst, inst),
          ],
          onSelected: (v) {
            _writeStorage(_storageInstitutionKey, v);
            _setFilterValue(
              _storageInstitutionKey,
              () => _filterInstitution = v,
            );
          },
        ),
      if (standards.isNotEmpty)
        AdminFilterPillDropdown(
          label: 'Standard',
          currentValue: _filterStandard,
          displayValue: _filterStandard == 'all'
              ? null
              : 'Std $_filterStandard',
          items: [
            const AdminFilterOption('all', 'All Standards'),
            for (final std in standards) AdminFilterOption(std, 'Std $std'),
          ],
          onSelected: (v) {
            _writeStorage(_storageStandardKey, v);
            _setFilterValue(_storageStandardKey, () => _filterStandard = v);
          },
        ),
      AdminFilterPillDropdown(
        label: 'Medium',
        currentValue: _filterMedium,
        displayValue: _filterMedium == 'all' ? null : _filterMedium,
        items: [
          const AdminFilterOption('all', 'All Mediums'),
          for (final m in mediums) AdminFilterOption(m, m),
        ],
        onSelected: (v) {
          _writeStorage(_storageMediumKey, v);
          _setFilterValue(_storageMediumKey, () => _filterMedium = v);
        },
      ),
      if (isFiltering) AdminResetFiltersPill(onTap: _clearAllFilters),
    ];
  }

  void _showAdvancedFiltersSheet({
    required int total,
    required int active,
    required int disabled,
  }) {
    var draftStatus = _filterStatus;
    var draftInst = _filterInstitution;
    var draftStd = _filterStandard;
    var draftDiv = _filterDivision;
    var draftMedium = _filterMedium;
    var draftSubject = _filterSubject;
    var draftYear = _filterAcademicYear;

    final institutions = _distinctInstitutions();
    final standards = _distinctStandards();
    final divisions = _distinctDivisions();
    final mediums = _distinctMediums();
    final subjects = _distinctSubjects();
    final years = _distinctAcademicYears();

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => AdminArcticThemeScope(
        child: StatefulBuilder(
          builder: (ctx, setSheetState) {
            Widget chipGroup(
              String title,
              List<AdminFilterOption> options,
              String selected,
              ValueChanged<String> onSelect,
            ) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: AdminArcticPalette.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: options.map((opt) {
                      final isSel = opt.value == selected;
                      return ChoiceChip(
                        label: Text(opt.label),
                        selected: isSel,
                        onSelected: (_) =>
                            setSheetState(() => onSelect(opt.value)),
                        selectedColor: AdminArcticPalette.oceanBlue,
                        backgroundColor: AdminArcticPalette.frostWhite,
                        showCheckmark: false,
                        labelStyle: TextStyle(
                          color: isSel
                              ? Colors.white
                              : AdminArcticPalette.textPrimary,
                          fontWeight: isSel ? FontWeight.w700 : FontWeight.w600,
                          fontSize: 12.5,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                          side: BorderSide(
                            color: isSel
                                ? AdminArcticPalette.oceanBlue
                                : AdminArcticPalette.cardBorder,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                ],
              );
            }

            return Center(
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: 540,
                  maxHeight: MediaQuery.sizeOf(ctx).height * 0.85,
                ),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                  decoration: const BoxDecoration(
                    color: AdminArcticPalette.cardSurface,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(24),
                    ),
                  ),
                  child: SafeArea(
                    top: false,
                    child: SingleChildScrollView(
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
                                'Filter Teachers',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: AdminArcticPalette.deepArctic,
                                ),
                              ),
                              TextButton(
                                onPressed: () {
                                  Navigator.pop(ctx);
                                  _clearAllFilters();
                                },
                                child: const Text('Reset Filters'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          chipGroup(
                            'Account Status',
                            [
                              AdminFilterOption('all', 'All ($total)'),
                              AdminFilterOption('active', 'Active ($active)'),
                              AdminFilterOption(
                                'disabled',
                                'Disabled ($disabled)',
                              ),
                            ],
                            draftStatus,
                            (v) => draftStatus = v,
                          ),
                          if (institutions.isNotEmpty)
                            chipGroup(
                              'Institution',
                              [
                                const AdminFilterOption('all', 'All'),
                                for (final i in institutions)
                                  AdminFilterOption(i, i),
                              ],
                              draftInst,
                              (v) => draftInst = v,
                            ),
                          if (standards.isNotEmpty)
                            chipGroup(
                              'Standard / Class',
                              [
                                const AdminFilterOption('all', 'All'),
                                for (final s in standards)
                                  AdminFilterOption(s, 'Std $s'),
                              ],
                              draftStd,
                              (v) => draftStd = v,
                            ),
                          if (divisions.isNotEmpty)
                            chipGroup(
                              'Division',
                              [
                                const AdminFilterOption('all', 'All'),
                                for (final d in divisions)
                                  AdminFilterOption(d, d),
                              ],
                              draftDiv,
                              (v) => draftDiv = v,
                            ),
                          chipGroup(
                            'Medium',
                            [
                              const AdminFilterOption('all', 'All'),
                              for (final m in mediums) AdminFilterOption(m, m),
                            ],
                            draftMedium,
                            (v) => draftMedium = v,
                          ),
                          if (subjects.isNotEmpty)
                            chipGroup(
                              'Assigned Subject',
                              [
                                const AdminFilterOption('all', 'All'),
                                for (final sub in subjects)
                                  AdminFilterOption(sub, sub),
                              ],
                              draftSubject,
                              (v) => draftSubject = v,
                            ),
                          if (years.isNotEmpty)
                            chipGroup(
                              'Academic Year',
                              [
                                const AdminFilterOption('all', 'All'),
                                for (final y in years) AdminFilterOption(y, y),
                              ],
                              draftYear,
                              (v) => draftYear = v,
                            ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () {
                                    Navigator.pop(ctx);
                                    _clearAllFilters();
                                  },
                                  child: const Text('Reset Filters'),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                flex: 2,
                                child: ElevatedButton(
                                  onPressed: () {
                                    Navigator.pop(ctx);
                                    _writeStorage(
                                      _storageStatusKey,
                                      draftStatus,
                                    );
                                    _writeStorage(
                                      _storageInstitutionKey,
                                      draftInst,
                                    );
                                    _writeStorage(
                                      _storageStandardKey,
                                      draftStd,
                                    );
                                    _writeStorage(
                                      _storageDivisionKey,
                                      draftDiv,
                                    );
                                    _writeStorage(
                                      _storageMediumKey,
                                      draftMedium,
                                    );
                                    _writeStorage(
                                      _storageSubjectKey,
                                      draftSubject,
                                    );
                                    _writeStorage(_storageYearKey, draftYear);
                                    setState(() {
                                      _filterStatus = draftStatus;
                                      _filterInstitution = draftInst;
                                      _filterStandard = draftStd;
                                      _filterDivision = draftDiv;
                                      _filterMedium = draftMedium;
                                      _filterSubject = draftSubject;
                                      _filterAcademicYear = draftYear;
                                      _filterVersion++;
                                      _recomputeFiltered();
                                    });
                                  },
                                  child: const Text('Apply Filters'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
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

  Widget _buildTwoColumnGrid(List<AppUser> items, double availableWidth) {
    return ResponsiveAdminPagedGrid(
      itemCount: items.length,
      availableWidth: availableWidth,
      itemBuilder: (context, index) {
        final teacher = items[index];
        return TeacherListCard(
          teacher: teacher,
          assignments: _assignmentsFor(teacher),
          onViewDetails: () => _showTeacherDetails(teacher),
          onResetPassword: () => _showResetPasswordDialog(teacher),
          onToggleStatus: (newStatus) =>
              _toggleTeacherStatus(teacher, newStatus),
          onEdit: () => _openEditTeacher(teacher),
        );
      },
    );
  }

  Widget _buildTeachersDataTable(
    List<AppUser> teachers, {
    required bool showScopeColumn,
  }) {
    final int sortColIndex = switch (_sortOption) {
      TeacherSortOption.nameAsc || TeacherSortOption.nameDesc => 0,
      TeacherSortOption.institutionAsc => 2,
    };
    final bool sortAscending = _sortOption != TeacherSortOption.nameDesc;

    return ResponsiveAdminDataTable.builder(
      minTableWidth: showScopeColumn ? 980 : 840,
      alwaysShowPagination: true,
      initialRowsPerPage: 10,
      rowsPerPageOptions: const [10, 25, 50, 100],
      itemLabel: 'teachers',
      dataRowMinHeight: 52,
      dataRowMaxHeight: 58,
      headingRowHeight: 46,
      sortColumnIndex: sortColIndex,
      sortAscending: sortAscending,
      resetPageKey: _filterVersion,
      enableTextSelection: true,
      columns: [
        DataColumn(
          label: const Text('Teacher'),
          onSort: (_, ascending) => _setSortOption(
            ascending ? TeacherSortOption.nameAsc : TeacherSortOption.nameDesc,
          ),
        ),
        const DataColumn(label: Text('Email')),
        DataColumn(
          label: const Text('Institution'),
          onSort: (_, _) => _setSortOption(TeacherSortOption.institutionAsc),
        ),
        const DataColumn(label: Text('Academic Year')),
        if (showScopeColumn) const DataColumn(label: Text('Scope')),
        const DataColumn(label: Text('Status')),
        const DataColumn(label: Text('Actions')),
      ],
      itemCount: teachers.length,
      rowBuilder: (context, index) =>
          _buildTeacherRow(teachers[index], showScopeColumn: showScopeColumn),
    );
  }

  DataRow _buildTeacherRow(AppUser teacher, {required bool showScopeColumn}) {
    final displayName =
        (teacher.name != null && teacher.name!.trim().isNotEmpty)
        ? teacher.name!.trim()
        : 'Teacher';
    final institution = (teacher.institution ?? '').isNotEmpty
        ? teacher.institution!
        : '—';
    final year = (teacher.academicYear ?? '').isNotEmpty
        ? teacher.academicYear!
        : '—';

    final scopes = _assignmentsFor(teacher);
    final stds = scopes.map((s) => 'Std ${s.standard}').toSet().toList();
    final mediums = scopes.map((s) => s.medium).toSet().toList();
    final subjects = scopes.map((s) => s.subject).toSet().toList();
    final scopeSummary = scopes.isEmpty
        ? '—'
        : [
            if (stds.isNotEmpty) stds.join(', '),
            if (mediums.isNotEmpty) mediums.join('/'),
            if (subjects.isNotEmpty) subjects.join(', '),
          ].join(' • ');

    return DataRow(
      onSelectChanged: (_) => _showTeacherDetails(teacher),
      cells: [
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AdminUserAvatar(
                name: displayName,
                fallbackInitial: 'T',
                isActive: teacher.isActive,
                size: 34,
                isCircular: true,
              ),
              const SizedBox(width: 10),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 195),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Tooltip(
                        message: displayName,
                        child: Text(
                          displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                            color: AdminArcticPalette.deepArctic,
                            fontFamilyFallback: AdminArcticPalette.fontFallback,
                          ),
                        ),
                      ),
                    ),
                    if (teacher.mustChangePassword) ...[
                      const SizedBox(width: 6),
                      const AdminTempPassBadge(showKeyIcon: true),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        DataCell(
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 210),
            child: Tooltip(
              message: teacher.email,
              child: Text(
                teacher.email,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AdminArcticPalette.textSecondary,
                ),
              ),
            ),
          ),
        ),
        DataCell(
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 150),
            child: Tooltip(
              message: institution,
              child: Text(
                institution,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AdminArcticPalette.deepArctic,
                ),
              ),
            ),
          ),
        ),
        DataCell(
          Text(
            year,
            style: const TextStyle(
              fontSize: 12.5,
              color: AdminArcticPalette.textSecondary,
            ),
          ),
        ),
        if (showScopeColumn)
          DataCell(
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 210),
              child: Tooltip(
                message: scopeSummary,
                child: Text(
                  scopeSummary,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AdminArcticPalette.textSecondary,
                    fontFamilyFallback: AdminArcticPalette.fontFallback,
                  ),
                ),
              ),
            ),
          ),
        DataCell(AdminUserStatusBadge(isActive: teacher.isActive)),
        DataCell(
          Align(
            alignment: Alignment.centerLeft,
            child: AdminUserActionsMenu(
              isActive: teacher.isActive,
              tooltip: 'Teacher actions',
              detailsLabel: 'View Details',
              editLabel: 'Edit Scope',
              resetPasswordLabel: 'Reset Password',
              disableLabel: 'Disable Teacher',
              enableLabel: 'Enable Teacher',
              onViewDetails: () => _showTeacherDetails(teacher),
              onEdit: () => _openEditTeacher(teacher),
              onResetPassword: () => _showResetPasswordDialog(teacher),
              onToggleStatus: (newStatus) =>
                  _toggleTeacherStatus(teacher, newStatus),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyCard({
    required IconData icon,
    required String title,
    required String subtitle,
    String? actionLabel,
    VoidCallback? onAction,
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
              color: AdminArcticPalette.deepArctic,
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
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 14),
            OutlinedButton(onPressed: onAction, child: Text(actionLabel)),
          ],
        ],
      ),
    );
  }
}

class _DetailChip extends StatelessWidget {
  const _DetailChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AdminArcticPalette.frostWhite,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AdminArcticPalette.iceBlue),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13.5, color: AdminArcticPalette.oceanBlue),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AdminArcticPalette.deepArctic,
            ),
          ),
        ],
      ),
    );
  }
}

class _ScopeLine extends StatelessWidget {
  const _ScopeLine(this.title, this.value);

  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    if (value.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: RichText(
        text: TextSpan(
          style: const TextStyle(
            fontSize: 13,
            color: AdminArcticPalette.deepArctic,
            fontFamilyFallback: AdminArcticPalette.fontFallback,
          ),
          children: [
            TextSpan(
              text: '$title: ',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: AdminArcticPalette.textSecondary,
              ),
            ),
            TextSpan(
              text: value,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}
