import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mcq_test_app/core/services/supabase_service.dart';
import 'package:mcq_test_app/features/student/widgets/student_chat_components.dart';
import 'package:mcq_test_app/features/student/widgets/student_dashboard_components.dart';
import 'package:mcq_test_app/models/app_user.dart';
import 'package:mcq_test_app/models/chat_message.dart';
import 'package:mcq_test_app/models/chat_test_card.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Shared Arctic Ice Student Individual Chat conversation view used both inside
/// the standalone mobile `ChatScreen` and inside the desktop right-hand panel.
class StudentChatConversationPane extends StatefulWidget {
  const StudentChatConversationPane({
    super.key,
    this.conversationId,
    required this.teacherId,
    required this.studentId,
    required this.teacherName,
    required this.subtitle,
    this.isMobile = false,
    this.showBackButton = true,
    this.onBack,
    this.initialStudentProfile,
    this.onMessagesUpdated,
    this.enableRealtime = true,
    this.currentUserIdOverride,
    this.getOrCreateConversationOverride,
    this.loadMessagesOverride,
    this.sendMessageOverride,
    this.hasAttemptedOverride,
    this.onStartTestOverride,
  });

  final String? conversationId;
  final String teacherId;
  final String studentId;
  final String teacherName;
  final String subtitle;
  final bool isMobile;
  final bool showBackButton;
  final VoidCallback? onBack;
  final AppUser? initialStudentProfile;
  final VoidCallback? onMessagesUpdated;
  final bool enableRealtime;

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

  @override
  State<StudentChatConversationPane> createState() =>
      _StudentChatConversationPaneState();
}

class _StudentChatConversationPaneState
    extends State<StudentChatConversationPane> {
  final SupabaseService _supabase = SupabaseService();
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  String? _conversationId;
  List<ChatMessage> _messages = [];
  bool _isLoading = true;
  String? _errorMessage;
  bool _isSending = false;

  RealtimeChannel? _realtimeChannel;
  String? _currentUserId;
  AppUser? _studentProfile;
  int _loadGeneration = 0;

  @override
  void initState() {
    super.initState();
    _studentProfile = widget.initialStudentProfile;
    _resolveCurrentUserId();
    _conversationId = widget.conversationId;
    _initChat();
  }

  void _resolveCurrentUserId() {
    if (widget.currentUserIdOverride != null) {
      _currentUserId = widget.currentUserIdOverride;
      return;
    }
    try {
      _currentUserId = _supabase.currentUser?.id;
    } catch (_) {
      _currentUserId = widget.studentId.isNotEmpty ? widget.studentId : null;
    }
  }

  @override
  void didUpdateWidget(covariant StudentChatConversationPane oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialStudentProfile != null &&
        widget.initialStudentProfile != oldWidget.initialStudentProfile) {
      _studentProfile = widget.initialStudentProfile;
    }
    final changedTarget =
        oldWidget.teacherId != widget.teacherId ||
        oldWidget.conversationId != widget.conversationId ||
        oldWidget.studentId != widget.studentId;
    if (changedTarget) {
      _realtimeChannel?.unsubscribe();
      _realtimeChannel = null;
      _conversationId = widget.conversationId;
      _messages = [];
      _initChat();
    }
  }

  @override
  void dispose() {
    _realtimeChannel?.unsubscribe();
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  bool get _hasTestOverrides =>
      widget.loadMessagesOverride != null ||
      widget.getOrCreateConversationOverride != null ||
      widget.sendMessageOverride != null;

  Future<void> _initChat() async {
    final generation = ++_loadGeneration;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // 1. Resolve or create conversation ID
      if (_conversationId == null || _conversationId!.isEmpty) {
        if (widget.getOrCreateConversationOverride != null) {
          _conversationId = await widget.getOrCreateConversationOverride!(
            widget.teacherId,
            widget.studentId,
          );
        } else {
          _conversationId = await _supabase.getOrCreateConversation(
            teacherId: widget.teacherId,
            studentId: widget.studentId,
          );
        }
      }

      if (!mounted || generation != _loadGeneration) return;

      // 2. Fetch history
      final List<ChatMessage> msgs;
      if (widget.loadMessagesOverride != null) {
        msgs = await widget.loadMessagesOverride!(_conversationId!);
      } else {
        msgs = await _supabase.getConversationMessages(_conversationId!);
      }

      // 3. Load student profile for eligibility checks when running live
      if (_studentProfile == null &&
          !_hasTestOverrides &&
          _currentUserId != null) {
        try {
          _studentProfile = await _supabase.getUserProfile(_currentUserId!);
        } catch (_) {}
      }

      if (!mounted || generation != _loadGeneration) return;

      setState(() {
        _messages = msgs;
        _isLoading = false;
      });

      _markRead();
      widget.onMessagesUpdated?.call();
      _scrollToBottom(animated: false);
      _setupRealtime();
    } catch (e) {
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  void _setupRealtime() {
    if (!widget.enableRealtime ||
        _hasTestOverrides ||
        _conversationId == null ||
        _conversationId!.isEmpty) {
      return;
    }

    _realtimeChannel?.unsubscribe();
    _realtimeChannel = _supabase.subscribeToConversationMessages(
      conversationId: _conversationId!,
      onInsert: (newMsg) {
        if (!mounted) return;
        setState(() {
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
        widget.onMessagesUpdated?.call();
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
    if (_hasTestOverrides) return;
    if (_conversationId != null && _conversationId!.isNotEmpty) {
      _supabase.markMessagesAsRead(_conversationId!);
    }
  }

  void _scrollToBottom({bool animated = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      final reduceMotion = MediaQuery.disableAnimationsOf(context);
      if (animated && !reduceMotion) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent + 80,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      } else {
        _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
      }
    });
  }

  Future<void> _sendMessage([String? retryText]) async {
    final text = (retryText ?? _textController.text).trim();
    if (text.isEmpty || _isSending) return;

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
    final senderId = _currentUserId ?? widget.studentId;
    final tempMsg = ChatMessage(
      id: localId,
      conversationId: _conversationId!,
      senderId: senderId,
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
      final ChatMessage sent;
      if (widget.sendMessageOverride != null) {
        sent = await widget.sendMessageOverride!(_conversationId!, text);
      } else {
        sent = await _supabase.sendMessage(
          conversationId: _conversationId!,
          messageText: text,
        );
      }

      if (!mounted) return;
      setState(() {
        final idx = _messages.indexWhere((m) => m.id == localId);
        if (idx != -1) {
          _messages[idx] = sent;
        }
        _isSending = false;
      });
      widget.onMessagesUpdated?.call();
    } catch (e) {
      if (!mounted) return;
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
          backgroundColor: StudentArcticPalette.errorRed,
          action: SnackBarAction(
            label: 'Retry',
            textColor: Colors.white,
            onPressed: () => _sendMessage(text),
          ),
        ),
      );
    }
  }

  bool _shouldShowDateDivider(int index) {
    if (index == 0) return true;
    final prev = _messages[index - 1].createdAt.toLocal();
    final curr = _messages[index].createdAt.toLocal();
    return prev.year != curr.year ||
        prev.month != curr.month ||
        prev.day != curr.day;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StudentChatHeader(
          teacherId: widget.teacherId,
          teacherName: widget.teacherName,
          subtitle: widget.subtitle,
          isMobile: widget.isMobile,
          showBackButton: widget.showBackButton,
          onBack: widget.onBack,
          onRefresh: _initChat,
        ),
        Expanded(child: _buildHistoryArea()),
        ChatMessageComposer(
          controller: _textController,
          isSending: _isSending,
          isMobile: widget.isMobile,
          onSend: () => _sendMessage(),
        ),
      ],
    );
  }

  Widget _buildHistoryArea() {
    if (_isLoading) {
      return const ChatLoadingSkeleton();
    }

    if (_errorMessage != null) {
      return ChatEmptyState.error(message: _errorMessage!, onRetry: _initChat);
    }

    if (_messages.isEmpty) {
      return const ChatEmptyState.emptyConversation();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth;
        final isCompactPane = availableWidth < 560;
        final horizontalPad = isCompactPane ? 12.0 : 20.0;
        final bubbleMaxWidth = isCompactPane
            ? math.max(180.0, availableWidth * 0.78)
            : math.min(520.0, availableWidth * 0.68);
        final cardMaxWidth = isCompactPane
            ? math.max(220.0, availableWidth * 0.92)
            : 460.0;
        final currentUid = _currentUserId ?? widget.studentId;

        return Scrollbar(
          controller: _scrollController,
          child: ListView.builder(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: EdgeInsets.fromLTRB(
              horizontalPad,
              14,
              horizontalPad,
              18,
            ),
            itemCount: _messages.length,
            itemBuilder: (context, index) {
              final message = _messages[index];
              final isMine = message.isMine(currentUid);
              final cardData = ChatTestCardData.isTestCard(message.messageText)
                  ? ChatTestCardData.tryParse(message.messageText)
                  : null;

              return Column(
                crossAxisAlignment: isMine
                    ? CrossAxisAlignment.end
                    : CrossAxisAlignment.start,
                children: [
                  if (_shouldShowDateDivider(index))
                    ChatDateSeparator(date: message.createdAt),
                  if (cardData != null) ...[
                    TestAssignmentMessageCard(
                      data: cardData,
                      studentProfile: _studentProfile,
                      maxWidth: cardMaxWidth,
                      hasAttemptedOverride: widget.hasAttemptedOverride,
                      onStartTestOverride: widget.onStartTestOverride,
                    ),
                    const SizedBox(height: 4),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Text(
                        message.formattedTime,
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w500,
                          color: StudentArcticPalette.secondaryText,
                        ),
                      ),
                    ),
                  ] else
                    ChatMessageBubble(
                      message: message,
                      isMine: isMine,
                      maxWidth: bubbleMaxWidth,
                      onRetry: () => _sendMessage(message.messageText),
                    ),
                  const SizedBox(height: 10),
                ],
              );
            },
          ),
        );
      },
    );
  }
}
