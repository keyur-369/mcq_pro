import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mcq_test_app/core/services/pdf_export_service.dart';
import 'package:mcq_test_app/core/services/supabase_service.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/core/widgets/test_schedule_dialog.dart';
import 'package:mcq_test_app/features/teacher/screens/question_preview_screen.dart';
import 'package:mcq_test_app/features/teacher/theme/teacher_arctic_palette.dart';
import 'package:mcq_test_app/features/teacher/widgets/teacher_arctic_components.dart';
import 'package:mcq_test_app/models/app_user.dart';
import 'package:mcq_test_app/models/test.dart';

/// Displays Teacher's Published or Draft tests in the Arctic Ice design system.
///
/// Works seamlessly both embedded inside [TeacherWebShell] (Desktop/Tablet) and
/// as a standalone route (`TeacherPageScaffold`). Preserves Question Editor
/// navigation, test code copy, PDF question paper export, schedule / instant
/// publishing controls, and 1-click class / individual chat sharing.
class TeacherTestsScreen extends StatefulWidget {
  final String status; // 'draft' or 'published'
  final bool skipInitialLoad;
  final List<Test>? initialTests;
  final VoidCallback? onBack;

  const TeacherTestsScreen({
    super.key,
    required this.status,
    this.skipInitialLoad = false,
    this.initialTests,
    this.onBack,
  });

  @override
  State<TeacherTestsScreen> createState() => _TeacherTestsScreenState();
}

class _TeacherTestsScreenState extends State<TeacherTestsScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';
  String _scheduleFilter = 'all'; // 'all', 'scheduled', 'live'
  String? _subjectFilter;
  List<Test>? _cachedTests;
  bool _isLoading = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    if (widget.skipInitialLoad) {
      _cachedTests = widget.initialTests ?? const [];
    } else {
      _loadTests();
    }
  }

  @override
  void didUpdateWidget(covariant TeacherTestsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.status != widget.status) {
      _scheduleFilter = 'all';
      _subjectFilter = null;
      _searchQuery = '';
      _searchCtrl.clear();
      if (!widget.skipInitialLoad) {
        _loadTests();
      }
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadTests() async {
    final supabase = SupabaseService();
    final user = supabase.currentUser;
    if (user == null) {
      setState(() {
        _cachedTests = const [];
        _isLoading = false;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final all = await supabase.getTeacherTests(user.id);
      if (mounted) {
        setState(() {
          _cachedTests = all;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loadError = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _changeSchedule(Test test) async {
    final choice = await TestSendModeDialog.show(
      context,
      initialSchedule: test.scheduledAt,
    );
    if (choice == null || !mounted) return;

    try {
      final DateTime? newSchedule = choice.isInstant
          ? null
          : choice.scheduledAt;
      await SupabaseService().updateTestSchedule(test.id, newSchedule);
      if (!mounted) return;
      showTeacherToast(
        context,
        choice.isInstant
            ? 'Test is now open immediately!'
            : 'Test scheduled for ${TestScheduleHelper.formatDateTime(newSchedule!)}',
        isSuccess: true,
      );
      await _loadTests();
    } catch (e) {
      if (mounted) {
        showTeacherToast(
          context,
          'Could not update schedule: $e',
          isError: true,
        );
      }
    }
  }

  Future<void> _openTestEditor(Test test) async {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: TeacherArcticPalette.primaryNavy.withValues(alpha: 0.4),
      builder: (_) => Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
          decoration: BoxDecoration(
            color: TeacherArcticPalette.cardBackground,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: TeacherArcticPalette.cardBorder),
            boxShadow: TeacherArcticPalette.dialogShadow,
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: TeacherArcticPalette.primaryTeal,
                ),
              ),
              SizedBox(width: 14),
              Text(
                'Loading questions...',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: TeacherArcticPalette.primaryText,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    try {
      final questions = await SupabaseService().getTestQuestions(test.id);
      if (!mounted) return;
      Navigator.pop(context); // Close loading dialog
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => QuestionPreviewScreen(test: test, questions: questions),
        ),
      );
      if (!widget.skipInitialLoad) {
        _loadTests();
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context);
        showTeacherToast(context, 'Error loading test: $e', isError: true);
      }
    }
  }

  Future<void> _downloadPdf(Test test) async {
    showTeacherToast(context, 'Generating PDF for ${test.subject}...');
    try {
      final questions = await SupabaseService().getTestQuestions(test.id);
      final path = await PdfExportService.generateAndSaveTestPaperPdf(
        test: test,
        questions: questions,
        includeAnswerKey: true,
      );
      if (mounted && path != null) {
        showTeacherToast(context, 'PDF downloaded: $path', isSuccess: true);
      }
    } catch (e) {
      if (mounted) {
        showTeacherToast(context, 'Error: $e', isError: true);
      }
    }
  }

  void _showShareTestSheet(Test test) {
    final divStr =
        (test.division != null &&
            test.division!.isNotEmpty &&
            test.division!.toUpperCase() != 'ALL')
        ? '-${test.division}'
        : '';

    final isWide = MediaQuery.sizeOf(context).width >= 700;
    final supabase = SupabaseService();

    if (isWide) {
      showDialog<void>(
        context: context,
        barrierColor: TeacherArcticPalette.primaryNavy.withValues(alpha: 0.45),
        builder: (_) => Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: _TeacherShareTestBottomSheet(
              test: test,
              divStr: divStr,
              supabase: supabase,
              asDialog: true,
            ),
          ),
        ),
      );
      return;
    }

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _TeacherShareTestBottomSheet(
        test: test,
        divStr: divStr,
        supabase: supabase,
      ),
    );
  }

  void _copyCode(String code) {
    Clipboard.setData(ClipboardData(text: code));
    showTeacherToast(context, 'Code "$code" copied!', isSuccess: true);
  }

  @override
  Widget build(BuildContext context) {
    final isDraft = widget.status == 'draft';
    final title = isDraft ? 'Draft Tests' : 'Published Tests';
    final subtitle = isDraft
        ? 'Continue editing draft tests and publish when ready'
        : 'Manage active & scheduled tests, download PDFs, and share to chat';

    return TeacherPageScaffold(
      title: title,
      subtitle: subtitle,
      headerIcon: isDraft ? AppIcons.editNote : AppIcons.assignmentDone,
      onBack: widget.onBack,
      onRefresh: _loadTests,
      body: _buildBody(isDraft),
    );
  }

  Widget _buildBody(bool isDraft) {
    if (_isLoading && _cachedTests == null) {
      return const Center(
        child: CircularProgressIndicator(
          color: TeacherArcticPalette.primaryTeal,
        ),
      );
    }

    if (_loadError != null && _cachedTests == null) {
      return TeacherEmptyStatePanel(
        icon: AppIcons.error,
        title: 'Unable to load tests',
        message: _loadError!,
        isError: true,
        actionLabel: 'Retry',
        onAction: _loadTests,
      );
    }

    final statusFiltered = (_cachedTests ?? const [])
        .where((t) => t.status.name == widget.status)
        .toList();

    final subjects = statusFiltered.map((t) => t.subject).toSet().toList()
      ..sort();

    final filtered = statusFiltered.where((t) {
      if (!isDraft) {
        if (_scheduleFilter == 'scheduled' && !t.isScheduledInFuture) {
          return false;
        }
        if (_scheduleFilter == 'live' && t.isScheduledInFuture) return false;
      }
      if (_subjectFilter != null && t.subject != _subjectFilter) return false;
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final hay =
            '${t.title ?? ''} ${t.topic} ${t.subject} ${t.testCode ?? ''} Std ${t.studentClass}'
                .toLowerCase();
        if (!hay.contains(q)) return false;
      }
      return true;
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildFilterToolbar(isDraft, statusFiltered.length, subjects),
        const SizedBox(height: TeacherArcticPalette.s12),
        Expanded(
          child: filtered.isEmpty
              ? TeacherEmptyStatePanel(
                  icon: isDraft ? AppIcons.editNote : AppIcons.assignmentDone,
                  title: statusFiltered.isEmpty
                      ? 'No ${widget.status} tests yet'
                      : 'No matching tests',
                  message: statusFiltered.isEmpty
                      ? (isDraft
                            ? 'Save any generated test as Draft to refine questions later.'
                            : 'Published tests will appear here once shared or live.')
                      : 'Try clearing your search or filter selections.',
                )
              : LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth >= 980) {
                      return _buildDesktopTable(filtered, isDraft);
                    }
                    return ListView.separated(
                      padding: const EdgeInsets.only(bottom: 24),
                      itemCount: filtered.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 12),
                      itemBuilder: (context, i) =>
                          _buildMobileCard(filtered[i], isDraft),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildFilterToolbar(
    bool isDraft,
    int totalCount,
    List<String> subjects,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: TeacherArcticPalette.cardBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: TeacherArcticPalette.cardBorder),
        boxShadow: TeacherArcticPalette.cardShadow,
      ),
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 220, maxWidth: 320),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _searchQuery = v.trim()),
              decoration: TeacherArcticPalette.inputDecoration(
                hintText: 'Search test title, topic, or code...',
                prefixIcon: AppIcons.search,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
              ),
            ),
          ),
          if (!isDraft) ...[
            TeacherChoiceChip(
              label: 'All ($totalCount)',
              selected: _scheduleFilter == 'all',
              onTap: () => setState(() => _scheduleFilter = 'all'),
            ),
            TeacherChoiceChip(
              label: 'Live Now',
              selected: _scheduleFilter == 'live',
              accentColor: TeacherArcticPalette.successGreen,
              onTap: () => setState(() => _scheduleFilter = 'live'),
            ),
            TeacherChoiceChip(
              label: 'Scheduled',
              selected: _scheduleFilter == 'scheduled',
              accentColor: TeacherArcticPalette.primaryTeal,
              onTap: () => setState(() => _scheduleFilter = 'scheduled'),
            ),
          ],
          if (subjects.length > 1)
            ...subjects.map(
              (sub) => TeacherChoiceChip(
                label: sub,
                selected: _subjectFilter == sub,
                onTap: () => setState(
                  () => _subjectFilter = _subjectFilter == sub ? null : sub,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDesktopTable(List<Test> tests, bool isDraft) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: TeacherArcticPalette.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: TeacherArcticPalette.cardBorder),
        boxShadow: TeacherArcticPalette.cardShadow,
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            decoration: const BoxDecoration(
              color: TeacherArcticPalette.softSurface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
              border: Border(
                bottom: BorderSide(color: TeacherArcticPalette.cardBorder),
              ),
            ),
            child: const Row(
              children: [
                Expanded(
                  flex: 4,
                  child: Text(
                    'TEST & TOPIC',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                      color: TeacherArcticPalette.secondaryText,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    'CLASS SCOPE',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                      color: TeacherArcticPalette.secondaryText,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    'STATUS / SCHEDULE',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                      color: TeacherArcticPalette.secondaryText,
                    ),
                  ),
                ),
                SizedBox(
                  width: 268,
                  child: Text(
                    'ACTIONS',
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                      color: TeacherArcticPalette.secondaryText,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              itemCount: tests.length,
              separatorBuilder: (context, index) => const Divider(
                height: 1,
                color: TeacherArcticPalette.rowDivider,
              ),
              itemBuilder: (context, i) => _buildDesktopRow(tests[i], isDraft),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopRow(Test test, bool isDraft) {
    final accent = isDraft
        ? TeacherArcticPalette.warningAmber
        : TeacherArcticPalette.primaryTeal;
    final hasTitle = test.title != null && test.title!.isNotEmpty;
    final primaryHeading = hasTitle ? test.title! : test.subject;
    final secondaryText = hasTitle
        ? '${test.subject} • ${test.topic}'
        : test.topic;
    final divStr = (test.division ?? '').isNotEmpty &&
            test.division!.toUpperCase() != 'ALL'
        ? '-${test.division}'
        : '';

    return InkWell(
      onTap: () => _openTestEditor(test),
      hoverColor: TeacherArcticPalette.rowHover,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        child: Row(
          children: [
            Expanded(
              flex: 4,
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.11),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      isDraft ? AppIcons.editNote : AppIcons.assignmentDone,
                      color: accent,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          primaryHeading,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: TeacherArcticPalette.primaryText,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          secondaryText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: TeacherArcticPalette.secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Std ${test.studentClass}$divStr • ${test.medium}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: TeacherArcticPalette.primaryText,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${test.duration} mins • ${test.level}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: TeacherArcticPalette.secondaryText,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isDraft)
                    const TeacherStatusBadge(
                      label: 'Draft',
                      foreground: TeacherArcticPalette.warningAmber,
                      background: TeacherArcticPalette.warningBg,
                    )
                  else if (test.isScheduledInFuture)
                    TeacherStatusBadge(
                      icon: AppIcons.schedule,
                      label: TestScheduleHelper.formatDateTime(
                        test.scheduledAt!,
                      ),
                      foreground: TeacherArcticPalette.primaryBlue,
                      background: TeacherArcticPalette.lightCyan,
                    )
                  else
                    const TeacherStatusBadge(
                      icon: AppIcons.checkCircle,
                      label: 'Open / Live',
                      foreground: TeacherArcticPalette.successGreen,
                      background: TeacherArcticPalette.successBg,
                    ),
                  if (test.testCode != null && test.testCode!.isNotEmpty) ...[
                    const SizedBox(height: 5),
                    InkWell(
                      onTap: () => _copyCode(test.testCode!),
                      borderRadius: BorderRadius.circular(6),
                      child: Text(
                        'Code: ${test.testCode} (copy)',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: TeacherArcticPalette.primaryTeal,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            SizedBox(
              width: 268,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  IconButton(
                    onPressed: () => _openTestEditor(test),
                    tooltip: 'Open Editor',
                    icon: const Icon(
                      AppIcons.edit,
                      size: 18,
                      color: TeacherArcticPalette.primaryTeal,
                    ),
                  ),
                  if (!isDraft) ...[
                    IconButton(
                      onPressed: () => _changeSchedule(test),
                      tooltip: test.isScheduledInFuture
                          ? 'Change Schedule'
                          : 'Schedule Test Time',
                      icon: const Icon(
                        AppIcons.schedule,
                        size: 18,
                        color: TeacherArcticPalette.primaryBlue,
                      ),
                    ),
                    IconButton(
                      onPressed: () => _downloadPdf(test),
                      tooltip: 'Download PDF',
                      icon: const Icon(
                        AppIcons.pdf,
                        size: 18,
                        color: TeacherArcticPalette.errorRed,
                      ),
                    ),
                    const SizedBox(width: 4),
                    ElevatedButton.icon(
                      onPressed: () => _showShareTestSheet(test),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: TeacherArcticPalette.primaryTeal,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 8,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(AppIcons.share, size: 15),
                      label: const Text(
                        'Share',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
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

  Widget _buildMobileCard(Test test, bool isDraft) {
    final accent = isDraft
        ? TeacherArcticPalette.warningAmber
        : TeacherArcticPalette.primaryTeal;
    final hasTitle = test.title != null && test.title!.isNotEmpty;
    final divStr = (test.division ?? '').isNotEmpty &&
            test.division!.toUpperCase() != 'ALL'
        ? '-${test.division}'
        : '';

    return Container(
      decoration: BoxDecoration(
        color: TeacherArcticPalette.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: TeacherArcticPalette.cardBorder),
        boxShadow: TeacherArcticPalette.cardShadow,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: () => _openTestEditor(test),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.11),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        isDraft ? AppIcons.editNote : AppIcons.assignmentDone,
                        color: accent,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            hasTitle ? test.title! : test.subject,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: TeacherArcticPalette.primaryText,
                            ),
                          ),
                          Text(
                            hasTitle
                                ? '${test.subject} • ${test.topic}'
                                : test.topic,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: TeacherArcticPalette.secondaryText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: TeacherArcticPalette.secondaryText,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    TeacherStatusBadge(
                      label: 'Std ${test.studentClass}$divStr',
                      foreground: TeacherArcticPalette.primaryBlue,
                      background: TeacherArcticPalette.softSurface,
                    ),
                    TeacherStatusBadge(
                      label: '${test.duration} mins',
                      foreground: TeacherArcticPalette.primaryText,
                      background: TeacherArcticPalette.softSurface,
                    ),
                    TeacherStatusBadge(
                      label: test.medium,
                      foreground: TeacherArcticPalette.secondaryText,
                      background: TeacherArcticPalette.softSurface,
                    ),
                    if (!isDraft)
                      TeacherStatusBadge(
                        icon: test.isScheduledInFuture
                            ? AppIcons.schedule
                            : AppIcons.checkCircle,
                        label: test.isScheduledInFuture
                            ? TestScheduleHelper.formatDateTime(
                                test.scheduledAt!,
                              )
                            : 'Open / Live',
                        foreground: test.isScheduledInFuture
                            ? TeacherArcticPalette.primaryBlue
                            : TeacherArcticPalette.successGreen,
                        background: test.isScheduledInFuture
                            ? TeacherArcticPalette.lightCyan
                            : TeacherArcticPalette.successBg,
                      ),
                  ],
                ),
                if (test.testCode != null && test.testCode!.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  InkWell(
                    onTap: () => _copyCode(test.testCode!),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: TeacherArcticPalette.lightCyan,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: TeacherArcticPalette.cardBorder,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            AppIcons.vpnKey,
                            size: 13.5,
                            color: TeacherArcticPalette.primaryTeal,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            test.testCode!,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                              letterSpacing: 1.5,
                              color: TeacherArcticPalette.primaryNavy,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Icon(
                            AppIcons.copy,
                            size: 13,
                            color: TeacherArcticPalette.primaryTeal,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                if (!isDraft) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _changeSchedule(test),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: TeacherArcticPalette.primaryBlue,
                            side: const BorderSide(
                              color: TeacherArcticPalette.cardBorder,
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 9),
                          ),
                          icon: const Icon(AppIcons.schedule, size: 15),
                          label: Text(
                            test.isScheduledInFuture
                                ? 'Reschedule'
                                : 'Schedule',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _downloadPdf(test),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: TeacherArcticPalette.errorRed,
                            side: const BorderSide(
                              color: TeacherArcticPalette.cardBorder,
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 9),
                          ),
                          icon: const Icon(AppIcons.pdf, size: 15),
                          label: const Text(
                            'PDF',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _showShareTestSheet(test),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: TeacherArcticPalette.primaryTeal,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 9),
                          ),
                          icon: const Icon(AppIcons.share, size: 15),
                          label: const Text(
                            'Share',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// Share Test to Chat Sheet / Dialog
// =============================================================================

class _TeacherShareTestBottomSheet extends StatefulWidget {
  final Test test;
  final String divStr;
  final SupabaseService supabase;
  final bool asDialog;

  const _TeacherShareTestBottomSheet({
    required this.test,
    required this.divStr,
    required this.supabase,
    this.asDialog = false,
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
        final divLabel = (targetDivs != null && targetDivs.isNotEmpty)
            ? 'Div ${(targetDivs..sort()).join(', ')}'
            : (widget.divStr.isNotEmpty ? widget.divStr : 'All Divisions');
        Navigator.pop(context);
        showTeacherToast(
          context,
          count > 0
              ? 'Sent test card to $count students in Std ${widget.test.studentClass} ($divLabel)!'
              : 'No matching students enrolled in Std ${widget.test.studentClass} ($divLabel).',
          isSuccess: count > 0,
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isBroadcasting = false);
        showTeacherToast(context, 'Failed to broadcast: $e', isError: true);
      }
    }
  }

  void _openStudentPicker() {
    Navigator.pop(context);
    if (widget.asDialog) {
      showDialog<void>(
        context: context,
        barrierColor: TeacherArcticPalette.primaryNavy.withValues(alpha: 0.45),
        builder: (_) => Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540, maxHeight: 620),
            child: _TeacherStudentPickerModal(
              test: widget.test,
              supabase: widget.supabase,
              asDialog: true,
            ),
          ),
        ),
      );
      return;
    }

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _TeacherStudentPickerModal(
        test: widget.test,
        supabase: widget.supabase,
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
        color: TeacherArcticPalette.cardBackground,
        borderRadius: widget.asDialog
            ? BorderRadius.circular(20)
            : const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border.all(color: TeacherArcticPalette.cardBorder),
        boxShadow: TeacherArcticPalette.dialogShadow,
      ),
      padding: EdgeInsets.fromLTRB(20, widget.asDialog ? 20 : 12, 20, 22),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!widget.asDialog)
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
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: TeacherArcticPalette.lightCyan,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  AppIcons.share,
                  color: TeacherArcticPalette.primaryTeal,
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
                        fontSize: 17.5,
                        fontWeight: FontWeight.w800,
                        color: TeacherArcticPalette.primaryText,
                      ),
                    ),
                    Text(
                      (t.title != null && t.title!.isNotEmpty)
                          ? '${t.subject}: ${t.title}'
                          : '${t.subject}: ${t.topic}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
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
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 16),
          InkWell(
            onTap: _isBroadcasting ? null : _broadcastToClass,
            borderRadius: BorderRadius.circular(14),
            child: Ink(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: TeacherArcticPalette.softSurface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: TeacherArcticPalette.primaryTeal.withValues(alpha: 0.4),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: TeacherArcticPalette.primaryTeal,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          AppIcons.campaign,
                          color: Colors.white,
                          size: 21,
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
                                    'Broadcast to Std ${t.studentClass} ($divLabel)',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      color: TeacherArcticPalette.primaryText,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const TeacherStatusBadge(
                                  label: '1-Click',
                                  foreground: TeacherArcticPalette.successGreen,
                                  background: TeacherArcticPalette.successBg,
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            const Text(
                              'Sends interactive test card to students in selected division(s).',
                              style: TextStyle(
                                fontSize: 12,
                                color: TeacherArcticPalette.secondaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (_isBroadcasting)
                        const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: TeacherArcticPalette.primaryTeal,
                          ),
                        )
                      else
                        const Icon(
                          AppIcons.send,
                          size: 18,
                          color: TeacherArcticPalette.primaryTeal,
                        ),
                    ],
                  ),
                  if (_availableDivisions.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Text(
                          'Divisions:',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: TeacherArcticPalette.secondaryText,
                          ),
                        ),
                        TeacherChoiceChip(
                          label: 'All',
                          selected: isAll,
                          onTap: () =>
                              setState(() => _selectedDivisions.clear()),
                        ),
                        ..._availableDivisions.map((div) {
                          final isSelected =
                              !isAll && _selectedDivisions.contains(div);
                          return TeacherChoiceChip(
                            label: div,
                            selected: isSelected,
                            onTap: () {
                              setState(() {
                                if (isAll) {
                                  _selectedDivisions = {div};
                                } else if (_selectedDivisions.contains(div)) {
                                  _selectedDivisions.remove(div);
                                } else {
                                  _selectedDivisions.add(div);
                                  if (_selectedDivisions.length ==
                                      _availableDivisions.length) {
                                    _selectedDivisions.clear();
                                  }
                                }
                              });
                            },
                          );
                        }),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          InkWell(
            onTap: _isBroadcasting ? null : _openStudentPicker,
            borderRadius: BorderRadius.circular(14),
            child: Ink(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: TeacherArcticPalette.cardBackground,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: TeacherArcticPalette.cardBorder),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: TeacherArcticPalette.lightCyan,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      AppIcons.personSearch,
                      color: TeacherArcticPalette.primaryBlue,
                      size: 21,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Send to Specific Students',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: TeacherArcticPalette.primaryText,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Select individual students from your class roster.',
                          style: TextStyle(
                            fontSize: 12,
                            color: TeacherArcticPalette.secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    AppIcons.forwardChevron,
                    size: 16,
                    color: TeacherArcticPalette.secondaryText,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TeacherStudentPickerModal extends StatefulWidget {
  final Test test;
  final SupabaseService supabase;
  final bool asDialog;

  const _TeacherStudentPickerModal({
    required this.test,
    required this.supabase,
    this.asDialog = false,
  });

  @override
  State<_TeacherStudentPickerModal> createState() =>
      _TeacherStudentPickerModalState();
}

class _TeacherStudentPickerModalState
    extends State<_TeacherStudentPickerModal> {
  List<AppUser> _students = [];
  bool _isLoading = true;
  bool _isSending = false;
  String _query = '';
  final Set<String> _selectedStudentIds = {};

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
        final scheduleNote = scheduledAt != null
            ? ' (Scheduled for ${TestScheduleHelper.formatDateTime(scheduledAt)})'
            : '';
        Navigator.pop(context);
        showTeacherToast(
          context,
          'Test sent to $sentCount selected student${sentCount == 1 ? '' : 's'}$scheduleNote!',
          isSuccess: true,
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSending = false);
        showTeacherToast(context, 'Failed to send: $e', isError: true);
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Select Students',
                        style: TextStyle(
                          fontSize: 17.5,
                          fontWeight: FontWeight.w800,
                          color: TeacherArcticPalette.primaryText,
                        ),
                      ),
                      Text(
                        'Send interactive test card to student chat',
                        style: TextStyle(
                          fontSize: 12,
                          color: TeacherArcticPalette.secondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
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
                    child: Text(
                      allFilteredSelected ? 'Deselect All' : 'Select All',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: TeacherArcticPalette.primaryTeal,
                      ),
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
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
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
                    title: 'No matching students',
                    message: 'No students matched your search criteria.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                    itemCount: filtered.length,
                    separatorBuilder: (context, index) =>
                        const Divider(height: 1, color: TeacherArcticPalette.rowDivider),
                    itemBuilder: (context, i) {
                      final s = filtered[i];
                      final isChecked = _selectedStudentIds.contains(s.id);
                      final displayName =
                          (s.name != null && s.name!.trim().isNotEmpty)
                          ? s.name!.trim()
                          : s.email;
                      return CheckboxListTile(
                        value: isChecked,
                        activeColor: TeacherArcticPalette.primaryTeal,
                        onChanged: _isSending
                            ? null
                            : (val) {
                                setState(() {
                                  if (val == true) {
                                    _selectedStudentIds.add(s.id);
                                  } else {
                                    _selectedStudentIds.remove(s.id);
                                  }
                                });
                              },
                        title: Text(
                          displayName,
                          style: const TextStyle(
                            fontSize: 14,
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
                        secondary: CircleAvatar(
                          backgroundColor: isChecked
                              ? TeacherArcticPalette.primaryTeal
                              : TeacherArcticPalette.lightCyan,
                          child: Text(
                            displayName[0].toUpperCase(),
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: isChecked
                                  ? Colors.white
                                  : TeacherArcticPalette.primaryNavy,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
            decoration: const BoxDecoration(
              color: TeacherArcticPalette.softSurface,
              border: Border(
                top: BorderSide(color: TeacherArcticPalette.cardBorder),
              ),
            ),
            child: Row(
              children: [
                Text(
                  '${_selectedStudentIds.length} selected',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: TeacherArcticPalette.primaryNavy,
                  ),
                ),
                const Spacer(),
                ElevatedButton.icon(
                  onPressed: (_selectedStudentIds.isEmpty || _isSending)
                      ? null
                      : _sendToSelectedStudents,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: TeacherArcticPalette.primaryTeal,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                  ),
                  icon: _isSending
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(AppIcons.send, size: 16),
                  label: Text(
                    _isSending ? 'Sending...' : 'Schedule & Send Test',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
