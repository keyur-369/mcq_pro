import 'package:flutter/material.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/core/widgets/test_schedule_dialog.dart';
import 'package:mcq_test_app/features/student/widgets/student_dashboard_components.dart';
import 'package:mcq_test_app/models/test.dart';

/// Arctic Ice Student Tests & Join-a-Test workspace rendered inside the shared
/// web shell content area.
class StudentTestsView extends StatefulWidget {
  const StudentTestsView({
    super.key,
    required this.studentClass,
    required this.studentDivision,
    required this.upcomingTests,
    required this.onJoinCode,
    required this.onTapUpcomingTest,
    required this.onRefreshUpcoming,
    this.formatCountdown,
  });

  final String studentClass;
  final String studentDivision;
  final List<Test> upcomingTests;
  final Future<String?> Function(String code) onJoinCode;
  final ValueChanged<Test> onTapUpcomingTest;
  final Future<void> Function() onRefreshUpcoming;
  final String Function(DateTime target)? formatCountdown;

  @override
  State<StudentTestsView> createState() => _StudentTestsViewState();
}

class _StudentTestsViewState extends State<StudentTestsView> {
  final TextEditingController _codeController = TextEditingController();
  bool _submitting = false;
  String? _inlineError;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final code = _codeController.text.trim();
    if (code.isEmpty) {
      setState(() => _inlineError = 'Please enter a valid test code');
      return;
    }

    setState(() {
      _submitting = true;
      _inlineError = null;
    });

    final err = await widget.onJoinCode(code);
    if (!mounted) return;
    setState(() {
      _submitting = false;
      _inlineError = err;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scrollbar(
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: StudentArcticPalette.lightCyan,
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(color: StudentArcticPalette.cardBorder),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    AppIcons.assignmentDone,
                    size: 22,
                    color: StudentArcticPalette.tealAccent,
                  ),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tests & Assessments',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: StudentArcticPalette.primaryText,
                          letterSpacing: -0.3,
                          fontFamilyFallback: StudentArcticPalette.fontFallback,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Join a test using your teacher code or review upcoming scheduled exams.',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          color: StudentArcticPalette.secondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: widget.onRefreshUpcoming,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: StudentArcticPalette.primaryBlue,
                    backgroundColor: StudentArcticPalette.cardBackground,
                    side: const BorderSide(
                      color: StudentArcticPalette.cardBorder,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                  ),
                  icon: const Icon(AppIcons.refresh, size: 17),
                  label: const Text(
                    'Refresh',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            LayoutBuilder(
              builder: (context, constraints) {
                final twoCol = constraints.maxWidth >= 680;
                final joinCard = _buildJoinTestCard();
                final upcomingCard = _buildUpcomingTestsCard();
                if (!twoCol) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      joinCard,
                      const SizedBox(height: 16),
                      upcomingCard,
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 42, child: joinCard),
                    const SizedBox(width: 18),
                    Expanded(flex: 58, child: upcomingCard),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildJoinTestCard() {
    return Container(
      padding: const EdgeInsets.all(20),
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
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: StudentArcticPalette.lightCyan,
                  borderRadius: BorderRadius.circular(11),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  AppIcons.vpnKey,
                  size: 20,
                  color: StudentArcticPalette.primaryBlue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Join a Test',
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        color: StudentArcticPalette.primaryText,
                      ),
                    ),
                    Text(
                      'Enrolled: Std ${widget.studentClass} \u2022 Div ${widget.studentDivision}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: StudentArcticPalette.secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            'Enter the 6-character code provided by your teacher to start an assessment.',
            style: TextStyle(
              fontSize: 13,
              color: StudentArcticPalette.secondaryText,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _codeController,
            enabled: !_submitting,
            textCapitalization: TextCapitalization.characters,
            onChanged: (_) {
              if (_inlineError != null) {
                setState(() => _inlineError = null);
              }
            },
            onSubmitted: (_) => _submit(),
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 15,
              letterSpacing: 1.5,
              color: StudentArcticPalette.primaryText,
            ),
            decoration: InputDecoration(
              hintText: 'Enter test code',
              errorText: _inlineError,
              prefixIcon: const Icon(
                AppIcons.key,
                size: 18,
                color: StudentArcticPalette.primaryBlue,
              ),
              filled: true,
              fillColor: StudentArcticPalette.pageBackground,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: StudentArcticPalette.cardBorder,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: StudentArcticPalette.cardBorder,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: StudentArcticPalette.tealAccent,
                  width: 1.4,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 44,
            child: ElevatedButton.icon(
              onPressed: _submitting ? null : _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: StudentArcticPalette.primaryNavy,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: _submitting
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
                _submitting ? 'Checking Code...' : 'Join Test',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUpcomingTestsCard() {
    return Container(
      padding: const EdgeInsets.all(20),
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
          Row(
            children: [
              const Icon(
                AppIcons.schedule,
                size: 19,
                color: StudentArcticPalette.tealAccent,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Scheduled & Upcoming Tests',
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    color: StudentArcticPalette.primaryText,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: StudentArcticPalette.lightCyan,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${widget.upcomingTests.length}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: StudentArcticPalette.primaryNavy,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (widget.upcomingTests.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 26),
              decoration: BoxDecoration(
                color: const Color(0xFFF6FBFE),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: StudentArcticPalette.rowDivider),
              ),
              child: const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    AppIcons.eventAvailable,
                    size: 32,
                    color: StudentArcticPalette.tealAccent,
                  ),
                  SizedBox(height: 10),
                  Text(
                    'No scheduled upcoming tests right now',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: StudentArcticPalette.primaryText,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Use a test code on the left when your teacher shares a quiz or check back later.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: StudentArcticPalette.secondaryText,
                    ),
                  ),
                ],
              ),
            )
          else
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < widget.upcomingTests.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  _UpcomingTestTile(
                    test: widget.upcomingTests[i],
                    countdownText:
                        widget.upcomingTests[i].scheduledAt != null &&
                            widget.formatCountdown != null
                        ? widget.formatCountdown!(
                            widget.upcomingTests[i].scheduledAt!,
                          )
                        : '',
                    onTap: () =>
                        widget.onTapUpcomingTest(widget.upcomingTests[i]),
                  ),
                ],
              ],
            ),
        ],
      ),
    );
  }
}

/// Full-page Notifications view inside `StudentWebShell` displaying scheduled
/// tests and unread message alerts without popup overlays.
class StudentNotificationsView extends StatelessWidget {
  const StudentNotificationsView({
    super.key,
    required this.upcomingTests,
    required this.unreadMessagesCount,
    required this.onBackToDashboard,
    required this.onOpenMessages,
    required this.onTapUpcomingTest,
    this.formatCountdown,
  });

  final List<Test> upcomingTests;
  final int unreadMessagesCount;
  final VoidCallback onBackToDashboard;
  final VoidCallback onOpenMessages;
  final ValueChanged<Test> onTapUpcomingTest;
  final String Function(DateTime target)? formatCountdown;

  @override
  Widget build(BuildContext context) {
    final hasAny = upcomingTests.isNotEmpty || unreadMessagesCount > 0;

    return Scrollbar(
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Material(
                  color: StudentArcticPalette.cardBackground,
                  borderRadius: BorderRadius.circular(11),
                  child: InkWell(
                    onTap: onBackToDashboard,
                    borderRadius: BorderRadius.circular(11),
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
                      child: const Icon(
                        AppIcons.arrowBack,
                        size: 19,
                        color: StudentArcticPalette.primaryBlue,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Notifications',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: StudentArcticPalette.primaryText,
                          letterSpacing: -0.3,
                          fontFamilyFallback: StudentArcticPalette.fontFallback,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Scheduled test reminders and unread faculty messages.',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          color: StudentArcticPalette.secondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            if (!hasAny)
              Container(
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  color: StudentArcticPalette.cardBackground,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: StudentArcticPalette.cardBorder),
                  boxShadow: StudentArcticPalette.cardShadow,
                ),
                child: const Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.notifications_none_rounded,
                      size: 40,
                      color: StudentArcticPalette.tealAccent,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'You are all caught up',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: StudentArcticPalette.primaryText,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'New test schedules and faculty messages will appear here.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: StudentArcticPalette.secondaryText,
                      ),
                    ),
                  ],
                ),
              )
            else ...[
              if (unreadMessagesCount > 0) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: StudentArcticPalette.cardBackground,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: StudentArcticPalette.cardBorder),
                    boxShadow: StudentArcticPalette.cardShadow,
                  ),
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: StudentArcticPalette.lightCyan,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        AppIcons.chatUnreadOutline,
                        color: StudentArcticPalette.tealAccent,
                      ),
                    ),
                    title: Text(
                      '$unreadMessagesCount unread teacher message${unreadMessagesCount == 1 ? '' : 's'}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: StudentArcticPalette.primaryText,
                      ),
                    ),
                    subtitle: const Text(
                      'Open Chat with Teacher to read and reply.',
                      style: TextStyle(
                        color: StudentArcticPalette.secondaryText,
                      ),
                    ),
                    trailing: FilledButton(
                      onPressed: onOpenMessages,
                      style: FilledButton.styleFrom(
                        backgroundColor: StudentArcticPalette.primaryBlue,
                      ),
                      child: const Text('Open Messages'),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
              ],
              if (upcomingTests.isNotEmpty)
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
                      const Text(
                        'Upcoming & Scheduled Tests',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: StudentArcticPalette.primaryText,
                        ),
                      ),
                      const SizedBox(height: 12),
                      for (var i = 0; i < upcomingTests.length; i++) ...[
                        if (i > 0) const SizedBox(height: 10),
                        _UpcomingTestTile(
                          test: upcomingTests[i],
                          countdownText:
                              upcomingTests[i].scheduledAt != null &&
                                  formatCountdown != null
                              ? formatCountdown!(upcomingTests[i].scheduledAt!)
                              : '',
                          onTap: () => onTapUpcomingTest(upcomingTests[i]),
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _UpcomingTestTile extends StatelessWidget {
  const _UpcomingTestTile({
    required this.test,
    required this.countdownText,
    required this.onTap,
  });

  final Test test;
  final String countdownText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final schedLabel = test.scheduledAt != null
        ? TestScheduleHelper.formatDateTime(test.scheduledAt!)
        : 'Available';

    return Material(
      color: const Color(0xFFF6FBFE),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: StudentArcticPalette.cardBorder),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: StudentArcticPalette.lightCyan,
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  AppIcons.quizOutline,
                  size: 19,
                  color: StudentArcticPalette.primaryBlue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${test.subject} \u2022 ${test.topic}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: StudentArcticPalette.primaryText,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '$schedLabel \u2022 ${test.duration} min'
                      '${test.testCode != null ? ' \u2022 Code: ${test.testCode}' : ''}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: StudentArcticPalette.secondaryText,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              if (countdownText.isNotEmpty || !test.isScheduledInFuture) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: test.isScheduledInFuture
                        ? StudentArcticPalette.lightCyan
                        : StudentArcticPalette.successBackground,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    countdownText.isNotEmpty ? countdownText : 'Start Now',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: test.isScheduledInFuture
                          ? StudentArcticPalette.primaryNavy
                          : StudentArcticPalette.successGreen,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
