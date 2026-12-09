import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:mcq_test_app/core/constants/app_colors.dart';
import 'package:mcq_test_app/features/student/widgets/student_dashboard_components.dart';
import 'package:mcq_test_app/features/teacher/theme/teacher_arctic_palette.dart';
import 'package:mcq_test_app/core/navigation/app_router.dart';
import 'package:mcq_test_app/core/services/supabase_service.dart';
import 'package:mcq_test_app/features/auth/screens/login_screen.dart';
import 'package:mcq_test_app/features/chat/widgets/chat_test_card.dart';
import 'package:mcq_test_app/features/student/navigation/student_web_navigation.dart';
import 'package:mcq_test_app/features/student/screens/student_profile_screen.dart';
import 'package:mcq_test_app/features/student/widgets/student_chat_components.dart';
import 'package:mcq_test_app/features/student/widgets/student_chat_conversation_pane.dart';
import 'package:mcq_test_app/features/student/widgets/student_web_shell.dart';
import 'package:mcq_test_app/models/app_user.dart';
import 'package:mcq_test_app/models/assigned_teacher.dart';
import 'package:mcq_test_app/models/chat_conversation.dart';
import 'package:mcq_test_app/models/chat_message.dart';
import 'package:mcq_test_app/models/chat_test_card.dart';
import 'package:mcq_test_app/models/test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mcq_test_app/core/theme/app_text_styles.dart';
import 'package:mcq_test_app/core/widgets/app_empty_state.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';

class ChatScreen extends StatefulWidget {
  final String? conversationId;
  final String teacherId;
  final String studentId;
  final String otherUserName;
  final String otherUserRole; // 'teacher' or 'student'
  final String? otherUserSubtitle;
  final String? otherUserEmail;
  final String? studentName;
  final String? studentInitial;
  final AppUser? studentProfile;
  final bool enableRealtime;
  final VoidCallback? onOpenTests;
  final VoidCallback? onOpenMaterials;
  final VoidCallback? onOpenNotifications;
  final VoidCallback? onOpenProfile;
  final bool embeddedInShell;
  final VoidCallback? onBackInShell;

  @visibleForTesting
  final String? currentUserIdOverride;

  @visibleForTesting
  final Future<String> Function(String teacherId, String studentId)?
  getOrCreateConversationOverride;

  @visibleForTesting
  final Future<List<ChatMessage>> Function(String conversationId)?
  loadMessagesOverride;

  @visibleForTesting
  final Future<ChatMessage> Function(String conversationId, String text)?
  sendMessageOverride;

  @visibleForTesting
  final Future<bool> Function(String testId)? hasAttemptedOverride;

  @visibleForTesting
  final Future<void> Function(ChatTestCardData data)? onStartTestOverride;

  @visibleForTesting
  final Future<List<AssignedTeacher>> Function()? loadTeachersOverride;

  @visibleForTesting
  final Future<List<ChatConversation>> Function()? loadConversationsOverride;

  const ChatScreen({
    super.key,
    this.conversationId,
    required this.teacherId,
    required this.studentId,
    required this.otherUserName,
    required this.otherUserRole,
    this.otherUserSubtitle,
    this.otherUserEmail,
    this.studentName,
    this.studentInitial,
    this.studentProfile,
    this.enableRealtime = true,
    this.onOpenTests,
    this.onOpenMaterials,
    this.onOpenNotifications,
    this.onOpenProfile,
    this.embeddedInShell = false,
    this.onBackInShell,
    this.currentUserIdOverride,
    this.getOrCreateConversationOverride,
    this.loadMessagesOverride,
    this.sendMessageOverride,
    this.hasAttemptedOverride,
    this.onStartTestOverride,
    this.loadTeachersOverride,
    this.loadConversationsOverride,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final SupabaseService _supabase = SupabaseService();
  final TextEditingController _textController = TextEditingController();
  final TextEditingController _sidebarSearchController =
      TextEditingController();
  final ScrollController _scrollController = ScrollController();

  String? _conversationId;
  List<ChatMessage> _messages = [];
  bool _isLoading = true;
  String? _errorMessage;
  bool _isSending = false;

  RealtimeChannel? _realtimeChannel;
  String? _currentUserId;
  AppUser? _studentProfile;

  // Student integrated desktop sidebar state (only used when !isTeacher)
  late String _activeTeacherId;
  String? _activeConversationId;
  late String _activeTeacherName;
  late String _activeTeacherSubtitle;
  List<AssignedTeacher> _sidebarTeachers = [];
  List<ChatConversation> _sidebarConversations = [];
  bool _sidebarClearSelection = false;
  RealtimeChannel? _sidebarRealtime;

  bool get _isTeacher =>
      widget.otherUserRole != 'teacher' &&
      ((_currentUserId != null && _currentUserId == widget.teacherId) ||
          widget.otherUserRole == 'student');

  bool get _hasStudentTestOverrides =>
      widget.currentUserIdOverride != null ||
      widget.loadMessagesOverride != null ||
      widget.getOrCreateConversationOverride != null ||
      widget.sendMessageOverride != null ||
      widget.loadTeachersOverride != null ||
      widget.loadConversationsOverride != null;

  @override
  void initState() {
    super.initState();
    if (widget.currentUserIdOverride != null) {
      _currentUserId = widget.currentUserIdOverride;
    } else {
      try {
        _currentUserId = _supabase.currentUser?.id;
      } catch (_) {
        _currentUserId = widget.studentId.isNotEmpty ? widget.studentId : null;
      }
    }

    _activeTeacherId = widget.teacherId;
    _activeConversationId = widget.conversationId;
    _activeTeacherName = widget.otherUserName;
    _activeTeacherSubtitle = widget.otherUserSubtitle ?? 'Assigned Faculty';

    if (_isTeacher) {
      _conversationId = widget.conversationId;
      _initChat();
    } else {
      _loadSidebarData();
      _setupSidebarRealtime();
    }
  }

  @override
  void didUpdateWidget(covariant ChatScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isTeacher &&
        (oldWidget.teacherId != widget.teacherId ||
            oldWidget.conversationId != widget.conversationId ||
            oldWidget.otherUserName != widget.otherUserName)) {
      _sidebarClearSelection = false;
      _activeTeacherId = widget.teacherId;
      _activeConversationId = widget.conversationId;
      _activeTeacherName = widget.otherUserName;
      _activeTeacherSubtitle = widget.otherUserSubtitle ?? 'Assigned Faculty';
    }
  }

  @override
  void dispose() {
    _realtimeChannel?.unsubscribe();
    _sidebarRealtime?.unsubscribe();
    _textController.dispose();
    _sidebarSearchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _initChat() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // 1. Resolve or create conversation ID
      if (_conversationId == null || _conversationId!.isEmpty) {
        _conversationId = await _supabase.getOrCreateConversation(
          teacherId: widget.teacherId,
          studentId: widget.studentId,
        );
      }

      // 2. Fetch history
      final msgs = await _supabase.getConversationMessages(_conversationId!);

      // 3. Load student profile if viewing as student for eligibility checking
      if (!_isTeacher && _currentUserId != null) {
        try {
          _studentProfile = await _supabase.getUserProfile(_currentUserId!);
        } catch (_) {}
      }

      if (mounted) {
        setState(() {
          _messages = msgs;
          _isLoading = false;
        });

        // 3. Mark incoming as read
        _markRead();

        // 4. Scroll to bottom
        _scrollToBottom(animated: false);

        // 5. Setup realtime subscription
        _setupRealtime();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  void _setupRealtime() {
    if (_conversationId == null || _conversationId!.isEmpty) return;

    _realtimeChannel?.unsubscribe();
    _realtimeChannel = _supabase.subscribeToConversationMessages(
      conversationId: _conversationId!,
      onInsert: (newMsg) {
        if (!mounted) return;
        setState(() {
          // Deduplicate if already present or matches optimistic message
          final existingIdx = _messages.indexWhere(
            (m) =>
                m.id == newMsg.id ||
                (m.isSending &&
                    m.senderId == newMsg.senderId &&
                    m.messageText == newMsg.messageText),
          );

          if (existingIdx != -1) {
            _messages[existingIdx] = newMsg;
          } else {
            _messages.add(newMsg);
          }
        });

        if (newMsg.senderId != _currentUserId) {
          _markRead();
        }
        _scrollToBottom(animated: true);
      },
      onUpdate: (updatedMsg) {
        if (!mounted) return;
        setState(() {
          final idx = _messages.indexWhere((m) => m.id == updatedMsg.id);
          if (idx != -1) {
            _messages[idx] = updatedMsg;
          }
        });
      },
    );
  }

  void _markRead() {
    if (_conversationId != null && _conversationId!.isNotEmpty) {
      _supabase.markMessagesAsRead(_conversationId!);
    }
  }

  void _scrollToBottom({bool animated = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      if (animated) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent + 80,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      } else {
        _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
      }
    });
  }

  Future<void> _sendMessage([String? retryText]) async {
    final text = retryText ?? _textController.text.trim();
    if (text.isEmpty) return;

    if (retryText == null) {
      _textController.clear();
    }

    if (_conversationId == null || _conversationId!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Initializing conversation, please wait...'),
        ),
      );
      return;
    }

    final localId = 'temp_${DateTime.now().millisecondsSinceEpoch}';
    final tempMsg = ChatMessage(
      id: localId,
      conversationId: _conversationId!,
      senderId: _currentUserId ?? '',
      messageText: text,
      createdAt: DateTime.now(),
      isSending: true,
    );

    setState(() {
      _messages.add(tempMsg);
      _isSending = true;
    });
    _scrollToBottom(animated: true);

    try {
      final sent = await _supabase.sendMessage(
        conversationId: _conversationId!,
        messageText: text,
      );

      if (mounted) {
        setState(() {
          final idx = _messages.indexWhere((m) => m.id == localId);
          if (idx != -1) {
            _messages[idx] = sent;
          }
          _isSending = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          final idx = _messages.indexWhere((m) => m.id == localId);
          if (idx != -1) {
            _messages[idx] = tempMsg.copyWith(
              isSending: false,
              sendError: true,
            );
          }
          _isSending = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to send: $e'),
            backgroundColor: AppColors.error,
            action: SnackBarAction(
              label: 'Retry',
              textColor: Colors.white,
              onPressed: () => _sendMessage(text),
            ),
          ),
        );
      }
    }
  }

  Future<void> _confirmClearChat() async {
    if (_conversationId == null || _conversationId!.isEmpty) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'Clear Chat?',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        content: const Text(
          'This will clear all messages and shared test cards in this conversation.',
          style: TextStyle(fontSize: 13.5, color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Clear All'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    try {
      await _supabase.clearTeacherConversation(_conversationId!);
      if (mounted) {
        setState(() => _messages.clear());
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Chat messages and tests cleared'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to clear chat: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  String get _initials {
    final parts = widget.otherUserName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return widget.otherUserRole == 'teacher' ? 'T' : 'S';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  void _setupSidebarRealtime() {
    if (!widget.enableRealtime || _hasStudentTestOverrides) return;
    try {
      _sidebarRealtime?.unsubscribe();
      _sidebarRealtime = _supabase.subscribeToUserConversations(
        onUpdate: () {
          if (mounted) _loadSidebarData();
        },
      );
    } catch (_) {}
  }

  Future<void> _loadSidebarData() async {
    try {
      final teachersFuture = widget.loadTeachersOverride != null
          ? widget.loadTeachersOverride!()
          : (_hasStudentTestOverrides
                ? Future.value(<AssignedTeacher>[])
                : _supabase.getAssignedTeachersForCurrentStudent());
      final convFuture = widget.loadConversationsOverride != null
          ? widget.loadConversationsOverride!()
          : (_hasStudentTestOverrides
                ? Future.value(<ChatConversation>[])
                : _supabase.getUserConversations());

      final results = await Future.wait([teachersFuture, convFuture]);
      if (!mounted) return;
      final teachers = results[0] as List<AssignedTeacher>;
      final convs = results[1] as List<ChatConversation>;

      setState(() {
        _sidebarTeachers = teachers;
        _sidebarConversations = convs;
      });
    } catch (_) {}
  }

  String _resolvedStudentName() {
    final providedName = widget.studentName?.trim() ?? '';
    if (providedName.isNotEmpty) return providedName;
    final profName = widget.studentProfile?.name?.trim() ?? '';
    if (profName.isNotEmpty) return profName;
    if (!_hasStudentTestOverrides) {
      try {
        final meta =
            _supabase.currentUser?.userMetadata?['name']?.toString().trim() ??
            '';
        if (meta.isNotEmpty) return meta;
        final email = _supabase.currentUser?.email?.trim() ?? '';
        if (email.contains('@')) return email.split('@').first;
      } catch (_) {}
    }
    return 'Student';
  }

  String _resolvedStudentInitial() {
    final provided = widget.studentInitial?.trim() ?? '';
    if (provided.isNotEmpty) return provided[0].toUpperCase();
    final providedName = widget.studentName?.trim() ?? '';
    if (providedName.isNotEmpty) return providedName[0].toUpperCase();
    final profName = widget.studentProfile?.name?.trim() ?? '';
    if (profName.isNotEmpty) return profName[0].toUpperCase();
    if (!_hasStudentTestOverrides) {
      try {
        final meta =
            _supabase.currentUser?.userMetadata?['name']?.toString().trim() ??
            '';
        if (meta.isNotEmpty) return meta[0].toUpperCase();
      } catch (_) {}
    }
    return 'S';
  }

  List<ChatConversation> get _filteredSidebarConversations {
    final q = _sidebarSearchController.text.trim().toLowerCase();
    if (q.isEmpty) return _sidebarConversations;
    return _sidebarConversations.where((c) {
      return c.otherUserName.toLowerCase().contains(q) ||
          c.displaySubtitle.toLowerCase().contains(q) ||
          c.cleanLastMessageText.toLowerCase().contains(q);
    }).toList();
  }

  void _selectSidebarTeacher(AssignedTeacher teacher) {
    String? convId;
    for (final c in _sidebarConversations) {
      if (c.teacherId == teacher.teacherId && c.id.isNotEmpty) {
        convId = c.id;
        break;
      }
    }
    setState(() {
      _sidebarClearSelection = false;
      _activeTeacherId = teacher.teacherId;
      _activeConversationId = convId;
      _activeTeacherName = teacher.name;
      _activeTeacherSubtitle = teacher.subjectsText;
    });
  }

  void _selectSidebarConversation(ChatConversation conv) {
    final matchingTeacher = _sidebarTeachers.where(
      (t) => t.teacherId == conv.teacherId,
    );
    setState(() {
      _sidebarClearSelection = false;
      _activeTeacherId = conv.teacherId;
      _activeConversationId = conv.id;
      _activeTeacherName = conv.otherUserName;
      _activeTeacherSubtitle = matchingTeacher.isNotEmpty
          ? matchingTeacher.first.subjectsText
          : conv.displaySubtitle;
    });
  }

  void _handleStudentNavSection(StudentNavSection section) {
    switch (section) {
      case StudentNavSection.home:
        Navigator.maybePop(context);
        break;
      case StudentNavSection.tests:
        Navigator.maybePop(context);
        widget.onOpenTests?.call();
        break;
      case StudentNavSection.materials:
        Navigator.maybePop(context);
        widget.onOpenMaterials?.call();
        break;
      case StudentNavSection.messages:
        Navigator.maybePop(context);
        break;
      case StudentNavSection.profile:
        widget.onOpenProfile?.call();
        break;
    }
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
        _handleStudentNavSection(StudentNavSection.home);
        break;
      case StudentWebDestination.tests:
        _handleStudentNavSection(StudentNavSection.tests);
        break;
      case StudentWebDestination.materials:
        _handleStudentNavSection(StudentNavSection.materials);
        break;
      case StudentWebDestination.messages:
        if (widget.onBackInShell != null) {
          widget.onBackInShell!.call();
        } else {
          _handleStudentNavSection(StudentNavSection.messages);
        }
        break;
      case StudentWebDestination.profile:
        if (widget.onOpenProfile != null) {
          widget.onOpenProfile!.call();
        } else {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => StudentProfileScreen(
                studentProfile: widget.studentProfile,
                name: _resolvedStudentName(),
                initial: _resolvedStudentInitial(),
                onOpenTests: widget.onOpenTests,
                onOpenMaterials: widget.onOpenMaterials,
                onOpenNotifications: widget.onOpenNotifications,
              ),
            ),
          );
        }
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

  Widget _buildIntegratedConversationArea({
    required double width,
    required bool isEmbedded,
  }) {
    final showSecondarySidebar = isEmbedded ? width >= 680.0 : width >= 840.0;
    final sidebarWidth = showSecondarySidebar
        ? (isEmbedded
              ? math.min(280.0, math.max(220.0, width * 0.28))
              : math.min(340.0, math.max(280.0, width * 0.25)))
        : 0.0;

    return Padding(
      padding: EdgeInsets.only(bottom: isEmbedded ? 20 : 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showSecondarySidebar) ...[
            ConversationSidebar(
              width: sidebarWidth,
              teachers: _sidebarTeachers,
              conversations: _filteredSidebarConversations,
              allConversationsEmpty: _sidebarConversations.isEmpty,
              searchController: _sidebarSearchController,
              onSearchChanged: (_) => setState(() {}),
              onClearSearch: () => setState(
                () => _sidebarSearchController.clear(),
              ),
              selectedTeacherId: _sidebarClearSelection ? null : _activeTeacherId,
              selectedConversationId: _sidebarClearSelection
                  ? null
                  : _activeConversationId,
              onBackToOverview:
                  widget.onBackInShell ?? () => Navigator.maybePop(context),
              onRefresh: _loadSidebarData,
              onSelectTeacher: _selectSidebarTeacher,
              onSelectConversation: _selectSidebarConversation,
            ),
            const SizedBox(width: 16),
          ],
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: StudentArcticPalette.cardBackground,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: StudentArcticPalette.cardBorder,
                ),
                boxShadow: StudentArcticPalette.cardShadow,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(17.5),
                child: _sidebarClearSelection && showSecondarySidebar
                    ? const ChatEmptyState.selectTeacher()
                    : StudentChatConversationPane(
                        key: ValueKey(
                          '${_activeTeacherId}_${_activeConversationId ?? ""}',
                        ),
                        conversationId: _activeConversationId,
                        teacherId: _activeTeacherId,
                        studentId: widget.studentId,
                        teacherName: _activeTeacherName,
                        subtitle: _activeTeacherSubtitle,
                        isMobile: false,
                        showBackButton: true,
                        onBack: widget.onBackInShell ??
                            (showSecondarySidebar
                                ? () =>
                                      setState(() => _sidebarClearSelection = true)
                                : () => Navigator.maybePop(context)),
                        initialStudentProfile: widget.studentProfile,
                        onMessagesUpdated: _loadSidebarData,
                        enableRealtime: widget.enableRealtime,
                        currentUserIdOverride: widget.currentUserIdOverride,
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
        ],
      ),
    );
  }

  Widget _buildStudentChatView() {
    final unreadTotal = _sidebarConversations.fold(
      0,
      (sum, c) => sum + c.unreadCount,
    );
    final isEmbedded =
        widget.embeddedInShell || StudentWebShellScope.maybeOf(context) != null;

    return LayoutBuilder(
      builder: (context, constraints) {
        final viewportWidth = MediaQuery.sizeOf(context).width;
        final width = constraints.maxWidth;
        final isMobile = isEmbedded ? viewportWidth < 600 : width < 600;

        if (isMobile) {
          return Scaffold(
            backgroundColor: StudentArcticPalette.pageBackground,
            resizeToAvoidBottomInset: true,
            body: StudentArcticBackground(
              child: StudentChatConversationPane(
                conversationId: _activeConversationId,
                teacherId: _activeTeacherId,
                studentId: widget.studentId,
                teacherName: _activeTeacherName,
                subtitle: _activeTeacherSubtitle,
                isMobile: true,
                showBackButton: true,
                onBack: () => Navigator.maybePop(context),
                initialStudentProfile: widget.studentProfile,
                enableRealtime: widget.enableRealtime,
                currentUserIdOverride: widget.currentUserIdOverride,
                getOrCreateConversationOverride:
                    widget.getOrCreateConversationOverride,
                loadMessagesOverride: widget.loadMessagesOverride,
                sendMessageOverride: widget.sendMessageOverride,
                hasAttemptedOverride: widget.hasAttemptedOverride,
                onStartTestOverride: widget.onStartTestOverride,
              ),
            ),
          );
        }

        if (isEmbedded) {
          return _buildIntegratedConversationArea(
            width: width,
            isEmbedded: true,
          );
        }

        return StudentWebShell(
          studentName: _resolvedStudentName(),
          studentInitial: _resolvedStudentInitial(),
          standardClass: widget.studentProfile?.studentClass ?? '11',
          division: widget.studentProfile?.division ?? 'A',
          activeDestination: StudentWebDestination.messages,
          upcomingCount: 0,
          unreadCount: unreadTotal,
          onSelectDestination: _handleShellDestination,
          onOpenNotifications: () {
            if (widget.onOpenNotifications != null) {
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
          onLogout: _handleStandaloneWebLogout,
          child: LayoutBuilder(
            builder: (context, shellConstraints) =>
                _buildIntegratedConversationArea(
                  width: shellConstraints.maxWidth,
                  isEmbedded: true,
                ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_isTeacher) {
      return _buildStudentChatView();
    }

    final isTeacherPartner = widget.otherUserRole == 'teacher';

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: StudentArcticBackground(
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(isTeacherPartner),
              Expanded(child: _buildBody()),
              _buildInputArea(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(bool isTeacherPartner) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: TeacherArcticPalette.cardBackground,
        border: Border(bottom: BorderSide(color: TeacherArcticPalette.cardBorder, width: 1)),
      ),
      child: ClipRRect(
        child: Row(
          children: [
            IconButton(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(AppIcons.backChevron, size: 20),
              color: TeacherArcticPalette.primaryText,
              splashRadius: 22,
            ),
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: isTeacherPartner
                      ? [TeacherArcticPalette.primaryNavy, TeacherArcticPalette.primaryTeal]
                      : [TeacherArcticPalette.primaryBlue, TeacherArcticPalette.primaryTeal],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: TeacherArcticPalette.primaryTeal.withValues(alpha: 0.25),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: Text(
                _initials,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 17,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          widget.otherUserName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                            color: TeacherArcticPalette.primaryText,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: isTeacherPartner
                              ? TeacherArcticPalette.primaryTeal.withValues(alpha: 0.12)
                              : TeacherArcticPalette.primaryBlue.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          isTeacherPartner ? 'Teacher' : 'Student',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: isTeacherPartner
                                ? TeacherArcticPalette.primaryTeal
                                : TeacherArcticPalette.primaryBlue,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 1),
                  Text(
                    widget.otherUserSubtitle ??
                        (isTeacherPartner
                            ? 'Assigned Faculty'
                            : 'Enrolled Student'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: TeacherArcticPalette.secondaryText,
                    ),
                  ),
                ],
              ),
            ),
            if (_isTeacher)
              IconButton(
                onPressed: _messages.isEmpty ? null : _confirmClearChat,
                icon: const Icon(AppIcons.deleteOutline, size: 21),
                color: TeacherArcticPalette.errorRed,
                splashRadius: 22,
                tooltip: 'Clear chat',
              ),
            IconButton(
              onPressed: _initChat,
              icon: const Icon(AppIcons.refresh, size: 21),
              color: TeacherArcticPalette.primaryTeal,
              splashRadius: 22,
              tooltip: 'Refresh chat',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: TeacherArcticPalette.primaryTeal),
            SizedBox(height: 14),
            Text(
              'Connecting to secure chat...',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: TeacherArcticPalette.secondaryText,
              ),
            ),
          ],
        ),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: AppEmptyState(
          icon: AppIcons.errorOutline,
          tone: TeacherArcticPalette.errorRed,
          title: 'Unable to load chat',
          message: _errorMessage!,
          action: FilledButton.icon(
            onPressed: _initChat,
            icon: const Icon(AppIcons.refresh, size: 18),
            label: const Text('Try Again'),
          ),
        ),
      );
    }

    if (_messages.isEmpty) {
      return Center(
        child: AppEmptyState(
          icon: AppIcons.chatOutline,
          title: 'Start a conversation',
          message: widget.otherUserRole == 'teacher'
              ? 'Ask questions or clear doubts directly with '
                    '${widget.otherUserName}. Only the two of you can see this.'
              : 'Send a message or reply directly to '
                    '${widget.otherUserName}. Only the two of you can see this.',
        ),
      );
    }

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
      itemCount: _messages.length,
      itemBuilder: (context, index) {
        final message = _messages[index];
        final isMine = message.isMine(_currentUserId ?? '');

        // Show date header if first or date changed from previous
        bool showDateDivider = false;
        if (index == 0) {
          showDateDivider = true;
        } else {
          final prevDate = _messages[index - 1].createdAt.toLocal();
          final currDate = message.createdAt.toLocal();
          if (prevDate.year != currDate.year ||
              prevDate.month != currDate.month ||
              prevDate.day != currDate.day) {
            showDateDivider = true;
          }
        }

        return Column(
          crossAxisAlignment: isMine
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            if (showDateDivider) _buildDateDivider(message.createdAt),
            _buildMessageBubble(message, isMine),
            const SizedBox(height: 8),
          ],
        );
      },
    );
  }

  Widget _buildDateDivider(DateTime date) {
    final local = date.toLocal();
    final now = DateTime.now();
    String label;
    if (local.year == now.year &&
        local.month == now.month &&
        local.day == now.day) {
      label = 'Today';
    } else if (now.difference(local).inDays == 1) {
      label = 'Yesterday';
    } else {
      label = '${local.day}/${local.month}/${local.year}';
    }

    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 14),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        decoration: BoxDecoration(
          color: TeacherArcticPalette.cardBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: TeacherArcticPalette.cardBorder),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: TeacherArcticPalette.secondaryText,
          ),
        ),
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessage msg, bool isMine) {
    final isTestCard = ChatTestCardData.isTestCard(msg.messageText);
    final cardData = isTestCard
        ? ChatTestCardData.tryParse(msg.messageText)
        : null;

    return Container(
      constraints: BoxConstraints(
        maxWidth:
            MediaQuery.of(context).size.width *
            (cardData != null ? 0.88 : 0.78),
      ),
      child: Column(
        crossAxisAlignment: isMine
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          if (cardData != null)
            ChatTestCard(
              data: cardData,
              isMine: isMine,
              isTeacher: _isTeacher,
              studentProfile: _studentProfile,
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
              decoration: BoxDecoration(
                gradient: isMine
                    ? const LinearGradient(
                        colors: [TeacherArcticPalette.primaryNavy, TeacherArcticPalette.primaryTeal],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      )
                    : LinearGradient(
                        colors: [
                          Colors.white.withValues(alpha: 0.92),
                          Colors.white.withValues(alpha: 0.82),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(18),
                  topRight: const Radius.circular(18),
                  bottomLeft: Radius.circular(isMine ? 18 : 4),
                  bottomRight: Radius.circular(isMine ? 4 : 18),
                ),
                boxShadow: [
                  BoxShadow(
                    color: isMine
                        ? TeacherArcticPalette.primaryTeal.withValues(alpha: 0.20)
                        : Colors.black.withValues(alpha: 0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
                border: Border.all(
                  color: isMine
                      ? Colors.transparent
                      : Colors.white.withValues(alpha: 0.8),
                  width: 1,
                ),
              ),
              child: Text(
                msg.messageText,
                style: TextStyle(
                  fontSize: 14.5,
                  height: 1.35,
                  color: isMine ? Colors.white : TeacherArcticPalette.primaryText,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          const SizedBox(height: 3),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  msg.formattedTime,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w500,
                    color: TeacherArcticPalette.secondaryText,
                  ),
                ),
                if (isMine) ...[
                  const SizedBox(width: 4),
                  if (msg.isSending)
                    const SizedBox(
                      width: 11,
                      height: 11,
                      child: CircularProgressIndicator(
                        strokeWidth: 1.5,
                        color: TeacherArcticPalette.secondaryText,
                      ),
                    )
                  else if (msg.sendError)
                    GestureDetector(
                      onTap: () => _sendMessage(msg.messageText),
                      child: const Row(
                        children: [
                          Icon(
                            AppIcons.errorOutline,
                            size: 12,
                            color: TeacherArcticPalette.errorRed,
                          ),
                          SizedBox(width: 2),
                          Text(
                            'Retry',
                            style: TextStyle(
                              fontSize: 10,
                              color: TeacherArcticPalette.errorRed,
                            ),
                          ),
                        ],
                      ),
                    )
                  else if (msg.isRead)
                    const Icon(
                      AppIcons.doneAll,
                      size: 14,
                      color: TeacherArcticPalette.primaryTeal,
                    )
                  else
                    const Icon(
                      AppIcons.done,
                      size: 13,
                      color: TeacherArcticPalette.secondaryText,
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showShareTestModal() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => _ShareTestModal(
        teacherId: _currentUserId ?? widget.teacherId,
        studentName: widget.otherUserName,
        onSelectTest: (test) {
          Navigator.pop(ctx);
          final cardData = ChatTestCardData.fromTest(test);
          _sendMessage(cardData.toMessageText());
        },
      ),
    );
  }

  Widget _buildInputArea() {
    return Container(
      padding: EdgeInsets.fromLTRB(
        14,
        8,
        14,
        MediaQuery.of(context).viewInsets.bottom > 0 ? 8 : 14,
      ),
      decoration: BoxDecoration(
        color: TeacherArcticPalette.cardBackground,
        border: Border(top: BorderSide(color: TeacherArcticPalette.cardBorder, width: 1)),
      ),
      child: ClipRRect(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (_isTeacher) ...[
              Tooltip(
                message: 'Share Test Card',
                child: Container(
                  margin: const EdgeInsets.only(right: 8, bottom: 2),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: _showShareTestModal,
                      borderRadius: BorderRadius.circular(22),
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: TeacherArcticPalette.cardBackground,
                          border: Border.all(
                            color: TeacherArcticPalette.primaryTeal.withValues(alpha: 0.3),
                            width: 1.2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: TeacherArcticPalette.primaryTeal.withValues(alpha: 0.12),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: const Icon(
                          AppIcons.quiz,
                          color: TeacherArcticPalette.primaryTeal,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
            Expanded(
              child: Container(
                constraints: const BoxConstraints(maxHeight: 120),
                decoration: BoxDecoration(
                  color: TeacherArcticPalette.cardBackground,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: TeacherArcticPalette.cardBorder.withValues(alpha: 0.7),
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.02),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: TextField(
                  controller: _textController,
                  minLines: 1,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                  style: const TextStyle(
                    fontSize: 14.5,
                    color: TeacherArcticPalette.primaryText,
                  ),
                  decoration: const InputDecoration(
                    hintText: 'Type your message...',
                    hintStyle: TextStyle(
                      fontSize: 14,
                      color: TeacherArcticPalette.secondaryText,
                    ),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    border: InputBorder.none,
                    isDense: true,
                  ),
                  onSubmitted: (_) => _sendMessage(),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [TeacherArcticPalette.primaryNavy, TeacherArcticPalette.primaryTeal],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: TeacherArcticPalette.primaryTeal.withValues(alpha: 0.35),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: _isSending ? null : () => _sendMessage(),
                  borderRadius: BorderRadius.circular(22),
                  child: Center(
                    child: _isSending
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(
                            AppIcons.send,
                            color: Colors.white,
                            size: 20,
                          ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShareTestModal extends StatefulWidget {
  final String teacherId;
  final String studentName;
  final void Function(Test test) onSelectTest;

  const _ShareTestModal({
    required this.teacherId,
    required this.studentName,
    required this.onSelectTest,
  });

  @override
  State<_ShareTestModal> createState() => _ShareTestModalState();
}

class _ShareTestModalState extends State<_ShareTestModal> {
  final SupabaseService _supabase = SupabaseService();
  List<Test> _tests = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadTests();
  }

  Future<void> _loadTests() async {
    setState(() => _isLoading = true);
    try {
      final allTests = await _supabase.getTeacherTests(widget.teacherId);
      final published = allTests
          .where((t) => t.status == TestStatus.published)
          .toList();
      if (mounted) {
        setState(() {
          _tests = published;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.75,
      ),
      margin: EdgeInsets.only(bottom: bottomInset),
      decoration: BoxDecoration(
        color: TeacherArcticPalette.cardBackground,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 24,
            offset: const Offset(0, -4),
          ),
        ],
        border: Border.all(color: TeacherArcticPalette.cardBackground, width: 1.5),
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Grab handle
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 10, bottom: 8),
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            // Title bar
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 16, 12),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [TeacherArcticPalette.primaryNavy, TeacherArcticPalette.primaryTeal],
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      AppIcons.quiz,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Share Test Card',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: TeacherArcticPalette.primaryText,
                          ),
                        ),
                        Text(
                          'Send an interactive test card to ${widget.studentName}',
                          style: AppTextStyles.supportingMid,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      AppIcons.close,
                      color: TeacherArcticPalette.secondaryText,
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),

            const Divider(height: 1),

            // Tests list
            Flexible(
              child: _isLoading
                  ? const Padding(
                      padding: EdgeInsets.all(40),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  : _errorMessage != null
                  ? Padding(
                      padding: const EdgeInsets.all(24),
                      child: Center(
                        child: Text(
                          'Error: $_errorMessage',
                          style: const TextStyle(color: TeacherArcticPalette.errorRed),
                        ),
                      ),
                    )
                  : _tests.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(36),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            AppIcons.quizOutline,
                            size: 52,
                            color: TeacherArcticPalette.secondaryText.withValues(alpha: 0.4),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'No published tests found',
                            style: AppTextStyles.cardTitle,
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Create and publish a test first from your dashboard.',
                            textAlign: TextAlign.center,
                            style: AppTextStyles.supporting,
                          ),
                        ],
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                      shrinkWrap: true,
                      itemCount: _tests.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (ctx, index) {
                        final test = _tests[index];
                        final divStr =
                            (test.division != null &&
                                test.division!.isNotEmpty &&
                                test.division!.toUpperCase() != 'ALL')
                            ? '-${test.division}'
                            : '';
                        return Container(
                          decoration: BoxDecoration(
                            color: TeacherArcticPalette.cardBackground,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: TeacherArcticPalette.primaryTeal.withValues(alpha: 0.18),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.03),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 6,
                            ),
                            leading: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: TeacherArcticPalette.primaryTeal.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                AppIcons.assignmentOutline,
                                color: TeacherArcticPalette.primaryTeal,
                                size: 22,
                              ),
                            ),
                            title: Text(
                              test.subject,
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 15,
                                color: TeacherArcticPalette.primaryText,
                              ),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 2),
                                Text(
                                  test.topic,
                                  style: AppTextStyles.supportingMid,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 1.5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: TeacherArcticPalette.primaryTeal.withValues(
                                          alpha: 0.1,
                                        ),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        'Std ${test.studentClass}$divStr',
                                        style: const TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700,
                                          color: TeacherArcticPalette.primaryNavy,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      '⏱️ ${test.duration}m',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: TeacherArcticPalette.secondaryText,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    if (test.testCode != null) ...[
                                      const SizedBox(width: 6),
                                      Text(
                                        '• ${test.testCode}',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: TeacherArcticPalette.secondaryText,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                            trailing: ElevatedButton.icon(
                              onPressed: () => widget.onSelectTest(test),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: TeacherArcticPalette.primaryTeal,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              icon: const Icon(AppIcons.send, size: 14),
                              label: const Text(
                                'Send',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}