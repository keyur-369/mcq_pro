import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mcq_test_app/core/navigation/app_router.dart';
import 'package:mcq_test_app/core/services/supabase_service.dart';
import 'package:mcq_test_app/features/auth/screens/login_screen.dart';
import 'package:mcq_test_app/features/chat/screens/chat_screen.dart';
import 'package:mcq_test_app/features/student/navigation/student_web_navigation.dart';
import 'package:mcq_test_app/features/student/screens/student_materials_screen.dart';
import 'package:mcq_test_app/features/student/screens/student_profile_screen.dart';
import 'package:mcq_test_app/features/student/widgets/student_chat_components.dart';
import 'package:mcq_test_app/features/student/widgets/student_chat_conversation_pane.dart';
import 'package:mcq_test_app/features/student/widgets/student_dashboard_components.dart';
import 'package:mcq_test_app/features/student/widgets/student_web_shell.dart';
import 'package:mcq_test_app/models/app_user.dart';
import 'package:mcq_test_app/models/assigned_teacher.dart';
import 'package:mcq_test_app/models/chat_conversation.dart';
import 'package:mcq_test_app/models/chat_message.dart';
import 'package:mcq_test_app/models/chat_test_card.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _SelectedChatTarget {
  const _SelectedChatTarget({
    this.conversationId,
    required this.teacherId,
    required this.studentId,
    required this.teacherName,
    required this.subtitle,
    this.teacherEmail,
  });

  final String? conversationId;
  final String teacherId;
  final String studentId;
  final String teacherName;
  final String subtitle;
  final String? teacherEmail;
}

class StudentChatListScreen extends StatefulWidget {
  const StudentChatListScreen({
    super.key,
    this.studentName,
    this.studentInitial,
    this.studentProfile,
    this.onOpenTests,
    this.onOpenMaterials,
    this.onOpenNotifications,
    this.onOpenProfile,
    this.onOpenTeacherChat,
    this.embeddedInShell = false,
    this.enableRealtime = true,
    this.initialStudentId,
    this.loadTeachersOverride,
    this.loadConversationsOverride,
    this.loadMessagesOverride,
    this.getOrCreateConversationOverride,
    this.sendMessageOverride,
    this.hasAttemptedOverride,
    this.onStartTestOverride,
  });

  final String? studentName;
  final String? studentInitial;
  final AppUser? studentProfile;
  final VoidCallback? onOpenTests;
  final VoidCallback? onOpenMaterials;
  final VoidCallback? onOpenNotifications;
  final VoidCallback? onOpenProfile;
  final ValueChanged<StudentChatTarget>? onOpenTeacherChat;
  final bool embeddedInShell;
  final bool enableRealtime;

  @visibleForTesting
  final String? initialStudentId;

  @visibleForTesting
  final Future<List<AssignedTeacher>> Function()? loadTeachersOverride;

  @visibleForTesting
  final Future<List<ChatConversation>> Function()? loadConversationsOverride;

  @visibleForTesting
  final Future<List<ChatMessage>> Function(String conversationId)?
  loadMessagesOverride;

  @visibleForTesting
  final Future<String> Function(String teacherId, String studentId)?
  getOrCreateConversationOverride;

  @visibleForTesting
  final Future<ChatMessage> Function(String conversationId, String text)?
  sendMessageOverride;

  @visibleForTesting
  final Future<bool> Function(String testId)? hasAttemptedOverride;

  @visibleForTesting
  final Future<void> Function(ChatTestCardData data)? onStartTestOverride;

  @override
  State<StudentChatListScreen> createState() => _StudentChatListScreenState();
}

class _StudentChatListScreenState extends State<StudentChatListScreen>
    with SingleTickerProviderStateMixin {
  static const double _mobileMaxWidth = 600.0;
  static const double _twoColumnMinWidth = 768.0;
  static const double _desktopMinWidth = 1024.0;
  static const double _maxContentWidth = 1360.0;

  final SupabaseService _supabase = SupabaseService();
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  late final AnimationController _entranceController;
  late final Animation<double> _entranceFade;
  bool _entranceStarted = false;

  List<AssignedTeacher> _assignedTeachers = [];
  List<ChatConversation> _conversations = [];
  bool _isLoading = true;
  String? _errorMessage;
  bool _mobileSearchVisible = false;
  _SelectedChatTarget? _activeTarget;

  RealtimeChannel? _realtimeSubscription;

  bool get _hasTestOverrides =>
      widget.loadTeachersOverride != null ||
      widget.loadConversationsOverride != null;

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
    _loadData();
    _setupRealtime();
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
    _realtimeSubscription?.unsubscribe();
    _entranceController.dispose();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _setupRealtime() {
    if (!widget.enableRealtime || _hasTestOverrides) return;
    _realtimeSubscription?.unsubscribe();
    _realtimeSubscription = _supabase.subscribeToUserConversations(
      onUpdate: () {
        if (mounted) {
          _loadData(showLoading: false);
        }
      },
    );
  }

  String _resolvedStudentId() {
    if (widget.initialStudentId != null &&
        widget.initialStudentId!.isNotEmpty) {
      return widget.initialStudentId!;
    }
    if (widget.studentProfile != null && widget.studentProfile!.id.isNotEmpty) {
      return widget.studentProfile!.id;
    }
    try {
      return _supabase.currentUser?.id ?? '';
    } catch (_) {
      return '';
    }
  }

  String _resolvedStudentName() {
    final provided = widget.studentName?.trim() ?? '';
    if (provided.isNotEmpty) return provided;
    final profileName = widget.studentProfile?.name?.trim() ?? '';
    if (profileName.isNotEmpty) return profileName;
    if (_hasTestOverrides) return 'Student';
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

  Future<void> _loadData({bool showLoading = true}) async {
    if (showLoading && mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final teachersFuture = widget.loadTeachersOverride != null
          ? widget.loadTeachersOverride!()
          : _supabase.getAssignedTeachersForCurrentStudent();
      final convFuture = widget.loadConversationsOverride != null
          ? widget.loadConversationsOverride!()
          : _supabase.getUserConversations();

      final results = await Future.wait([teachersFuture, convFuture]);
      final rawTeachers = results[0] as List<AssignedTeacher>;
      final rawConversations = results[1] as List<ChatConversation>;

      // Preserve order while ensuring no duplicate assigned teacher rows.
      final seenTeacherIds = <String>{};
      final dedupTeachers = <AssignedTeacher>[];
      for (final teacher in rawTeachers) {
        final key = teacher.teacherId.isNotEmpty
            ? teacher.teacherId
            : '${teacher.name}_${teacher.subjectsText}';
        if (seenTeacherIds.add(key)) {
          dedupTeachers.add(teacher);
        }
      }

      if (!mounted) return;
      setState(() {
        _assignedTeachers = dedupTeachers;
        _conversations = rawConversations;
        _isLoading = false;
        _errorMessage = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  List<ChatConversation> get _filteredConversations {
    final q = _searchController.text.trim().toLowerCase();
    if (q.isEmpty) return _conversations;

    final subjectByTeacherId = <String, String>{
      for (final t in _assignedTeachers) t.teacherId: t.subjectsText,
    };

    return _conversations.where((conv) {
      final nameMatch = conv.otherUserName.toLowerCase().contains(q);
      final subtitleMatch = conv.displaySubtitle.toLowerCase().contains(q);
      final previewMatch = conv.cleanLastMessageText.toLowerCase().contains(q);
      final subjectText = (subjectByTeacherId[conv.teacherId] ?? '')
          .toLowerCase();
      final subjectMatch = subjectText.isNotEmpty && subjectText.contains(q);
      return nameMatch || subtitleMatch || previewMatch || subjectMatch;
    }).toList();
  }

  int get _totalUnreadCount =>
      _conversations.fold(0, (sum, conv) => sum + conv.unreadCount);

  String? _existingConversationIdForTeacher(String teacherId) {
    for (final c in _conversations) {
      if (c.teacherId == teacherId && c.id.isNotEmpty) {
        return c.id;
      }
    }
    return null;
  }

  void _openChatWithTeacher(
    AssignedTeacher teacher, {
    required bool useTwoPanel,
  }) {
    final studentId = _resolvedStudentId();
    final existingConvId = _existingConversationIdForTeacher(teacher.teacherId);

    if (useTwoPanel) {
      if (widget.onOpenTeacherChat != null) {
        widget.onOpenTeacherChat!(
          StudentChatTarget(
            conversationId: existingConvId,
            teacherId: teacher.teacherId,
            studentId: studentId,
            teacherName: teacher.name,
            subtitle: teacher.subjectsText,
            teacherEmail: teacher.email,
          ),
        );
        return;
      }
      setState(() {
        _activeTarget = _SelectedChatTarget(
          conversationId: existingConvId,
          teacherId: teacher.teacherId,
          studentId: studentId,
          teacherName: teacher.name,
          subtitle: teacher.subjectsText,
          teacherEmail: teacher.email,
        );
      });
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatScreen(
          conversationId: existingConvId,
          teacherId: teacher.teacherId,
          studentId: studentId,
          otherUserName: teacher.name,
          otherUserRole: 'teacher',
          otherUserSubtitle: teacher.subjectsText,
          otherUserEmail: teacher.email,
          studentName: widget.studentName,
          studentInitial: widget.studentInitial,
          studentProfile: widget.studentProfile,
          enableRealtime: widget.enableRealtime,
          currentUserIdOverride: widget.initialStudentId,
          getOrCreateConversationOverride:
              widget.getOrCreateConversationOverride,
          loadMessagesOverride: widget.loadMessagesOverride,
          sendMessageOverride: widget.sendMessageOverride,
          hasAttemptedOverride: widget.hasAttemptedOverride,
          onStartTestOverride: widget.onStartTestOverride,
          loadTeachersOverride: widget.loadTeachersOverride,
          loadConversationsOverride: widget.loadConversationsOverride,
        ),
      ),
    ).then((_) => _loadData(showLoading: false));
  }

  void _openConversation(ChatConversation conv, {required bool useTwoPanel}) {
    final matchingTeacher = _assignedTeachers.where(
      (t) => t.teacherId == conv.teacherId,
    );
    final subtitle = matchingTeacher.isNotEmpty
        ? matchingTeacher.first.subjectsText
        : conv.displaySubtitle;

    if (useTwoPanel) {
      final studentId = conv.studentId.isNotEmpty
          ? conv.studentId
          : _resolvedStudentId();
      if (widget.onOpenTeacherChat != null) {
        widget.onOpenTeacherChat!(
          StudentChatTarget(
            conversationId: conv.id,
            teacherId: conv.teacherId,
            studentId: studentId,
            teacherName: conv.otherUserName,
            subtitle: subtitle,
            teacherEmail: conv.otherUserEmail,
          ),
        );
        return;
      }
      setState(() {
        _activeTarget = _SelectedChatTarget(
          conversationId: conv.id,
          teacherId: conv.teacherId,
          studentId: studentId,
          teacherName: conv.otherUserName,
          subtitle: subtitle,
          teacherEmail: conv.otherUserEmail,
        );
      });
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatScreen(
          conversationId: conv.id,
          teacherId: conv.teacherId,
          studentId: conv.studentId,
          otherUserName: conv.otherUserName,
          otherUserRole: 'teacher',
          otherUserSubtitle: subtitle,
          otherUserEmail: conv.otherUserEmail,
          studentName: widget.studentName,
          studentInitial: widget.studentInitial,
          studentProfile: widget.studentProfile,
          enableRealtime: widget.enableRealtime,
          currentUserIdOverride: widget.initialStudentId,
          getOrCreateConversationOverride:
              widget.getOrCreateConversationOverride,
          loadMessagesOverride: widget.loadMessagesOverride,
          sendMessageOverride: widget.sendMessageOverride,
          hasAttemptedOverride: widget.hasAttemptedOverride,
          onStartTestOverride: widget.onStartTestOverride,
          loadTeachersOverride: widget.loadTeachersOverride,
          loadConversationsOverride: widget.loadConversationsOverride,
        ),
      ),
    ).then((_) => _loadData(showLoading: false));
  }

  void _clearSearch() {
    setState(() {
      _searchController.clear();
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
        if (widget.onOpenMaterials != null) {
          Navigator.of(context).popUntil((route) => route.isFirst);
          widget.onOpenMaterials!.call();
        } else if (widget.studentProfile != null) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => StudentMaterialsScreen(
                standard: widget.studentProfile?.studentClass ?? '11',
                medium: widget.studentProfile?.medium ?? 'English',
                division: widget.studentProfile?.division ?? 'A',
                studentGroup: widget.studentProfile?.studentGroup ?? 'all',
                studentId: _resolvedStudentId().isNotEmpty
                    ? _resolvedStudentId()
                    : null,
                institution: widget.studentProfile?.institution,
                academicYear: widget.studentProfile?.academicYear,
                studentName: _resolvedStudentName(),
                studentInitial: _resolvedStudentInitial(),
                unreadCount: _totalUnreadCount,
                onOpenTests: widget.onOpenTests,
                onOpenNotifications: widget.onOpenNotifications,
                onOpenProfile: widget.onOpenProfile,
              ),
            ),
          );
        } else {
          Navigator.maybePop(context);
        }
        break;
      case StudentNavSection.messages:
        if (_activeTarget != null) {
          setState(() => _activeTarget = null);
        } else if (_scrollController.hasClients) {
          _scrollController.animateTo(
            0,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
          );
        }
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
          studentProfile: widget.studentProfile,
          name: _resolvedStudentName(),
          initial: _resolvedStudentInitial(),
          unreadCount: _totalUnreadCount,
          onOpenTests: widget.onOpenTests,
          onOpenMaterials: widget.onOpenMaterials,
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

  Widget _buildShellBody({
    required bool isMobile,
    required bool isDesktop,
    required bool useTwoColumn,
    required bool showIntegratedDesktop,
    required bool includeTopBar,
    required double paneWidth,
    required String initial,
    required List<ChatConversation> filteredConvs,
  }) {
    if (showIntegratedDesktop) {
      return Column(
        children: [
          if (includeTopBar)
            StudentMessagesHeader(
              isMobile: false,
              isDesktop: isDesktop,
              isLoading: _isLoading,
              maxWidth: _maxContentWidth,
              studentInitial: initial,
              upcomingCount: 0,
              unreadCount: _totalUnreadCount,
              showBanner: false,
              onBack: () => setState(() => _activeTarget = null),
              onRefresh: () => _loadData(showLoading: false),
              onSelectSection: _handleDesktopNavSection,
              onOpenNotifications: _handleNotificationsTap,
              onOpenProfile: _openDefaultProfile,
            ),
          Expanded(
            child: _buildIntegratedWorkspace(
              width: paneWidth,
              isDesktop: isDesktop,
              embeddedInShell: !includeTopBar,
              filteredConversations: filteredConvs,
            ),
          ),
        ],
      );
    }

    final overviewChild = _buildOverviewBody(
      useTwoColumn: useTwoColumn,
      isMobile: isMobile,
      filteredConversations: filteredConvs,
    );

    return Column(
      children: [
        StudentMessagesHeader(
          isMobile: isMobile,
          isDesktop: isDesktop,
          isLoading: _isLoading,
          includeTopBar: includeTopBar,
          maxWidth: _maxContentWidth,
          studentInitial: initial,
          upcomingCount: 0,
          unreadCount: _totalUnreadCount,
          onBack: () => Navigator.maybePop(context),
          onRefresh: () => _loadData(showLoading: true),
          onSelectSection: _handleDesktopNavSection,
          onOpenNotifications: _handleNotificationsTap,
          onOpenProfile: _openDefaultProfile,
        ),
        Expanded(
          child: FadeTransition(
            opacity: _entranceFade,
            child: RefreshIndicator(
              onRefresh: () => _loadData(showLoading: false),
              color: StudentArcticPalette.primaryBlue,
              child: Scrollbar(
                controller: _scrollController,
                child: SingleChildScrollView(
                  controller: _scrollController,
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  padding: EdgeInsets.fromLTRB(
                    isMobile ? 16 : 0,
                    isMobile ? 14 : 12,
                    isMobile ? 16 : 0,
                    isMobile ? 104 : 32,
                  ),
                  child: includeTopBar
                      ? Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              maxWidth: _maxContentWidth,
                            ),
                            child: overviewChild,
                          ),
                        )
                      : overviewChild,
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
    final initial = _resolvedStudentInitial();
    final filteredConvs = _filteredConversations;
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
        final useTwoColumn = isEmbedded
            ? width >= 660.0
            : width >= _twoColumnMinWidth;
        final showIntegratedDesktop = useTwoColumn && _activeTarget != null;

        if (isEmbedded && !isMobile) {
          return _buildShellBody(
            isMobile: false,
            isDesktop: isDesktop,
            useTwoColumn: useTwoColumn,
            showIntegratedDesktop: showIntegratedDesktop,
            includeTopBar: false,
            paneWidth: width,
            initial: initial,
            filteredConvs: filteredConvs,
          );
        }

        if (!isMobile) {
          return StudentWebShell(
            studentName: _resolvedStudentName(),
            studentInitial: initial,
            standardClass: widget.studentProfile?.studentClass ?? '11',
            division: widget.studentProfile?.division ?? 'A',
            activeDestination: StudentWebDestination.messages,
            upcomingCount: 0,
            unreadCount: _totalUnreadCount,
            onSelectDestination: _handleShellDestination,
            onOpenNotifications: _handleNotificationsTap,
            onLogout: _handleStandaloneWebLogout,
            child: LayoutBuilder(
              builder: (context, shellConstraints) => _buildShellBody(
                isMobile: false,
                isDesktop: isDesktop,
                useTwoColumn: shellConstraints.maxWidth >= 660.0,
                showIntegratedDesktop:
                    shellConstraints.maxWidth >= 660.0 && _activeTarget != null,
                includeTopBar: false,
                paneWidth: shellConstraints.maxWidth,
                initial: initial,
                filteredConvs: filteredConvs,
              ),
            ),
          );
        }

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light,
          child: Scaffold(
            backgroundColor: StudentArcticPalette.pageBackground,
            extendBody: !showIntegratedDesktop,
            bottomNavigationBar: StudentBottomNavigation(
              selected: StudentNavSection.messages,
              unreadCount: _totalUnreadCount,
              onSelect: _handleDesktopNavSection,
            ),
            body: StudentArcticBackground(
              child: _buildShellBody(
                isMobile: true,
                isDesktop: false,
                useTwoColumn: useTwoColumn,
                showIntegratedDesktop: false,
                includeTopBar: true,
                paneWidth: width,
                initial: initial,
                filteredConvs: filteredConvs,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildOverviewBody({
    required bool useTwoColumn,
    required bool isMobile,
    required List<ChatConversation> filteredConversations,
  }) {
    if (_isLoading) {
      return ConversationLoadingSkeleton(isTwoColumn: useTwoColumn);
    }

    if (_errorMessage != null) {
      return ConversationEmptyState.error(
        message: _errorMessage!,
        onRetry: () => _loadData(showLoading: true),
      );
    }

    final teachersPanel = AssignedTeachersPanel(
      teachers: _assignedTeachers,
      horizontalLayout: !useTwoColumn,
      selectedTeacherId: _activeTarget?.teacherId,
      onSelectTeacher: (teacher) =>
          _openChatWithTeacher(teacher, useTwoPanel: useTwoColumn),
    );

    final conversationsPanel = ConversationsPanel(
      conversations: filteredConversations,
      hasAnyConversations: _conversations.isNotEmpty,
      searchController: _searchController,
      onSearchChanged: (_) => setState(() {}),
      onClearSearch: _clearSearch,
      isMobile: !useTwoColumn,
      mobileSearchVisible: _mobileSearchVisible,
      onToggleMobileSearch: () {
        setState(() => _mobileSearchVisible = !_mobileSearchVisible);
      },
      selectedConversationId: _activeTarget?.conversationId,
      onSelectConversation: (conv) =>
          _openConversation(conv, useTwoPanel: useTwoColumn),
    );

    if (useTwoColumn) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 35, child: teachersPanel),
          const SizedBox(width: 20),
          Expanded(flex: 65, child: conversationsPanel),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        teachersPanel,
        const SizedBox(height: 18),
        conversationsPanel,
      ],
    );
  }

  Widget _buildIntegratedWorkspace({
    required double width,
    required bool isDesktop,
    required bool embeddedInShell,
    required List<ChatConversation> filteredConversations,
  }) {
    final target = _activeTarget;
    final sidebarWidth = embeddedInShell
        ? math.min(280.0, math.max(220.0, width * 0.28))
        : (isDesktop
            ? math.min(340.0, math.max(300.0, width * 0.25))
            : 280.0);
    final hPad = embeddedInShell ? 0.0 : (isDesktop ? 24.0 : 16.0);

    final rowContent = Padding(
      padding: EdgeInsets.fromLTRB(
        hPad,
        embeddedInShell ? 0 : 16,
        hPad,
        20,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ConversationSidebar(
            width: sidebarWidth,
            teachers: _assignedTeachers,
            conversations: filteredConversations,
            allConversationsEmpty: _conversations.isEmpty,
            searchController: _searchController,
            onSearchChanged: (_) => setState(() {}),
            onClearSearch: _clearSearch,
            selectedTeacherId: target?.teacherId,
            selectedConversationId: target?.conversationId,
            onBackToOverview: () => setState(() => _activeTarget = null),
            onRefresh: () => _loadData(showLoading: false),
            onSelectTeacher: (teacher) =>
                _openChatWithTeacher(teacher, useTwoPanel: true),
            onSelectConversation: (conv) =>
                _openConversation(conv, useTwoPanel: true),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: StudentArcticPalette.cardBackground,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: StudentArcticPalette.cardBorder),
                boxShadow: StudentArcticPalette.cardShadow,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(17.5),
                child: target == null
                    ? const ChatEmptyState.selectTeacher()
                    : AnimatedSwitcher(
                        duration: MediaQuery.disableAnimationsOf(context)
                            ? Duration.zero
                            : const Duration(milliseconds: 190),
                        child: StudentChatConversationPane(
                          key: ValueKey(
                            '${target.teacherId}_${target.conversationId ?? ""}',
                          ),
                          conversationId: target.conversationId,
                          teacherId: target.teacherId,
                          studentId: target.studentId,
                          teacherName: target.teacherName,
                          subtitle: target.subtitle,
                          isMobile: false,
                          showBackButton: true,
                          onBack: () => setState(() => _activeTarget = null),
                          initialStudentProfile: widget.studentProfile,
                          onMessagesUpdated: () =>
                              _loadData(showLoading: false),
                          enableRealtime: widget.enableRealtime,
                          currentUserIdOverride: widget.initialStudentId,
                          getOrCreateConversationOverride:
                              widget.getOrCreateConversationOverride,
                          loadMessagesOverride: widget.loadMessagesOverride,
                          sendMessageOverride: widget.sendMessageOverride,
                          hasAttemptedOverride: widget.hasAttemptedOverride,
                          onStartTestOverride: widget.onStartTestOverride,
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );

    if (embeddedInShell) {
      return rowContent;
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _maxContentWidth),
        child: rowContent,
      ),
    );
  }
}
