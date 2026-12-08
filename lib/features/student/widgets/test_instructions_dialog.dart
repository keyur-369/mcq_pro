import 'package:flutter/material.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/features/student/widgets/student_dashboard_components.dart';
import 'package:mcq_test_app/models/test.dart';

/// Backward-compatible alias preserving existing call sites (`TestInstructionsDialog.show`).
typedef TestInstructionsDialog = ExamInstructionsDialog;

/// Reusable responsive Arctic Ice exam instructions modal dialog rendered for
/// both Desktop Web and Mobile before launching [TestTakingScreen].
class ExamInstructionsDialog extends StatefulWidget {
  const ExamInstructionsDialog({
    super.key,
    required this.test,
    this.onConfirmStart,
  });

  final Test test;

  /// Optional async hook invoked on `Start Test`; keeps loading state active
  /// until completion so duplicate submissions are prevented.
  final Future<bool> Function()? onConfirmStart;

  /// Shows the animated modal dialog and returns `true` only when the student
  /// acknowledges the timer rules and confirms `Start Test`.
  static Future<bool> show(
    BuildContext context,
    Test test, {
    Future<bool> Function()? onConfirmStart,
  }) async {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final result = await showGeneralDialog<bool>(
      context: context,
      barrierDismissible: false,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: Colors.black.withValues(alpha: 0.48),
      transitionDuration: disableAnimations
          ? Duration.zero
          : const Duration(milliseconds: 220),
      pageBuilder: (dialogContext, _, _) => ExamInstructionsDialog(
        test: test,
        onConfirmStart: onConfirmStart,
      ),
      transitionBuilder: (_, animation, _, child) {
        if (disableAnimations) return child;
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOut,
          reverseCurve: Curves.easeIn,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    );
    return result == true;
  }

  @override
  State<ExamInstructionsDialog> createState() => _ExamInstructionsDialogState();
}

class _ExamInstructionsDialogState extends State<ExamInstructionsDialog> {
  static const double _mobileMaxWidth = 600.0;

  bool _agreed = false;
  bool _isSubmitting = false;

  void _toggleAgreed() {
    if (_isSubmitting) return;
    setState(() => _agreed = !_agreed);
  }

  void _handleCancel() {
    if (_isSubmitting) return;
    Navigator.pop(context, false);
  }

  Future<void> _handleStartTest() async {
    if (!_agreed || _isSubmitting) return;
    setState(() => _isSubmitting = true);
    if (widget.onConfirmStart != null) {
      try {
        final allowPop = await widget.onConfirmStart!();
        if (!mounted) return;
        if (!allowPop) {
          setState(() => _isSubmitting = false);
          return;
        }
      } catch (_) {
        if (mounted) setState(() => _isSubmitting = false);
        return;
      }
    }
    if (!mounted) return;
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final viewportWidth = media.size.width;
    final isMobile = viewportWidth < _mobileMaxWidth;
    final horizontalMargin = isMobile ? 14.0 : 24.0;
    final verticalMargin = isMobile ? 16.0 : 24.0;
    final borderRadius = isMobile ? 22.0 : 24.0;
    final bodyPadding = isMobile ? 16.0 : 24.0;
    final sectionGap = isMobile ? 14.0 : 18.0;

    final tokens = _DialogThemeTokens.resolve(context);
    final test = widget.test;
    final displayTitle = (test.title != null && test.title!.trim().isNotEmpty)
        ? test.title!.trim()
        : test.topic;
    final durationMinutes = test.duration;
    final durationChipLabel =
        '$durationMinutes min${durationMinutes == 1 ? '' : 's'}';
    final stdLabel = test.studentClass.trim().toLowerCase().startsWith('std')
        ? test.studentClass.trim()
        : 'Std ${test.studentClass.trim()}';

    return SafeArea(
      child: Dialog(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        insetPadding: EdgeInsets.symmetric(
          horizontal: horizontalMargin,
          vertical: verticalMargin,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: isMobile ? 540.0 : 700.0,
            maxHeight: media.size.height * 0.90,
          ),
          child: Container(
            decoration: BoxDecoration(
              color: tokens.dialogSurface,
              borderRadius: BorderRadius.circular(borderRadius),
              border: Border.all(
                color: tokens.dialogBorder,
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: tokens.shadowColor,
                  blurRadius: 32,
                  offset: const Offset(0, 14),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(borderRadius - 0.5),
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildHeader(isMobile: isMobile, tokens: tokens),
                    Padding(
                      padding: EdgeInsets.all(bodyPadding),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildTestInfoCard(
                            isMobile: isMobile,
                            tokens: tokens,
                            title: displayTitle,
                            subject: test.subject,
                            standardLabel: stdLabel,
                            durationLabel: durationChipLabel,
                          ),
                          SizedBox(height: sectionGap),
                          _buildInstructionsHeading(tokens: tokens),
                          const SizedBox(height: 10),
                          _buildTimerWarningCard(
                            isMobile: isMobile,
                            tokens: tokens,
                            durationMinutes: durationMinutes,
                          ),
                          SizedBox(height: sectionGap),
                          _buildAcknowledgmentCard(
                            isMobile: isMobile,
                            tokens: tokens,
                          ),
                          SizedBox(height: sectionGap + 2),
                          _buildActions(isMobile: isMobile, tokens: tokens),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader({
    required bool isMobile,
    required _DialogThemeTokens tokens,
  }) {
    final horizontalPad = isMobile ? 16.0 : 24.0;
    final topPad = isMobile ? 16.0 : 20.0;
    final bottomPad = isMobile ? 16.0 : 20.0;

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [tokens.headerTop, tokens.headerBottom],
        ),
        border: Border(
          bottom: BorderSide(color: tokens.headerDivider),
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _InstructionsHeaderWavePainter(
                    accentWaveColor: tokens.headerWaveAccent,
                    highlightWaveColor: tokens.headerWaveHighlight,
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              horizontalPad,
              topPad,
              isMobile ? 10.0 : 16.0,
              bottomPad,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: isMobile ? 44 : 48,
                  height: isMobile ? 44 : 48,
                  decoration: BoxDecoration(
                    color: tokens.primaryTeal,
                    borderRadius: BorderRadius.circular(13),
                    boxShadow: [
                      BoxShadow(
                        color: tokens.primaryTeal.withValues(alpha: 0.22),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    AppIcons.school,
                    color: tokens.onPrimaryTeal,
                    size: isMobile ? 22 : 24,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Exam Instructions',
                          style: TextStyle(
                            fontSize: isMobile ? 18.5 : 21,
                            fontWeight: FontWeight.w800,
                            color: tokens.headingText,
                            letterSpacing: -0.35,
                            fontFamilyFallback:
                                StudentArcticPalette.fontFallback,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Please read all rules carefully before starting the test.',
                          style: TextStyle(
                            fontSize: isMobile ? 12.5 : 13.5,
                            fontWeight: FontWeight.w500,
                            color: tokens.secondaryText,
                            height: 1.35,
                            fontFamilyFallback:
                                StudentArcticPalette.fontFallback,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Tooltip(
                  message: 'Close',
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                    child: InkWell(
                      key: const ValueKey('exam_instructions_close'),
                      onTap: _isSubmitting ? null : _handleCancel,
                      borderRadius: BorderRadius.circular(10),
                      mouseCursor: SystemMouseCursors.click,
                      child: SizedBox(
                        width: 36,
                        height: 36,
                        child: Icon(
                          AppIcons.close,
                          size: 20,
                          color: tokens.primaryText,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTestInfoCard({
    required bool isMobile,
    required _DialogThemeTokens tokens,
    required String title,
    required String subject,
    required String standardLabel,
    required String durationLabel,
  }) {
    return Container(
      padding: EdgeInsets.all(isMobile ? 14 : 16),
      decoration: BoxDecoration(
        color: tokens.infoCardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tokens.infoCardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: isMobile ? 16 : 17.5,
              fontWeight: FontWeight.w800,
              color: tokens.headingText,
              height: 1.3,
              fontFamilyFallback: StudentArcticPalette.fontFallback,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: isMobile ? 8 : 10,
            runSpacing: 8,
            children: [
              _TestMetaChip(
                icon: AppIcons.menuBook,
                label: subject,
                tokens: tokens,
              ),
              _TestMetaChip(
                icon: AppIcons.classRoom,
                label: standardLabel,
                tokens: tokens,
              ),
              _TestMetaChip(
                icon: AppIcons.schedule,
                label: durationLabel,
                tokens: tokens,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInstructionsHeading({required _DialogThemeTokens tokens}) {
    return Row(
      children: [
        Icon(
          AppIcons.assignmentOutline,
          size: 19,
          color: tokens.headingText,
        ),
        const SizedBox(width: 8),
        Text(
          'Test Instructions',
          style: TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w800,
            color: tokens.headingText,
            letterSpacing: -0.15,
            fontFamilyFallback: StudentArcticPalette.fontFallback,
          ),
        ),
      ],
    );
  }

  Widget _buildTimerWarningCard({
    required bool isMobile,
    required _DialogThemeTokens tokens,
    required int durationMinutes,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 12 : 16,
        vertical: 14,
      ),
      decoration: BoxDecoration(
        color: tokens.amberBg,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: tokens.amberBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: isMobile ? 38 : 42,
            height: isMobile ? 38 : 42,
            decoration: BoxDecoration(
              color: tokens.amberIconBg,
              borderRadius: BorderRadius.circular(11),
            ),
            alignment: Alignment.center,
            child: Icon(
              AppIcons.timerOutline,
              color: tokens.amberIconFg,
              size: isMobile ? 19 : 21,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Timer Auto-Submission',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: tokens.headingText,
                    fontFamilyFallback: StudentArcticPalette.fontFallback,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'The test has a $durationMinutes-minute timer. When the countdown reaches zero, all answers will be automatically submitted.',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: tokens.bodySlateText,
                    height: 1.42,
                    fontFamilyFallback: StudentArcticPalette.fontFallback,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAcknowledgmentCard({
    required bool isMobile,
    required _DialogThemeTokens tokens,
  }) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final bgColor = _agreed ? tokens.ackSelectedBg : tokens.ackDefaultBg;
    final borderColor = _agreed
        ? tokens.primaryTeal.withValues(alpha: 0.45)
        : tokens.ackBorder;

    return Semantics(
      checked: _agreed,
      button: true,
      label: 'I have read and understood the test timer instructions.',
      child: AnimatedContainer(
        duration: disableAnimations
            ? Duration.zero
            : const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            key: const ValueKey('exam_instructions_ack_container'),
            onTap: _isSubmitting ? null : _toggleAgreed,
            borderRadius: BorderRadius.circular(14),
            mouseCursor: SystemMouseCursors.click,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: isMobile ? 12 : 16,
                vertical: isMobile ? 12 : 14,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  AnimatedContainer(
                    duration: disableAnimations
                        ? Duration.zero
                        : const Duration(milliseconds: 160),
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: _agreed ? tokens.primaryTeal : tokens.chipSurface,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: _agreed
                            ? tokens.primaryTeal
                            : tokens.checkboxBorder,
                        width: 1.6,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: _agreed
                        ? Icon(
                            Icons.check_rounded,
                            size: 16,
                            color: tokens.onPrimaryTeal,
                          )
                        : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'I have read and understood the test timer instructions.',
                      style: TextStyle(
                        fontSize: isMobile ? 13.5 : 14,
                        fontWeight: FontWeight.w600,
                        color: tokens.primaryText,
                        height: 1.35,
                        fontFamilyFallback: StudentArcticPalette.fontFallback,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActions({
    required bool isMobile,
    required _DialogThemeTokens tokens,
  }) {
    final cancelButton = OutlinedButton(
      key: const ValueKey('exam_instructions_cancel'),
      onPressed: _isSubmitting ? null : _handleCancel,
      style: OutlinedButton.styleFrom(
        backgroundColor: tokens.cancelSurface,
        foregroundColor: tokens.cancelText,
        side: BorderSide(color: tokens.cancelBorder),
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
      ),
      child: const Text(
        'Cancel',
        style: TextStyle(
          fontSize: 14.5,
          fontWeight: FontWeight.w700,
          fontFamilyFallback: StudentArcticPalette.fontFallback,
        ),
      ),
    );

    final startEnabled = _agreed && !_isSubmitting;
    final startButton = ElevatedButton.icon(
      key: const ValueKey('exam_instructions_start'),
      onPressed: startEnabled ? _handleStartTest : null,
      icon: _isSubmitting
          ? SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2.2,
                color: tokens.onPrimaryTeal,
              ),
            )
          : const Icon(Icons.play_arrow_outlined, size: 21),
      label: Text(
        _isSubmitting ? 'Starting...' : 'Start Test',
        style: const TextStyle(
          fontSize: 14.5,
          fontWeight: FontWeight.w700,
          fontFamilyFallback: StudentArcticPalette.fontFallback,
        ),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: tokens.primaryTeal,
        foregroundColor: tokens.onPrimaryTeal,
        disabledBackgroundColor: tokens.disabledBg,
        disabledForegroundColor: tokens.disabledFg,
        elevation: 0,
        shadowColor: Colors.transparent,
        minimumSize: Size(0, isMobile ? 50 : 48),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
      ),
    );

    if (isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          cancelButton,
          const SizedBox(height: 10),
          startButton,
        ],
      );
    }

    return Row(
      children: [
        Expanded(flex: 4, child: cancelButton),
        const SizedBox(width: 14),
        Expanded(flex: 6, child: startButton),
      ],
    );
  }
}

class _TestMetaChip extends StatelessWidget {
  const _TestMetaChip({
    required this.icon,
    required this.label,
    required this.tokens,
  });

  final IconData icon;
  final String label;
  final _DialogThemeTokens tokens;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: tokens.chipSurface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: tokens.chipBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14.5, color: tokens.chipIcon),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: tokens.primaryText,
                fontFamilyFallback: StudentArcticPalette.fontFallback,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

@immutable
class _DialogThemeTokens {
  const _DialogThemeTokens({
    required this.dialogSurface,
    required this.dialogBorder,
    required this.shadowColor,
    required this.primaryTeal,
    required this.onPrimaryTeal,
    required this.headerTop,
    required this.headerBottom,
    required this.headerDivider,
    required this.headerWaveAccent,
    required this.headerWaveHighlight,
    required this.headingText,
    required this.primaryText,
    required this.secondaryText,
    required this.bodySlateText,
    required this.infoCardBg,
    required this.infoCardBorder,
    required this.chipSurface,
    required this.chipBorder,
    required this.chipIcon,
    required this.amberBg,
    required this.amberBorder,
    required this.amberIconBg,
    required this.amberIconFg,
    required this.ackDefaultBg,
    required this.ackSelectedBg,
    required this.ackBorder,
    required this.checkboxBorder,
    required this.cancelSurface,
    required this.cancelBorder,
    required this.cancelText,
    required this.disabledBg,
    required this.disabledFg,
  });

  final Color dialogSurface;
  final Color dialogBorder;
  final Color shadowColor;
  final Color primaryTeal;
  final Color onPrimaryTeal;
  final Color headerTop;
  final Color headerBottom;
  final Color headerDivider;
  final Color headerWaveAccent;
  final Color headerWaveHighlight;
  final Color headingText;
  final Color primaryText;
  final Color secondaryText;
  final Color bodySlateText;
  final Color infoCardBg;
  final Color infoCardBorder;
  final Color chipSurface;
  final Color chipBorder;
  final Color chipIcon;
  final Color amberBg;
  final Color amberBorder;
  final Color amberIconBg;
  final Color amberIconFg;
  final Color ackDefaultBg;
  final Color ackSelectedBg;
  final Color ackBorder;
  final Color checkboxBorder;
  final Color cancelSurface;
  final Color cancelBorder;
  final Color cancelText;
  final Color disabledBg;
  final Color disabledFg;

  factory _DialogThemeTokens.resolve(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    if (isDark) {
      final cs = theme.colorScheme;
      final surface = cs.surface;
      final teal = StudentArcticPalette.tealAccent;
      return _DialogThemeTokens(
        dialogSurface: surface,
        dialogBorder: cs.outline.withValues(alpha: 0.45),
        shadowColor: Colors.black.withValues(alpha: 0.45),
        primaryTeal: teal,
        onPrimaryTeal: Colors.white,
        headerTop: Color.lerp(surface, teal, 0.20) ?? surface,
        headerBottom: Color.lerp(surface, teal, 0.12) ?? surface,
        headerDivider: cs.outline.withValues(alpha: 0.35),
        headerWaveAccent: StudentArcticPalette.cyanAccent.withValues(alpha: 0.16),
        headerWaveHighlight: Colors.white.withValues(alpha: 0.08),
        headingText: cs.onSurface,
        primaryText: cs.onSurface,
        secondaryText: cs.onSurfaceVariant,
        bodySlateText: cs.onSurfaceVariant,
        infoCardBg: Color.lerp(surface, teal, 0.14) ?? surface,
        infoCardBorder: teal.withValues(alpha: 0.32),
        chipSurface: surface,
        chipBorder: cs.outline.withValues(alpha: 0.45),
        chipIcon: StudentArcticPalette.cyanAccent,
        amberBg: const Color(0xFF33260E),
        amberBorder: const Color(0xFF7A5A1A),
        amberIconBg: const Color(0xFF4D3812),
        amberIconFg: StudentArcticPalette.warningAmber,
        ackDefaultBg: Color.lerp(surface, teal, 0.12) ?? surface,
        ackSelectedBg: Color.lerp(surface, teal, 0.22) ?? surface,
        ackBorder: teal.withValues(alpha: 0.32),
        checkboxBorder: cs.onSurfaceVariant,
        cancelSurface: Colors.transparent,
        cancelBorder: cs.outline.withValues(alpha: 0.6),
        cancelText: StudentArcticPalette.cyanAccent,
        disabledBg: cs.onSurface.withValues(alpha: 0.16),
        disabledFg: cs.onSurface.withValues(alpha: 0.42),
      );
    }

    return _DialogThemeTokens(
      dialogSurface: StudentArcticPalette.cardBackground,
      dialogBorder: StudentArcticPalette.cardBorder.withValues(alpha: 0.9),
      shadowColor: StudentArcticPalette.primaryNavy.withValues(alpha: 0.22),
      primaryTeal: const Color(0xFF0A7390),
      onPrimaryTeal: Colors.white,
      headerTop: const Color(0xFFEDF8FC),
      headerBottom: const Color(0xFFE4F4FB),
      headerDivider: const Color(0xFFDDF0F7),
      headerWaveAccent: StudentArcticPalette.cyanAccent.withValues(alpha: 0.22),
      headerWaveHighlight: Colors.white.withValues(alpha: 0.72),
      headingText: StudentArcticPalette.primaryNavy,
      primaryText: StudentArcticPalette.primaryText,
      secondaryText: StudentArcticPalette.secondaryText,
      bodySlateText: const Color(0xFF4F6472),
      infoCardBg: StudentArcticPalette.softBlue,
      infoCardBorder: const Color(0xFFCEEAF5),
      chipSurface: StudentArcticPalette.cardBackground,
      chipBorder: StudentArcticPalette.cardBorder,
      chipIcon: StudentArcticPalette.primaryBlue,
      amberBg: StudentArcticPalette.warningBackground,
      amberBorder: const Color(0xFFF3DEAE),
      amberIconBg: const Color(0xFFFCE8BA),
      amberIconFg: StudentArcticPalette.warningAmberText,
      ackDefaultBg: StudentArcticPalette.softBlue,
      ackSelectedBg: const Color(0xFFE0F3FA),
      ackBorder: const Color(0xFFCEE6F0),
      checkboxBorder: const Color(0xFF6B8EA0),
      cancelSurface: StudentArcticPalette.cardBackground,
      cancelBorder: const Color(0xFF9AC3D3),
      cancelText: StudentArcticPalette.primaryBlue,
      disabledBg: const Color(0xFFCBD5E1),
      disabledFg: const Color(0xFF64748B),
    );
  }
}

class _InstructionsHeaderWavePainter extends CustomPainter {
  const _InstructionsHeaderWavePainter({
    required this.accentWaveColor,
    required this.highlightWaveColor,
  });

  final Color accentWaveColor;
  final Color highlightWaveColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final backWave = Paint()
      ..color = accentWaveColor
      ..style = PaintingStyle.fill;
    final p1 = Path()
      ..moveTo(w * 0.48, h)
      ..cubicTo(w * 0.64, h * 0.62, w * 0.80, h * 0.36, w, h * 0.56)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(p1, backWave);

    final frontWave = Paint()
      ..color = highlightWaveColor
      ..style = PaintingStyle.fill;
    final p2 = Path()
      ..moveTo(w * 0.62, h)
      ..cubicTo(w * 0.76, h * 0.70, w * 0.88, h * 0.52, w, h * 0.78)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(p2, frontWave);
  }

  @override
  bool shouldRepaint(covariant _InstructionsHeaderWavePainter oldDelegate) {
    return accentWaveColor != oldDelegate.accentWaveColor ||
        highlightWaveColor != oldDelegate.highlightWaveColor;
  }
}
