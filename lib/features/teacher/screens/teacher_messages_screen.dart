import 'package:flutter/material.dart';
import 'package:mcq_test_app/core/services/supabase_service.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/features/chat/screens/chat_screen.dart';
import 'package:mcq_test_app/features/teacher/theme/teacher_arctic_palette.dart';
import 'package:mcq_test_app/features/teacher/widgets/broadcast_message_modal.dart';
import 'package:mcq_test_app/features/teacher/widgets/teacher_arctic_components.dart';
import 'package:mcq_test_app/models/app_user.dart';
import 'package:mcq_test_app/models/chat_conversation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Teacher Messages & Class Chat screen in the Arctic Ice design system.
///
/// - Desktop (`>= 900px`): Two-panel workspace with searchable conversation list
///   on the left and live active [ChatScreen] on the right.
/// - Mobile (`< 900px`): Clean conversation list pushing [ChatScreen] on tap.
class TeacherMessagesScreen extends StatefulWidget {
  final bool skipInitialLoad;
  final List<ChatConversation>? initialConversations;
  final VoidCallback? onBack;

  const TeacherMessagesScreen({
    super.key,
    this.skipInitialLoad = false,
    this.initialConversations,
    this.onBack,
  });

  @override
  State<TeacherMessagesScreen> createState() => _TeacherMessagesScreenState();
}

class _TeacherMessagesScreenState extends State<TeacherMessagesScreen> {
  final SupabaseService _supabase = SupabaseService();
  final TextEditingController _searchCtrl = TextEditingController();

  List<ChatConversation> _conversations = [];
  bool _isLoading = true;
  String _searchQuery = '';
  ChatConversation? _selectedConversation;
  RealtimeChannel? _realtimeSubscription;

  @override
  void initState() {
    super.initState();
    if (widget.skipInitialLoad) {
      _conversations = widget.initialConversations ?? const [];
      _isLoading = false;
    } else {
      _loadConversations();
      _setupRealtime();
    }
  }

  @override
  void dispose() {
    _realtimeSubscription?.unsubscribe();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _setupRealtime() {
    _realtimeSubscription?.unsubscribe();
    _realtimeSubscription = _supabase.subscribeToUserConversations(
      onUpdate: () {
        if (mounted) _loadConversations(showLoading: false);
      },
    );
  }

  Future<void> _loadConversations({bool showLoading = true}) async {
    if (widget.skipInitialLoad) return;
    if (showLoading && mounted) setState(() => _isLoading = true);
    try {
      final list = await _supabase.getUserConversations();
      if (mounted) {
        setState(() {
          _conversations = list;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _openConversation(ChatConversation conv, {required bool isTwoPane}) {
    if (isTwoPane) {
      setState(() => _selectedConversation = conv);
      return;
    }

    final currentUserId = _supabase.currentUser?.id ?? '';
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatScreen(
          conversationId: conv.id,
          teacherId: currentUserId,
          studentId: conv.studentId,
          otherUserName: conv.otherUserName,
          otherUserRole: 'student',
          otherUserSubtitle: conv.displaySubtitle,
          otherUserEmail: conv.otherUserEmail,
        ),
      ),
    ).then((_) => _loadConversations(showLoading: false));
  }

  Future<void> _showNewMessageDialog({required bool isTwoPane}) async {
    final isWide = MediaQuery.sizeOf(context).width >= 700;
    final selectedStudent = isWide
        ? await showDialog<AppUser>(
            context: context,
            barrierColor: TeacherArcticPalette.primaryNavy.withValues(
              alpha: 0.45,
            ),
            builder: (_) => Dialog(
              backgroundColor: Colors.transparent,
              elevation: 0,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 520,
                  maxHeight: 620,
                ),
                child: _NewMessageModal(asDialog: true),
              ),
            ),
          )
        : await showModalBottomSheet<AppUser>(
            context: context,
            backgroundColor: Colors.transparent,
            isScrollControlled: true,
            builder: (_) => const _NewMessageModal(),
          );

    if (selectedStudent == null || !mounted) return;

    final teacherId = _supabase.currentUser?.id ?? '';
    try {
      final convId = await _supabase.getOrCreateConversation(
        teacherId: teacherId,
        studentId: selectedStudent.id,
      );
      if (!mounted) return;
      final conv = ChatConversation(
        id: convId,
        studentId: selectedStudent.id,
        teacherId: teacherId,
        otherUserId: selectedStudent.id,
        otherUserName: selectedStudent.name ?? selectedStudent.email,
        otherUserEmail: selectedStudent.email,
        otherUserRole: 'student',
        studentClass: selectedStudent.studentClass,
        studentDivision: selectedStudent.division,
        studentInstitution: selectedStudent.institution,
      );
      _openConversation(conv, isTwoPane: isTwoPane);
      _loadConversations(showLoading: false);
    } catch (e) {
      if (mounted) {
        showTeacherToast(context, 'Failed to open chat: $e', isError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isWide =
        MediaQuery.sizeOf(context).width >= TeacherArcticPalette.mobileMaxWidth;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isTwoPane = constraints.maxWidth >= 900;

        return TeacherPageScaffold(
          title: 'Student Messages',
          subtitle: 'Direct conversations and class announcements',
          headerIcon: AppIcons.chat,
          onBack: widget.onBack,
          onRefresh: widget.skipInitialLoad ? null : _loadConversations,
          actions: [
            OutlinedButton.icon(
              onPressed: () => BroadcastMessageModal.show(context),
              style: OutlinedButton.styleFrom(
                foregroundColor: isWide
                    ? TeacherArcticPalette.primaryTeal
                    : Colors.white,
                side: BorderSide(
                  color: isWide
                      ? TeacherArcticPalette.cardBorder
                      : Colors.white.withValues(alpha: 0.4),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
              ),
              icon: const Icon(AppIcons.campaign, size: 16),
              label: const Text(
                'Broadcast',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
              ),
            ),
            const SizedBox(width: 8),
            if (isWide)
              ElevatedButton.icon(
                onPressed: () => _showNewMessageDialog(isTwoPane: isTwoPane),
                style: ElevatedButton.styleFrom(
                  backgroundColor: TeacherArcticPalette.primaryTeal,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                ),
                icon: const Icon(AppIcons.add, size: 17),
                label: const Text(
                  'New Message',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                ),
              ),
          ],
          floatingActionButton: isWide
              ? null
              : FloatingActionButton.extended(
                  onPressed: () => _showNewMessageDialog(isTwoPane: false),
                  backgroundColor: TeacherArcticPalette.primaryTeal,
                  foregroundColor: Colors.white,
                  icon: const Icon(AppIcons.add),
                  label: const Text(
                    'New Chat',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
          body: _isLoading
              ? const Center(
                  child: CircularProgressIndicator(
                    color: TeacherArcticPalette.primaryTeal,
                  ),
                )
              : isTwoPane
              ? _buildTwoPaneWorkspace()
              : _buildMobileList(),
        );
      },
    );
  }

  List<ChatConversation> get _filteredConversations {
    if (_searchQuery.isEmpty) return _conversations;
    final q = _searchQuery.toLowerCase();
    return _conversations
        .where(
          (c) =>
              c.otherUserName.toLowerCase().contains(q) ||
              c.displaySubtitle.toLowerCase().contains(q) ||
              c.cleanLastMessageText.toLowerCase().contains(q),
        )
        .toList();
  }

  Widget _buildTwoPaneWorkspace() {
    final filtered = _filteredConversations;
    final currentUserId = widget.skipInitialLoad
        ? ''
        : (_supabase.currentUser?.id ?? '');

    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Left conversation list pane
          Container(
            width: 340,
            decoration: BoxDecoration(
              color: TeacherArcticPalette.cardBackground,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: TeacherArcticPalette.cardBorder),
              boxShadow: TeacherArcticPalette.cardShadow,
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (v) => setState(() => _searchQuery = v.trim()),
                    decoration: TeacherArcticPalette.inputDecoration(
                      hintText: 'Search students...',
                      prefixIcon: AppIcons.search,
                    ),
                  ),
                ),
                const Divider(
                  height: 1,
                  color: TeacherArcticPalette.rowDivider,
                ),
                Expanded(
                  child: filtered.isEmpty
                      ? const TeacherEmptyStatePanel(
                          icon: AppIcons.chatOutline,
                          title: 'No conversations',
                          message: 'Start a chat or broadcast to your class.',
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(8),
                          itemCount: filtered.length,
                          separatorBuilder: (context, index) =>
                              const SizedBox(height: 6),
                          itemBuilder: (context, i) => _buildConversationCard(
                            filtered[i],
                            isTwoPane: true,
                            isSelected:
                                _selectedConversation?.id == filtered[i].id,
                          ),
                        ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          // Right active chat pane
          Expanded(
            child: Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: TeacherArcticPalette.cardBackground,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: TeacherArcticPalette.cardBorder),
                boxShadow: TeacherArcticPalette.cardShadow,
              ),
              child: _selectedConversation == null
                  ? TeacherEmptyStatePanel(
                      icon: AppIcons.chatOutline,
                      title: 'Select a Conversation',
                      message:
                          'Choose a student from the left to view history, share tests, or send messages.',
                      actionLabel: 'Broadcast Announcement',
                      onAction: () => BroadcastMessageModal.show(context),
                    )
                  : ChatScreen(
                      key: ValueKey(_selectedConversation!.id),
                      conversationId: _selectedConversation!.id,
                      teacherId: currentUserId,
                      studentId: _selectedConversation!.studentId,
                      otherUserName: _selectedConversation!.otherUserName,
                      otherUserRole: 'student',
                      otherUserSubtitle: _selectedConversation!.displaySubtitle,
                      otherUserEmail: _selectedConversation!.otherUserEmail,
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileList() {
    final filtered = _filteredConversations;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
          child: TextField(
            controller: _searchCtrl,
            onChanged: (v) => setState(() => _searchQuery = v.trim()),
            decoration: TeacherArcticPalette.inputDecoration(
              hintText: 'Search student conversations...',
              prefixIcon: AppIcons.search,
            ),
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(16),
                  child: TeacherEmptyStatePanel(
                    icon: AppIcons.chatOutline,
                    title: 'No student messages yet',
                    message:
                        'Tap New Chat to message a student or Broadcast to announce to a class.',
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadConversations,
                  color: TeacherArcticPalette.primaryTeal,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                    itemCount: filtered.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 10),
                    itemBuilder: (context, i) => _buildConversationCard(
                      filtered[i],
                      isTwoPane: false,
                    ),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildConversationCard(
    ChatConversation conv, {
    required bool isTwoPane,
    bool isSelected = false,
  }) {
    final hasUnread = conv.hasUnread;

    return Material(
      color: isSelected
          ? TeacherArcticPalette.selectedBg
          : TeacherArcticPalette.cardBackground,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: () => _openConversation(conv, isTwoPane: isTwoPane),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected
                  ? TeacherArcticPalette.primaryTeal
                  : TeacherArcticPalette.cardBorder,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 21,
                backgroundColor: hasUnread
                    ? TeacherArcticPalette.primaryTeal
                    : TeacherArcticPalette.lightCyan,
                child: Text(
                  conv.initials,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                    color: hasUnread
                        ? Colors.white
                        : TeacherArcticPalette.primaryNavy,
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
                            conv.otherUserName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: TeacherArcticPalette.primaryText,
                            ),
                          ),
                        ),
                        if (conv.lastMessageAt != null)
                          Text(
                            conv.formattedLastMessageTime,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: TeacherArcticPalette.secondaryText,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      conv.displaySubtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: TeacherArcticPalette.primaryTeal,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            conv.cleanLastMessageText.isNotEmpty
                                ? conv.cleanLastMessageText
                                : 'Tap to message student',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: hasUnread
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: hasUnread
                                  ? TeacherArcticPalette.primaryText
                                  : TeacherArcticPalette.secondaryText,
                            ),
                          ),
                        ),
                        if (hasUnread) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: TeacherArcticPalette.primaryTeal,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${conv.unreadCount}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NewMessageModal extends StatefulWidget {
  final bool asDialog;
  const _NewMessageModal({this.asDialog = false});

  @override
  State<_NewMessageModal> createState() => _NewMessageModalState();
}

class _NewMessageModalState extends State<_NewMessageModal> {
  final _supabase = SupabaseService();
  List<AppUser> _students = [];
  bool _isLoading = true;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _loadStudents();
  }

  Future<void> _loadStudents() async {
    try {
      final list = await _supabase.getAuthorizedStudentsForCurrentTeacher();
      if (mounted) {
        setState(() {
          _students = list;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _students.where((s) {
      final q = _query.toLowerCase();
      return (s.name ?? '').toLowerCase().contains(q) ||
          s.email.toLowerCase().contains(q);
    }).toList();

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.8,
      ),
      decoration: BoxDecoration(
        color: TeacherArcticPalette.cardBackground,
        borderRadius: widget.asDialog
            ? BorderRadius.circular(20)
            : const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border.all(color: TeacherArcticPalette.cardBorder),
        boxShadow: TeacherArcticPalette.dialogShadow,
      ),
      child: Column(
        children: [
          if (!widget.asDialog)
            Container(
              width: 38,
              height: 4,
              margin: const EdgeInsets.only(top: 10, bottom: 8),
              decoration: BoxDecoration(
                color: TeacherArcticPalette.cardBorder,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          Padding(
            padding: EdgeInsets.fromLTRB(18, widget.asDialog ? 16 : 6, 12, 8),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'New Student Message',
                    style: TextStyle(
                      fontSize: 17.5,
                      fontWeight: FontWeight.w800,
                      color: TeacherArcticPalette.primaryText,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.close_rounded,
                    color: TeacherArcticPalette.secondaryText,
                  ),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              onChanged: (v) => setState(() => _query = v.trim()),
              decoration: TeacherArcticPalette.inputDecoration(
                hintText: 'Search student by name or email...',
                prefixIcon: AppIcons.search,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: TeacherArcticPalette.primaryTeal,
                    ),
                  )
                : filtered.isEmpty
                ? const TeacherEmptyStatePanel(
                    icon: AppIcons.groups,
                    title: 'No students found',
                    message: 'No authorized students match your search.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                    itemCount: filtered.length,
                    separatorBuilder: (context, index) => const Divider(
                      height: 1,
                      color: TeacherArcticPalette.rowDivider,
                    ),
                    itemBuilder: (context, i) {
                      final s = filtered[i];
                      final name = (s.name != null && s.name!.trim().isNotEmpty)
                          ? s.name!.trim()
                          : s.email;
                      return ListTile(
                        onTap: () => Navigator.pop(context, s),
                        leading: CircleAvatar(
                          backgroundColor: TeacherArcticPalette.lightCyan,
                          child: Text(
                            name[0].toUpperCase(),
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: TeacherArcticPalette.primaryNavy,
                            ),
                          ),
                        ),
                        title: Text(
                          name,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: TeacherArcticPalette.primaryText,
                          ),
                        ),
                        subtitle: Text(
                          'Std ${s.studentClass ?? "11"}-${s.division ?? "A"} • ${s.email}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: TeacherArcticPalette.secondaryText,
                          ),
                        ),
                        trailing: const Icon(
                          Icons.chevron_right_rounded,
                          color: TeacherArcticPalette.secondaryText,
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
