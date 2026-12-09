import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mcq_test_app/features/teacher/theme/teacher_arctic_palette.dart';
import 'package:mcq_test_app/core/services/supabase_service.dart';
import 'package:mcq_test_app/core/widgets/test_schedule_dialog.dart';
import 'package:mcq_test_app/features/student/screens/test_taking_screen.dart';
import 'package:mcq_test_app/features/student/widgets/test_instructions_dialog.dart';
import 'package:mcq_test_app/models/app_user.dart';
import 'package:mcq_test_app/models/chat_test_card.dart';
import 'package:mcq_test_app/models/test.dart';
import 'package:mcq_test_app/core/theme/app_text_styles.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';

/// An interactive, glassmorphic card embedded in chat messages
/// representing a test assignment with one-tap launch capabilities.
class ChatTestCard extends StatefulWidget {
  final ChatTestCardData data;
  final bool isMine;
  final bool isTeacher;
  final AppUser? studentProfile;

  const ChatTestCard({
    super.key,
    required this.data,
    required this.isMine,
    required this.isTeacher,
    this.studentProfile,
  });

  @override
  State<ChatTestCard> createState() => _ChatTestCardState();
}

class _ChatTestCardState extends State<ChatTestCard> {
  final SupabaseService _supabase = SupabaseService();
  bool _isLoading = false;
  bool _hasAttempted = false;
  bool _checkedAttempt = false;
  bool _copied = false;

  @override
  void initState() {
    super.initState();
    _checkAttemptStatus();
  }

  Future<void> _checkAttemptStatus() async {
    if (widget.isTeacher) return;
    try {
      final attempted = await _supabase.hasAttemptedTest(widget.data.testId);
      if (mounted) {
        setState(() {
          _hasAttempted = attempted;
          _checkedAttempt = true;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _checkedAttempt = true);
    }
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
        backgroundColor: TeacherArcticPalette.successGreen,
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

    final profile = widget.studentProfile;
    final cardData = widget.data;

    // 1. Eligibility validation: Standard check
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
              '⚠️ This test is for Std $tClass, but your enrolled standard is Std $sClass.',
            ),
            backgroundColor: TeacherArcticPalette.errorRed,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
        return;
      }

      // 2. Division check (supports comma-separated divisions like 'A, B')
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
                '⚠️ This test is assigned to Division $tDiv, but your division is $sDiv.',
              ),
              backgroundColor: TeacherArcticPalette.errorRed,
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
      // 3. Double-check if already attempted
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
              backgroundColor: TeacherArcticPalette.warningAmber,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          );
        }
        return;
      }

      // 4. Resolve full Test object
      Test? test = await _supabase.getTestById(cardData.testId);
      test ??= cardData.toTest();

      if (mounted) {
        setState(() => _isLoading = false);

        if (test.isScheduledInFuture) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '⏳ This test is scheduled for ${TestScheduleHelper.formatDateTime(test.scheduledAt!)}. You can start it at that time.',
              ),
              backgroundColor: TeacherArcticPalette.primaryBlue,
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
        // Refresh state after returning from test
        _checkAttemptStatus();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not launch test: $e'),
            backgroundColor: TeacherArcticPalette.errorRed,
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
    final isTeacher = widget.isTeacher;
    final divText =
        (d.division != null &&
            d.division!.trim().isNotEmpty &&
            d.division!.toUpperCase() != 'ALL' &&
            d.division!.toUpperCase() != 'BOTH')
        ? '-${d.division!.trim().toUpperCase()}'
        : '';

    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(maxWidth: 340),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.96),
            Colors.white.withValues(alpha: 0.88),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: TeacherArcticPalette.primaryTeal.withValues(alpha: 0.18),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
        border: Border.all(
          color: TeacherArcticPalette.primaryTeal.withValues(alpha: 0.28),
          width: 1.5,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Top Header Ribbon ───────────────────────────────────────
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [TeacherArcticPalette.primaryNavy, TeacherArcticPalette.primaryTeal],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(20),
                  topRight: Radius.circular(20),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.22),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      AppIcons.quiz,
                      size: 15,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'TEST ASSIGNMENT',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.8,
                      color: Colors.white,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          AppIcons.timerOutline,
                          size: 12,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          '${d.duration}m',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // ── Card Body ───────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Subject and badges
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          d.subject,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: TeacherArcticPalette.primaryText,
                            letterSpacing: -0.2,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2.5,
                        ),
                        decoration: BoxDecoration(
                          color: TeacherArcticPalette.primaryTeal.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Std ${d.studentClass}$divText',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: TeacherArcticPalette.primaryNavy,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    d.topic,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: TeacherArcticPalette.secondaryText.withValues(alpha: 0.9),
                      height: 1.25,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),

                  const SizedBox(height: 10),

                  // Test Code Box with 1-Tap Copy
                  if (d.testCode != null && d.testCode!.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: TeacherArcticPalette.softSurface.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: TeacherArcticPalette.primaryTeal.withValues(alpha: 0.2),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            AppIcons.key,
                            size: 14,
                            color: TeacherArcticPalette.secondaryText,
                          ),
                          const SizedBox(width: 6),
                          const Text(
                            'Code: ',
                            style: AppTextStyles.captionStrong,
                          ),
                          Text(
                            d.testCode!,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.2,
                              color: TeacherArcticPalette.primaryNavy,
                            ),
                          ),
                          const Spacer(),
                          InkWell(
                            onTap: _copyTestCode,
                            borderRadius: BorderRadius.circular(8),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 3,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    _copied ? AppIcons.check : AppIcons.copy,
                                    size: 13,
                                    color: _copied
                                        ? TeacherArcticPalette.successGreen
                                        : TeacherArcticPalette.primaryTeal,
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    _copied ? 'Copied' : 'Copy',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: _copied
                                          ? TeacherArcticPalette.successGreen
                                          : TeacherArcticPalette.primaryTeal,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                  const SizedBox(height: 12),

                  // ── Primary Action Button ─────────────────────────────
                  if (isTeacher)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: TeacherArcticPalette.primaryTeal.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: TeacherArcticPalette.primaryTeal.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            AppIcons.send,
                            size: 14,
                            color: TeacherArcticPalette.primaryTeal,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Test Live for Std ${d.studentClass}$divText',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: TeacherArcticPalette.primaryTeal,
                            ),
                          ),
                        ],
                      ),
                    )
                  else if (_hasAttempted)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      decoration: BoxDecoration(
                        color: TeacherArcticPalette.successGreen.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: TeacherArcticPalette.successGreen.withValues(alpha: 0.35),
                        ),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            AppIcons.checkCircle,
                            size: 16,
                            color: TeacherArcticPalette.successGreen,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'Test Submitted',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: TeacherArcticPalette.successGreen,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    ElevatedButton(
                      onPressed: _isLoading ? null : _startTest,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                      ),
                      child: Ink(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [TeacherArcticPalette.primaryNavy, TeacherArcticPalette.primaryTeal],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: TeacherArcticPalette.primaryTeal.withValues(alpha: 0.35),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Container(
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: _isLoading
                              ? const SizedBox(
                                  height: 18,
                                  width: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      AppIcons.playArrow,
                                      size: 20,
                                      color: Colors.white,
                                    ),
                                    SizedBox(width: 6),
                                    Text(
                                      'Start Test Now',
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                        letterSpacing: 0.2,
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
