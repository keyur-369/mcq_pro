import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mcq_test_app/core/services/supabase_service.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/features/student/screens/result_screen.dart';
import 'package:mcq_test_app/features/teacher/theme/teacher_arctic_palette.dart';
import 'package:mcq_test_app/features/teacher/widgets/teacher_arctic_components.dart';
import 'package:mcq_test_app/models/test.dart';

/// Displays student exam submissions & analytics in the Arctic Ice theme.
///
/// Preserves existing score threshold logic (`score < 5` for Students Needing
/// Support), Class/Group filters, Search by student name, and one-tap PDF /
/// Question Paper Review navigation via [ResultScreen].
class TeacherResultsScreen extends StatefulWidget {
  final bool skipInitialLoad;
  final List<Map<String, dynamic>>? initialAttempts;
  final VoidCallback? onBack;

  const TeacherResultsScreen({
    super.key,
    this.skipInitialLoad = false,
    this.initialAttempts,
    this.onBack,
  });

  @override
  State<TeacherResultsScreen> createState() => _TeacherResultsScreenState();
}

class _TeacherResultsScreenState extends State<TeacherResultsScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';
  String _selectedClass = 'All';
  String _selectedGroup = 'All';
  bool _onlyNeedsSupport = false;

  List<Map<String, dynamic>>? _attempts;
  bool _isLoading = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    if (widget.skipInitialLoad) {
      _attempts = widget.initialAttempts ?? const [];
    } else {
      _loadAttempts();
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAttempts() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final list = await SupabaseService().getTeacherTestAttempts();
      if (mounted) {
        setState(() {
          _attempts = list;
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

  List<Map<String, dynamic>> get _filteredAttempts {
    final all = _attempts ?? const [];
    return all.where((attempt) {
      final userData = attempt['users'] as Map<String, dynamic>? ?? {};
      final studentName =
          (userData['name'] ?? userData['email'] ?? '')
              .toString()
              .toLowerCase();
      final studentClass = (userData['class'] ?? '').toString();
      final studentGroup = (userData['student_group'] ?? '').toString();
      final score = attempt['score'] as int? ?? 0;

      final matchesSearch = studentName.contains(_searchQuery);
      final matchesClass =
          _selectedClass == 'All' || studentClass == _selectedClass;
      final matchesGroup =
          _selectedGroup == 'All' || studentGroup == _selectedGroup;
      final matchesSupport = !_onlyNeedsSupport || score < 5;

      return matchesSearch && matchesClass && matchesGroup && matchesSupport;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return TeacherPageScaffold(
      title: 'Performance Analytics',
      subtitle: 'Inspect student attempts, review answers & export PDFs',
      headerIcon: AppIcons.analytics,
      onBack: widget.onBack,
      onRefresh: widget.skipInitialLoad ? null : _loadAttempts,
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading && _attempts == null) {
      return const Center(
        child: CircularProgressIndicator(
          color: TeacherArcticPalette.primaryTeal,
        ),
      );
    }

    if (_loadError != null && _attempts == null) {
      return TeacherEmptyStatePanel(
        icon: AppIcons.error,
        title: 'Unable to load analytics',
        message: _loadError!,
        isError: true,
        actionLabel: 'Retry',
        onAction: _loadAttempts,
      );
    }

    final filtered = _filteredAttempts;
    final supportCount = filtered
        .where((a) => (a['score'] as int? ?? 0) < 5)
        .length;
    final avgScore = filtered.isEmpty
        ? 0.0
        : filtered
                  .map((a) => (a['score'] as int? ?? 0).toDouble())
                  .reduce((a, b) => a + b) /
              filtered.length;
    final hasActiveFilters =
        _searchQuery.isNotEmpty ||
        _selectedClass != 'All' ||
        _selectedGroup != 'All' ||
        _onlyNeedsSupport;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isTabletUp = constraints.maxWidth >= 600;
        final isDesktopTable = constraints.maxWidth >= 960;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: isTabletUp ? 0 : 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!isTabletUp) const SizedBox(height: 12),
                  _buildFilters(),
                  const SizedBox(height: TeacherArcticPalette.s12),
                  Row(
                    children: [
                      Expanded(
                        child: TeacherStatCard(
                          icon: AppIcons.assignmentDone,
                          value: '${filtered.length}',
                          label: 'Submissions',
                          accentColor: TeacherArcticPalette.primaryTeal,
                          compact: true,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TeacherStatCard(
                          icon: AppIcons.analytics,
                          value: avgScore.toStringAsFixed(1),
                          label: 'Avg Score',
                          accentColor: TeacherArcticPalette.primaryBlue,
                          compact: true,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TeacherStatCard(
                          icon: AppIcons.warning,
                          value: '$supportCount',
                          label: 'Need Support',
                          accentColor: supportCount > 0
                              ? TeacherArcticPalette.errorRed
                              : TeacherArcticPalette.successGreen,
                          compact: true,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: TeacherArcticPalette.s12),
            Expanded(
              child: filtered.isEmpty
                  ? Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: isTabletUp ? 0 : 16,
                      ),
                      child: TeacherEmptyStatePanel(
                        icon: hasActiveFilters
                            ? AppIcons.searchOff
                            : AppIcons.assignmentOutline,
                        title: hasActiveFilters
                            ? 'No matching results'
                            : 'No student attempts yet',
                        message: hasActiveFilters
                            ? 'Try a different student name, or clear the filters above.'
                            : 'Results appear here as soon as students submit a test.',
                      ),
                    )
                  : isDesktopTable
                  ? _buildDesktopTable(filtered)
                  : ListView.separated(
                      padding: EdgeInsets.fromLTRB(
                        isTabletUp ? 0 : 16,
                        4,
                        isTabletUp ? 0 : 16,
                        24,
                      ),
                      itemCount: filtered.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 10),
                      itemBuilder: (context, i) =>
                          _buildAttemptCard(filtered[i]),
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildFilters() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: TeacherArcticPalette.cardBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: TeacherArcticPalette.cardBorder),
        boxShadow: TeacherArcticPalette.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 220, maxWidth: 320),
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (v) =>
                      setState(() => _searchQuery = v.toLowerCase()),
                  decoration: TeacherArcticPalette.inputDecoration(
                    hintText: 'Search student name...',
                    prefixIcon: AppIcons.search,
                  ),
                ),
              ),
              SizedBox(
                width: 168,
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedClass,
                  isExpanded: true,
                  decoration: TeacherArcticPalette.inputDecoration(
                    hintText: 'Class',
                    labelText: 'Class',
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                  items: ['All', '11', '12']
                      .map(
                        (e) => DropdownMenuItem(
                          value: e,
                          child: Text(
                            e == 'All' ? 'All Classes' : 'Std $e',
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedClass = val);
                  },
                ),
              ),
              SizedBox(
                width: 168,
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedGroup,
                  isExpanded: true,
                  decoration: TeacherArcticPalette.inputDecoration(
                    hintText: 'Group',
                    labelText: 'Group',
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                  items: ['All', 'Biology', 'Maths']
                      .map(
                        (e) => DropdownMenuItem(
                          value: e,
                          child: Text(
                            e == 'All' ? 'All Groups' : e,
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedGroup = val);
                  },
                ),
              ),
              FilterChip(
                label: Text(
                  'Students Needing Support (<50%)',
                  style: TextStyle(
                    color: _onlyNeedsSupport
                        ? TeacherArcticPalette.errorRed
                        : TeacherArcticPalette.secondaryText,
                    fontWeight: _onlyNeedsSupport
                        ? FontWeight.w800
                        : FontWeight.w600,
                    fontSize: 12.5,
                  ),
                ),
                selected: _onlyNeedsSupport,
                onSelected: (val) => setState(() => _onlyNeedsSupport = val),
                selectedColor: TeacherArcticPalette.errorBg,
                checkmarkColor: TeacherArcticPalette.errorRed,
                backgroundColor: TeacherArcticPalette.softSurface,
                side: BorderSide(
                  color: _onlyNeedsSupport
                      ? TeacherArcticPalette.errorBorder
                      : TeacherArcticPalette.cardBorder,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(11),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopTable(List<Map<String, dynamic>> attempts) {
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
                  flex: 3,
                  child: Text(
                    'STUDENT & ROLL NO',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                      color: TeacherArcticPalette.secondaryText,
                    ),
                  ),
                ),
                Expanded(
                  flex: 4,
                  child: Text(
                    'SUBJECT & TOPIC',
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
                    'DATE',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                      color: TeacherArcticPalette.secondaryText,
                    ),
                  ),
                ),
                SizedBox(
                  width: 90,
                  child: Text(
                    'SCORE',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                      color: TeacherArcticPalette.secondaryText,
                    ),
                  ),
                ),
                SizedBox(
                  width: 145,
                  child: Text(
                    'REPORT',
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
              itemCount: attempts.length,
              separatorBuilder: (context, index) => const Divider(
                height: 1,
                color: TeacherArcticPalette.rowDivider,
              ),
              itemBuilder: (context, i) => _buildDesktopAttemptRow(attempts[i]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopAttemptRow(Map<String, dynamic> attempt) {
    final testData = attempt['tests'];
    final userData = attempt['users'];
    if (testData == null) return const SizedBox.shrink();

    final attemptId = attempt['id'] as String;
    final testId = testData['id'] as String;
    final subject = testData['subject'] as String? ?? 'Unknown Subject';
    final topic = testData['topic'] as String? ?? 'Unknown Topic';
    final score = attempt['score'] as int? ?? 0;
    final submittedAtStr = attempt['submitted_at'] as String?;
    final studentDisplayName = userData != null
        ? (userData['name'] ?? userData['email'] ?? 'Unknown').toString()
        : 'Unknown';
    final rollNo = userData != null ? userData['roll_no']?.toString() : null;
    final submittedAt = submittedAtStr != null
        ? DateTime.tryParse(submittedAtStr)
        : null;
    final testModel = testData is Map<String, dynamic>
        ? Test.fromMap(testData)
        : null;

    final scoreColor = score >= 8
        ? TeacherArcticPalette.successGreen
        : (score >= 5
              ? TeacherArcticPalette.primaryTeal
              : TeacherArcticPalette.errorRed);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: score < 5
                        ? TeacherArcticPalette.errorBg
                        : TeacherArcticPalette.lightCyan,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    AppIcons.person,
                    color: score < 5
                        ? TeacherArcticPalette.errorRed
                        : TeacherArcticPalette.primaryTeal,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        studentDisplayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                          color: TeacherArcticPalette.primaryText,
                        ),
                      ),
                      if (rollNo != null && rollNo.isNotEmpty)
                        Text(
                          'Roll #$rollNo',
                          style: const TextStyle(
                            fontSize: 11.5,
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
            flex: 4,
            child: Text(
              '$subject: $topic',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: TeacherArcticPalette.primaryText,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              submittedAt != null
                  ? DateFormat.yMMMd().format(submittedAt.toLocal())
                  : 'Recent',
              style: const TextStyle(
                fontSize: 12.5,
                color: TeacherArcticPalette.secondaryText,
              ),
            ),
          ),
          SizedBox(
            width: 90,
            child: Text(
              '$score pts',
              style: TextStyle(
                color: scoreColor,
                fontWeight: FontWeight.w800,
                fontSize: 15,
              ),
            ),
          ),
          SizedBox(
            width: 145,
            child: Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton(
                onPressed: () => _openResultPreview(
                  context,
                  attemptId,
                  testId,
                  score,
                  test: testModel,
                  studentName: studentDisplayName,
                  rollNumber: rollNo,
                ),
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
                child: const Text(
                  'Review & PDF',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAttemptCard(Map<String, dynamic> attempt) {
    final testData = attempt['tests'];
    final userData = attempt['users'];
    if (testData == null) return const SizedBox.shrink();

    final attemptId = attempt['id'] as String;
    final testId = testData['id'] as String;
    final subject = testData['subject'] as String? ?? 'Unknown Subject';
    final topic = testData['topic'] as String? ?? 'Unknown Topic';
    final score = attempt['score'] as int? ?? 0;
    final submittedAtStr = attempt['submitted_at'] as String?;
    final studentDisplayName = userData != null
        ? (userData['name'] ?? userData['email'] ?? 'Unknown').toString()
        : 'Unknown';
    final rollNo = userData != null ? userData['roll_no']?.toString() : null;
    final submittedAt = submittedAtStr != null
        ? DateTime.tryParse(submittedAtStr)
        : null;
    final testModel = testData is Map<String, dynamic>
        ? Test.fromMap(testData)
        : null;

    final scoreColor = score >= 8
        ? TeacherArcticPalette.successGreen
        : (score >= 5
              ? TeacherArcticPalette.primaryTeal
              : TeacherArcticPalette.errorRed);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: TeacherArcticPalette.cardBackground,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: TeacherArcticPalette.cardBorder),
        boxShadow: TeacherArcticPalette.cardShadow,
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: score < 5
                  ? TeacherArcticPalette.errorBg
                  : TeacherArcticPalette.lightCyan,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(
              AppIcons.person,
              color: score < 5
                  ? TeacherArcticPalette.errorRed
                  : TeacherArcticPalette.primaryTeal,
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
                    Flexible(
                      child: Text(
                        studentDisplayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14.5,
                          color: TeacherArcticPalette.primaryText,
                        ),
                      ),
                    ),
                    if (rollNo != null && rollNo.isNotEmpty) ...[
                      const SizedBox(width: 6),
                      TeacherStatusBadge(
                        label: 'Roll #$rollNo',
                        foreground: TeacherArcticPalette.primaryBlue,
                        background: TeacherArcticPalette.softSurface,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '$subject: $topic',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: TeacherArcticPalette.secondaryText,
                  ),
                ),
                if (submittedAt != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    DateFormat.yMMMd().format(submittedAt.toLocal()),
                    style: const TextStyle(
                      fontSize: 11,
                      color: TeacherArcticPalette.secondaryText,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$score pts',
                style: TextStyle(
                  color: scoreColor,
                  fontWeight: FontWeight.w800,
                  fontSize: 15.5,
                ),
              ),
              const SizedBox(height: 6),
              ElevatedButton(
                onPressed: () => _openResultPreview(
                  context,
                  attemptId,
                  testId,
                  score,
                  test: testModel,
                  studentName: studentDisplayName,
                  rollNumber: rollNo,
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: TeacherArcticPalette.primaryTeal,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 7,
                  ),
                  minimumSize: const Size(0, 32),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Review & PDF',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _openResultPreview(
    BuildContext context,
    String attemptId,
    String testId,
    int score, {
    Test? test,
    String? studentName,
    String? rollNumber,
  }) async {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: TeacherArcticPalette.primaryNavy.withValues(alpha: 0.4),
      builder: (_) => Center(
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: TeacherArcticPalette.cardBackground,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: TeacherArcticPalette.cardBorder),
            boxShadow: TeacherArcticPalette.dialogShadow,
          ),
          child: const CircularProgressIndicator(
            color: TeacherArcticPalette.primaryTeal,
          ),
        ),
      ),
    );

    try {
      final supabase = SupabaseService();
      final questions = await supabase.getTestQuestions(testId);
      final selectedAnswers = await supabase.getAttemptAnswers(attemptId);

      if (context.mounted) {
        Navigator.pop(context);
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ResultScreen(
              score: score,
              total: questions.length,
              questions: questions,
              selectedAnswers: selectedAnswers,
              test: test,
              studentName: studentName,
              rollNumber: rollNumber,
              isTeacher: true,
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context);
        showTeacherToast(context, 'Failed to load: $e', isError: true);
      }
    }
  }
}
