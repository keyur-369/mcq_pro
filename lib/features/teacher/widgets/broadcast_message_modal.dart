import 'package:flutter/material.dart';
import 'package:mcq_test_app/core/services/supabase_service.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/features/teacher/theme/teacher_arctic_palette.dart';
import 'package:mcq_test_app/features/teacher/widgets/teacher_arctic_components.dart';
import 'package:mcq_test_app/models/app_user.dart';
import 'package:mcq_test_app/models/teacher_assignment.dart';

/// Broadcast Announcement dialog (Desktop) / bottom sheet (Mobile) in Arctic Ice.
class BroadcastMessageModal extends StatefulWidget {
  const BroadcastMessageModal({super.key});

  static Future<void> show(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 700;
    if (isWide) {
      return showDialog<void>(
        context: context,
        barrierColor: TeacherArcticPalette.primaryNavy.withValues(alpha: 0.45),
        builder: (_) => Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540, maxHeight: 680),
            child: const BroadcastMessageModal(),
          ),
        ),
      );
    }
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => const BroadcastMessageModal(),
    );
  }

  @override
  State<BroadcastMessageModal> createState() => _BroadcastMessageModalState();
}

class _BroadcastMessageModalState extends State<BroadcastMessageModal> {
  final SupabaseService _supabase = SupabaseService();
  final TextEditingController _messageController = TextEditingController();

  List<TeacherAssignment> _assignments = [];
  List<AppUser> _students = [];
  bool _isLoading = true;
  bool _isSending = false;

  String? _selectedStd; // null = All
  String? _selectedDiv; // null = All

  final List<String> _quickTemplates = const [
    'Please complete today\'s practice MCQ test before 8:00 PM!',
    'New study notes have been uploaded. Check Study Materials.',
    'Doubt clearing session tomorrow at 4:00 PM. Be ready with questions!',
  ];

  @override
  void initState() {
    super.initState();
    _loadTeacherData();
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _loadTeacherData() async {
    try {
      final user = _supabase.currentUser;
      if (user == null) {
        if (mounted) setState(() => _isLoading = false);
        return;
      }

      final results = await Future.wait([
        _supabase.getTeacherAssignments(user.id),
        _supabase.getAuthorizedStudentsForCurrentTeacher(),
      ]);

      if (mounted) {
        setState(() {
          _assignments = results[0] as List<TeacherAssignment>;
          _students = results[1] as List<AppUser>;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  List<String> get _availableStandards {
    final set = <String>{};
    for (final a in _assignments) {
      final s = a.standard.trim();
      if (s.isNotEmpty) set.add(s);
    }
    final list = set.toList()..sort();
    return list;
  }

  List<String> get _availableDivisions {
    final set = <String>{};
    for (final a in _assignments) {
      if (_selectedStd != null && a.standard.trim() != _selectedStd) continue;
      var d = a.division.trim().toUpperCase();
      if (d.startsWith('DIV ')) d = d.substring(4).trim();
      if (d.isNotEmpty && d != 'ALL') set.add(d);
    }
    final list = set.toList()..sort();
    return list;
  }

  List<AppUser> get _matchingStudents {
    return _students.where((s) {
      if (_selectedStd != null &&
          (s.studentClass ?? '').trim() != _selectedStd) {
        return false;
      }
      if (_selectedDiv != null) {
        var sDiv = (s.division ?? '').trim().toUpperCase();
        if (sDiv.startsWith('DIV ')) sDiv = sDiv.substring(4).trim();
        if (sDiv != _selectedDiv) return false;
      }
      return true;
    }).toList();
  }

  Future<void> _sendBroadcast() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _isSending) return;

    final targets = _matchingStudents;
    if (targets.isEmpty) {
      showTeacherToast(
        context,
        'No students match the selected class/division.',
        isError: true,
      );
      return;
    }

    setState(() => _isSending = true);
    try {
      final teacherId = _supabase.currentUser?.id ?? '';
      int sentCount = 0;
      for (final student in targets) {
        final convId = await _supabase.getOrCreateConversation(
          teacherId: teacherId,
          studentId: student.id,
        );
        await _supabase.sendMessage(
          conversationId: convId,
          messageText: text,
        );
        sentCount++;
      }

      if (mounted) {
        Navigator.pop(context);
        showTeacherToast(
          context,
          'Broadcast sent to $sentCount student${sentCount == 1 ? '' : 's'}!',
          isSuccess: true,
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSending = false);
        showTeacherToast(context, 'Failed to broadcast: $e', isError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDialog = MediaQuery.sizeOf(context).width >= 700;
    final targetsCount = _matchingStudents.length;

    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        isDialog ? 20 : 12,
        20,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      decoration: BoxDecoration(
        color: TeacherArcticPalette.cardBackground,
        borderRadius: isDialog
            ? BorderRadius.circular(20)
            : const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border.all(color: TeacherArcticPalette.cardBorder),
        boxShadow: TeacherArcticPalette.dialogShadow,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!isDialog)
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: TeacherArcticPalette.cardBorder,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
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
                    AppIcons.campaign,
                    color: TeacherArcticPalette.primaryTeal,
                    size: 21,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Broadcast Announcement',
                        style: TextStyle(
                          fontSize: 17.5,
                          fontWeight: FontWeight.w800,
                          color: TeacherArcticPalette.primaryText,
                        ),
                      ),
                      Text(
                        'Send a message to multiple students at once',
                        style: TextStyle(
                          fontSize: 12,
                          color: TeacherArcticPalette.secondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.close_rounded,
                    color: TeacherArcticPalette.secondaryText,
                  ),
                  onPressed: _isSending ? null : () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 30),
                child: Center(
                  child: CircularProgressIndicator(
                    color: TeacherArcticPalette.primaryTeal,
                  ),
                ),
              )
            else ...[
              if (_availableStandards.isNotEmpty) ...[
                const Text(
                  'Standard',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: TeacherArcticPalette.primaryText,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    TeacherChoiceChip(
                      label: 'All Standards',
                      selected: _selectedStd == null,
                      onTap: () => setState(() {
                        _selectedStd = null;
                        _selectedDiv = null;
                      }),
                    ),
                    ..._availableStandards.map(
                      (std) => TeacherChoiceChip(
                        label: 'Std $std',
                        selected: _selectedStd == std,
                        onTap: () => setState(() {
                          _selectedStd = std;
                          _selectedDiv = null;
                        }),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
              if (_availableDivisions.isNotEmpty) ...[
                const Text(
                  'Division',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: TeacherArcticPalette.primaryText,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    TeacherChoiceChip(
                      label: 'All Divisions',
                      selected: _selectedDiv == null,
                      onTap: () => setState(() => _selectedDiv = null),
                    ),
                    ..._availableDivisions.map(
                      (div) => TeacherChoiceChip(
                        label: 'Div $div',
                        selected: _selectedDiv == div,
                        onTap: () => setState(() => _selectedDiv = div),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
              ],
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: TeacherArcticPalette.softSurface,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: TeacherArcticPalette.cardBorder),
                ),
                child: Row(
                  children: [
                    const Icon(
                      AppIcons.groups,
                      size: 16,
                      color: TeacherArcticPalette.primaryTeal,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '$targetsCount matching student${targetsCount == 1 ? '' : 's'} will receive this message',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: TeacherArcticPalette.primaryNavy,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Quick Templates',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: TeacherArcticPalette.secondaryText,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _quickTemplates.map((tpl) {
                  return ActionChip(
                    label: Text(
                      tpl,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: TeacherArcticPalette.primaryBlue,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    backgroundColor: TeacherArcticPalette.softSurface,
                    side: const BorderSide(
                      color: TeacherArcticPalette.cardBorder,
                    ),
                    onPressed: () =>
                        setState(() => _messageController.text = tpl),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _messageController,
                maxLines: 4,
                minLines: 3,
                decoration: TeacherArcticPalette.inputDecoration(
                  hintText: 'Write your class announcement here...',
                  labelText: 'Announcement Message',
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _isSending ? null : _sendBroadcast,
                style: ElevatedButton.styleFrom(
                  backgroundColor: TeacherArcticPalette.primaryTeal,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  minimumSize: const Size(0, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: _isSending
                    ? const SizedBox(
                        width: 17,
                        height: 17,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(AppIcons.send, size: 17),
                label: Text(
                  _isSending
                      ? 'Sending Broadcast...'
                      : 'Send Broadcast ($targetsCount)',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14.5,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
