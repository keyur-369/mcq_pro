import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mcq_test_app/core/navigation/app_router.dart';
import 'package:mcq_test_app/core/services/supabase_service.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/features/auth/screens/login_screen.dart';
import 'package:mcq_test_app/features/student/navigation/student_web_navigation.dart';
import 'package:mcq_test_app/features/student/screens/student_chat_list_screen.dart';
import 'package:mcq_test_app/features/student/screens/student_materials_screen.dart';
import 'package:mcq_test_app/features/student/widgets/student_dashboard_components.dart';
import 'package:mcq_test_app/features/student/widgets/student_profile_components.dart';
import 'package:mcq_test_app/features/student/widgets/student_web_shell.dart';
import 'package:mcq_test_app/models/app_user.dart';

/// Dedicated responsive Arctic Ice Student Profile screen.
class StudentProfileScreen extends StatefulWidget {
  const StudentProfileScreen({
    super.key,
    this.studentProfile,
    this.name,
    this.initial,
    this.email,
    this.institution,
    this.standardClass,
    this.division,
    this.medium,
    this.rollNo,
    this.streamGroup,
    this.academicYear,
    this.isActive,
    this.upcomingCount = 0,
    this.unreadCount = 0,
    this.onOpenTests,
    this.onOpenMaterials,
    this.onOpenMessages,
    this.onOpenNotifications,
    this.embeddedInShell = false,
    this.onResetPasswordOverride,
    this.onLogoutOverride,
    this.loadProfileOverride,
    this.enrolledSubjectsOverride,
  });

  final AppUser? studentProfile;
  final String? name;
  final String? initial;
  final String? email;
  final String? institution;
  final String? standardClass;
  final String? division;
  final String? medium;
  final String? rollNo;
  final String? streamGroup;
  final String? academicYear;
  final bool? isActive;
  final int upcomingCount;
  final int unreadCount;

  final VoidCallback? onOpenTests;
  final VoidCallback? onOpenMaterials;
  final VoidCallback? onOpenMessages;
  final VoidCallback? onOpenNotifications;
  final bool embeddedInShell;
  final VoidCallback? onResetPasswordOverride;
  final VoidCallback? onLogoutOverride;

  @visibleForTesting
  final Future<AppUser?> Function()? loadProfileOverride;

  @visibleForTesting
  final List<String>? enrolledSubjectsOverride;

  @override
  State<StudentProfileScreen> createState() => _StudentProfileScreenState();
}

class _StudentProfileScreenState extends State<StudentProfileScreen>
    with SingleTickerProviderStateMixin {
  static const double _mobileMaxWidth = 600.0;
  static const double _twoColumnMinWidth = 820.0;
  static const double _desktopMinWidth = 1024.0;
  static const double _maxContentWidth = 1200.0;

  final SupabaseService _supabase = SupabaseService();
  final ScrollController _scrollController = ScrollController();

  late final AnimationController _entranceController;
  late final Animation<double> _entranceFade;
  bool _entranceStarted = false;

  AppUser? _loadedProfile;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
    _entranceFade = CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOutCubic,
    );

    _loadedProfile = widget.studentProfile;
    if (widget.loadProfileOverride != null ||
        (_loadedProfile == null && !_hasExplicitDisplayFields)) {
      _loadProfile();
    }
  }

  bool get _hasExplicitDisplayFields =>
      (widget.name ?? '').trim().isNotEmpty ||
      (widget.institution ?? '').trim().isNotEmpty ||
      (widget.standardClass ?? '').trim().isNotEmpty;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_entranceStarted) {
      _entranceStarted = true;
      if (MediaQuery.disableAnimationsOf(context)) {
        _entranceController.value = 1.0;
      } else {
        _entranceController.forward();
      }
    }
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    setState(() => _isLoading = true);
    try {
      AppUser? fetched;
      if (widget.loadProfileOverride != null) {
        fetched = await widget.loadProfileOverride!();
      } else {
        final authUser = _supabase.currentUser;
        if (authUser != null) {
          fetched = await _supabase.getUserProfile(authUser.id);
          fetched ??= _supabase.getFallbackUserProfileFromAuth(authUser);
        }
      }
      if (!mounted) return;
      setState(() {
        _loadedProfile = fetched ?? _loadedProfile;
        _isLoading = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  AppUser? get _effectiveProfile => _loadedProfile ?? widget.studentProfile;

  String _resolvedName() {
    final profileName = (_effectiveProfile?.name ?? '').trim();
    if (profileName.isNotEmpty) return profileName;
    final passedName = (widget.name ?? '').trim();
    if (passedName.isNotEmpty) return passedName;
    if (widget.loadProfileOverride == null && !_hasExplicitDisplayFields) {
      try {
        final user = _supabase.currentUser;
        final meta = user?.userMetadata?['name']?.toString().trim() ?? '';
        if (meta.isNotEmpty) return meta;
        final email = (user?.email ?? '').trim();
        if (email.contains('@')) return email.split('@').first;
      } catch (_) {}
    }
    return 'Student';
  }

  String _resolvedInitial() {
    final passed = (widget.initial ?? '').trim();
    if (passed.isNotEmpty) return passed[0].toUpperCase();
    final name = _resolvedName();
    return name.isNotEmpty ? name[0].toUpperCase() : 'S';
  }

  String _resolvedEmail() {
    final pEmail = (_effectiveProfile?.email ?? '').trim();
    if (pEmail.isNotEmpty) return pEmail;
    final passed = (widget.email ?? '').trim();
    if (passed.isNotEmpty) return passed;
    if (widget.loadProfileOverride == null && !_hasExplicitDisplayFields) {
      try {
        return (_supabase.currentUser?.email ?? '').trim();
      } catch (_) {}
    }
    return '';
  }

  String _resolvedValue(String? profileVal, String? passedVal, String fallback) {
    final p = (profileVal ?? '').trim();
    if (p.isNotEmpty) return p;
    final w = (passedVal ?? '').trim();
    if (w.isNotEmpty) return w;
    return fallback;
  }

  List<String> _resolvedEnrolledSubjects() {
    if (widget.enrolledSubjectsOverride != null) {
      return widget.enrolledSubjectsOverride!;
    }
    final profile = _effectiveProfile;
    if (profile == null) return const [];
    return profile.enrolledSubjects;
  }

  Future<void> _handleResetPassword() async {
    if (widget.onResetPasswordOverride != null) {
      widget.onResetPasswordOverride!.call();
      return;
    }

    final email = _resolvedEmail();
    if (email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No email address found for password reset.'),
          backgroundColor: StudentArcticPalette.errorRed,
        ),
      );
      return;
    }

    var isResetting = false;
    String? errorMsg;

    final didReset = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            backgroundColor: StudentArcticPalette.cardBackground,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: const BorderSide(color: StudentArcticPalette.cardBorder),
            ),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: StudentArcticPalette.lightCyan,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    AppIcons.vpnKey,
                    color: StudentArcticPalette.primaryBlue,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Reset Password?',
                    style: TextStyle(
                      fontSize: 17.5,
                      fontWeight: FontWeight.w800,
                      color: StudentArcticPalette.primaryText,
                    ),
                  ),
                ),
              ],
            ),
            content: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Your password for $email will be reset to 123456 and you will be redirected to the Login screen. Log in with 123456 to create your new password.',
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: StudentArcticPalette.secondaryText,
                      height: 1.45,
                    ),
                  ),
                  if (errorMsg != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      errorMsg!,
                      style: const TextStyle(
                        color: StudentArcticPalette.errorRed,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              OutlinedButton(
                onPressed: isResetting ? null : () => Navigator.pop(ctx, false),
                style: OutlinedButton.styleFrom(
                  foregroundColor: StudentArcticPalette.primaryText,
                  side: const BorderSide(
                    color: StudentArcticPalette.cardBorder,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: isResetting
                    ? null
                    : () async {
                        setDialogState(() {
                          isResetting = true;
                          errorMsg = null;
                        });
                        try {
                          await _supabase.forgotStudentPassword(email);
                          if (ctx.mounted) Navigator.pop(ctx, true);
                        } catch (e) {
                          if (ctx.mounted) {
                            setDialogState(() {
                              isResetting = false;
                              errorMsg = e.toString();
                            });
                          }
                        }
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: StudentArcticPalette.primaryBlue,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: isResetting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Reset to 123456'),
              ),
            ],
          );
        },
      ),
    );

    if (didReset == true && mounted) {
      await _supabase.logout();
      if (!mounted) return;
      AppNavigationScope.read(context)?.enterLogin();
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Password reset to 123456! Please log in with 123456 to create a new password.',
          ),
          backgroundColor: StudentArcticPalette.successGreen,
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 5),
        ),
      );
    }
  }

  Future<void> _handleLogout() async {
    if (widget.onLogoutOverride != null) {
      widget.onLogoutOverride!.call();
      return;
    }

    try {
      await _supabase.logout();
    } catch (_) {}
    if (!mounted) return;
    AppNavigationScope.read(context)?.enterLogin();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  void _handleShellDestination(StudentWebDestination destination) {
    final nav = AppNavigationScope.read(context);
    if (nav != null && nav.stage == AppStage.student) {
      if (Navigator.canPop(context)) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
      nav.navigateDestination(destination);
      return;
    }
    switch (destination) {
      case StudentWebDestination.dashboard:
      case StudentWebDestination.performance:
        _handleDesktopNavSection(StudentNavSection.home);
        break;
      case StudentWebDestination.tests:
        _handleDesktopNavSection(StudentNavSection.tests);
        break;
      case StudentWebDestination.materials:
        _handleDesktopNavSection(StudentNavSection.materials);
        break;
      case StudentWebDestination.messages:
        _handleDesktopNavSection(StudentNavSection.messages);
        break;
      case StudentWebDestination.profile:
        _handleDesktopNavSection(StudentNavSection.profile);
        break;
    }
  }

  void _handleDesktopNavSection(StudentNavSection section) {
    switch (section) {
      case StudentNavSection.home:
        if (Navigator.canPop(context)) {
          Navigator.of(context).popUntil((route) => route.isFirst);
        }
        break;
      case StudentNavSection.tests:
        if (widget.onOpenTests != null) {
          Navigator.of(context).popUntil((route) => route.isFirst);
          widget.onOpenTests!.call();
        } else {
          Navigator.maybePop(context);
        }
        break;
      case StudentNavSection.materials:
        if (widget.onOpenMaterials != null) {
          Navigator.maybePop(context);
          widget.onOpenMaterials!.call();
        } else {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => StudentMaterialsScreen(
                standard: _resolvedValue(
                  _effectiveProfile?.studentClass,
                  widget.standardClass,
                  '11',
                ),
                medium: _resolvedValue(
                  _effectiveProfile?.medium,
                  widget.medium,
                  'English',
                ),
                division: _resolvedValue(
                  _effectiveProfile?.division,
                  widget.division,
                  'A',
                ),
                studentGroup: _resolvedValue(
                  _effectiveProfile?.studentGroup,
                  widget.streamGroup,
                  'all',
                ),
                studentId: _effectiveProfile?.id,
                institution: _resolvedValue(
                  _effectiveProfile?.institution,
                  widget.institution,
                  'Not Assigned',
                ),
                academicYear:
                    _effectiveProfile?.academicYear ?? widget.academicYear,
                studentName: _resolvedName(),
                studentInitial: _resolvedInitial(),
              ),
            ),
          );
        }
        break;
      case StudentNavSection.messages:
        if (widget.onOpenMessages != null) {
          Navigator.maybePop(context);
          widget.onOpenMessages!.call();
        } else {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => StudentChatListScreen(
                studentName: _resolvedName(),
                studentInitial: _resolvedInitial(),
                studentProfile: _effectiveProfile,
              ),
            ),
          );
        }
        break;
      case StudentNavSection.profile:
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            0,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
          );
        }
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = _effectiveProfile;
    final name = _resolvedName();
    final initial = _resolvedInitial();
    final email = _resolvedEmail();
    final institution = _resolvedValue(
      profile?.institution,
      widget.institution,
      'Not Assigned',
    );
    final standardClass = _resolvedValue(
      profile?.studentClass,
      widget.standardClass,
      '11',
    );
    final division = _resolvedValue(profile?.division, widget.division, 'A');
    final rollNo = _resolvedValue(profile?.rollNo, widget.rollNo, 'Allocated');
    final medium = _resolvedValue(profile?.medium, widget.medium, 'English');
    final streamGroup = _resolvedValue(
      profile?.studentGroup,
      widget.streamGroup,
      'General',
    );
    final academicYear = _resolvedValue(
      profile?.academicYear,
      widget.academicYear,
      'Not Assigned',
    );
    final isActive = widget.isActive ?? profile?.isActive ?? true;
    final enrolledSubjects = _resolvedEnrolledSubjects();

    final academicEntries = <AcademicInfoEntry>[
      AcademicInfoEntry(
        icon: AppIcons.institutionOutline,
        label: 'Institution / School',
        value: institution,
      ),
      AcademicInfoEntry(
        icon: AppIcons.classRoom,
        label: 'Standard / Class',
        value: 'Std $standardClass',
      ),
      AcademicInfoEntry(
        icon: AppIcons.groupsOutline,
        label: 'Division',
        value: division,
      ),
      AcademicInfoEntry(
        icon: AppIcons.badgeOutline,
        label: 'Roll Number',
        value: rollNo,
      ),
      AcademicInfoEntry(
        icon: AppIcons.translate,
        label: 'Medium of Instruction',
        value: medium,
      ),
      AcademicInfoEntry(
        icon: AppIcons.scienceOutline,
        label: 'Subject Stream / Group',
        value: streamGroup,
      ),
      AcademicInfoEntry(
        icon: AppIcons.eventNote,
        label: 'Academic Year',
        value: academicYear,
        fullWidthOnDesktop: email.isEmpty,
      ),
      if (email.isNotEmpty)
        AcademicInfoEntry(
          icon: AppIcons.emailOutline,
          label: 'Login Email Address',
          value: email,
        ),
    ];

    final isEmbedded =
        widget.embeddedInShell || StudentWebShellScope.maybeOf(context) != null;

    Widget buildScrollableBody({
      required bool isMobile,
      required bool isDesktop,
      required bool useTwoColumn,
      required bool showAcademicTwoColumn,
      required bool inShell,
    }) {
      final scrollBody = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!isMobile) ...[
            _buildDesktopSubHeader(showBackButton: !inShell),
            const SizedBox(height: 18),
          ],
          if (_isLoading)
            StudentProfileSkeleton(isTwoColumn: useTwoColumn)
          else if (useTwoColumn)
            _buildTwoColumnContent(
              isDesktop: isDesktop,
              name: name,
              initial: initial,
              institution: institution,
              standardClass: standardClass,
              division: division,
              rollNo: rollNo,
              isActive: isActive,
              academicEntries: academicEntries,
              enrolledSubjects: enrolledSubjects,
            )
          else
            _buildSingleColumnContent(
              compactHeader: isMobile,
              useTwoColumnAcademicGrid: showAcademicTwoColumn,
              showLogoutButton: isMobile,
              name: name,
              initial: initial,
              institution: institution,
              standardClass: standardClass,
              division: division,
              rollNo: rollNo,
              isActive: isActive,
              academicEntries: academicEntries,
              enrolledSubjects: enrolledSubjects,
            ),
        ],
      );

      return FadeTransition(
        opacity: _entranceFade,
        child: Scrollbar(
          controller: _scrollController,
          child: SingleChildScrollView(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: EdgeInsets.fromLTRB(
              isMobile ? 16 : 0,
              isMobile ? 16 : 4,
              isMobile ? 16 : 0,
              isMobile ? 104 : 32,
            ),
            child: SafeArea(
              top: false,
              bottom: isMobile,
              child: inShell
                  ? scrollBody
                  : Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: _maxContentWidth,
                        ),
                        child: scrollBody,
                      ),
                    ),
            ),
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final viewportWidth = MediaQuery.sizeOf(context).width;
        final width = constraints.maxWidth;
        final isMobile = isEmbedded
            ? viewportWidth < _mobileMaxWidth
            : width < _mobileMaxWidth;
        final isDesktop = isEmbedded
            ? viewportWidth >= _desktopMinWidth
            : width >= _desktopMinWidth;

        if (isEmbedded && !isMobile) {
          final useTwoColumn = width >= 720.0;
          return buildScrollableBody(
            isMobile: false,
            isDesktop: isDesktop,
            useTwoColumn: useTwoColumn,
            showAcademicTwoColumn: width >= 560.0,
            inShell: true,
          );
        }

        if (!isMobile) {
          return StudentWebShell(
            studentName: name,
            studentInitial: initial,
            standardClass: standardClass,
            division: division,
            activeDestination: StudentWebDestination.profile,
            upcomingCount: widget.upcomingCount,
            unreadCount: widget.unreadCount,
            onSelectDestination: _handleShellDestination,
            onOpenNotifications: () {
              if (widget.onOpenNotifications != null) {
                Navigator.maybePop(context);
                widget.onOpenNotifications!.call();
                return;
              }
              final nav = AppNavigationScope.read(context);
              if (nav != null && nav.stage == AppStage.student) {
                Navigator.of(context).popUntil((route) => route.isFirst);
                nav.navigateStudent(const StudentWebLocation.notifications());
              } else {
                Navigator.maybePop(context);
              }
            },
            onLogout: _handleLogout,
            child: LayoutBuilder(
              builder: (context, shellConstraints) => buildScrollableBody(
                isMobile: false,
                isDesktop: isDesktop,
                useTwoColumn: shellConstraints.maxWidth >= 720.0,
                showAcademicTwoColumn: shellConstraints.maxWidth >= 560.0,
                inShell: true,
              ),
            ),
          );
        }

        final useTwoColumn = width >= _twoColumnMinWidth;

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light,
          child: Scaffold(
            backgroundColor: StudentArcticPalette.pageBackground,
            extendBody: true,
            bottomNavigationBar: StudentBottomNavigation(
              selected: StudentNavSection.profile,
              unreadCount: widget.unreadCount,
              onSelect: _handleDesktopNavSection,
            ),
            body: StudentArcticBackground(
              child: Column(
                children: [
                  _buildMobileAppBar(),
                  Expanded(
                    child: buildScrollableBody(
                      isMobile: true,
                      isDesktop: false,
                      useTwoColumn: useTwoColumn,
                      showAcademicTwoColumn: false,
                      inShell: false,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildMobileAppBar() {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            StudentArcticPalette.primaryNavy,
            StudentArcticPalette.primaryBlue,
            Color(0xFF0E4A65),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: StudentArcticPalette.primaryNavy.withValues(alpha: 0.16),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 56,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              children: [
                IconButton(
                  key: const ValueKey('profile_mobile_back'),
                  onPressed: () => Navigator.maybePop(context),
                  color: Colors.white,
                  icon: const Icon(AppIcons.arrowBack, size: 22),
                ),
                const Expanded(
                  child: Text(
                    'My Profile',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                      fontFamilyFallback: StudentArcticPalette.fontFallback,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDesktopSubHeader({bool showBackButton = true}) {
    return Row(
      children: [
        if (showBackButton) ...[
          Material(
            color: StudentArcticPalette.cardBackground,
            borderRadius: BorderRadius.circular(11),
            child: InkWell(
              key: const ValueKey('profile_desktop_back'),
              onTap: () => Navigator.maybePop(context),
              borderRadius: BorderRadius.circular(11),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: StudentArcticPalette.cardBorder),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  AppIcons.arrowBack,
                  size: 19,
                  color: StudentArcticPalette.primaryBlue,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: const [
              Text(
                'My Profile',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: StudentArcticPalette.primaryText,
                  letterSpacing: -0.3,
                  fontFamilyFallback: StudentArcticPalette.fontFallback,
                ),
              ),
              SizedBox(height: 2),
              Text(
                'View your personal and academic information.',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                  color: StudentArcticPalette.secondaryText,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTwoColumnContent({
    required bool isDesktop,
    required String name,
    required String initial,
    required String institution,
    required String standardClass,
    required String division,
    required String rollNo,
    required bool isActive,
    required List<AcademicInfoEntry> academicEntries,
    required List<String> enrolledSubjects,
  }) {
    final leftWidth = isDesktop ? 284.0 : 256.0;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: leftWidth,
          child: StudentProfileHeader(
            name: name,
            initial: initial,
            standardClass: standardClass,
            division: division,
            rollNo: rollNo,
            institution: institution,
            isActive: isActive,
            compactHorizontal: false,
          ),
        ),
        const SizedBox(width: 22),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              ProfileAcademicInfoCard(
                entries: academicEntries,
                useTwoColumnGrid: true,
              ),
              if (enrolledSubjects.isNotEmpty) ...[
                const SizedBox(height: 16),
                EnrolledSubjectsSection(subjects: enrolledSubjects),
              ],
              const SizedBox(height: 16),
              StudentAccountSecurityCard(
                onResetPassword: _handleResetPassword,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSingleColumnContent({
    required bool compactHeader,
    required bool useTwoColumnAcademicGrid,
    required bool showLogoutButton,
    required String name,
    required String initial,
    required String institution,
    required String standardClass,
    required String division,
    required String rollNo,
    required bool isActive,
    required List<AcademicInfoEntry> academicEntries,
    required List<String> enrolledSubjects,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        StudentProfileHeader(
          name: name,
          initial: initial,
          standardClass: standardClass,
          division: division,
          rollNo: rollNo,
          institution: institution,
          isActive: isActive,
          compactHorizontal: compactHeader,
        ),
        const SizedBox(height: 16),
        ProfileAcademicInfoCard(
          entries: academicEntries,
          useTwoColumnGrid: useTwoColumnAcademicGrid,
        ),
        if (enrolledSubjects.isNotEmpty) ...[
          const SizedBox(height: 16),
          EnrolledSubjectsSection(subjects: enrolledSubjects),
        ],
        const SizedBox(height: 16),
        StudentAccountSecurityCard(onResetPassword: _handleResetPassword),
        if (showLogoutButton) ...[
          const SizedBox(height: 16),
          StudentLogoutButton(onLogout: _handleLogout),
        ],
      ],
    );
  }
}
