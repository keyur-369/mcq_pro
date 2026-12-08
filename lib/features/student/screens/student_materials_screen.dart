import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mcq_test_app/core/navigation/app_router.dart';
import 'package:mcq_test_app/core/services/supabase_service.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/features/auth/screens/login_screen.dart';
import 'package:mcq_test_app/features/student/navigation/student_web_navigation.dart';
import 'package:mcq_test_app/features/student/screens/student_chat_list_screen.dart';
import 'package:mcq_test_app/features/student/screens/student_profile_screen.dart';
import 'package:mcq_test_app/features/student/widgets/student_dashboard_components.dart';
import 'package:mcq_test_app/features/student/widgets/student_materials_components.dart';
import 'package:mcq_test_app/features/student/widgets/student_web_shell.dart';
import 'package:mcq_test_app/models/study_material.dart';
import 'package:url_launcher/url_launcher.dart';

class StudentMaterialsScreen extends StatefulWidget {
  const StudentMaterialsScreen({
    super.key,
    required this.standard,
    required this.medium,
    required this.division,
    required this.studentGroup,
    this.studentId,
    this.institution,
    this.academicYear,
    this.studentName,
    this.studentInitial,
    this.unreadCount = 0,
    this.onOpenTests,
    this.onOpenNotifications,
    this.onOpenProfile,
    this.embeddedInShell = false,
    this.loadMaterialsOverride,
    this.openUrlOverride,
  });

  final String standard;
  final String medium;
  final String division;
  final String studentGroup;
  final String? studentId;
  final String? institution;
  final String? academicYear;
  final String? studentName;
  final String? studentInitial;
  final int unreadCount;
  final VoidCallback? onOpenTests;
  final VoidCallback? onOpenNotifications;
  final VoidCallback? onOpenProfile;
  final bool embeddedInShell;

  @visibleForTesting
  final Future<List<StudyMaterial>> Function()? loadMaterialsOverride;

  @visibleForTesting
  final Future<bool> Function(Uri uri)? openUrlOverride;

  @override
  State<StudentMaterialsScreen> createState() => _StudentMaterialsScreenState();
}

class _StudentMaterialsScreenState extends State<StudentMaterialsScreen>
    with SingleTickerProviderStateMixin {
  static const double _mobileMaxWidth = 600.0;
  static const double _desktopMinWidth = 1024.0;
  static const double _maxContentWidth = 1360.0;

  final _supabase = SupabaseService();
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  late final AnimationController _entranceController;
  late final Animation<double> _entranceFade;
  bool _entranceStarted = false;

  List<StudyMaterial> _materials = [];
  bool _isLoading = true;
  String? _errorMessage;
  String _selectedSubject = 'all';
  String _selectedType = 'all'; // 'all', 'youtube', 'drive', 'link'

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
    );
    _entranceFade = CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOutCubic,
    );
    _loadMaterials();
  }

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
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  String _resolvedStudentName() {
    final provided = widget.studentName?.trim() ?? '';
    if (provided.isNotEmpty) return provided;
    if (widget.loadMaterialsOverride != null) return 'Student';
    try {
      final metaName =
          _supabase.currentUser?.userMetadata?['name']?.toString().trim() ?? '';
      if (metaName.isNotEmpty) return metaName;
      final email = _supabase.currentUser?.email?.trim() ?? '';
      if (email.contains('@')) return email.split('@').first;
    } catch (_) {}
    return 'Student';
  }

  String _resolvedStudentInitial() {
    final provided = widget.studentInitial?.trim() ?? '';
    if (provided.isNotEmpty) return provided[0].toUpperCase();
    final name = _resolvedStudentName();
    return name.isNotEmpty ? name[0].toUpperCase() : 'S';
  }

  Future<void> _loadMaterials() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final List<StudyMaterial> list;
      if (widget.loadMaterialsOverride != null) {
        list = await widget.loadMaterialsOverride!();
      } else {
        final user = _supabase.currentUser;
        final currentStudentId = widget.studentId ?? user?.id;
        list = await _supabase.getStudentStudyMaterials(
          studentId: currentStudentId,
          standard: widget.standard,
          medium: widget.medium,
          division: widget.division,
          studentGroup: widget.studentGroup,
          institution: widget.institution,
          academicYear: widget.academicYear,
        );
      }
      if (mounted) {
        setState(() {
          _materials = list;
          _isLoading = false;
          _errorMessage = null;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString();
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Failed to load materials: $e'),
            backgroundColor: StudentArcticPalette.errorRed,
          ),
        );
    }
  }

  bool _matchesSubject(String actual, String filter) {
    final f = filter.trim().toLowerCase();
    if (f == 'all') return true;
    final a = actual.trim().toLowerCase();
    if (f == 'mathematics' || f == 'math') {
      return a == 'mathematics' || a == 'math';
    }
    return a == f;
  }

  List<StudyMaterial> get _filteredMaterials {
    final query = _searchController.text.trim().toLowerCase();
    return _materials.where((m) {
      if (!_matchesSubject(m.subject, _selectedSubject)) {
        return false;
      }
      if (_selectedType == 'youtube' && !m.isYouTube) {
        return false;
      }
      if (_selectedType == 'drive' && !m.isDrive) {
        return false;
      }
      if (_selectedType == 'link' && (m.isYouTube || m.isDrive)) {
        return false;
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
    if (rawUrl.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Material link is unavailable.'),
          backgroundColor: StudentArcticPalette.errorRed,
        ),
      );
      return;
    }

    if (!rawUrl.startsWith('http://') && !rawUrl.startsWith('https://')) {
      rawUrl = 'https://$rawUrl';
    }

    final uri = Uri.tryParse(rawUrl);
    if (uri == null || uri.host.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Invalid link URL'),
          backgroundColor: StudentArcticPalette.errorRed,
        ),
      );
      return;
    }

    try {
      final launched = widget.openUrlOverride != null
          ? await widget.openUrlOverride!(uri)
          : await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched) {
        await Clipboard.setData(ClipboardData(text: rawUrl));
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Could not open automatically. Link copied to clipboard!',
              ),
              backgroundColor: StudentArcticPalette.primaryBlue,
            ),
          );
        }
      }
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: rawUrl));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Link copied to clipboard: $rawUrl'),
            backgroundColor: StudentArcticPalette.primaryBlue,
          ),
        );
      }
    }
  }

  void _clearFilters() {
    setState(() {
      _searchController.clear();
      _selectedType = 'all';
      _selectedSubject = 'all';
    });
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
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            0,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
          );
        }
        break;
      case StudentNavSection.messages:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => StudentChatListScreen(
              studentName: widget.studentName,
              studentInitial: widget.studentInitial,
              onOpenTests: widget.onOpenTests,
              onOpenNotifications: widget.onOpenNotifications,
              onOpenProfile: widget.onOpenProfile,
            ),
          ),
        );
        break;
      case StudentNavSection.profile:
        _openDefaultProfile();
        break;
    }
  }

  void _openDefaultProfile() {
    if (widget.onOpenProfile != null) {
      widget.onOpenProfile!.call();
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StudentProfileScreen(
          name: _resolvedStudentName(),
          initial: _resolvedStudentInitial(),
          institution: widget.institution,
          standardClass: widget.standard,
          division: widget.division,
          medium: widget.medium,
          streamGroup: widget.studentGroup,
          academicYear: widget.academicYear,
          onOpenTests: widget.onOpenTests,
          onOpenNotifications: widget.onOpenNotifications,
        ),
      ),
    );
  }

  void _handleNotificationsTap() {
    if (widget.onOpenNotifications != null) {
      widget.onOpenNotifications!.call();
      return;
    }
    final nav = AppNavigationScope.read(context);
    if (nav != null && nav.stage == AppStage.student) {
      if (Navigator.canPop(context)) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
      nav.navigateStudent(const StudentWebLocation.notifications());
      return;
    }
    Navigator.maybePop(context);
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

  Future<void> _handleStandaloneWebLogout() async {
    await _supabase.logout();
    if (!mounted) return;
    AppNavigationScope.read(context)?.enterLogin();
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  List<String> _buildApplicableSubjects() {
    final grp = widget.studentGroup.toLowerCase();
    final List<String> subjects = ['all', 'Physics', 'Chemistry'];
    if (grp.contains('bio')) {
      subjects.add('Biology');
    } else if (grp.contains('math')) {
      subjects.add('Mathematics');
    } else {
      subjects.addAll(['Biology', 'Mathematics']);
    }
    return subjects;
  }

  Widget _buildShellContent({
    required bool isMobile,
    required bool isDesktop,
    required bool includeTopBar,
    required double hPad,
    required double contentWidth,
    required String initial,
    required List<StudyMaterial> filtered,
    required List<String> subjects,
  }) {
    final bodyList = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isMobile) ...[
          MaterialsSearchField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            onClear: () => setState(() => _searchController.clear()),
            isMobile: true,
          ),
          const SizedBox(height: 12),
          MaterialTypeFilters(
            selectedType: _selectedType,
            onChanged: (v) => setState(() => _selectedType = v),
            isMobile: true,
          ),
          const SizedBox(height: 10),
          SubjectFilters(
            subjects: subjects,
            selectedSubject: _selectedSubject,
            onChanged: (v) => setState(() => _selectedSubject = v),
            isMobile: true,
          ),
        ] else
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: StudentArcticPalette.cardBackground,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: StudentArcticPalette.cardBorder),
              boxShadow: StudentArcticPalette.cardShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                MaterialsSearchField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  onClear: () => setState(() => _searchController.clear()),
                  isMobile: false,
                ),
                const SizedBox(height: 14),
                MaterialTypeFilters(
                  selectedType: _selectedType,
                  onChanged: (v) => setState(() => _selectedType = v),
                  isMobile: false,
                ),
                const SizedBox(height: 10),
                SubjectFilters(
                  subjects: subjects,
                  selectedSubject: _selectedSubject,
                  onChanged: (v) => setState(() => _selectedSubject = v),
                  isMobile: false,
                ),
              ],
            ),
          ),
        SizedBox(height: isMobile ? 14 : 18),
        if (_isLoading && _materials.isEmpty)
          MaterialsLoadingSkeleton(
            availableWidth: contentWidth,
            isMobile: isMobile,
          )
        else if (_errorMessage != null && _materials.isEmpty)
          _buildErrorCard()
        else if (filtered.isEmpty)
          MaterialsEmptyState(
            hasAnyMaterials: _materials.isNotEmpty,
            onRefresh: _loadMaterials,
            onClearFilters: _clearFilters,
          )
        else
          MaterialsResponsiveGrid(
            materials: filtered,
            availableWidth: contentWidth,
            isMobile: isMobile,
            onTapMaterial: _openLink,
          ),
      ],
    );

    return Column(
      children: [
        StudentMaterialsHeader(
          isMobile: isMobile,
          isDesktop: isDesktop,
          isLoading: _isLoading,
          includeTopBar: includeTopBar,
          maxWidth: _maxContentWidth,
          studentInitial: initial,
          upcomingCount: 0,
          unreadCount: widget.unreadCount,
          onBack: () => Navigator.maybePop(context),
          onRefresh: _loadMaterials,
          onSelectSection: _handleDesktopNavSection,
          onOpenNotifications: _handleNotificationsTap,
          onOpenProfile: _openDefaultProfile,
        ),
        Expanded(
          child: FadeTransition(
            opacity: _entranceFade,
            child: RefreshIndicator(
              onRefresh: _loadMaterials,
              color: StudentArcticPalette.primaryBlue,
              child: Scrollbar(
                controller: _scrollController,
                child: SingleChildScrollView(
                  controller: _scrollController,
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  padding: EdgeInsets.fromLTRB(
                    hPad,
                    isMobile ? 14 : 8,
                    hPad,
                    isMobile ? 104 : 32,
                  ),
                  child: includeTopBar
                      ? Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              maxWidth: _maxContentWidth,
                            ),
                            child: bodyList,
                          ),
                        )
                      : bodyList,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredMaterials;
    final subjects = _buildApplicableSubjects();
    final initial = _resolvedStudentInitial();
    final isEmbedded =
        widget.embeddedInShell || StudentWebShellScope.maybeOf(context) != null;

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
        final hPad = isMobile ? 16.0 : 0.0;
        final contentWidth = isEmbedded
            ? (isMobile ? width - (hPad * 2) : width)
            : (isMobile ? width - (hPad * 2) : math.min(_maxContentWidth, width));

        if (isEmbedded && !isMobile) {
          return _buildShellContent(
            isMobile: false,
            isDesktop: isDesktop,
            includeTopBar: false,
            hPad: 0,
            contentWidth: contentWidth,
            initial: initial,
            filtered: filtered,
            subjects: subjects,
          );
        }

        if (!isMobile) {
          return StudentWebShell(
            studentName: _resolvedStudentName(),
            studentInitial: initial,
            standardClass: widget.standard,
            division: widget.division,
            activeDestination: StudentWebDestination.materials,
            upcomingCount: 0,
            unreadCount: widget.unreadCount,
            onSelectDestination: _handleShellDestination,
            onOpenNotifications: _handleNotificationsTap,
            onLogout: _handleStandaloneWebLogout,
            child: LayoutBuilder(
              builder: (context, shellConstraints) => _buildShellContent(
                isMobile: false,
                isDesktop: isDesktop,
                includeTopBar: false,
                hPad: 0,
                contentWidth: shellConstraints.maxWidth,
                initial: initial,
                filtered: filtered,
                subjects: subjects,
              ),
            ),
          );
        }

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light,
          child: Scaffold(
            backgroundColor: StudentArcticPalette.pageBackground,
            extendBody: true,
            bottomNavigationBar: StudentBottomNavigation(
              selected: StudentNavSection.materials,
              unreadCount: widget.unreadCount,
              onSelect: _handleDesktopNavSection,
            ),
            body: StudentArcticBackground(
              child: _buildShellContent(
                isMobile: true,
                isDesktop: false,
                includeTopBar: true,
                hPad: hPad,
                contentWidth: contentWidth,
                initial: initial,
                filtered: filtered,
                subjects: subjects,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildErrorCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      decoration: BoxDecoration(
        color: StudentArcticPalette.cardBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: StudentArcticPalette.errorRed.withValues(alpha: 0.35),
        ),
        boxShadow: StudentArcticPalette.cardShadow,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            AppIcons.errorOutline,
            size: 38,
            color: StudentArcticPalette.errorRed,
          ),
          const SizedBox(height: 12),
          const Text(
            'Unable to Load Study Materials',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w800,
              color: StudentArcticPalette.primaryText,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _errorMessage ?? 'Please check your internet connection.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              color: StudentArcticPalette.secondaryText,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _loadMaterials,
            icon: const Icon(AppIcons.refresh, size: 17),
            label: const Text('Retry'),
            style: ElevatedButton.styleFrom(
              backgroundColor: StudentArcticPalette.primaryBlue,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(11),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
