import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mcq_test_app/core/services/supabase_service.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/features/student/screens/result_screen.dart';
import 'package:mcq_test_app/features/teacher/theme/teacher_arctic_palette.dart';
import 'package:mcq_test_app/features/teacher/widgets/teacher_arctic_components.dart';
import 'package:mcq_test_app/models/app_user.dart';
import 'package:mcq_test_app/models/teacher_assignment.dart';
import 'package:mcq_test_app/models/test.dart';

/// Displays pending student signup requests, assigned class scope, search &
/// multi-dimensional filters, student roster (table on desktop / cards on
/// mobile), and student test-history review drawer.
class TeacherStudentsScreen extends StatefulWidget {
  final bool skipInitialLoad;
  final List<AppUser>? initialStudents;
  final List<TeacherAssignment>? initialAssignments;
  final List<Map<String, dynamic>>? initialPendingRequests;
  final VoidCallback? onBack;

  const TeacherStudentsScreen({
    super.key,
    this.skipInitialLoad = false,
    this.initialStudents,
    this.initialAssignments,
    this.initialPendingRequests,
    this.onBack,
  });

  @override
  State<TeacherStudentsScreen> createState() => _TeacherStudentsScreenState();
}

class _TeacherStudentsScreenState extends State<TeacherStudentsScreen> {
  final _supabase = SupabaseService();
  final TextEditingController _searchController = TextEditingController();

  List<AppUser> _allStudents = [];
  List<TeacherAssignment> _assignments = [];
  List<Map<String, dynamic>> _pendingRequests = [];
  final Set<String> _processingRequestIds = {};
  bool _isLoading = true;
  String? _errorMessage;

  // Filters
  String _selectedSubject = 'all';
  String _selectedClass = 'all';
  String _selectedDivision = 'all';
  String _selectedMedium = 'all';
  String _selectedStatus = 'all';
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    if (widget.skipInitialLoad) {
      _allStudents = widget.initialStudents ?? const [];
      _assignments = widget.initialAssignments ?? const [];
      _pendingRequests = widget.initialPendingRequests ?? const [];
      _isLoading = false;
    } else {
      _loadData();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    if (widget.skipInitialLoad) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final user = _supabase.currentUser;
      final assignmentsFuture = user != null
          ? _supabase.getTeacherAssignments(user.id)
          : Future.value(<TeacherAssignment>[]);
      final studentsFuture = _supabase.getAllStudents();
      final pendingFuture = user != null
          ? _supabase.getPendingStudentRequestsForTeacher(user.id)
          : Future.value(<Map<String, dynamic>>[]);

      final results = await Future.wait([
        assignmentsFuture,
        studentsFuture,
        pendingFuture,
      ]);

      if (mounted) {
        setState(() {
          _assignments = results[0] as List<TeacherAssignment>;
          _allStudents = results[1] as List<AppUser>;
          _pendingRequests = results[2] as List<Map<String, dynamic>>;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Failed to load students data: $e';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _handleRequestAction(
    Map<String, dynamic> req, {
    required bool approve,
  }) async {
    final reqId = req['id']?.toString() ?? '';
    if (reqId.isEmpty || _processingRequestIds.contains(reqId)) return;

    setState(() => _processingRequestIds.add(reqId));
    try {
      if (approve) {
        final res = await _supabase.approveStudentSignupRequest(reqId);
        final roll = res['roll_no']?.toString() ?? 'Allocated';
        if (mounted) {
          showTeacherToast(
            context,
            'Approved ${req['name'] ?? 'student'}! Account created (Roll No: $roll).',
            isSuccess: true,
          );
        }
      } else {
        await _supabase.rejectStudentSignupRequest(reqId);
        if (mounted) {
          showTeacherToast(
            context,
            'Rejected request from ${req['name'] ?? 'student'}.',
          );
        }
      }
      await _loadData();
    } catch (e) {
      if (mounted) {
        showTeacherToast(context, 'Action failed: $e', isError: true);
      }
    } finally {
      if (mounted) {
        setState(() => _processingRequestIds.remove(reqId));
      }
    }
  }

  /// Checks if a student matches a single teacher assignment
  /// based on Institution, Standard, Division, Medium/Language, and Subject compatibility
  bool _matchesAssignment(AppUser student, TeacherAssignment a) {
    final aInst = a.institution.trim().toLowerCase();
    final sInst = (student.institution ?? 'Sharda Mandir').trim().toLowerCase();
    final isAAcc = aInst.contains('acc');
    final isSAcc = sInst.contains('acc');
    if (isAAcc != isSAcc) return false;
    if (!isAAcc && aInst.isNotEmpty && sInst.isNotEmpty && aInst != sInst) {
      return false;
    }

    final aStd = a.standard.trim();
    final sStd = (student.studentClass ?? '').trim();
    if (aStd != sStd) return false;

    var aDiv = a.division.trim().toUpperCase();
    var sDiv = (student.division ?? '').trim().toUpperCase();
    if (aDiv.startsWith('DIV ')) aDiv = aDiv.substring(4).trim();
    if (sDiv.startsWith('DIV ')) sDiv = sDiv.substring(4).trim();

    if (!(isAAcc && isSAcc) && aDiv != 'ALL' && aDiv != sDiv) {
      return false;
    }

    final aMed = a.medium.trim().toLowerCase();
    final sMed = (student.medium ?? 'English').trim().toLowerCase();
    if (aMed.isNotEmpty &&
        sMed.isNotEmpty &&
        aMed != 'both' &&
        aMed != 'all' &&
        aMed != sMed) {
      return false;
    }

    final sub = a.subject.trim().toLowerCase();
    final grp = (student.studentGroup ?? '').trim().toLowerCase();

    final isPhysics = sub == 'physics' || sub == 'physical';
    final isChemistry = sub == 'chemistry';
    final isBiology = sub == 'biology' || sub == 'bio';
    final isMath = sub == 'math' || sub == 'maths' || sub == 'mathematics';

    if (isPhysics || isChemistry) return true;
    if (isBiology) {
      return grp.isEmpty ||
          grp == 'biology' ||
          grp == 'bio' ||
          grp == 'b' ||
          grp == 'science';
    }
    if (isMath) {
      return grp == 'math' || grp == 'maths' || grp == 'a';
    }
    return true;
  }

  bool _isStudentUnderTeacher(AppUser student) {
    if (_assignments.isEmpty) return false;
    return _assignments.any((a) => _matchesAssignment(student, a));
  }

  List<String> _getTeachingSubjectsForStudent(AppUser student) {
    return _assignments
        .where((a) => _matchesAssignment(student, a))
        .map((a) => a.subject)
        .toSet()
        .toList();
  }

  List<AppUser> get _teacherStudents {
    if (_assignments.isEmpty) return [];
    return _allStudents.where(_isStudentUnderTeacher).toList();
  }

  List<AppUser> get _filteredStudents {
    final baseList = _teacherStudents;
    final query = _searchQuery.trim().toLowerCase();

    return baseList.where((student) {
      if (_selectedSubject != 'all') {
        final subs = _getTeachingSubjectsForStudent(student);
        if (!subs.any(
          (s) => s.toLowerCase() == _selectedSubject.toLowerCase(),
        )) {
          return false;
        }
      }

      if (_selectedClass != 'all' && student.studentClass != _selectedClass) {
        return false;
      }

      if (_selectedDivision != 'all' &&
          (student.division ?? '').toUpperCase() !=
              _selectedDivision.toUpperCase()) {
        return false;
      }

      if (_selectedMedium != 'all' &&
          (student.medium ?? '').toLowerCase() !=
              _selectedMedium.toLowerCase()) {
        return false;
      }

      if (_selectedStatus == 'active' && !student.isActive) return false;
      if (_selectedStatus == 'disabled' && student.isActive) return false;

      if (query.isNotEmpty) {
        final name = (student.name ?? '').toLowerCase();
        final email = student.email.toLowerCase();
        final roll = (student.rollNo ?? '').toLowerCase();
        final div = (student.division ?? '').toLowerCase();

        final matches =
            name.contains(query) ||
            email.contains(query) ||
            roll.contains(query) ||
            div.contains(query);
        if (!matches) return false;
      }

      return true;
    }).toList();
  }

  void _clearAllFilters() {
    setState(() {
      _searchController.clear();
      _searchQuery = '';
      _selectedSubject = 'all';
      _selectedClass = 'all';
      _selectedDivision = 'all';
      _selectedMedium = 'all';
      _selectedStatus = 'all';
    });
  }

  int get _activeFilterCount {
    int count = 0;
    if (_selectedSubject != 'all') count++;
    if (_selectedClass != 'all') count++;
    if (_selectedDivision != 'all') count++;
    if (_selectedMedium != 'all') count++;
    if (_selectedStatus != 'all') count++;
    if (_searchQuery.isNotEmpty) count++;
    return count;
  }

  @override
  Widget build(BuildContext context) {
    return TeacherPageScaffold(
      title: 'My Students',
      subtitle:
          '${_teacherStudents.length} assigned students across your active classes',
      headerIcon: AppIcons.groups,
      onBack: widget.onBack,
      onRefresh: _loadData,
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                color: TeacherArcticPalette.primaryTeal,
              ),
            )
          : _errorMessage != null
          ? TeacherEmptyStatePanel(
              icon: AppIcons.error,
              title: 'Unable to load students',
              message: _errorMessage!,
              isError: true,
              actionLabel: 'Retry',
              onAction: _loadData,
            )
          : RefreshIndicator(
              onRefresh: _loadData,
              color: TeacherArcticPalette.primaryTeal,
              child: _buildBodyContent(),
            ),
    );
  }

  Widget _buildBodyContent() {
    final total = _teacherStudents;
    final filtered = _filteredStudents;
    final activeCount = total.where((s) => s.isActive).length;
    final std11Count = total.where((s) => s.studentClass == '11').length;
    final std12Count = total.where((s) => s.studentClass == '12').length;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 960;
        final isTabletUp = constraints.maxWidth >= 620;

        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.only(
            left: isTabletUp ? 0 : 16,
            right: isTabletUp ? 0 : 16,
            top: isTabletUp ? 0 : 14,
            bottom: TeacherArcticPalette.s32,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_pendingRequests.isNotEmpty) ...[
                _buildPendingRequestsSection(),
                const SizedBox(height: TeacherArcticPalette.s16),
              ],
              _buildScopeOverviewCard(),
              const SizedBox(height: TeacherArcticPalette.s16),
              _buildStatsGrid(
                isTabletUp: isTabletUp,
                total: total.length,
                active: activeCount,
                std11: std11Count,
                std12: std12Count,
              ),
              const SizedBox(height: TeacherArcticPalette.s16),
              _buildSearchAndFilters(),
              const SizedBox(height: TeacherArcticPalette.s16),
              TeacherSectionHeader(
                title: 'Student Directory',
                subtitle: 'Showing ${filtered.length} of ${total.length}',
              ),
              const SizedBox(height: TeacherArcticPalette.s12),
              if (_assignments.isEmpty)
                const TeacherEmptyStatePanel(
                  icon: AppIcons.school,
                  title: 'No Assigned Classes Found',
                  message:
                      'You currently have no class or subject assignments. Contact Admin to get assigned.',
                )
              else if (total.isEmpty)
                const TeacherEmptyStatePanel(
                  icon: AppIcons.groups,
                  title: 'No Students Enrolled',
                  message:
                      'No registered students match your assigned class, division, or subject scope.',
                )
              else if (filtered.isEmpty)
                TeacherEmptyStatePanel(
                  icon: AppIcons.searchOff,
                  title: 'No Matching Students',
                  message: 'No students matched your search or filter choices.',
                  actionLabel: 'Reset Filters',
                  onAction: _clearAllFilters,
                )
              else if (isWide)
                _buildDesktopTable(filtered)
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: filtered.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 10),
                  itemBuilder: (context, index) =>
                      _buildStudentCard(filtered[index]),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPendingRequestsSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: TeacherArcticPalette.warningBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: TeacherArcticPalette.warningBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: TeacherArcticPalette.warningAmber.withValues(
                    alpha: 0.14,
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  AppIcons.pendingActions,
                  color: TeacherArcticPalette.warningAmber,
                  size: 19,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Pending Signup Requests (${_pendingRequests.length})',
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: TeacherArcticPalette.primaryText,
                  ),
                ),
              ),
              const TeacherStatusBadge(
                label: 'Action Required',
                foreground: TeacherArcticPalette.warningAmber,
                background: Colors.white,
              ),
            ],
          ),
          const SizedBox(height: 12),
          ..._pendingRequests.map(
            (req) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _buildPendingRequestCard(req),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPendingRequestCard(Map<String, dynamic> req) {
    final reqId = req['id']?.toString() ?? '';
    final isBusy = _processingRequestIds.contains(reqId);
    final name = req['name']?.toString() ?? 'Student';
    final email = req['email']?.toString() ?? '';
    final std = req['standard']?.toString() ?? '';
    final div = req['division']?.toString() ?? '';
    final med = req['medium']?.toString() ?? '';
    final group = req['student_group']?.toString() ?? '';
    final inst = req['institution']?.toString() ?? '';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: TeacherArcticPalette.cardBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: TeacherArcticPalette.cardBorder),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isRow = constraints.maxWidth >= 560;
          final details = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  color: TeacherArcticPalette.primaryText,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                email,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: TeacherArcticPalette.secondaryText,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '$inst • Std $std - Div $div • $med • $group',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: TeacherArcticPalette.primaryTeal,
                ),
              ),
            ],
          );

          final buttons = Row(
            mainAxisSize: isRow ? MainAxisSize.min : MainAxisSize.max,
            children: [
              OutlinedButton.icon(
                onPressed: isBusy
                    ? null
                    : () => _handleRequestAction(req, approve: false),
                icon: const Icon(AppIcons.close, size: 15),
                label: const Text('Reject'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: TeacherArcticPalette.errorRed,
                  side: const BorderSide(
                    color: TeacherArcticPalette.errorBorder,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                onPressed: isBusy
                    ? null
                    : () => _handleRequestAction(req, approve: true),
                icon: isBusy
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(AppIcons.check, size: 15),
                label: Text(isBusy ? 'Processing...' : 'Approve & Create'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: TeacherArcticPalette.successGreen,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                ),
              ),
            ],
          );

          if (isRow) {
            return Row(
              children: [
                Expanded(child: details),
                const SizedBox(width: 14),
                buttons,
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              details,
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: isBusy
                          ? null
                          : () => _handleRequestAction(req, approve: false),
                      icon: const Icon(AppIcons.close, size: 15),
                      label: const Text('Reject'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: TeacherArcticPalette.errorRed,
                        side: const BorderSide(
                          color: TeacherArcticPalette.errorBorder,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      onPressed: isBusy
                          ? null
                          : () => _handleRequestAction(req, approve: true),
                      icon: isBusy
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(AppIcons.check, size: 15),
                      label: Text(
                        isBusy ? 'Processing...' : 'Approve & Create',
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: TeacherArcticPalette.successGreen,
                        foregroundColor: Colors.white,
                        elevation: 0,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildScopeOverviewCard() {
    if (_assignments.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: TeacherArcticPalette.cardBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: TeacherArcticPalette.cardBorder),
        boxShadow: TeacherArcticPalette.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                AppIcons.school,
                size: 17,
                color: TeacherArcticPalette.primaryTeal,
              ),
              SizedBox(width: 8),
              Text(
                'Assigned Teaching Scope',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: TeacherArcticPalette.primaryText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _assignments.map((a) {
              return TeacherStatusBadge(
                label:
                    'Std ${a.standard}-${a.division} • ${a.subject} • ${a.medium}',
                foreground: TeacherArcticPalette.primaryBlue,
                background: TeacherArcticPalette.softSurface,
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsGrid({
    required bool isTabletUp,
    required int total,
    required int active,
    required int std11,
    required int std12,
  }) {
    final cards = [
      TeacherStatCard(
        icon: AppIcons.groups,
        value: '$total',
        label: 'Total',
        accentColor: TeacherArcticPalette.primaryTeal,
        compact: true,
      ),
      TeacherStatCard(
        icon: AppIcons.checkCircle,
        value: '$active',
        label: 'Active',
        accentColor: TeacherArcticPalette.successGreen,
        compact: true,
      ),
      TeacherStatCard(
        icon: AppIcons.school,
        value: '$std11',
        label: 'Std 11',
        accentColor: TeacherArcticPalette.primaryBlue,
        compact: true,
      ),
      TeacherStatCard(
        icon: AppIcons.school,
        value: '$std12',
        label: 'Std 12',
        accentColor: TeacherArcticPalette.secondaryBlue,
        compact: true,
      ),
    ];

    if (isTabletUp) {
      return Row(
        children: [
          Expanded(child: cards[0]),
          const SizedBox(width: 12),
          Expanded(child: cards[1]),
          const SizedBox(width: 12),
          Expanded(child: cards[2]),
          const SizedBox(width: 12),
          Expanded(child: cards[3]),
        ],
      );
    }

    return Column(
      children: [
        Row(
          children: [
            Expanded(child: cards[0]),
            const SizedBox(width: 10),
            Expanded(child: cards[1]),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: cards[2]),
            const SizedBox(width: 10),
            Expanded(child: cards[3]),
          ],
        ),
      ],
    );
  }

  Widget _buildSearchAndFilters() {
    final assignedSubjects = _assignments
        .map((a) => a.subject.trim())
        .toSet()
        .toList();
    final assignedStandards = _assignments
        .map((a) => a.standard.trim())
        .toSet()
        .toList();
    final assignedDivisions = _assignments
        .map((a) => a.division.trim().toUpperCase())
        .toSet()
        .toList();
    final assignedMediums = _assignments
        .map((a) => a.medium.trim())
        .toSet()
        .toList();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: TeacherArcticPalette.cardBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: TeacherArcticPalette.cardBorder),
        boxShadow: TeacherArcticPalette.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _searchController,
            onChanged: (val) => setState(() => _searchQuery = val),
            decoration: TeacherArcticPalette.inputDecoration(
              hintText: 'Search by name, roll no, email...',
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
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (_activeFilterCount > 0)
                ActionChip(
                  avatar: const Icon(
                    AppIcons.filterOff,
                    size: 15,
                    color: TeacherArcticPalette.errorRed,
                  ),
                  label: Text(
                    'Clear ($_activeFilterCount)',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: TeacherArcticPalette.errorRed,
                    ),
                  ),
                  backgroundColor: TeacherArcticPalette.errorBg,
                  side: const BorderSide(
                    color: TeacherArcticPalette.errorBorder,
                  ),
                  onPressed: _clearAllFilters,
                ),
              if (assignedSubjects.length > 1)
                _buildFilterDropdown(
                  icon: AppIcons.menuBook,
                  value: _selectedSubject,
                  items: [
                    const {'val': 'all', 'label': 'All Subjects'},
                    ...assignedSubjects.map((s) => {'val': s, 'label': s}),
                  ],
                  onChanged: (v) => setState(() => _selectedSubject = v),
                ),
              if (assignedStandards.length > 1)
                _buildFilterDropdown(
                  icon: AppIcons.school,
                  value: _selectedClass,
                  items: [
                    const {'val': 'all', 'label': 'All Standards'},
                    ...assignedStandards.map(
                      (s) => {'val': s, 'label': 'Std $s'},
                    ),
                  ],
                  onChanged: (v) => setState(() => _selectedClass = v),
                ),
              if (assignedDivisions.length > 1)
                _buildFilterDropdown(
                  icon: AppIcons.meetingRoom,
                  value: _selectedDivision,
                  items: [
                    const {'val': 'all', 'label': 'All Divisions'},
                    ...assignedDivisions.map(
                      (d) => {'val': d, 'label': 'Div $d'},
                    ),
                  ],
                  onChanged: (v) => setState(() => _selectedDivision = v),
                ),
              if (assignedMediums.length > 1)
                _buildFilterDropdown(
                  icon: AppIcons.translate,
                  value: _selectedMedium,
                  items: [
                    const {'val': 'all', 'label': 'All Languages'},
                    ...assignedMediums.map((m) => {'val': m, 'label': m}),
                  ],
                  onChanged: (v) => setState(() => _selectedMedium = v),
                ),
              _buildFilterDropdown(
                icon: AppIcons.toggleOn,
                value: _selectedStatus,
                items: const [
                  {'val': 'all', 'label': 'All Status'},
                  {'val': 'active', 'label': 'Active Only'},
                  {'val': 'disabled', 'label': 'Disabled Only'},
                ],
                onChanged: (v) => setState(() => _selectedStatus = v),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFilterDropdown({
    required IconData icon,
    required String value,
    required List<Map<String, String>> items,
    required ValueChanged<String> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: value == 'all'
            ? TeacherArcticPalette.softSurface
            : TeacherArcticPalette.lightCyan,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: value == 'all'
              ? TeacherArcticPalette.cardBorder
              : TeacherArcticPalette.primaryTeal,
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isDense: true,
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            size: 18,
            color: TeacherArcticPalette.primaryBlue,
          ),
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: value == 'all'
                ? TeacherArcticPalette.primaryText
                : TeacherArcticPalette.primaryNavy,
          ),
          items: items
              .map(
                (opt) => DropdownMenuItem<String>(
                  value: opt['val'],
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        icon,
                        size: 14,
                        color: TeacherArcticPalette.primaryTeal,
                      ),
                      const SizedBox(width: 6),
                      Text(opt['label'] ?? ''),
                    ],
                  ),
                ),
              )
              .toList(),
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      ),
    );
  }

  Widget _buildDesktopTable(List<AppUser> students) {
    return Container(
      decoration: BoxDecoration(
        color: TeacherArcticPalette.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: TeacherArcticPalette.cardBorder),
        boxShadow: TeacherArcticPalette.cardShadow,
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            decoration: const BoxDecoration(
              color: TeacherArcticPalette.softSurface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
              border: Border(
                bottom: BorderSide(color: TeacherArcticPalette.cardBorder),
              ),
            ),
            child: const Row(
              children: [
                Expanded(
                  flex: 4,
                  child: Text(
                    'STUDENT NAME & EMAIL',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                      color: TeacherArcticPalette.secondaryText,
                    ),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Text(
                    'CLASS & MEDIUM',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                      color: TeacherArcticPalette.secondaryText,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    'SUBJECTS',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                      color: TeacherArcticPalette.secondaryText,
                    ),
                  ),
                ),
                SizedBox(
                  width: 90,
                  child: Text(
                    'STATUS',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                      color: TeacherArcticPalette.secondaryText,
                    ),
                  ),
                ),
                SizedBox(
                  width: 115,
                  child: Text(
                    'HISTORY',
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                      color: TeacherArcticPalette.secondaryText,
                    ),
                  ),
                ),
              ],
            ),
          ),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: students.length,
            separatorBuilder: (context, index) => const Divider(
              height: 1,
              color: TeacherArcticPalette.rowDivider,
            ),
            itemBuilder: (context, i) => _buildDesktopStudentRow(students[i]),
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopStudentRow(AppUser s) {
    final name = (s.name != null && s.name!.trim().isNotEmpty)
        ? s.name!.trim()
        : 'Student';
    final initial = name[0].toUpperCase();
    final subjects = _getTeachingSubjectsForStudent(s);

    return InkWell(
      onTap: () => _showStudentDetailsSheet(s),
      hoverColor: TeacherArcticPalette.rowHover,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
        child: Row(
          children: [
            Expanded(
              flex: 4,
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 19,
                    backgroundColor: s.isActive
                        ? TeacherArcticPalette.lightCyan
                        : TeacherArcticPalette.errorBg,
                    child: Text(
                      initial,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: s.isActive
                            ? TeacherArcticPalette.primaryNavy
                            : TeacherArcticPalette.errorRed,
                      ),
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: TeacherArcticPalette.primaryText,
                          ),
                        ),
                        Text(
                          s.email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: TeacherArcticPalette.secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 3,
              child: Text(
                'Std ${s.studentClass ?? "-"}-${s.division ?? "-"} • ${s.medium ?? "English"}${(s.rollNo ?? '').isNotEmpty ? " • #${s.rollNo}" : ""}',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: TeacherArcticPalette.primaryText,
                ),
              ),
            ),
            Expanded(
              flex: 2,
              child: Text(
                subjects.isNotEmpty ? subjects.join(', ') : 'Assigned',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: TeacherArcticPalette.primaryTeal,
                ),
              ),
            ),
            SizedBox(
              width: 90,
              child: TeacherStatusBadge(
                label: s.isActive ? 'Active' : 'Disabled',
                foreground: s.isActive
                    ? TeacherArcticPalette.successGreen
                    : TeacherArcticPalette.errorRed,
                background: s.isActive
                    ? TeacherArcticPalette.successBg
                    : TeacherArcticPalette.errorBg,
              ),
            ),
            SizedBox(
              width: 115,
              child: Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => _showStudentDetailsSheet(s),
                  icon: const Icon(AppIcons.analytics, size: 15),
                  label: const Text(
                    'History',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStudentCard(AppUser student) {
    final displayName =
        (student.name != null && student.name!.trim().isNotEmpty)
        ? student.name!.trim()
        : 'Student';
    final initial = displayName[0].toUpperCase();
    final subjects = _getTeachingSubjectsForStudent(student);

    return Container(
      decoration: BoxDecoration(
        color: TeacherArcticPalette.cardBackground,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: TeacherArcticPalette.cardBorder),
        boxShadow: TeacherArcticPalette.cardShadow,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(15),
        child: InkWell(
          onTap: () => _showStudentDetailsSheet(student),
          borderRadius: BorderRadius.circular(15),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: student.isActive
                      ? TeacherArcticPalette.lightCyan
                      : TeacherArcticPalette.errorBg,
                  child: Text(
                    initial,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: student.isActive
                          ? TeacherArcticPalette.primaryNavy
                          : TeacherArcticPalette.errorRed,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                                color: TeacherArcticPalette.primaryText,
                              ),
                            ),
                          ),
                          TeacherStatusBadge(
                            label: student.isActive ? 'Active' : 'Disabled',
                            foreground: student.isActive
                                ? TeacherArcticPalette.successGreen
                                : TeacherArcticPalette.errorRed,
                            background: student.isActive
                                ? TeacherArcticPalette.successBg
                                : TeacherArcticPalette.errorBg,
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        student.email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: TeacherArcticPalette.secondaryText,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          if ((student.rollNo ?? '').isNotEmpty)
                            TeacherStatusBadge(
                              label: 'Roll #${student.rollNo}',
                              foreground: TeacherArcticPalette.primaryBlue,
                              background: TeacherArcticPalette.softSurface,
                            ),
                          TeacherStatusBadge(
                            label:
                                'Std ${student.studentClass ?? "-"}-${student.division ?? "-"}',
                            foreground: TeacherArcticPalette.primaryText,
                            background: TeacherArcticPalette.softSurface,
                          ),
                          if (subjects.isNotEmpty)
                            TeacherStatusBadge(
                              label: subjects.join(', '),
                              foreground: TeacherArcticPalette.primaryTeal,
                              background: TeacherArcticPalette.lightCyan,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: TeacherArcticPalette.secondaryText,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showStudentDetailsSheet(AppUser student) {
    final displayName =
        (student.name != null && student.name!.trim().isNotEmpty)
        ? student.name!.trim()
        : 'Student';
    final initial = displayName[0].toUpperCase();
    final assignedSubjects = _getTeachingSubjectsForStudent(student);
    final attemptsFuture = _supabase.getTeacherTestAttemptsForStudent(
      student.id,
    );
    final isWideModal = MediaQuery.sizeOf(context).width >= 720;

    Widget buildSheetBody(BuildContext ctx) {
      return Column(
        children: [
          if (!isWideModal) ...[
            const SizedBox(height: 10),
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: TeacherArcticPalette.cardBorder,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ],
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 14, 14),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 25,
                  backgroundColor: TeacherArcticPalette.lightCyan,
                  child: Text(
                    initial,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: TeacherArcticPalette.primaryNavy,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: TeacherArcticPalette.primaryText,
                        ),
                      ),
                      Text(
                        student.email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: TeacherArcticPalette.secondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(ctx),
                  icon: const Icon(
                    Icons.close_rounded,
                    color: TeacherArcticPalette.secondaryText,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: TeacherArcticPalette.rowDivider),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text(
                  'Academic Information',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: TeacherArcticPalette.primaryText,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _infoTile('Roll Number', '#${student.rollNo ?? "-"}'),
                    _infoTile(
                      'Class & Div',
                      'Std ${student.studentClass ?? "-"} • Div ${student.division ?? "-"}',
                    ),
                    _infoTile('Medium', student.medium ?? 'English'),
                    _infoTile('Group', student.studentGroup ?? '-'),
                    _infoTile('Institution', student.institution ?? '-'),
                    _infoTile(
                      'Subjects',
                      assignedSubjects.isNotEmpty
                          ? assignedSubjects.join(', ')
                          : 'Assigned',
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                const Text(
                  'Recent Tests by You',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: TeacherArcticPalette.primaryText,
                  ),
                ),
                const SizedBox(height: 10),
                FutureBuilder<List<Map<String, dynamic>>>(
                  future: attemptsFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: TeacherArcticPalette.primaryTeal,
                          ),
                        ),
                      );
                    }
                    final attempts = snapshot.data ?? [];
                    if (attempts.isEmpty) {
                      return const TeacherEmptyStatePanel(
                        icon: AppIcons.assignmentOutline,
                        title: 'No tests attempted yet',
                        message:
                            'This student has not yet submitted any of your tests.',
                      );
                    }
                    return ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: attempts.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final att = attempts[index];
                        final test = att['tests'] != null
                            ? Test.fromMap(att['tests'])
                            : null;
                        final score = att['score'] as int? ?? 0;
                        final submittedAtStr = att['submitted_at'] as String?;
                        final submittedAt = submittedAtStr != null
                            ? DateTime.tryParse(submittedAtStr)
                            : null;
                        final formattedDate = submittedAt != null
                            ? DateFormat(
                                'dd MMM yyyy, hh:mm a',
                              ).format(submittedAt)
                            : 'Recent';

                        return Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: TeacherArcticPalette.softSurface,
                            borderRadius: BorderRadius.circular(13),
                            border: Border.all(
                              color: TeacherArcticPalette.cardBorder,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: TeacherArcticPalette.lightCyan,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  AppIcons.quiz,
                                  color: TeacherArcticPalette.primaryTeal,
                                  size: 19,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      test != null
                                          ? '${test.subject}: ${test.topic}'
                                          : 'MCQ Test',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13.5,
                                        color: TeacherArcticPalette.primaryText,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      formattedDate,
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color:
                                            TeacherArcticPalette.secondaryText,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  TeacherStatusBadge(
                                    label: 'Score: $score',
                                    foreground:
                                        TeacherArcticPalette.successGreen,
                                    background: TeacherArcticPalette.successBg,
                                  ),
                                  const SizedBox(height: 6),
                                  TextButton(
                                    onPressed: () {
                                      Navigator.pop(ctx);
                                      _openResultPreview(
                                        att['id'],
                                        att['test_id'],
                                        score,
                                        test: test,
                                        studentName: displayName,
                                        rollNumber: student.rollNo,
                                      );
                                    },
                                    style: TextButton.styleFrom(
                                      padding: EdgeInsets.zero,
                                      visualDensity: VisualDensity.compact,
                                      foregroundColor:
                                          TeacherArcticPalette.primaryTeal,
                                    ),
                                    child: const Text(
                                      'View Paper →',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      );
    }

    if (isWideModal) {
      showDialog<void>(
        context: context,
        barrierColor: TeacherArcticPalette.primaryNavy.withValues(alpha: 0.45),
        builder: (ctx) => Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 660, maxHeight: 680),
            child: Container(
              decoration: BoxDecoration(
                color: TeacherArcticPalette.cardBackground,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: TeacherArcticPalette.cardBorder),
                boxShadow: TeacherArcticPalette.dialogShadow,
              ),
              child: buildSheetBody(ctx),
            ),
          ),
        ),
      );
      return;
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: TeacherArcticPalette.cardBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SizedBox(
        height: MediaQuery.of(ctx).size.height * 0.85,
        child: buildSheetBody(ctx),
      ),
    );
  }

  Widget _infoTile(String label, String value) {
    return Container(
      width: 190,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: TeacherArcticPalette.softSurface,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: TeacherArcticPalette.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: TeacherArcticPalette.secondaryText,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: TeacherArcticPalette.primaryText,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openResultPreview(
    String attemptId,
    String testId,
    int score, {
    Test? test,
    String? studentName,
    String? rollNumber,
  }) async {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: TeacherArcticPalette.primaryNavy.withValues(alpha: 0.4),
      builder: (_) => Center(
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: TeacherArcticPalette.cardBackground,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: TeacherArcticPalette.cardBorder),
            boxShadow: TeacherArcticPalette.dialogShadow,
          ),
          child: const SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: TeacherArcticPalette.primaryTeal,
            ),
          ),
        ),
      ),
    );

    try {
      final questions = await _supabase.getTestQuestions(testId);
      final selectedAnswers = await _supabase.getAttemptAnswers(attemptId);

      if (!mounted) return;
      Navigator.pop(context);
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ResultScreen(
            score: score,
            total: questions.length,
            questions: questions,
            selectedAnswers: selectedAnswers,
            test: test,
            studentName: studentName,
            rollNumber: rollNumber,
            isTeacher: true,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context);
      showTeacherToast(context, 'Failed to load attempt: $e', isError: true);
    }
  }
}
