import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mcq_test_app/core/constants/app_colors.dart';
import 'package:mcq_test_app/core/services/supabase_service.dart';
import 'package:mcq_test_app/core/widgets/animated_page.dart';
import 'package:mcq_test_app/core/widgets/app_card.dart';
import 'package:mcq_test_app/core/widgets/app_gradient_background.dart';
import 'package:mcq_test_app/core/widgets/test_schedule_dialog.dart';
import 'package:mcq_test_app/models/app_user.dart';
import 'package:mcq_test_app/models/test.dart';
import 'package:mcq_test_app/features/teacher/screens/question_preview_screen.dart';
import 'package:mcq_test_app/core/services/pdf_export_service.dart';
import 'package:mcq_test_app/core/theme/app_text_styles.dart';
import 'package:mcq_test_app/core/widgets/app_empty_state.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';

class TeacherTestsScreen extends StatefulWidget {
  final String status; // 'draft' or 'published'
  const TeacherTestsScreen({super.key, required this.status});

  @override
  State<TeacherTestsScreen> createState() => _TeacherTestsScreenState();
}

class _TeacherTestsScreenState extends State<TeacherTestsScreen> {
  @override
  Widget build(BuildContext context) {
    final supabase = SupabaseService();
    final user = supabase.currentUser;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(
          widget.status == 'draft' ? 'Draft Tests' : 'Published Tests',
        ),
        leading: IconButton(
          icon: const Icon(AppIcons.backChevron, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: AppGradientBackground(
        child: user == null
            ? const Center(child: Text('Please login'))
            : FutureBuilder<List<Test>>(
                future: supabase.getTeacherTests(user.id),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(
                      child: Text(
                        'Error: ${snapshot.error}',
                        style: const TextStyle(color: AppColors.error),
                      ),
                    );
                  }

                  final allTests = snapshot.data ?? [];
                  final tests = allTests
                      .where((t) => t.status.name == widget.status)
                      .toList();

                  if (tests.isEmpty) {
                    return Center(
                      child: AppEmptyState(
                        icon: widget.status == 'draft'
                            ? AppIcons.editDocument
                            : AppIcons.rocketLaunch,
                        title: 'No ${widget.status} tests yet',
                        message: widget.status == 'draft'
                            ? 'Tests you start but do not publish wait here.'
                            : 'Publish a draft and it shows up here for your students.',
                      ),
                    );
                  }

                  return AnimatedPage(
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(24, 110, 24, 24),
                      itemCount: tests.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 16),
                      itemBuilder: (context, index) {
                        final test = tests[index];
                        return _buildTestCard(context, test, supabase);
                      },
                    ),
                  );
                },
              ),
      ),
    );
  }

  Future<void> _changeSchedule(
    BuildContext context,
    Test test,
    SupabaseService supabase,
  ) async {
    final choice = await TestSendModeDialog.show(
      context,
      initialSchedule: test.scheduledAt,
    );
    if (choice == null || !context.mounted) return;

    try {
      final newSchedule = choice.isInstant ? null : choice.scheduledAt;
      await supabase.updateTestSchedule(test.id, newSchedule);
      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              newSchedule == null
                  ? 'Test is now Live (Instant)'
                  : 'Schedule updated to ${TestScheduleHelper.formatDateTime(newSchedule)}',
            ),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update schedule: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Widget _buildTestCard(
    BuildContext context,
    Test test,
    SupabaseService supabase,
  ) {
    final accentColor = widget.status == 'draft'
        ? AppColors.secondary
        : AppColors.success;

    return AppCard(
      onTap: () async {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (_) => const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          ),
        );
        try {
          final questions = await supabase.getTestQuestions(test.id);
          if (context.mounted) {
            Navigator.pop(context); // Close loading dialog
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    QuestionPreviewScreen(test: test, questions: questions),
              ),
            );
            if (mounted) {
              setState(() {});
            }
          }
        } catch (e) {
          if (context.mounted) {
            Navigator.pop(context); // Close loading dialog
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Failed to load questions: $e'),
                backgroundColor: AppColors.error,
              ),
            );
          }
        }
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  widget.status == 'draft'
                      ? AppIcons.editNote
                      : AppIcons.checkCircle,
                  color: accentColor,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (test.title != null && test.title!.isNotEmpty)
                          ? '${test.subject}: ${test.title}'
                          : '${test.subject}: ${test.topic}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 17,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Class ${test.studentClass} • ${test.duration} mins',
                      style: AppTextStyles.supporting,
                    ),
                  ],
                ),
              ),
              const Icon(
                AppIcons.forwardChevron,
                size: 14,
                color: AppColors.textSecondary,
              ),
            ],
          ),
          if (test.testCode != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.background.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const Text(
                    'Test Code: ',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  Text(
                    test.testCode!,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                      letterSpacing: 1,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: test.testCode!));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Test code copied to clipboard'),
                        ),
                      );
                    },
                    icon: const Icon(
                      AppIcons.copy,
                      size: 16,
                      color: AppColors.primary,
                    ),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
            ),
          ],
          if (widget.status == 'published') ...[
            if (test.scheduledAt != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: test.isScheduledInFuture
                      ? AppColors.secondary.withValues(alpha: 0.1)
                      : AppColors.success.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: test.isScheduledInFuture
                        ? AppColors.secondary.withValues(alpha: 0.35)
                        : AppColors.success.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      AppIcons.schedule,
                      size: 14,
                      color: test.isScheduledInFuture
                          ? AppColors.secondary
                          : AppColors.success,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        test.isScheduledInFuture
                            ? 'Scheduled: ${TestScheduleHelper.formatDateTime(test.scheduledAt!)}'
                            : 'Started: ${TestScheduleHelper.formatDateTime(test.scheduledAt!)}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: test.isScheduledInFuture
                              ? AppColors.secondary
                              : AppColors.success,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () =>
                        _showShareTestSheet(context, test, supabase),
                    icon: const Icon(AppIcons.share, size: 16),
                    label: const Text(
                      'Share to Chat',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.primary),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () async {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Generating test question paper PDF...',
                          ),
                        ),
                      );
                      try {
                        final questions = await supabase.getTestQuestions(
                          test.id,
                        );
                        final path =
                            await PdfExportService.generateAndSaveTestPaperPdf(
                              test: test,
                              questions: questions,
                              includeAnswerKey: true,
                            );
                        if (context.mounted && path != null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('PDF downloaded: $path'),
                              backgroundColor: AppColors.success,
                            ),
                          );
                        }
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Failed: $e'),
                              backgroundColor: AppColors.error,
                            ),
                          );
                        }
                      }
                    },
                    icon: const Icon(AppIcons.pdf, size: 18),
                    label: const Text(
                      'Download PDF',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.secondary,
                  side: const BorderSide(color: AppColors.secondary),
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () => _changeSchedule(context, test, supabase),
                icon: const Icon(AppIcons.schedule, size: 16),
                label: Text(
                  test.scheduledAt != null
                      ? 'Change Schedule / Make Instant'
                      : 'Schedule Test Time',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _showShareTestSheet(
    BuildContext context,
    Test test,
    SupabaseService supabase,
  ) {
    final divStr =
        (test.division != null &&
            test.division!.isNotEmpty &&
            test.division!.toUpperCase() != 'ALL')
        ? '-${test.division}'
        : '';

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetCtx) => _TeacherShareTestBottomSheet(
        test: test,
        divStr: divStr,
        supabase: supabase,
      ),
    );
  }
}

class _TeacherShareTestBottomSheet extends StatefulWidget {
  final Test test;
  final String divStr;
  final SupabaseService supabase;

  const _TeacherShareTestBottomSheet({
    required this.test,
    required this.divStr,
    required this.supabase,
  });

  @override
  State<_TeacherShareTestBottomSheet> createState() =>
      _TeacherShareTestBottomSheetState();
}

class _TeacherShareTestBottomSheetState
    extends State<_TeacherShareTestBottomSheet> {
  bool _isBroadcasting = false;
  late Set<String> _selectedDivisions;
  List<String> _availableDivisions = ['A', 'B', 'C'];

  @override
  void initState() {
    super.initState();
    final dStr = widget.test.division?.trim() ?? '';
    if (dStr.isNotEmpty &&
        dStr.toUpperCase() != 'ALL' &&
        dStr.toUpperCase() != 'BOTH') {
      _selectedDivisions = dStr
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toSet();
    } else {
      _selectedDivisions = {};
    }
    _loadTeacherDivisions();
  }

  Future<void> _loadTeacherDivisions() async {
    final user = widget.supabase.currentUser;
    if (user != null) {
      final assignments = await widget.supabase.getTeacherAssignments(user.id);
      if (mounted) {
        final divs = assignments
            .where((a) => a.standard.trim() == widget.test.studentClass.trim())
            .map((a) {
              var d = a.division.trim().toUpperCase();
              if (d.startsWith('DIV ')) d = d.substring(4).trim();
              return d;
            })
            .where((d) => d.isNotEmpty && d != 'ALL')
            .toSet()
            .toList();
        divs.sort();
        if (divs.isNotEmpty) {
          setState(() => _availableDivisions = divs);
        }
      }
    }
  }

  Future<void> _broadcastToClass() async {
    final choice = await TestSendModeDialog.show(
      context,
      initialSchedule: widget.test.scheduledAt,
    );
    if (choice == null || !mounted) return;

    setState(() => _isBroadcasting = true);
    try {
      final DateTime? scheduledAt = choice.isInstant
          ? null
          : choice.scheduledAt;
      await widget.supabase.updateTestSchedule(widget.test.id, scheduledAt);
      final testToSend = choice.isInstant
          ? widget.test.copyWith(clearScheduledAt: true)
          : widget.test.copyWith(scheduledAt: scheduledAt);

      final targetDivs = _selectedDivisions.isEmpty
          ? null
          : _selectedDivisions.toList();
      final count = await widget.supabase.broadcastTestToClass(
        test: testToSend,
        targetDivisions: targetDivs,
      );
      if (mounted) {
        Navigator.pop(context);
        final divLabel = (targetDivs != null && targetDivs.isNotEmpty)
            ? 'Div ${(targetDivs..sort()).join(', ')}'
            : (widget.divStr.isNotEmpty ? widget.divStr : 'All Divisions');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(AppIcons.checkCircle, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    count > 0
                        ? '🎉 Sent interactive test card to $count students in Std ${widget.test.studentClass} ($divLabel)!'
                        : 'Notice: No matching students enrolled in Std ${widget.test.studentClass} ($divLabel).',
                  ),
                ),
              ],
            ),
            backgroundColor: count > 0
                ? AppColors.success
                : AppColors.secondary,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isBroadcasting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  void _openStudentPicker() {
    Navigator.pop(context);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _TeacherStudentPickerModal(
        test: widget.test,
        supabase: widget.supabase,
      ),
    );
  }

  Widget _buildDivPill({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          gradient: isSelected
              ? const LinearGradient(colors: AppColors.primaryGradient)
              : null,
          color: isSelected ? null : Colors.grey.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected
                ? AppColors.primary
                : Colors.grey.withValues(alpha: 0.25),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
            color: isSelected ? Colors.white : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.test;
    final isAll =
        _selectedDivisions.isEmpty ||
        _selectedDivisions.length == _availableDivisions.length;
    final divLabel = isAll
        ? 'All Divisions'
        : 'Div ${(_selectedDivisions.toList()..sort()).join(', ')}';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.97),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 24,
            offset: const Offset(0, -4),
          ),
        ],
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.8),
          width: 1.5,
        ),
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: AppColors.primaryGradient,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      AppIcons.share,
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
                          'Share Test to Chat',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          (t.title != null && t.title!.isNotEmpty)
                              ? '${t.subject}: ${t.title}'
                              : '${t.subject}: ${t.topic}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      AppIcons.close,
                      color: AppColors.textSecondary,
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),

              const SizedBox(height: 18),

              // Option 1: Broadcast to Class / Divisions
              InkWell(
                onTap: _isBroadcasting ? null : _broadcastToClass,
                borderRadius: BorderRadius.circular(18),
                child: Ink(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppColors.primary.withValues(alpha: 0.08),
                        AppColors.primary.withValues(alpha: 0.02),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.28),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: AppColors.primaryGradient,
                              ),
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.primary.withValues(
                                    alpha: 0.3,
                                  ),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: const Icon(
                              AppIcons.campaign,
                              color: Colors.white,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'Broadcast to Std ${t.studentClass} ($divLabel)',
                                        style: const TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w900,
                                          color: AppColors.textPrimary,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.success.withValues(
                                          alpha: 0.14,
                                        ),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: const Text(
                                        '1-Click',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.success,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  'Sends interactive test card to matching students in selected division(s).',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: AppColors.textSecondary.withValues(
                                      alpha: 0.9,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (_isBroadcasting)
                            const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          else
                            const Icon(
                              AppIcons.send,
                              size: 18,
                              color: AppColors.primary,
                            ),
                        ],
                      ),
                      if (_availableDivisions.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            const Text(
                              'Divisions: ',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            Expanded(
                              child: Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: [
                                  _buildDivPill(
                                    label: 'All',
                                    isSelected: isAll,
                                    onTap: () => setState(
                                      () => _selectedDivisions.clear(),
                                    ),
                                  ),
                                  ..._availableDivisions.map((div) {
                                    final isSelected =
                                        !isAll &&
                                        _selectedDivisions.contains(div);
                                    return _buildDivPill(
                                      label: div,
                                      isSelected: isSelected,
                                      onTap: () {
                                        setState(() {
                                          if (isAll) {
                                            _selectedDivisions.clear();
                                            _selectedDivisions.add(div);
                                          } else {
                                            if (_selectedDivisions.contains(
                                              div,
                                            )) {
                                              _selectedDivisions.remove(div);
                                            } else {
                                              _selectedDivisions.add(div);
                                              if (_selectedDivisions.length ==
                                                  _availableDivisions.length) {
                                                _selectedDivisions.clear();
                                              }
                                            }
                                          }
                                        });
                                      },
                                    );
                                  }),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Option 2: Send to Specific Student
              InkWell(
                onTap: _isBroadcasting ? null : _openStudentPicker,
                borderRadius: BorderRadius.circular(18),
                child: Ink(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.secondary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          AppIcons.personSearch,
                          color: AppColors.secondary,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Send to Specific Student',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Pick an individual student to send this test card to in chat.',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary.withValues(
                                  alpha: 0.9,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        AppIcons.forwardChevron,
                        size: 16,
                        color: AppColors.textSecondary,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TeacherStudentPickerModal extends StatefulWidget {
  final Test test;
  final SupabaseService supabase;

  const _TeacherStudentPickerModal({
    required this.test,
    required this.supabase,
  });

  @override
  State<_TeacherStudentPickerModal> createState() =>
      _TeacherStudentPickerModalState();
}

class _TeacherStudentPickerModalState
    extends State<_TeacherStudentPickerModal> {
  List<AppUser> _students = [];
  final Set<String> _selectedStudentIds = {};
  bool _isLoading = true;
  bool _isSending = false;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final list = await widget.supabase
          .getAuthorizedStudentsForCurrentTeacher();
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

  Future<void> _sendToSelectedStudents() async {
    if (_selectedStudentIds.isEmpty || _isSending) return;

    final choice = await TestSendModeDialog.show(
      context,
      initialSchedule: widget.test.scheduledAt,
    );
    if (choice == null || !mounted) return;

    setState(() => _isSending = true);
    final teacherId = widget.supabase.currentUser?.id ?? '';

    try {
      final DateTime? scheduledAt = choice.isInstant
          ? null
          : choice.scheduledAt;
      await widget.supabase.updateTestSchedule(widget.test.id, scheduledAt);
      final testToSend = choice.isInstant
          ? widget.test.copyWith(clearScheduledAt: true)
          : widget.test.copyWith(scheduledAt: scheduledAt);

      final selectedStudents = _students
          .where((s) => _selectedStudentIds.contains(s.id))
          .toList();

      int sentCount = 0;
      for (final student in selectedStudents) {
        final convId = await widget.supabase.getOrCreateConversation(
          teacherId: teacherId,
          studentId: student.id,
        );
        await widget.supabase.shareTestToConversation(
          conversationId: convId,
          test: testToSend,
        );
        sentCount++;
      }

      if (mounted) {
        final messenger = ScaffoldMessenger.of(context);
        Navigator.pop(context);
        final scheduleNote = scheduledAt != null
            ? ' (Scheduled for ${TestScheduleHelper.formatDateTime(scheduledAt)})'
            : '';
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              '🎉 Test sent to $sentCount selected student${sentCount == 1 ? '' : 's'}$scheduleNote!',
            ),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSending = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to send: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _students.where((s) {
      final name = (s.name ?? '').toLowerCase();
      final email = s.email.toLowerCase();
      final q = _query.toLowerCase().trim();
      return name.contains(q) || email.contains(q);
    }).toList();

    final allFilteredSelected =
        filtered.isNotEmpty &&
        filtered.every((s) => _selectedStudentIds.contains(s.id));

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.82,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          Container(
            width: 38,
            height: 4,
            margin: const EdgeInsets.only(top: 10, bottom: 8),
            decoration: BoxDecoration(
              color: Colors.grey.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Select Students',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      _selectedStudentIds.isEmpty
                          ? 'Tap students to select multiple'
                          : '${_selectedStudentIds.length} student${_selectedStudentIds.length == 1 ? '' : 's'} selected',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _selectedStudentIds.isEmpty
                            ? AppColors.textSecondary
                            : AppColors.primary,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                if (filtered.isNotEmpty)
                  TextButton(
                    onPressed: _isSending
                        ? null
                        : () {
                            setState(() {
                              if (allFilteredSelected) {
                                for (final s in filtered) {
                                  _selectedStudentIds.remove(s.id);
                                }
                              } else {
                                for (final s in filtered) {
                                  _selectedStudentIds.add(s.id);
                                }
                              }
                            });
                          },
                    child: Text(allFilteredSelected ? 'Clear' : 'Select All'),
                  ),
                IconButton(
                  icon: const Icon(AppIcons.close),
                  onPressed: _isSending ? null : () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'Search student name or email...',
                prefixIcon: const Icon(AppIcons.search),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                filled: true,
                fillColor: AppColors.background,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : filtered.isEmpty
                ? const Center(child: Text('No students found'))
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (ctx, i) {
                      final student = filtered[i];
                      final isSelected = _selectedStudentIds.contains(
                        student.id,
                      );
                      return CheckboxListTile(
                        value: isSelected,
                        onChanged: _isSending
                            ? null
                            : (val) {
                                setState(() {
                                  if (val == true) {
                                    _selectedStudentIds.add(student.id);
                                  } else {
                                    _selectedStudentIds.remove(student.id);
                                  }
                                });
                              },
                        activeColor: AppColors.primary,
                        controlAffinity: ListTileControlAffinity.trailing,
                        secondary: CircleAvatar(
                          backgroundColor: isSelected
                              ? AppColors.primary
                              : AppColors.primary.withValues(alpha: 0.12),
                          foregroundColor: isSelected
                              ? Colors.white
                              : AppColors.primary,
                          child: Text((student.name ?? 'S')[0].toUpperCase()),
                        ),
                        title: Text(
                          student.name ?? student.email.split('@').first,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          'Std ${student.studentClass ?? "11"}-${student.division ?? "A"}',
                          style: const TextStyle(fontSize: 12),
                        ),
                      );
                    },
                  ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: (_selectedStudentIds.isEmpty || _isSending)
                      ? null
                      : _sendToSelectedStudents,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: _isSending
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(AppIcons.send, size: 18),
                  label: Text(
                    _isSending
                        ? 'Sending...'
                        : _selectedStudentIds.isEmpty
                        ? 'Select Students to Send'
                        : 'Send Test to ${_selectedStudentIds.length} Student${_selectedStudentIds.length == 1 ? '' : 's'}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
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
