import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:mcq_test_app/core/services/supabase_service.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/core/widgets/test_schedule_dialog.dart';
import 'package:mcq_test_app/features/student/screens/test_taking_screen.dart';
import 'package:mcq_test_app/features/student/widgets/student_dashboard_components.dart';
import 'package:mcq_test_app/features/student/widgets/test_instructions_dialog.dart';
import 'package:mcq_test_app/models/app_user.dart';
import 'package:mcq_test_app/models/assigned_teacher.dart';
import 'package:mcq_test_app/models/chat_conversation.dart';
import 'package:mcq_test_app/models/chat_message.dart';
import 'package:mcq_test_app/models/chat_test_card.dart';
import 'package:mcq_test_app/models/test.dart';

/// Deterministic soft pastel avatar colors aligned with the Arctic Ice palette.
class TeacherAvatarStyle {
  const TeacherAvatarStyle({
    required this.background,
    required this.foreground,
  });

  final Color background;
  final Color foreground;

  static const List<TeacherAvatarStyle> _palette = [
    TeacherAvatarStyle(
      background: Color(0xFFD4F2FC),
      foreground: Color(0xFF087F9C),
    ),
    TeacherAvatarStyle(
      background: Color(0xFFD5F3EF),
      foreground: Color(0xFF0F766E),
    ),
    TeacherAvatarStyle(
      background: Color(0xFFE9E2FA),
      foreground: Color(0xFF5B46A8),
    ),
    TeacherAvatarStyle(
      background: Color(0xFFDCEEFF),
      foreground: Color(0xFF0E506D),
    ),
  ];

  /// Resolves a stable pastel pair for the same teacher across all views.
  static TeacherAvatarStyle forKey(String key) {
    final normalized = key.trim().toLowerCase();
    if (normalized.isEmpty) return _palette.first;
    var hash = 0;
    for (final code in normalized.codeUnits) {
      hash = (hash * 31 + code) & 0x7fffffff;
    }
    return _palette[hash % _palette.length];
  }
}

/// Computes up to 2 uppercase initials from a display name.
String computeChatInitials(String name, {String fallback = 'T'}) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) return fallback;
  if (parts.length == 1) return parts.first[0].toUpperCase();
  return (parts.first[0] + parts.last[0]).toUpperCase();
}

/// Circular teacher avatar with deterministic Arctic Ice pastel colors.
class TeacherInitialsAvatar extends StatelessWidget {
  const TeacherInitialsAvatar({
    super.key,
    required this.teacherKey,
    required this.name,
    this.radius = 21,
    this.fontSize = 14,
    this.borderColor,
  });

  final String teacherKey;
  final String name;
  final double radius;
  final double fontSize;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final style = TeacherAvatarStyle.forKey(
      teacherKey.trim().isNotEmpty ? teacherKey : name,
    );
    final initials = computeChatInitials(name);
    return Container(
      width: radius * 2,
      height: radius * 2,
      decoration: BoxDecoration(
        color: style.background,
        shape: BoxShape.circle,
        border: borderColor != null
            ? Border.all(color: borderColor!, width: 1.4)
            : null,
      ),
      alignment: Alignment.center,
      child: Text(
        initials,
        style: TextStyle(
          color: style.foreground,
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.2,
          fontFamilyFallback: StudentArcticPalette.fontFallback,
        ),
      ),
    );
  }
}

/// Top header for the Student Chat with Teacher screen (`Desktop/Tablet` nav
/// + educational banner, or `Mobile` dark navy app bar + compact banner).
class StudentMessagesHeader extends StatelessWidget {
  const StudentMessagesHeader({
    super.key,
    required this.isMobile,
    required this.isDesktop,
    required this.isLoading,
    required this.studentInitial,
    required this.upcomingCount,
    required this.unreadCount,
    required this.onBack,
    required this.onRefresh,
    required this.onSelectSection,
    required this.onOpenNotifications,
    required this.onOpenProfile,
    this.showBanner = true,
    this.includeTopBar = true,
    this.maxWidth = 1360,
  });

  final bool isMobile;
  final bool isDesktop;
  final bool isLoading;
  final String studentInitial;
  final int upcomingCount;
  final int unreadCount;
  final VoidCallback onBack;
  final VoidCallback onRefresh;
  final bool includeTopBar;
  final ValueChanged<StudentNavSection> onSelectSection;
  final VoidCallback onOpenNotifications;
  final VoidCallback onOpenProfile;
  final bool showBanner;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    if (isMobile) {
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
                    key: const ValueKey('messages_mobile_back'),
                    onPressed: onBack,
                    color: Colors.white,
                    icon: const Icon(AppIcons.arrowBack, size: 22),
                  ),
                  const Expanded(
                    child: Text(
                      'Chat with Teacher',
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
                  IconButton(
                    key: const ValueKey('messages_mobile_refresh'),
                    onPressed: isLoading ? null : onRefresh,
                    color: Colors.white,
                    icon: const Icon(AppIcons.refresh, size: 21),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (includeTopBar)
          StudentDashboardHeader(
            isMobile: false,
            isDesktop: isDesktop,
            maxWidth: maxWidth,
            activeSection: StudentNavSection.messages,
            studentInitial: studentInitial,
            upcomingCount: upcomingCount,
            unreadCount: unreadCount,
            onSelectSection: onSelectSection,
            onOpenNotifications: onOpenNotifications,
            onOpenProfile: onOpenProfile,
          ),
        if (showBanner)
          Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  includeTopBar ? (isDesktop ? 28 : 20) : 0,
                  includeTopBar ? 14 : 2,
                  includeTopBar ? (isDesktop ? 28 : 20) : 0,
                  8,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: StudentArcticPalette.lightCyan,
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(
                          color: StudentArcticPalette.cardBorder,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        AppIcons.chatOutline,
                        size: 22,
                        color: StudentArcticPalette.tealAccent,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Chat with Teacher',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: isDesktop ? 24 : 21,
                              fontWeight: FontWeight.w800,
                              color: StudentArcticPalette.primaryText,
                              letterSpacing: -0.35,
                              fontFamilyFallback:
                                  StudentArcticPalette.fontFallback,
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Ask questions, clarify doubts and discuss your assignments with your teachers.',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w500,
                              color: StudentArcticPalette.secondaryText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Tooltip(
                      message: 'Refresh Conversations',
                      child: Material(
                        color: StudentArcticPalette.cardBackground,
                        borderRadius: BorderRadius.circular(11),
                        child: InkWell(
                          key: const ValueKey('messages_desktop_refresh'),
                          onTap: isLoading ? null : onRefresh,
                          borderRadius: BorderRadius.circular(11),
                          mouseCursor: SystemMouseCursors.click,
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(11),
                              border: Border.all(
                                color: StudentArcticPalette.cardBorder,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              AppIcons.refresh,
                              size: 19,
                              color: isLoading
                                  ? StudentArcticPalette.secondaryText
                                        .withValues(alpha: 0.45)
                                  : StudentArcticPalette.primaryBlue,
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (isDesktop) ...[
                      const SizedBox(width: 18),
                      const SizedBox(
                        width: 148,
                        height: 68,
                        child: RepaintBoundary(
                          child: CustomPaint(painter: ChatIllustrationPainter()),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Search field for filtering conversations locally.
class ConversationSearchField extends StatelessWidget {
  const ConversationSearchField({
    super.key,
    required this.controller,
    required this.onChanged,
    required this.onClear,
    this.compact = false,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: compact ? 38 : 42,
      child: ValueListenableBuilder<TextEditingValue>(
        valueListenable: controller,
        builder: (context, val, _) {
          return TextField(
            controller: controller,
            onChanged: onChanged,
            textInputAction: TextInputAction.search,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
              color: StudentArcticPalette.primaryText,
            ),
            decoration: InputDecoration(
              hintText: 'Search conversations...',
              hintStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: StudentArcticPalette.secondaryText,
              ),
              prefixIcon: const Icon(
                AppIcons.search,
                size: 17,
                color: StudentArcticPalette.secondaryText,
              ),
              suffixIcon: val.text.isNotEmpty
                  ? IconButton(
                      onPressed: onClear,
                      icon: const Icon(
                        AppIcons.clear,
                        size: 16,
                        color: StudentArcticPalette.secondaryText,
                      ),
                      tooltip: 'Clear search',
                    )
                  : null,
              filled: true,
              fillColor: const Color(0xFFF6FBFE),
              isDense: true,
              contentPadding: EdgeInsets.symmetric(
                horizontal: 12,
                vertical: compact ? 8 : 10,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: StudentArcticPalette.cardBorder,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: StudentArcticPalette.cardBorder,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: StudentArcticPalette.tealAccent,
                  width: 1.4,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Interactive assigned-teacher card supporting vertical list rows (desktop)
/// and compact square horizontal cards (mobile).
class AssignedTeacherCard extends StatefulWidget {
  const AssignedTeacherCard({
    super.key,
    required this.teacher,
    required this.onTap,
    this.isSelected = false,
    this.horizontalTile = false,
  });

  final AssignedTeacher teacher;
  final VoidCallback onTap;
  final bool isSelected;
  final bool horizontalTile;

  @override
  State<AssignedTeacherCard> createState() => _AssignedTeacherCardState();
}

class _AssignedTeacherCardState extends State<AssignedTeacherCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final teacher = widget.teacher;
    final highlighted = widget.isSelected;
    final bgColor = highlighted
        ? const Color(0xFFE7F6FC)
        : (_hovered ? const Color(0xFFF4FAFD) : Colors.white);
    final borderColor = highlighted
        ? StudentArcticPalette.cyanAccent
        : (_hovered
              ? StudentArcticPalette.cyanAccent.withValues(alpha: 0.75)
              : StudentArcticPalette.cardBorder);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(15),
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(15),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 170),
            curve: Curves.easeOut,
            width: widget.horizontalTile ? 118 : null,
            padding: widget.horizontalTile
                ? const EdgeInsets.symmetric(horizontal: 10, vertical: 10)
                : const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: borderColor,
                width: highlighted ? 1.4 : 1,
              ),
            ),
            child: widget.horizontalTile
                ? Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TeacherInitialsAvatar(
                        teacherKey: teacher.teacherId,
                        name: teacher.name,
                        radius: 20,
                        fontSize: 14,
                      ),
                      const SizedBox(height: 7),
                      Text(
                        teacher.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: StudentArcticPalette.primaryText,
                          height: 1.18,
                          fontFamilyFallback: StudentArcticPalette.fontFallback,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        teacher.subjectsText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: StudentArcticPalette.secondaryText,
                        ),
                      ),
                    ],
                  )
                : Row(
                    children: [
                      TeacherInitialsAvatar(
                        teacherKey: teacher.teacherId,
                        name: teacher.name,
                        radius: 20,
                        fontSize: 14,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              teacher.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: StudentArcticPalette.primaryText,
                                fontFamilyFallback:
                                    StudentArcticPalette.fontFallback,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              teacher.subjectsText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                                color: StudentArcticPalette.secondaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(
                        AppIcons.chevronRight,
                        size: 16,
                        color: StudentArcticPalette.secondaryText,
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

/// White rounded container presenting the student's assigned teachers.
class AssignedTeachersPanel extends StatelessWidget {
  const AssignedTeachersPanel({
    super.key,
    required this.teachers,
    required this.onSelectTeacher,
    this.selectedTeacherId,
    this.horizontalLayout = false,
  });

  final List<AssignedTeacher> teachers;
  final ValueChanged<AssignedTeacher> onSelectTeacher;
  final String? selectedTeacherId;
  final bool horizontalLayout;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(horizontalLayout ? 14 : 18),
      decoration: BoxDecoration(
        color: StudentArcticPalette.cardBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: StudentArcticPalette.cardBorder),
        boxShadow: StudentArcticPalette.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: const [
              Icon(
                AppIcons.school,
                size: 19,
                color: StudentArcticPalette.primaryBlue,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Your Assigned Teachers',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: StudentArcticPalette.primaryText,
                    fontFamilyFallback: StudentArcticPalette.fontFallback,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (teachers.isEmpty)
            const ConversationEmptyState.noTeachers()
          else if (horizontalLayout)
            SizedBox(
              height: 132,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: teachers.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  final teacher = teachers[index];
                  return AssignedTeacherCard(
                    teacher: teacher,
                    horizontalTile: true,
                    isSelected:
                        selectedTeacherId != null &&
                        selectedTeacherId == teacher.teacherId,
                    onTap: () => onSelectTeacher(teacher),
                  );
                },
              ),
            )
          else
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < teachers.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  AssignedTeacherCard(
                    teacher: teachers[i],
                    isSelected:
                        selectedTeacherId != null &&
                        selectedTeacherId == teachers[i].teacherId,
                    onTap: () => onSelectTeacher(teachers[i]),
                  ),
                ],
              ],
            ),
        ],
      ),
    );
  }
}

/// Conversation row card used in both Desktop right column and Mobile list.
class StudentConversationCard extends StatefulWidget {
  const StudentConversationCard({
    super.key,
    required this.conversation,
    required this.onTap,
    this.isSelected = false,
    this.compact = false,
  });

  final ChatConversation conversation;
  final VoidCallback onTap;
  final bool isSelected;
  final bool compact;

  @override
  State<StudentConversationCard> createState() =>
      _StudentConversationCardState();
}

class _StudentConversationCardState extends State<StudentConversationCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final conv = widget.conversation;
    final hasUnread = conv.hasUnread;
    final highlighted = widget.isSelected;
    final preview = conv.cleanLastMessageText.isNotEmpty
        ? conv.cleanLastMessageText
        : 'Tap to chat with teacher';
    final hasDate =
        conv.lastMessageAt != null && conv.formattedLastMessageTime.isNotEmpty;

    final bgColor = highlighted
        ? StudentArcticPalette.lightCyan.withValues(alpha: 0.72)
        : (_hovered ? const Color(0xFFF4FAFD) : Colors.white);
    final borderColor = highlighted
        ? StudentArcticPalette.tealAccent
        : (hasUnread
              ? StudentArcticPalette.cyanAccent.withValues(alpha: 0.7)
              : (_hovered
                    ? StudentArcticPalette.cyanAccent
                    : StudentArcticPalette.cardBorder));

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(16),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 170),
            curve: Curves.easeOut,
            padding: EdgeInsets.symmetric(
              horizontal: widget.compact ? 12 : 16,
              vertical: widget.compact ? 12 : 14,
            ),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: borderColor,
                width: (highlighted || hasUnread) ? 1.3 : 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: StudentArcticPalette.primaryNavy.withValues(
                    alpha: hasUnread ? 0.05 : 0.025,
                  ),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                TeacherInitialsAvatar(
                  teacherKey: conv.teacherId.isNotEmpty
                      ? conv.teacherId
                      : conv.otherUserId,
                  name: conv.otherUserName,
                  radius: widget.compact ? 21 : 22,
                  fontSize: widget.compact ? 14 : 15,
                ),
                SizedBox(width: widget.compact ? 11 : 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        conv.otherUserName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: widget.compact ? 14.5 : 15,
                          fontWeight: hasUnread
                              ? FontWeight.w800
                              : FontWeight.w700,
                          color: StudentArcticPalette.primaryText,
                          fontFamilyFallback: StudentArcticPalette.fontFallback,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        conv.displaySubtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: StudentArcticPalette.secondaryText,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        preview,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: hasUnread
                              ? FontWeight.w600
                              : FontWeight.w400,
                          color: hasUnread
                              ? StudentArcticPalette.primaryText
                              : StudentArcticPalette.secondaryText,
                          fontFamilyFallback: StudentArcticPalette.fontFallback,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (hasDate || hasUnread)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (hasDate)
                            Text(
                              conv.formattedLastMessageTime,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: hasUnread
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: hasUnread
                                    ? StudentArcticPalette.tealAccent
                                    : StudentArcticPalette.secondaryText,
                              ),
                            ),
                          if (hasDate && hasUnread) const SizedBox(height: 5),
                          if (hasUnread)
                            Container(
                              constraints: const BoxConstraints(
                                minWidth: 22,
                                minHeight: 22,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: StudentArcticPalette.tealAccent,
                                borderRadius: BorderRadius.circular(11),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                '${conv.unreadCount}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                        ],
                      ),
                    const SizedBox(width: 6),
                    const Icon(
                      AppIcons.chevronRight,
                      size: 16,
                      color: StudentArcticPalette.secondaryText,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Conversations section panel supporting both Desktop white container layout
/// and Mobile stacked list with expandable search toggle.
class ConversationsPanel extends StatelessWidget {
  const ConversationsPanel({
    super.key,
    required this.conversations,
    required this.hasAnyConversations,
    required this.searchController,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.onSelectConversation,
    required this.isMobile,
    this.mobileSearchVisible = false,
    this.onToggleMobileSearch,
    this.selectedConversationId,
  });

  final List<ChatConversation> conversations;
  final bool hasAnyConversations;
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final ValueChanged<ChatConversation> onSelectConversation;
  final bool isMobile;
  final bool mobileSearchVisible;
  final VoidCallback? onToggleMobileSearch;
  final String? selectedConversationId;

  @override
  Widget build(BuildContext context) {
    final searchActive = searchController.text.trim().isNotEmpty;

    Widget listBody;
    if (!hasAnyConversations) {
      listBody = const ConversationEmptyState.noConversations();
    } else if (conversations.isEmpty && searchActive) {
      listBody = ConversationEmptyState.noSearchResults(
        onClearSearch: onClearSearch,
      );
    } else {
      listBody = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < conversations.length; i++) ...[
            if (i > 0) SizedBox(height: isMobile ? 10 : 12),
            StudentConversationCard(
              conversation: conversations[i],
              compact: isMobile,
              isSelected:
                  selectedConversationId != null &&
                  selectedConversationId == conversations[i].id,
              onTap: () => onSelectConversation(conversations[i]),
            ),
          ],
        ],
      );
    }

    if (isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(
                AppIcons.chatOutline,
                size: 19,
                color: StudentArcticPalette.primaryBlue,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Conversations',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: StudentArcticPalette.primaryText,
                    fontFamilyFallback: StudentArcticPalette.fontFallback,
                  ),
                ),
              ),
              Material(
                color: mobileSearchVisible
                    ? StudentArcticPalette.lightCyan
                    : Colors.white,
                shape: const CircleBorder(),
                child: InkWell(
                  key: const ValueKey('mobile_conversations_search_toggle'),
                  customBorder: const CircleBorder(),
                  onTap: onToggleMobileSearch,
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: mobileSearchVisible
                            ? StudentArcticPalette.tealAccent
                            : StudentArcticPalette.cardBorder,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      mobileSearchVisible ? AppIcons.close : AppIcons.search,
                      size: 17,
                      color: StudentArcticPalette.primaryBlue,
                    ),
                  ),
                ),
              ),
            ],
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            child: mobileSearchVisible
                ? Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: ConversationSearchField(
                      controller: searchController,
                      onChanged: onSearchChanged,
                      onClear: onClearSearch,
                      compact: true,
                    ),
                  )
                : const SizedBox.shrink(),
          ),
          const SizedBox(height: 12),
          listBody,
        ],
      );
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: StudentArcticPalette.cardBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: StudentArcticPalette.cardBorder),
        boxShadow: StudentArcticPalette.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final narrowHeader = constraints.maxWidth < 430;
              final titleRow = Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(
                    AppIcons.chatOutline,
                    size: 19,
                    color: StudentArcticPalette.primaryBlue,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Conversations',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: StudentArcticPalette.primaryText,
                      fontFamilyFallback: StudentArcticPalette.fontFallback,
                    ),
                  ),
                ],
              );

              if (narrowHeader) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    titleRow,
                    const SizedBox(height: 10),
                    ConversationSearchField(
                      controller: searchController,
                      onChanged: onSearchChanged,
                      onClear: onClearSearch,
                      compact: true,
                    ),
                  ],
                );
              }

              return Row(
                children: [
                  titleRow,
                  const Spacer(),
                  SizedBox(
                    width: math.min(270, constraints.maxWidth * 0.48),
                    child: ConversationSearchField(
                      controller: searchController,
                      onChanged: onSearchChanged,
                      onClear: onClearSearch,
                      compact: true,
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 14),
          listBody,
        ],
      ),
    );
  }
}

/// Empty and error states for the Assigned Teachers / Conversations screen.
class ConversationEmptyState extends StatelessWidget {
  const ConversationEmptyState.noTeachers({super.key})
    : icon = AppIcons.schoolOutline,
      heading = 'No teachers assigned yet.',
      description =
          'Your assigned teachers will appear here when your class is configured.',
      useIllustration = false,
      actionLabel = null,
      onAction = null,
      isError = false;

  const ConversationEmptyState.noConversations({super.key})
    : icon = AppIcons.chatOutline,
      heading = 'No conversations yet.',
      description = 'Select an assigned teacher to start a conversation.',
      useIllustration = true,
      actionLabel = null,
      onAction = null,
      isError = false;

  const ConversationEmptyState.noSearchResults({
    super.key,
    required VoidCallback onClearSearch,
  }) : icon = AppIcons.search,
       heading = 'No matching conversations.',
       description = 'Try searching with a different teacher name.',
       useIllustration = false,
       actionLabel = 'Clear Search',
       onAction = onClearSearch,
       isError = false;

  const ConversationEmptyState.error({
    super.key,
    required String message,
    required VoidCallback onRetry,
  }) : icon = AppIcons.errorOutline,
       heading = 'Unable to load chat',
       description = message,
       useIllustration = false,
       actionLabel = 'Retry',
       onAction = onRetry,
       isError = true;

  final IconData icon;
  final String heading;
  final String description;
  final bool useIllustration;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      decoration: BoxDecoration(
        color: isError
            ? StudentArcticPalette.errorBackground.withValues(alpha: 0.45)
            : const Color(0xFFF6FBFE),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isError
              ? StudentArcticPalette.errorRed.withValues(alpha: 0.25)
              : StudentArcticPalette.cardBorder,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (useIllustration)
            const SizedBox(
              width: 96,
              height: 52,
              child: RepaintBoundary(
                child: CustomPaint(painter: ChatIllustrationPainter()),
              ),
            )
          else
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: isError
                    ? StudentArcticPalette.errorBackground
                    : StudentArcticPalette.lightCyan,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Icon(
                icon,
                size: 24,
                color: isError
                    ? StudentArcticPalette.errorRed
                    : StudentArcticPalette.tealAccent,
              ),
            ),
          const SizedBox(height: 12),
          Text(
            heading,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: StudentArcticPalette.primaryText,
              fontFamilyFallback: StudentArcticPalette.fontFallback,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            description,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: StudentArcticPalette.secondaryText,
              height: 1.35,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: onAction,
              style: OutlinedButton.styleFrom(
                foregroundColor: isError
                    ? StudentArcticPalette.errorRed
                    : StudentArcticPalette.primaryBlue,
                side: BorderSide(
                  color: isError
                      ? StudentArcticPalette.errorRed.withValues(alpha: 0.45)
                      : StudentArcticPalette.cardBorder,
                ),
                backgroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: Icon(
                isError ? AppIcons.refresh : AppIcons.clear,
                size: 16,
              ),
              label: Text(
                actionLabel!,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Loading skeletons matching Arctic Ice teachers + conversations panels.
class ConversationLoadingSkeleton extends StatelessWidget {
  const ConversationLoadingSkeleton({super.key, required this.isTwoColumn});

  final bool isTwoColumn;

  @override
  Widget build(BuildContext context) {
    final teacherCard = Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: StudentArcticPalette.cardBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: StudentArcticPalette.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          _SkeletonBar(width: 170, height: 18),
          const SizedBox(height: 14),
          if (isTwoColumn) ...[
            for (var i = 0; i < 3; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              _teacherRowPlaceholder(),
            ],
          ] else
            SizedBox(
              height: 112,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: 3,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (_, _) => Container(
                  width: 118,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF6FBFE),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: StudentArcticPalette.cardBorder),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      _SkeletonBar(width: 38, height: 38, circle: true),
                      SizedBox(height: 8),
                      _SkeletonBar(width: 78, height: 12),
                      SizedBox(height: 5),
                      _SkeletonBar(width: 54, height: 10),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );

    final convCard = Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: StudentArcticPalette.cardBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: StudentArcticPalette.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: const [
              _SkeletonBar(width: 140, height: 18),
              Spacer(),
              _SkeletonBar(width: 120, height: 34, radius: 12),
            ],
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < 3; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF6FBFE),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: StudentArcticPalette.cardBorder),
              ),
              child: Row(
                children: const [
                  _SkeletonBar(width: 44, height: 44, circle: true),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _SkeletonBar(width: 130, height: 14),
                        SizedBox(height: 6),
                        _SkeletonBar(width: 75, height: 11),
                        SizedBox(height: 6),
                        _SkeletonBar(width: 190, height: 12),
                      ],
                    ),
                  ),
                  SizedBox(width: 10),
                  _SkeletonBar(width: 44, height: 12),
                ],
              ),
            ),
          ],
        ],
      ),
    );

    if (isTwoColumn) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 35, child: teacherCard),
          const SizedBox(width: 20),
          Expanded(flex: 65, child: convCard),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [teacherCard, const SizedBox(height: 16), convCard],
    );
  }

  Widget _teacherRowPlaceholder() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF6FBFE),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: StudentArcticPalette.cardBorder),
      ),
      child: Row(
        children: const [
          _SkeletonBar(width: 40, height: 40, circle: true),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SkeletonBar(width: 120, height: 13),
                SizedBox(height: 6),
                _SkeletonBar(width: 76, height: 11),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SkeletonBar extends StatelessWidget {
  const _SkeletonBar({
    required this.width,
    required this.height,
    this.radius = 8,
    this.circle = false,
  });

  final double width;
  final double height;
  final double radius;
  final bool circle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: StudentArcticPalette.lightCyan.withValues(alpha: 0.7),
        shape: circle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: circle ? null : BorderRadius.circular(radius),
      ),
    );
  }
}

/// Compact modern vector chat bubble illustration with foliage accents.
class ChatIllustrationPainter extends CustomPainter {
  const ChatIllustrationPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final tealLeafPaint = Paint()
      ..color = StudentArcticPalette.tealAccent.withValues(alpha: 0.72)
      ..style = PaintingStyle.fill;
    final mintLeafPaint = Paint()
      ..color = StudentArcticPalette.cyanAccent.withValues(alpha: 0.55)
      ..style = PaintingStyle.fill;

    // Left foliage
    canvas.save();
    canvas.translate(w * 0.20, h * 0.76);
    canvas.rotate(-0.55);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: w * 0.11, height: h * 0.42),
      tealLeafPaint,
    );
    canvas.restore();

    canvas.save();
    canvas.translate(w * 0.27, h * 0.66);
    canvas.rotate(-0.22);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: w * 0.09, height: h * 0.34),
      mintLeafPaint,
    );
    canvas.restore();

    // Right foliage
    canvas.save();
    canvas.translate(w * 0.80, h * 0.76);
    canvas.rotate(0.55);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: w * 0.11, height: h * 0.42),
      tealLeafPaint,
    );
    canvas.restore();

    // Ground wave line
    final baseGlow = Paint()
      ..color = StudentArcticPalette.lightCyan
      ..style = PaintingStyle.fill;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.15, h * 0.84, w * 0.70, h * 0.11),
        Radius.circular(h * 0.06),
      ),
      baseGlow,
    );

    // Chat bubble body
    final bubbleRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.26, h * 0.10, w * 0.48, h * 0.60),
      Radius.circular(h * 0.15),
    );
    final bubblePaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF74CEF0), StudentArcticPalette.cyanAccent],
      ).createShader(bubbleRect.outerRect);
    canvas.drawRRect(bubbleRect, bubblePaint);

    // Tail triangle
    final tail = Path()
      ..moveTo(w * 0.36, h * 0.66)
      ..lineTo(w * 0.32, h * 0.82)
      ..lineTo(w * 0.46, h * 0.68)
      ..close();
    canvas.drawPath(tail, Paint()..color = StudentArcticPalette.cyanAccent);

    // Three clean white message lines inside bubble
    final linePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.92)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = math.max(2.0, h * 0.055);
    canvas.drawLine(
      Offset(w * 0.35, h * 0.29),
      Offset(w * 0.65, h * 0.29),
      linePaint,
    );
    canvas.drawLine(
      Offset(w * 0.35, h * 0.42),
      Offset(w * 0.61, h * 0.42),
      linePaint,
    );
    canvas.drawLine(
      Offset(w * 0.35, h * 0.55),
      Offset(w * 0.52, h * 0.55),
      linePaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// =============================================================================
// STUDENT INDIVIDUAL CHAT SCREEN & INTEGRATED MESSAGING COMPONENTS
// =============================================================================

/// Desktop Integrated Sidebar (300-340px width) displaying Messages heading,
/// search box, assigned teachers quick strip, and conversation list.
class ConversationSidebar extends StatelessWidget {
  const ConversationSidebar({
    super.key,
    required this.teachers,
    required this.conversations,
    required this.allConversationsEmpty,
    required this.searchController,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.onSelectTeacher,
    required this.onSelectConversation,
    this.selectedTeacherId,
    this.selectedConversationId,
    this.onBackToOverview,
    this.onRefresh,
    this.width = 320,
  });

  final List<AssignedTeacher> teachers;
  final List<ChatConversation> conversations;
  final bool allConversationsEmpty;
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final ValueChanged<AssignedTeacher> onSelectTeacher;
  final ValueChanged<ChatConversation> onSelectConversation;
  final String? selectedTeacherId;
  final String? selectedConversationId;
  final VoidCallback? onBackToOverview;
  final VoidCallback? onRefresh;
  final double width;

  @override
  Widget build(BuildContext context) {
    final searchQuery = searchController.text.trim();

    return Container(
      width: width,
      decoration: BoxDecoration(
        color: StudentArcticPalette.cardBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: StudentArcticPalette.cardBorder),
        boxShadow: StudentArcticPalette.cardShadow,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 10, 10),
              child: Row(
                children: [
                  if (onBackToOverview != null) ...[
                    IconButton(
                      key: const ValueKey('sidebar_back_overview'),
                      onPressed: onBackToOverview,
                      tooltip: 'All teachers & conversations',
                      visualDensity: VisualDensity.compact,
                      color: StudentArcticPalette.primaryBlue,
                      icon: const Icon(AppIcons.arrowBack, size: 19),
                    ),
                    const SizedBox(width: 4),
                  ] else
                    const Padding(
                      padding: EdgeInsets.only(right: 8),
                      child: Icon(
                        AppIcons.chatOutline,
                        size: 20,
                        color: StudentArcticPalette.primaryBlue,
                      ),
                    ),
                  const Expanded(
                    child: Text(
                      'Messages',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: StudentArcticPalette.primaryText,
                        fontFamilyFallback: StudentArcticPalette.fontFallback,
                      ),
                    ),
                  ),
                  if (onRefresh != null)
                    IconButton(
                      onPressed: onRefresh,
                      tooltip: 'Refresh conversations',
                      visualDensity: VisualDensity.compact,
                      color: StudentArcticPalette.secondaryText,
                      icon: const Icon(AppIcons.refresh, size: 18),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: ConversationSearchField(
                controller: searchController,
                onChanged: onSearchChanged,
                onClear: onClearSearch,
                compact: true,
              ),
            ),
            if (teachers.isNotEmpty) ...[
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  children: const [
                    Icon(
                      AppIcons.school,
                      size: 15,
                      color: StudentArcticPalette.primaryBlue,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'Assigned Teachers',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: StudentArcticPalette.primaryText,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 76,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  scrollDirection: Axis.horizontal,
                  itemCount: teachers.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final teacher = teachers[index];
                    final isSelected = selectedTeacherId == teacher.teacherId;
                    return Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        onTap: () => onSelectTeacher(teacher),
                        borderRadius: BorderRadius.circular(12),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 170),
                          width: 96,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? StudentArcticPalette.lightCyan
                                : const Color(0xFFF6FBFE),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected
                                  ? StudentArcticPalette.tealAccent
                                  : StudentArcticPalette.cardBorder,
                              width: isSelected ? 1.3 : 1,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              TeacherInitialsAvatar(
                                teacherKey: teacher.teacherId,
                                name: teacher.name,
                                radius: 15,
                                fontSize: 11.5,
                              ),
                              const SizedBox(height: 5),
                              Text(
                                teacher.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: StudentArcticPalette.primaryText,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
            const SizedBox(height: 12),
            const Divider(height: 1, color: StudentArcticPalette.rowDivider),
            Expanded(
              child: allConversationsEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: ConversationEmptyState.noConversations(),
                      ),
                    )
                  : (conversations.isEmpty && searchQuery.isNotEmpty)
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: ConversationEmptyState.noSearchResults(
                          onClearSearch: onClearSearch,
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(10),
                      itemCount: conversations.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 6),
                      itemBuilder: (context, index) {
                        final conv = conversations[index];
                        final isSelected =
                            (selectedConversationId != null &&
                                selectedConversationId!.isNotEmpty &&
                                conv.id == selectedConversationId) ||
                            (selectedTeacherId != null &&
                                conv.teacherId == selectedTeacherId);
                        return _SidebarConversationTile(
                          conversation: conv,
                          isSelected: isSelected,
                          onTap: () => onSelectConversation(conv),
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

class _SidebarConversationTile extends StatelessWidget {
  const _SidebarConversationTile({
    required this.conversation,
    required this.isSelected,
    required this.onTap,
  });

  final ChatConversation conversation;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hasUnread = conversation.hasUnread;
    final preview = conversation.cleanLastMessageText.isNotEmpty
        ? conversation.cleanLastMessageText
        : 'Tap to chat with teacher';
    final hasDate =
        conversation.lastMessageAt != null &&
        conversation.formattedLastMessageTime.isNotEmpty;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 170),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            color: isSelected
                ? StudentArcticPalette.lightCyan.withValues(alpha: 0.8)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected
                  ? StudentArcticPalette.cyanAccent
                  : Colors.transparent,
            ),
          ),
          child: Row(
            children: [
              TeacherInitialsAvatar(
                teacherKey: conversation.teacherId.isNotEmpty
                    ? conversation.teacherId
                    : conversation.otherUserId,
                name: conversation.otherUserName,
                radius: 19,
                fontSize: 13,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            conversation.otherUserName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: (isSelected || hasUnread)
                                  ? FontWeight.w800
                                  : FontWeight.w700,
                              color: StudentArcticPalette.primaryText,
                            ),
                          ),
                        ),
                        if (hasDate) ...[
                          const SizedBox(width: 6),
                          Text(
                            conversation.formattedLastMessageTime,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: hasUnread
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: hasUnread
                                  ? StudentArcticPalette.tealAccent
                                  : StudentArcticPalette.secondaryText,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            preview,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: hasUnread
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                              color: hasUnread
                                  ? StudentArcticPalette.primaryText
                                  : StudentArcticPalette.secondaryText,
                            ),
                          ),
                        ),
                        if (hasUnread) ...[
                          const SizedBox(width: 6),
                          Container(
                            constraints: const BoxConstraints(
                              minWidth: 20,
                              minHeight: 20,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: StudentArcticPalette.tealAccent,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              '${conversation.unreadCount}',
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

/// Teacher header shown above the active student chat conversation.
class StudentChatHeader extends StatelessWidget {
  const StudentChatHeader({
    super.key,
    required this.teacherId,
    required this.teacherName,
    required this.subtitle,
    required this.onRefresh,
    this.showBackButton = true,
    this.onBack,
    this.isMobile = false,
  });

  final String teacherId;
  final String teacherName;
  final String subtitle;
  final VoidCallback onRefresh;
  final bool showBackButton;
  final VoidCallback? onBack;
  final bool isMobile;

  @override
  Widget build(BuildContext context) {
    if (isMobile) {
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
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 6, 8, 8),
            child: Row(
              children: [
                if (showBackButton)
                  IconButton(
                    key: const ValueKey('chat_mobile_back'),
                    onPressed: onBack,
                    color: Colors.white,
                    icon: const Icon(AppIcons.arrowBack, size: 21),
                  )
                else
                  const SizedBox(width: 12),
                TeacherInitialsAvatar(
                  teacherKey: teacherId,
                  name: teacherName,
                  radius: 20,
                  fontSize: 14,
                  borderColor: Colors.white.withValues(alpha: 0.55),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              teacherName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                fontFamilyFallback:
                                    StudentArcticPalette.fontFallback,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'Teacher',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 1),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Colors.white.withValues(alpha: 0.8),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  key: const ValueKey('chat_mobile_refresh'),
                  onPressed: onRefresh,
                  tooltip: 'Refresh chat',
                  color: Colors.white,
                  icon: const Icon(AppIcons.refresh, size: 20),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      decoration: const BoxDecoration(
        color: StudentArcticPalette.cardBackground,
        border: Border(
          bottom: BorderSide(color: StudentArcticPalette.cardBorder),
        ),
      ),
      child: Row(
        children: [
          if (showBackButton && onBack != null) ...[
            IconButton(
              key: const ValueKey('chat_desktop_back'),
              onPressed: onBack,
              tooltip: 'Back',
              visualDensity: VisualDensity.compact,
              color: StudentArcticPalette.primaryBlue,
              icon: const Icon(AppIcons.arrowBack, size: 20),
            ),
            const SizedBox(width: 4),
          ],
          TeacherInitialsAvatar(
            teacherKey: teacherId,
            name: teacherName,
            radius: 21,
            fontSize: 14.5,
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
                        teacherName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: StudentArcticPalette.primaryText,
                          fontFamilyFallback: StudentArcticPalette.fontFallback,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: StudentArcticPalette.lightCyan,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'Teacher',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: StudentArcticPalette.tealAccent,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: StudentArcticPalette.secondaryText,
                  ),
                ),
              ],
            ),
          ),
          Tooltip(
            message: 'Refresh chat',
            child: Material(
              color: const Color(0xFFF6FBFE),
              borderRadius: BorderRadius.circular(10),
              child: InkWell(
                key: const ValueKey('chat_desktop_refresh'),
                onTap: onRefresh,
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: StudentArcticPalette.cardBorder,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    AppIcons.refresh,
                    size: 18,
                    color: StudentArcticPalette.primaryBlue,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Centered pill date separator (Today, Yesterday, or e.g. 19 October 2026).
class ChatDateSeparator extends StatelessWidget {
  const ChatDateSeparator({super.key, required this.date});

  final DateTime date;

  static String formatLabel(DateTime date, {DateTime? nowOverride}) {
    final local = date.toLocal();
    final now = (nowOverride ?? DateTime.now()).toLocal();
    final todayStart = DateTime(now.year, now.month, now.day);
    final targetStart = DateTime(local.year, local.month, local.day);
    final diffDays = todayStart.difference(targetStart).inDays;
    if (diffDays == 0) return 'Today';
    if (diffDays == 1) return 'Yesterday';
    return DateFormat('d MMMM yyyy').format(local);
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
        decoration: BoxDecoration(
          color: StudentArcticPalette.lightCyan,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: StudentArcticPalette.cardBorder),
        ),
        child: Text(
          formatLabel(date),
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: StudentArcticPalette.primaryBlue,
          ),
        ),
      ),
    );
  }
}

/// Normal text message bubble in Arctic Ice styling with subtle entrance fade.
class ChatMessageBubble extends StatefulWidget {
  const ChatMessageBubble({
    super.key,
    required this.message,
    required this.isMine,
    this.onRetry,
    this.maxWidth,
  });

  final ChatMessage message;
  final bool isMine;
  final VoidCallback? onRetry;
  final double? maxWidth;

  @override
  State<ChatMessageBubble> createState() => _ChatMessageBubbleState();
}

class _ChatMessageBubbleState extends State<ChatMessageBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 190),
    );
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      if (MediaQuery.disableAnimationsOf(context)) {
        _controller.value = 1.0;
      } else {
        _controller.forward();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final msg = widget.message;
    final isMine = widget.isMine;

    return FadeTransition(
      opacity: _fade,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: widget.maxWidth ?? 460),
        child: Column(
          crossAxisAlignment: isMine
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: isMine
                    ? StudentArcticPalette.primaryBlue
                    : StudentArcticPalette.cardBackground,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: Radius.circular(isMine ? 16 : 4),
                  bottomRight: Radius.circular(isMine ? 4 : 16),
                ),
                border: isMine
                    ? null
                    : Border.all(color: StudentArcticPalette.cardBorder),
                boxShadow: [
                  BoxShadow(
                    color: StudentArcticPalette.primaryNavy.withValues(
                      alpha: isMine ? 0.12 : 0.04,
                    ),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                msg.messageText,
                style: TextStyle(
                  fontSize: 14.5,
                  height: 1.4,
                  fontWeight: FontWeight.w500,
                  color: isMine
                      ? Colors.white
                      : StudentArcticPalette.primaryText,
                  fontFamilyFallback: StudentArcticPalette.fontFallback,
                ),
              ),
            ),
            const SizedBox(height: 4),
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
                      color: StudentArcticPalette.secondaryText,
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
                          color: StudentArcticPalette.secondaryText,
                        ),
                      )
                    else if (msg.sendError)
                      GestureDetector(
                        onTap: widget.onRetry,
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              AppIcons.errorOutline,
                              size: 12,
                              color: StudentArcticPalette.errorRed,
                            ),
                            SizedBox(width: 2),
                            Text(
                              'Retry',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: StudentArcticPalette.errorRed,
                              ),
                            ),
                          ],
                        ),
                      )
                    else if (msg.isRead)
                      const Icon(
                        AppIcons.doneAll,
                        size: 14,
                        color: StudentArcticPalette.tealAccent,
                      )
                    else
                      const Icon(
                        AppIcons.done,
                        size: 13,
                        color: StudentArcticPalette.secondaryText,
                      ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Light cyan box displaying the Test Code and copy action.
class TestCodeContainer extends StatelessWidget {
  const TestCodeContainer({
    super.key,
    required this.testCode,
    required this.copied,
    required this.onCopy,
  });

  final String testCode;
  final bool copied;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: StudentArcticPalette.lightCyan.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: StudentArcticPalette.cardBorder),
      ),
      child: Row(
        children: [
          const Icon(
            AppIcons.key,
            size: 15,
            color: StudentArcticPalette.primaryBlue,
          ),
          const SizedBox(width: 7),
          const Text(
            'Test Code:',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: StudentArcticPalette.secondaryText,
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              testCode,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.1,
                fontFamily: 'monospace',
                color: StudentArcticPalette.primaryText,
              ),
            ),
          ),
          Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            child: InkWell(
              onTap: onCopy,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: copied
                        ? StudentArcticPalette.successGreen.withValues(
                            alpha: 0.4,
                          )
                        : StudentArcticPalette.cardBorder,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      copied ? AppIcons.check : AppIcons.copy,
                      size: 13,
                      color: copied
                          ? StudentArcticPalette.successGreen
                          : StudentArcticPalette.tealAccent,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      copied ? 'Copied' : 'Copy',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: copied
                            ? StudentArcticPalette.successGreen
                            : StudentArcticPalette.tealAccent,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Renders either the Submitted green badge, Scheduled amber note + button,
/// or the active Start Test Now CTA button.
class TestAssignmentStatus extends StatelessWidget {
  const TestAssignmentStatus({
    super.key,
    required this.hasAttempted,
    required this.isLoading,
    required this.onStartTest,
    this.scheduledAt,
  });

  final bool hasAttempted;
  final bool isLoading;
  final VoidCallback onStartTest;
  final DateTime? scheduledAt;

  @override
  Widget build(BuildContext context) {
    if (hasAttempted) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: StudentArcticPalette.successBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: StudentArcticPalette.successGreen.withValues(alpha: 0.35),
          ),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              AppIcons.checkCircle,
              size: 17,
              color: StudentArcticPalette.successGreen,
            ),
            SizedBox(width: 7),
            Text(
              'Test Submitted',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: StudentArcticPalette.successGreen,
              ),
            ),
          ],
        ),
      );
    }

    final isScheduledFuture =
        scheduledAt != null && scheduledAt!.isAfter(DateTime.now());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isScheduledFuture) ...[
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: StudentArcticPalette.warningBackground,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: StudentArcticPalette.warningAmber.withValues(alpha: 0.4),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  AppIcons.schedule,
                  size: 14,
                  color: StudentArcticPalette.warningAmberText,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Scheduled: ${TestScheduleHelper.formatDateTime(scheduledAt!)}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: StudentArcticPalette.warningAmberText,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        SizedBox(
          width: double.infinity,
          height: 42,
          child: ElevatedButton.icon(
            onPressed: isLoading ? null : onStartTest,
            style: ElevatedButton.styleFrom(
              backgroundColor: StudentArcticPalette.primaryBlue,
              foregroundColor: Colors.white,
              disabledBackgroundColor: StudentArcticPalette.primaryBlue
                  .withValues(alpha: 0.65),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: isLoading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(AppIcons.playArrow, size: 19),
            label: Text(
              isLoading ? 'Checking Test...' : 'Start Test Now',
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.2,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Arctic Ice Student Test Assignment Card preserving existing eligibility checks,
/// copy-to-clipboard, attempt tracking, and Start Test flow.
class TestAssignmentMessageCard extends StatefulWidget {
  const TestAssignmentMessageCard({
    super.key,
    required this.data,
    this.studentProfile,
    this.maxWidth = 460,
    this.hasAttemptedOverride,
    this.onStartTestOverride,
  });

  final ChatTestCardData data;
  final AppUser? studentProfile;
  final double maxWidth;

  @visibleForTesting
  final Future<bool> Function(String testId)? hasAttemptedOverride;

  @visibleForTesting
  final Future<void> Function(ChatTestCardData data)? onStartTestOverride;

  @override
  State<TestAssignmentMessageCard> createState() =>
      _TestAssignmentMessageCardState();
}

class _TestAssignmentMessageCardState extends State<TestAssignmentMessageCard>
    with SingleTickerProviderStateMixin {
  final SupabaseService _supabase = SupabaseService();
  late final AnimationController _entranceController;
  late final Animation<double> _entranceFade;
  bool _entranceStarted = false;

  bool _isLoading = false;
  bool _hasAttempted = false;
  bool _copied = false;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 210),
    );
    _entranceFade = CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOutCubic,
    );
    _checkAttemptStatus();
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
    super.dispose();
  }

  Future<void> _checkAttemptStatus() async {
    try {
      final attempted = widget.hasAttemptedOverride != null
          ? await widget.hasAttemptedOverride!(widget.data.testId)
          : await _supabase.hasAttemptedTest(widget.data.testId);
      if (mounted) {
        setState(() => _hasAttempted = attempted);
      }
    } catch (_) {}
  }

  void _copyTestCode() {
    final code = widget.data.testCode;
    if (code == null || code.isEmpty) return;
    Clipboard.setData(ClipboardData(text: code));
    setState(() => _copied = true);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(AppIcons.checkCircle, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Text('Test code $code copied to clipboard!'),
          ],
        ),
        backgroundColor: StudentArcticPalette.successGreen,
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  Future<void> _startTest() async {
    if (_isLoading) return;
    if (widget.onStartTestOverride != null) {
      await widget.onStartTestOverride!(widget.data);
      return;
    }

    final profile = widget.studentProfile;
    final cardData = widget.data;

    // 1. Standard eligibility check
    if (profile != null) {
      final sClass = (profile.studentClass ?? '').trim();
      final tClass = cardData.studentClass.trim();

      final sDigit = RegExp(r'\d+').firstMatch(sClass)?.group(0);
      final tDigit = RegExp(r'\d+').firstMatch(tClass)?.group(0);
      final isClassMatch = (sDigit != null && tDigit != null)
          ? (sDigit == tDigit)
          : (sClass.toLowerCase() == tClass.toLowerCase());

      if (!isClassMatch && sClass.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'This test is for Std $tClass, but your enrolled standard is Std $sClass.',
            ),
            backgroundColor: StudentArcticPalette.errorRed,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
        return;
      }

      // 2. Division check
      final tDiv = cardData.division?.trim().toUpperCase() ?? '';
      final sDiv = (profile.division ?? '').trim().toUpperCase();
      if (tDiv.isNotEmpty && tDiv != 'ALL' && tDiv != 'BOTH') {
        final allowedDivs = tDiv
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toSet();
        if (sDiv.isNotEmpty &&
            !allowedDivs.contains('ALL') &&
            !allowedDivs.contains('BOTH') &&
            !allowedDivs.contains(sDiv)) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'This test is assigned to Division $tDiv, but your division is $sDiv.',
              ),
              backgroundColor: StudentArcticPalette.errorRed,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          );
          return;
        }
      }
    }

    setState(() => _isLoading = true);

    try {
      final alreadySubmitted = await _supabase.hasAttemptedTest(
        cardData.testId,
      );
      if (alreadySubmitted) {
        if (mounted) {
          setState(() {
            _hasAttempted = true;
            _isLoading = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('You have already submitted this test.'),
              backgroundColor: StudentArcticPalette.warningAmberText,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          );
        }
        return;
      }

      Test? test = await _supabase.getTestById(cardData.testId);
      test ??= cardData.toTest();

      if (mounted) {
        setState(() => _isLoading = false);

        if (test.isScheduledInFuture) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'This test is scheduled for ${TestScheduleHelper.formatDateTime(test.scheduledAt!)}. You can start it at that time.',
              ),
              backgroundColor: StudentArcticPalette.primaryBlue,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          );
          return;
        }

        final shouldStart = await TestInstructionsDialog.show(context, test);
        if (!shouldStart || !mounted) return;

        await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => TestTakingScreen(test: test!)),
        );
        _checkAttemptStatus();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not launch test: $e'),
            backgroundColor: StudentArcticPalette.errorRed,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    final divText =
        (d.division != null &&
            d.division!.trim().isNotEmpty &&
            d.division!.toUpperCase() != 'ALL' &&
            d.division!.toUpperCase() != 'BOTH')
        ? '-${d.division!.trim().toUpperCase()}'
        : '';

    return FadeTransition(
      opacity: _entranceFade,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: widget.maxWidth),
        child: Container(
          decoration: BoxDecoration(
            color: StudentArcticPalette.cardBackground,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: StudentArcticPalette.cardBorder),
            boxShadow: [
              BoxShadow(
                color: StudentArcticPalette.primaryNavy.withValues(alpha: 0.08),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(15.5),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Dark Navy Assignment Header
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [
                        StudentArcticPalette.primaryNavy,
                        StudentArcticPalette.primaryBlue,
                      ],
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        AppIcons.assignmentOutline,
                        size: 16,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'TEST ASSIGNMENT',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.75,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              AppIcons.timerOutline,
                              size: 12,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${d.duration} min',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Assignment Details
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              d.subject,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: StudentArcticPalette.primaryText,
                                fontFamilyFallback:
                                    StudentArcticPalette.fontFallback,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: StudentArcticPalette.lightCyan,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'Std ${d.studentClass}$divText',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: StudentArcticPalette.primaryBlue,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        d.topic,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: StudentArcticPalette.secondaryText,
                          height: 1.35,
                          fontFamilyFallback: StudentArcticPalette.fontFallback,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(
                            AppIcons.timerOutline,
                            size: 13,
                            color: StudentArcticPalette.tealAccent,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${d.duration} min',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: StudentArcticPalette.secondaryText,
                            ),
                          ),
                          if (d.medium.trim().isNotEmpty) ...[
                            const Text(
                              ' • ',
                              style: TextStyle(
                                fontSize: 12,
                                color: StudentArcticPalette.secondaryText,
                              ),
                            ),
                            Text(
                              d.medium,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: StudentArcticPalette.secondaryText,
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (d.testCode != null &&
                          d.testCode!.trim().isNotEmpty) ...[
                        const SizedBox(height: 10),
                        TestCodeContainer(
                          testCode: d.testCode!,
                          copied: _copied,
                          onCopy: _copyTestCode,
                        ),
                      ],
                      const SizedBox(height: 12),
                      TestAssignmentStatus(
                        hasAttempted: _hasAttempted,
                        isLoading: _isLoading,
                        scheduledAt: d.scheduledAt,
                        onStartTest: _startTest,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Fixed bottom message composer in Arctic Ice styling.
class ChatMessageComposer extends StatelessWidget {
  const ChatMessageComposer({
    super.key,
    required this.controller,
    required this.isSending,
    required this.onSend,
    this.isMobile = false,
  });

  final TextEditingController controller;
  final bool isSending;
  final VoidCallback onSend;
  final bool isMobile;

  @override
  Widget build(BuildContext context) {
    final bottomViewInset = MediaQuery.viewInsetsOf(context).bottom;
    final bottomPadding = isMobile && bottomViewInset == 0 ? 12.0 : 8.0;

    return Container(
      decoration: const BoxDecoration(
        color: StudentArcticPalette.cardBackground,
        border: Border(top: BorderSide(color: StudentArcticPalette.cardBorder)),
      ),
      child: SafeArea(
        top: false,
        bottom: isMobile && bottomViewInset == 0,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            isMobile ? 12 : 16,
            8,
            isMobile ? 12 : 16,
            bottomPadding,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 120),
                  child: TextField(
                    controller: controller,
                    minLines: 1,
                    maxLines: 4,
                    textInputAction: TextInputAction.send,
                    textCapitalization: TextCapitalization.sentences,
                    style: const TextStyle(
                      fontSize: 14.5,
                      color: StudentArcticPalette.primaryText,
                      fontFamilyFallback: StudentArcticPalette.fontFallback,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Type your message...',
                      hintStyle: const TextStyle(
                        fontSize: 14,
                        color: StudentArcticPalette.secondaryText,
                      ),
                      filled: true,
                      fillColor: StudentArcticPalette.pageBackground,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 11,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(22),
                        borderSide: const BorderSide(
                          color: StudentArcticPalette.cardBorder,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(22),
                        borderSide: const BorderSide(
                          color: StudentArcticPalette.cardBorder,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(22),
                        borderSide: const BorderSide(
                          color: StudentArcticPalette.tealAccent,
                          width: 1.4,
                        ),
                      ),
                    ),
                    onSubmitted: (_) => onSend(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: controller,
                builder: (context, val, _) {
                  final hasText = val.text.trim().isNotEmpty;
                  final enabled = hasText && !isSending;

                  return SizedBox(
                    width: 44,
                    height: 44,
                    child: Material(
                      color: isSending
                          ? StudentArcticPalette.primaryBlue
                          : (enabled
                                ? StudentArcticPalette.tealAccent
                                : StudentArcticPalette.lightCyan),
                      shape: const CircleBorder(),
                      child: InkWell(
                        key: const ValueKey('chat_send_button'),
                        customBorder: const CircleBorder(),
                        onTap: enabled ? onSend : null,
                        child: Center(
                          child: isSending
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Icon(
                                  AppIcons.send,
                                  size: 19,
                                  color: enabled
                                      ? Colors.white
                                      : StudentArcticPalette.secondaryText
                                            .withValues(alpha: 0.6),
                                ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Empty / Select Teacher / Error states for the active conversation pane.
class ChatEmptyState extends StatelessWidget {
  const ChatEmptyState.emptyConversation({super.key})
    : heading = 'Start a conversation',
      description = 'Ask your teacher a question or discuss your assignments.',
      actionLabel = null,
      onAction = null,
      isError = false;

  const ChatEmptyState.selectTeacher({super.key})
    : heading = 'Select a teacher to start a conversation.',
      description =
          'Choose an assigned teacher or existing conversation from the left panel.',
      actionLabel = null,
      onAction = null,
      isError = false;

  const ChatEmptyState.error({
    super.key,
    required String message,
    required VoidCallback onRetry,
  }) : heading = 'Unable to load chat',
       description = message,
       actionLabel = 'Retry',
       onAction = onRetry,
       isError = true;

  final String heading;
  final String description;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Container(
          margin: const EdgeInsets.all(24),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
          decoration: BoxDecoration(
            color: StudentArcticPalette.cardBackground,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isError
                  ? StudentArcticPalette.errorRed.withValues(alpha: 0.3)
                  : StudentArcticPalette.cardBorder,
            ),
            boxShadow: StudentArcticPalette.cardShadow,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isError)
                Container(
                  width: 52,
                  height: 52,
                  decoration: const BoxDecoration(
                    color: StudentArcticPalette.errorBackground,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    AppIcons.errorOutline,
                    size: 26,
                    color: StudentArcticPalette.errorRed,
                  ),
                )
              else
                const SizedBox(
                  width: 112,
                  height: 62,
                  child: RepaintBoundary(
                    child: CustomPaint(painter: ChatIllustrationPainter()),
                  ),
                ),
              const SizedBox(height: 14),
              Text(
                heading,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: StudentArcticPalette.primaryText,
                  fontFamilyFallback: StudentArcticPalette.fontFallback,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                description,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: StudentArcticPalette.secondaryText,
                  height: 1.4,
                ),
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: onAction,
                  style: FilledButton.styleFrom(
                    backgroundColor: StudentArcticPalette.primaryBlue,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(AppIcons.refresh, size: 17),
                  label: Text(actionLabel!),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Arctic Ice skeleton loader for an active conversation history.
class ChatLoadingSkeleton extends StatelessWidget {
  const ChatLoadingSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        const Center(child: _SkeletonBar(width: 90, height: 22, radius: 14)),
        const SizedBox(height: 18),
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            width: 240,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: StudentArcticPalette.cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                _SkeletonBar(width: 190, height: 12),
                SizedBox(height: 7),
                _SkeletonBar(width: 140, height: 12),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Align(
          alignment: Alignment.centerRight,
          child: Container(
            width: 210,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: StudentArcticPalette.lightCyan,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const _SkeletonBar(width: 160, height: 12),
          ),
        ),
        const SizedBox(height: 14),
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            width: 270,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: StudentArcticPalette.cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                _SkeletonBar(width: 120, height: 14),
                SizedBox(height: 10),
                _SkeletonBar(width: 220, height: 12),
                SizedBox(height: 8),
                _SkeletonBar(width: 180, height: 36, radius: 10),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
