import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mcq_test_app/core/services/supabase_service.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/features/auth/screens/login_screen.dart';
import 'package:mcq_test_app/features/teacher/screens/teacher_students_screen.dart';
import 'package:mcq_test_app/features/teacher/theme/teacher_arctic_palette.dart';
import 'package:mcq_test_app/features/teacher/widgets/teacher_arctic_components.dart';
import 'package:mcq_test_app/models/app_user.dart';
import 'package:mcq_test_app/models/teacher_assignment.dart';
import 'package:mcq_test_app/models/test.dart';

/// Displays Faculty Profile in the Arctic Ice design system.
///
/// Includes clean Faculty profile header, Institution & Academic Year chips,
/// 4 overview metric cards (`Assigned Classes`, `Subjects`, `Students`,
/// `Tests Created`), Assigned Classes & Subjects view with View Students button,
/// Account & Credentials security card (Copy Email, Change Password dialog),
/// and Sign Out action.
class TeacherProfileScreen extends StatefulWidget {
  final AppUser? initialUser;
  final bool skipInitialLoad;
  final List<TeacherAssignment>? initialAssignments;
  final List<Test>? initialTests;
  final int? initialStudentCount;
  final int? initialAttemptsCount;
  final VoidCallback? onBack;

  const TeacherProfileScreen({
    super.key,
    this.initialUser,
    this.skipInitialLoad = false,
    this.initialAssignments,
    this.initialTests,
    this.initialStudentCount,
    this.initialAttemptsCount,
    this.onBack,
  });

  @override
  State<TeacherProfileScreen> createState() => _TeacherProfileScreenState();
}

class _TeacherProfileScreenState extends State<TeacherProfileScreen> {
  final _supabase = SupabaseService();

  AppUser? _user;
  List<TeacherAssignment> _assignments = [];
  List<Test> _tests = [];
  int _studentCount = 0;
  int _attemptsCount = 0;
  bool _isLoading = true;
  String? _errorMessage;
  String _assignmentQuery = '';

  @override
  void initState() {
    super.initState();
    _user = widget.initialUser;
    if (widget.skipInitialLoad) {
      _assignments = widget.initialAssignments ?? const [];
      _tests = widget.initialTests ?? const [];
      _studentCount = widget.initialStudentCount ?? 0;
      _attemptsCount = widget.initialAttemptsCount ?? 0;
      _isLoading = false;
    } else {
      _loadProfileData();
    }
  }

  Future<void> _loadProfileData() async {
    if (widget.skipInitialLoad) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final curUser = _supabase.currentUser;
      if (curUser == null) {
        if (mounted) {
          setState(() {
            _isLoading = false;
            _errorMessage = 'User session expired.';
          });
        }
        return;
      }

      final profileFuture = _supabase.getUserProfile(curUser.id);
      final assignmentsFuture = _supabase.getTeacherAssignments(curUser.id);
      final testsFuture = _supabase.getTeacherTests(curUser.id);
      final attemptsFuture = _supabase.getTeacherTestAttempts();
      final studentsFuture = _supabase.getAllStudents();

      final results = await Future.wait([
        profileFuture,
        assignmentsFuture,
        testsFuture,
        attemptsFuture,
        studentsFuture,
      ]);

      final profile = results[0] as AppUser?;
      final assignments = results[1] as List<TeacherAssignment>;
      final tests = results[2] as List<Test>;
      final attempts = results[3] as List<Map<String, dynamic>>;
      final allStudents = results[4] as List<AppUser>;

      int underTeacher = 0;
      if (assignments.isNotEmpty) {
        underTeacher = allStudents.where((s) {
          final sStd = (s.studentClass ?? '').trim();
          var sDiv = (s.division ?? '').trim().toUpperCase();
          if (sDiv.startsWith('DIV ')) sDiv = sDiv.substring(4).trim();
          final sInst = (s.institution ?? 'Sharda Mandir').trim().toLowerCase();
          final sMed = (s.medium ?? 'English').trim().toLowerCase();
          final isSAcc = sInst.contains('acc');

          return assignments.any((a) {
            final aStd = a.standard.trim();
            var aDiv = a.division.trim().toUpperCase();
            if (aDiv.startsWith('DIV ')) aDiv = aDiv.substring(4).trim();
            final aInst = a.institution.trim().toLowerCase();
            final aMed = a.medium.trim().toLowerCase();
            final isAAcc = aInst.contains('acc');

            if (isAAcc != isSAcc) return false;
            if (!isAAcc &&
                aInst.isNotEmpty &&
                sInst.isNotEmpty &&
                aInst != sInst) {
              return false;
            }
            if (aStd != sStd) return false;
            if (!(isAAcc && isSAcc) && aDiv != 'ALL' && aDiv != sDiv) {
              return false;
            }
            if (aMed.isNotEmpty &&
                sMed.isNotEmpty &&
                aMed != 'both' &&
                aMed != 'all' &&
                aMed != sMed) {
              return false;
            }

            final sub = a.subject.trim().toLowerCase();
            final grp = (s.studentGroup ?? '').trim().toLowerCase();
            final isPhysics = sub == 'physics' || sub == 'physical';
            final isChemistry = sub == 'chemistry';
            final isBiology = sub == 'biology' || sub == 'bio';
            final isMath =
                sub == 'math' || sub == 'maths' || sub == 'mathematics';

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
          });
        }).length;
      }

      if (mounted) {
        setState(() {
          _user = profile ?? widget.initialUser;
          _assignments = assignments;
          _tests = tests;
          _attemptsCount = attempts.length;
          _studentCount = underTeacher;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Could not load profile details: $e';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _logout() async {
    final confirm = await TeacherConfirmDialog.show(
      context,
      icon: AppIcons.logout,
      title: 'Sign Out',
      message: 'Are you sure you want to log out of MCQ Pro?',
      confirmLabel: 'Sign Out',
      destructive: true,
    );

    if (confirm && mounted) {
      await _supabase.logout();
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
        );
      }
    }
  }

  void _showChangePasswordDialog() {
    final newPassCtrl = TextEditingController();
    final confirmPassCtrl = TextEditingController();
    bool obscure1 = true;
    bool obscure2 = true;
    bool isSaving = false;
    String? localError;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: TeacherArcticPalette.primaryNavy.withValues(alpha: 0.45),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return Dialog(
              backgroundColor: Colors.transparent,
              elevation: 0,
              insetPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 24,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: TeacherArcticPalette.cardBackground,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: TeacherArcticPalette.cardBorder),
                    boxShadow: TeacherArcticPalette.dialogShadow,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: TeacherArcticPalette.lightCyan,
                              borderRadius: BorderRadius.circular(11),
                            ),
                            alignment: Alignment.center,
                            child: const Icon(
                              AppIcons.lockReset,
                              color: TeacherArcticPalette.primaryTeal,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Change Password',
                                  style: TextStyle(
                                    fontSize: 17.5,
                                    fontWeight: FontWeight.w800,
                                    color: TeacherArcticPalette.primaryText,
                                  ),
                                ),
                                Text(
                                  'Update your faculty account password',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: TeacherArcticPalette.secondaryText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if (localError != null) ...[
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: TeacherArcticPalette.errorBg,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: TeacherArcticPalette.errorBorder,
                            ),
                          ),
                          child: Text(
                            localError!,
                            style: const TextStyle(
                              color: TeacherArcticPalette.errorRed,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      TextField(
                        controller: newPassCtrl,
                        obscureText: obscure1,
                        decoration: TeacherArcticPalette.inputDecoration(
                          labelText: 'New Password',
                          hintText: 'Minimum 6 characters',
                          prefixIcon: AppIcons.lockOutline,
                          suffixIcon: IconButton(
                            icon: Icon(
                              obscure1
                                  ? AppIcons.visibilityOff
                                  : AppIcons.visibility,
                              size: 18,
                            ),
                            onPressed: () =>
                                setDialogState(() => obscure1 = !obscure1),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: confirmPassCtrl,
                        obscureText: obscure2,
                        decoration: TeacherArcticPalette.inputDecoration(
                          labelText: 'Confirm New Password',
                          hintText: 'Re-enter password',
                          prefixIcon: AppIcons.lockOutline,
                          suffixIcon: IconButton(
                            icon: Icon(
                              obscure2
                                  ? AppIcons.visibilityOff
                                  : AppIcons.visibility,
                              size: 18,
                            ),
                            onPressed: () =>
                                setDialogState(() => obscure2 = !obscure2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: isSaving
                                  ? null
                                  : () => Navigator.pop(ctx),
                              style: OutlinedButton.styleFrom(
                                foregroundColor:
                                    TeacherArcticPalette.primaryText,
                                side: const BorderSide(
                                  color: TeacherArcticPalette.cardBorder,
                                ),
                                minimumSize: const Size(0, 44),
                              ),
                              child: const Text('Cancel'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor:
                                    TeacherArcticPalette.primaryTeal,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                minimumSize: const Size(0, 44),
                              ),
                              onPressed: isSaving
                                  ? null
                                  : () async {
                                      final p1 = newPassCtrl.text.trim();
                                      final p2 = confirmPassCtrl.text.trim();
                                      if (p1.length < 6) {
                                        setDialogState(
                                          () => localError =
                                              'Password must be at least 6 characters',
                                        );
                                        return;
                                      }
                                      if (p1 != p2) {
                                        setDialogState(
                                          () => localError =
                                              'Passwords do not match',
                                        );
                                        return;
                                      }

                                      setDialogState(() {
                                        isSaving = true;
                                        localError = null;
                                      });

                                      try {
                                        await _supabase.updatePassword(p1);
                                        if (ctx.mounted) {
                                          Navigator.pop(ctx);
                                        }
                                        if (mounted) {
                                          showTeacherToast(
                                            context,
                                            'Password updated successfully!',
                                            isSuccess: true,
                                          );
                                          _loadProfileData();
                                        }
                                      } catch (err) {
                                        setDialogState(() {
                                          isSaving = false;
                                          localError = 'Failed: $err';
                                        });
                                      }
                                    },
                              child: isSaving
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Text('Update Password'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _copyToClipboard(String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    showTeacherToast(context, '$label copied to clipboard', isSuccess: true);
  }

  @override
  Widget build(BuildContext context) {
    final curUser = widget.skipInitialLoad ? null : _supabase.currentUser;
    final displayName = (_user?.name != null && _user!.name!.trim().isNotEmpty)
        ? _user!.name!.trim()
        : curUser?.userMetadata?['name']?.toString() ??
              curUser?.email?.split('@').first ??
              'Teacher';
    final email = _user?.email.isNotEmpty == true
        ? _user!.email
        : curUser?.email ?? 'teacher@school.org';
    final institution =
        _user?.institution ??
        (_assignments.isNotEmpty
            ? _assignments.first.institution
            : 'Sharda Mandir');
    final academicYear =
        _user?.academicYear ??
        (_assignments.isNotEmpty
            ? _assignments.first.academicYear
            : '2026-2027');

    return TeacherPageScaffold(
      title: 'Faculty Profile',
      subtitle: 'Teaching assignments, overview metrics & account security',
      headerIcon: AppIcons.person,
      onBack: widget.onBack,
      onRefresh: widget.skipInitialLoad ? null : _loadProfileData,
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                color: TeacherArcticPalette.primaryTeal,
              ),
            )
          : _errorMessage != null
          ? TeacherEmptyStatePanel(
              icon: AppIcons.error,
              title: 'Unable to load profile',
              message: _errorMessage!,
              isError: true,
              actionLabel: 'Retry',
              onAction: _loadProfileData,
            )
          : RefreshIndicator(
              onRefresh: _loadProfileData,
              color: TeacherArcticPalette.primaryTeal,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isTabletUp = constraints.maxWidth >= 660;
                  final isWide = constraints.maxWidth >= 980;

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
                        _buildProfileHeroCard(
                          displayName: displayName,
                          email: email,
                          institution: institution,
                          academicYear: academicYear,
                        ),
                        const SizedBox(height: TeacherArcticPalette.s16),
                        _buildStatisticsBar(isTabletUp: isTabletUp),
                        const SizedBox(height: TeacherArcticPalette.s20),
                        if (isWide)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 6,
                                child: _buildAssignedClassesSection(isWide),
                              ),
                              const SizedBox(width: TeacherArcticPalette.s20),
                              Expanded(
                                flex: 4,
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    _buildAccountSecurityCard(email),
                                    const SizedBox(
                                      height: TeacherArcticPalette.s16,
                                    ),
                                    _buildBottomActionButtons(),
                                  ],
                                ),
                              ),
                            ],
                          )
                        else ...[
                          _buildAssignedClassesSection(false),
                          const SizedBox(height: TeacherArcticPalette.s16),
                          _buildAccountSecurityCard(email),
                          const SizedBox(height: TeacherArcticPalette.s16),
                          _buildBottomActionButtons(),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ),
    );
  }

  Widget _buildProfileHeroCard({
    required String displayName,
    required String email,
    required String institution,
    required String academicYear,
  }) {
    final initial = displayName.isNotEmpty ? displayName[0].toUpperCase() : 'T';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: TeacherArcticPalette.cardBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: TeacherArcticPalette.cardBorder),
        boxShadow: TeacherArcticPalette.cardShadow,
      ),
      child: Column(
        children: [
          Row(
            children: [
              Stack(
                children: [
                  Container(
                    width: 66,
                    height: 66,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          TeacherArcticPalette.primaryNavy,
                          TeacherArcticPalette.primaryTeal,
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      initial,
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  Positioned(
                    right: 2,
                    bottom: 2,
                    child: Container(
                      width: 15,
                      height: 15,
                      decoration: BoxDecoration(
                        color: TeacherArcticPalette.successGreen,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2.2),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              color: TeacherArcticPalette.primaryText,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(
                          AppIcons.verified,
                          size: 18,
                          color: TeacherArcticPalette.primaryTeal,
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        color: TeacherArcticPalette.secondaryText,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const TeacherStatusBadge(
                      icon: AppIcons.school,
                      label: 'Authorized Teacher',
                      foreground: TeacherArcticPalette.primaryTeal,
                      background: TeacherArcticPalette.lightCyan,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 24, color: TeacherArcticPalette.rowDivider),
          Row(
            children: [
              Expanded(
                child: _metaDetailChip(
                  icon: AppIcons.institution,
                  label: 'Institution',
                  value: institution,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _metaDetailChip(
                  icon: AppIcons.calendarToday,
                  label: 'Academic Year',
                  value: academicYear,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _metaDetailChip({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: TeacherArcticPalette.softSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: TeacherArcticPalette.cardBorder),
      ),
      child: Row(
        children: [
          Icon(icon, size: 17, color: TeacherArcticPalette.primaryTeal),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: TeacherArcticPalette.secondaryText,
                    fontWeight: FontWeight.w600,
                  ),
                ),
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
          ),
        ],
      ),
    );
  }

  Widget _buildStatisticsBar({required bool isTabletUp}) {
    final publishedTests = _tests
        .where((t) => t.status == TestStatus.published)
        .length;
    final totalSubjects = _assignments.map((a) => a.subject).toSet().length;

    final items = [
      TeacherStatCard(
        icon: AppIcons.meetingRoom,
        value: '${_assignments.length}',
        label: 'Assigned Classes',
        accentColor: TeacherArcticPalette.primaryTeal,
        compact: true,
      ),
      TeacherStatCard(
        icon: AppIcons.menuBook,
        value: '$totalSubjects',
        label: 'Subjects',
        accentColor: TeacherArcticPalette.primaryBlue,
        compact: true,
      ),
      TeacherStatCard(
        icon: AppIcons.peopleAlt,
        value: '$_studentCount',
        label: 'Students',
        accentColor: TeacherArcticPalette.successGreen,
        compact: true,
      ),
      TeacherStatCard(
        icon: AppIcons.quiz,
        value: '$publishedTests / ${_tests.length}',
        label: 'Tests Created',
        accentColor: TeacherArcticPalette.secondaryBlue,
        compact: true,
      ),
    ];

    if (isTabletUp) {
      return Row(
        children: [
          Expanded(child: items[0]),
          const SizedBox(width: 12),
          Expanded(child: items[1]),
          const SizedBox(width: 12),
          Expanded(child: items[2]),
          const SizedBox(width: 12),
          Expanded(child: items[3]),
        ],
      );
    }

    return Column(
      children: [
        Row(
          children: [
            Expanded(child: items[0]),
            const SizedBox(width: 10),
            Expanded(child: items[1]),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: items[2]),
            const SizedBox(width: 10),
            Expanded(child: items[3]),
          ],
        ),
      ],
    );
  }

  Widget _buildAssignedClassesSection(bool isWide) {
    final filtered = _assignments.where((a) {
      if (_assignmentQuery.isEmpty) return true;
      final hay = '${a.subject} Std ${a.standard} ${a.division} ${a.medium} ${a.institution}'
          .toLowerCase();
      return hay.contains(_assignmentQuery.toLowerCase());
    }).toList();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: TeacherArcticPalette.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: TeacherArcticPalette.cardBorder),
        boxShadow: TeacherArcticPalette.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TeacherSectionHeader(
            title: 'Assigned Classes & Subjects',
            subtitle:
                '${_assignments.length} assignments • $_attemptsCount total evaluated submissions',
          ),
          if (_assignments.length > 2) ...[
            const SizedBox(height: 12),
            TextField(
              onChanged: (v) => setState(() => _assignmentQuery = v.trim()),
              decoration: TeacherArcticPalette.inputDecoration(
                hintText: 'Filter by subject, class, or medium...',
                prefixIcon: AppIcons.search,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          if (filtered.isEmpty)
            const TeacherEmptyStatePanel(
              icon: AppIcons.school,
              title: 'No matching class assignments',
              message: 'Assigned standards and subjects appear here.',
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: filtered.length,
              separatorBuilder: (context, index) => const SizedBox(height: 10),
              itemBuilder: (context, i) => _buildAssignmentCard(filtered[i]),
            ),
        ],
      ),
    );
  }

  Widget _buildAssignmentCard(TeacherAssignment a) {
    final subLower = a.subject.toLowerCase();
    IconData subjectIcon;
    Color subjectColor;
    if (subLower.contains('physic')) {
      subjectColor = TeacherArcticPalette.primaryTeal;
      subjectIcon = AppIcons.bolt;
    } else if (subLower.contains('chem')) {
      subjectColor = TeacherArcticPalette.primaryBlue;
      subjectIcon = AppIcons.science;
    } else if (subLower.contains('bio')) {
      subjectColor = TeacherArcticPalette.successGreen;
      subjectIcon = AppIcons.eco;
    } else if (subLower.contains('math')) {
      subjectColor = TeacherArcticPalette.secondaryBlue;
      subjectIcon = AppIcons.calculate;
    } else {
      subjectColor = TeacherArcticPalette.primaryTeal;
      subjectIcon = AppIcons.menuBook;
    }

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: TeacherArcticPalette.softSurface,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: TeacherArcticPalette.cardBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: subjectColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(11),
            ),
            alignment: Alignment.center,
            child: Icon(subjectIcon, color: subjectColor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        a.subject,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14.5,
                          color: TeacherArcticPalette.primaryText,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TeacherStatusBadge(
                      label: 'Std ${a.standard} • ${a.division}',
                      foreground: TeacherArcticPalette.primaryNavy,
                      background: TeacherArcticPalette.lightCyan,
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    TeacherStatusBadge(
                      icon: AppIcons.translate,
                      label: a.medium,
                      foreground: TeacherArcticPalette.secondaryText,
                      background: Colors.white,
                    ),
                    TeacherStatusBadge(
                      icon: AppIcons.institution,
                      label: a.institution,
                      foreground: TeacherArcticPalette.secondaryText,
                      background: Colors.white,
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'View Students in this Class',
            icon: const Icon(
              AppIcons.peopleOutline,
              size: 20,
              color: TeacherArcticPalette.primaryTeal,
            ),
            onPressed: () {
              final shell = TeacherWebShellScope.maybeOf(context);
              if (shell != null) {
                shell.onSelectDestination(TeacherWebDestination.students);
              } else {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const TeacherStudentsScreen(),
                  ),
                );
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAccountSecurityCard(String email) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: TeacherArcticPalette.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: TeacherArcticPalette.cardBorder),
        boxShadow: TeacherArcticPalette.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Account & Credentials',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: TeacherArcticPalette.primaryText,
            ),
          ),
          const SizedBox(height: 14),
          _buildDetailRow(
            icon: AppIcons.emailOutline,
            label: 'Email',
            value: email,
            action: IconButton(
              icon: const Icon(
                AppIcons.copy,
                size: 16,
                color: TeacherArcticPalette.primaryTeal,
              ),
              onPressed: () => _copyToClipboard(email, 'Email'),
            ),
          ),
          const Divider(height: 20, color: TeacherArcticPalette.rowDivider),
          _buildDetailRow(
            icon: AppIcons.verifiedUserOutline,
            label: 'Role Status',
            value: 'Teacher (Active)',
            valueColor: TeacherArcticPalette.successGreen,
          ),
          const Divider(height: 20, color: TeacherArcticPalette.rowDivider),
          _buildDetailRow(
            icon: AppIcons.lockOutline,
            label: 'Security',
            value: 'Password Protected',
            action: TextButton.icon(
              onPressed: _showChangePasswordDialog,
              style: TextButton.styleFrom(
                foregroundColor: TeacherArcticPalette.primaryTeal,
              ),
              icon: const Icon(AppIcons.edit, size: 14),
              label: const Text(
                'Change',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow({
    required IconData icon,
    required String label,
    required String value,
    Color? valueColor,
    Widget? action,
  }) {
    return Row(
      children: [
        Icon(icon, size: 18, color: TeacherArcticPalette.primaryTeal),
        const SizedBox(width: 10),
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            color: TeacherArcticPalette.secondaryText,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: valueColor ?? TeacherArcticPalette.primaryText,
            ),
          ),
        ),
        if (action != null) ...[const SizedBox(width: 4), action],
      ],
    );
  }

  Widget _buildBottomActionButtons() {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton.icon(
            onPressed: () {
              final shell = TeacherWebShellScope.maybeOf(context);
              if (shell != null) {
                shell.onSelectDestination(TeacherWebDestination.students);
              } else {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const TeacherStudentsScreen(),
                  ),
                );
              }
            },
            icon: const Icon(AppIcons.peopleAlt, size: 18),
            label: const Text(
              'View My Enrolled Students',
              style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: TeacherArcticPalette.primaryTeal,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          height: 46,
          child: OutlinedButton.icon(
            onPressed: _logout,
            icon: const Icon(
              AppIcons.logout,
              size: 17,
              color: TeacherArcticPalette.errorRed,
            ),
            label: const Text(
              'Sign Out',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: TeacherArcticPalette.errorRed,
              ),
            ),
            style: OutlinedButton.styleFrom(
              backgroundColor: TeacherArcticPalette.cardBackground,
              side: const BorderSide(color: TeacherArcticPalette.errorBorder),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
