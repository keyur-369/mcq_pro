import 'package:flutter/material.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/core/widgets/formula_text.dart';
import 'package:mcq_test_app/features/auth/widgets/login_arctic_components.dart';
import 'package:mcq_test_app/features/student/widgets/student_dashboard_components.dart';
import 'package:mcq_test_app/models/question.dart';

/// Semantic theme tokens shared across the Arctic Ice Exam Attempt experience
/// while adapting cleanly when a non-light [ThemeData] is active.
@immutable
class ExamThemeTokens {
  const ExamThemeTokens({
    required this.primaryDarkTeal,
    required this.secondaryTeal,
    required this.pageBackground,
    required this.lightCyanSurface,
    required this.softCyanCard,
    required this.cardBackground,
    required this.primaryText,
    required this.secondaryText,
    required this.border,
    required this.answeredGreen,
    required this.answeredBg,
    required this.answeredBorder,
    required this.timerWarningAmber,
    required this.timerWarningBg,
    required this.timerWarningBorder,
    required this.criticalRed,
    required this.criticalBg,
    required this.criticalBorder,
    required this.unansweredBg,
    required this.unansweredBorder,
    required this.optionSelectedBg,
    required this.optionHoverBg,
    required this.disabledNeutralBg,
    required this.disabledNeutralText,
    required this.cardShadow,
  });

  final Color primaryDarkTeal;
  final Color secondaryTeal;
  final Color pageBackground;
  final Color lightCyanSurface;
  final Color softCyanCard;
  final Color cardBackground;
  final Color primaryText;
  final Color secondaryText;
  final Color border;
  final Color answeredGreen;
  final Color answeredBg;
  final Color answeredBorder;
  final Color timerWarningAmber;
  final Color timerWarningBg;
  final Color timerWarningBorder;
  final Color criticalRed;
  final Color criticalBg;
  final Color criticalBorder;
  final Color unansweredBg;
  final Color unansweredBorder;
  final Color optionSelectedBg;
  final Color optionHoverBg;
  final Color disabledNeutralBg;
  final Color disabledNeutralText;
  final List<BoxShadow> cardShadow;

  factory ExamThemeTokens.resolve(BuildContext context) {
    final theme = Theme.of(context);
    if (theme.brightness == Brightness.dark) {
      final cs = theme.colorScheme;
      final surface = cs.surface;
      const teal = Color(0xFF1A849D);
      return ExamThemeTokens(
        primaryDarkTeal: const Color(0xFF104D67),
        secondaryTeal: teal,
        pageBackground: cs.surface,
        lightCyanSurface: Color.lerp(surface, teal, 0.22) ?? surface,
        softCyanCard: Color.lerp(surface, teal, 0.14) ?? surface,
        cardBackground: cs.surfaceContainer,
        primaryText: cs.onSurface,
        secondaryText: cs.onSurfaceVariant,
        border: cs.outline.withValues(alpha: 0.45),
        answeredGreen: const Color(0xFF22C55E),
        answeredBg: const Color(0xFF143422),
        answeredBorder: const Color(0xFF22C55E).withValues(alpha: 0.5),
        timerWarningAmber: const Color(0xFFF59E0B),
        timerWarningBg: const Color(0xFF36270B),
        timerWarningBorder: const Color(0xFFF59E0B).withValues(alpha: 0.55),
        criticalRed: const Color(0xFFEF4444),
        criticalBg: const Color(0xFF3B1316),
        criticalBorder: const Color(0xFFEF4444).withValues(alpha: 0.6),
        unansweredBg: cs.surfaceContainerHigh,
        unansweredBorder: cs.outline.withValues(alpha: 0.45),
        optionSelectedBg: Color.lerp(surface, teal, 0.22) ?? surface,
        optionHoverBg: Color.lerp(surface, teal, 0.10) ?? surface,
        disabledNeutralBg: cs.onSurface.withValues(alpha: 0.12),
        disabledNeutralText: cs.onSurface.withValues(alpha: 0.38),
        cardShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.24),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      );
    }

    return ExamThemeTokens(
      primaryDarkTeal: const Color(0xFF104D67),
      secondaryTeal: const Color(0xFF087F98),
      pageBackground: const Color(0xFFEAF7FC),
      lightCyanSurface: StudentArcticPalette.lightCyan,
      softCyanCard: const Color(0xFFF1FAFD),
      cardBackground: StudentArcticPalette.cardBackground,
      primaryText: const Color(0xFF102D3D),
      secondaryText: const Color(0xFF647985),
      border: const Color(0xFFD2E5EC),
      answeredGreen: const Color(0xFF16A34A),
      answeredBg: const Color(0xFFE6F9ED),
      answeredBorder: const Color(0xFF9BE3B5),
      timerWarningAmber: const Color(0xFFD97706),
      timerWarningBg: const Color(0xFFFFF7E6),
      timerWarningBorder: const Color(0xFFF59E0B),
      criticalRed: const Color(0xFFDC2626),
      criticalBg: const Color(0xFFFEECEC),
      criticalBorder: const Color(0xFFDC2626),
      unansweredBg: const Color(0xFFF1F5F9),
      unansweredBorder: const Color(0xFFD6E0E7),
      optionSelectedBg: const Color(0xFFE2F4FA),
      optionHoverBg: const Color(0xFFF4FAFD),
      disabledNeutralBg: const Color(0xFFF1F5F9),
      disabledNeutralText: const Color(0xFF94A3B8),
      cardShadow: [
        BoxShadow(
          color: const Color(0xFF0C3448).withValues(alpha: 0.05),
          blurRadius: 12,
          offset: const Offset(0, 3),
        ),
      ],
    );
  }
}

/// Option entry passed to [QuestionCard] preserving original option keys (`A`..`D`)
/// alongside display indices.
@immutable
class ExamOptionItem {
  const ExamOptionItem({
    required this.optionKey,
    required this.displayLabel,
    required this.text,
  });

  final String optionKey;
  final String displayLabel;
  final String text;
}

/// Top application header + dynamic exam information banner for Desktop/Web and
/// Mobile examination flows.
class ExamHeader extends StatelessWidget {
  const ExamHeader({
    super.key,
    required this.isMobile,
    required this.testTitle,
    required this.subject,
    required this.standardLabel,
    required this.durationLabel,
    required this.studentInitial,
    required this.remainingSeconds,
    required this.onBack,
    this.maxWidth = 1200,
  });

  final bool isMobile;
  final String testTitle;
  final String subject;
  final String standardLabel;
  final String durationLabel;
  final String studentInitial;
  final int remainingSeconds;
  final VoidCallback onBack;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final tokens = ExamThemeTokens.resolve(context);
    if (isMobile) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildMobileTopBar(tokens),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
            child: _buildMobileInfoCard(tokens),
          ),
        ],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildDesktopAppBar(tokens),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 14, 24, 0),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: _buildDesktopExamInfoBanner(tokens),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDesktopAppBar(ExamThemeTokens tokens) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            StudentArcticPalette.primaryNavy,
            tokens.primaryDarkTeal,
            StudentArcticPalette.primaryBlue,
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
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth + 48),
          child: SizedBox(
            height: 60,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                children: [
                  const McqProArcticLogo(size: 34, onDark: true),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'MCQ Pro',
                      maxLines: 1,
                      softWrap: false,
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
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: StudentArcticPalette.cyanAccent.withValues(
                          alpha: 0.65,
                        ),
                        width: 1.5,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      studentInitial.isNotEmpty
                          ? studentInitial[0].toUpperCase()
                          : 'S',
                      style: TextStyle(
                        color: tokens.primaryDarkTeal,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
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

  Widget _buildDesktopExamInfoBanner(ExamThemeTokens tokens) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      decoration: BoxDecoration(
        color: tokens.softCyanCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tokens.border),
        boxShadow: tokens.cardShadow,
      ),
      child: Row(
        children: [
          Tooltip(
            message: 'Back',
            child: Material(
              color: tokens.cardBackground,
              borderRadius: BorderRadius.circular(10),
              child: InkWell(
                key: const ValueKey('exam_header_back'),
                onTap: onBack,
                borderRadius: BorderRadius.circular(10),
                mouseCursor: SystemMouseCursors.click,
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: tokens.border),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    AppIcons.arrowBack,
                    size: 18,
                    color: tokens.primaryText,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  testTitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: tokens.primaryText,
                    letterSpacing: -0.25,
                    fontFamilyFallback: StudentArcticPalette.fontFallback,
                  ),
                ),
                const SizedBox(height: 5),
                Wrap(
                  spacing: 16,
                  runSpacing: 4,
                  children: [
                    _InlineMetaLabel(
                      icon: AppIcons.scienceOutline,
                      label: subject,
                      tokens: tokens,
                    ),
                    _InlineMetaLabel(
                      icon: AppIcons.classRoom,
                      label: standardLabel,
                      tokens: tokens,
                    ),
                    _InlineMetaLabel(
                      icon: AppIcons.schedule,
                      label: durationLabel,
                      tokens: tokens,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          ExamTimer(remainingSeconds: remainingSeconds, compact: false),
        ],
      ),
    );
  }

  Widget _buildMobileTopBar(ExamThemeTokens tokens) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            StudentArcticPalette.primaryNavy,
            tokens.primaryDarkTeal,
            StudentArcticPalette.primaryBlue,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: StudentArcticPalette.primaryNavy.withValues(alpha: 0.16),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 52,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              children: [
                IconButton(
                  key: const ValueKey('exam_header_back'),
                  onPressed: onBack,
                  tooltip: 'Back',
                  icon: const Icon(
                    AppIcons.arrowBack,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                Expanded(
                  child: Text(
                    testTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                      fontFamilyFallback: StudentArcticPalette.fontFallback,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMobileInfoCard(ExamThemeTokens tokens) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: tokens.softCyanCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tokens.border),
      ),
      child: Wrap(
        spacing: 14,
        runSpacing: 6,
        alignment: WrapAlignment.start,
        children: [
          _InlineMetaLabel(
            icon: AppIcons.scienceOutline,
            label: subject,
            tokens: tokens,
          ),
          _InlineMetaLabel(
            icon: AppIcons.classRoom,
            label: standardLabel,
            tokens: tokens,
          ),
          _InlineMetaLabel(
            icon: AppIcons.schedule,
            label: durationLabel,
            tokens: tokens,
          ),
        ],
      ),
    );
  }
}

class _InlineMetaLabel extends StatelessWidget {
  const _InlineMetaLabel({
    required this.icon,
    required this.label,
    required this.tokens,
  });

  final IconData icon;
  final String label;
  final ExamThemeTokens tokens;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: tokens.secondaryTeal),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: tokens.primaryText,
              fontFamilyFallback: StudentArcticPalette.fontFallback,
            ),
          ),
        ),
      ],
    );
  }
}

/// Countdown timer container with tabular numerals and Arctic Ice warning
/// thresholds (`< 5 mins` amber, `< 1 min` critical red).
class ExamTimer extends StatelessWidget {
  const ExamTimer({
    super.key,
    required this.remainingSeconds,
    this.compact = false,
  });

  final int remainingSeconds;
  final bool compact;

  static String formatDuration(int seconds) {
    final safe = seconds < 0 ? 0 : seconds;
    final mins = safe ~/ 60;
    final secs = safe % 60;
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ExamThemeTokens.resolve(context);
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final isCritical = remainingSeconds < 60;
    final isWarning = !isCritical && remainingSeconds < 300;

    final Color bg;
    final Color border;
    final Color fg;
    final Color iconFg;

    if (isCritical) {
      bg = tokens.criticalBg;
      border = tokens.criticalBorder;
      fg = tokens.criticalRed;
      iconFg = tokens.criticalRed;
    } else if (isWarning) {
      bg = tokens.timerWarningBg;
      border = tokens.timerWarningBorder;
      fg = tokens.timerWarningAmber;
      iconFg = tokens.timerWarningAmber;
    } else {
      bg = tokens.lightCyanSurface;
      border = tokens.border;
      fg = tokens.primaryDarkTeal;
      iconFg = tokens.secondaryTeal;
    }

    return Semantics(
      label: 'Remaining time ${formatDuration(remainingSeconds)}',
      child: AnimatedContainer(
        duration: disableAnimations
            ? Duration.zero
            : const Duration(milliseconds: 160),
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 10 : 14,
          vertical: compact ? 5 : 8,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(compact ? 12 : 16),
          border: Border.all(color: border, width: isCritical ? 1.3 : 1.0),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              AppIcons.timerOutline,
              size: compact ? 15 : 18,
              color: iconFg,
            ),
            SizedBox(width: compact ? 5 : 7),
            Text(
              formatDuration(remainingSeconds),
              style: TextStyle(
                color: fg,
                fontSize: compact ? 13 : 15,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Question index + animated progress bar + answered summary (and optional
/// timer/grid button on compact viewports).
class QuestionProgress extends StatelessWidget {
  const QuestionProgress({
    super.key,
    required this.currentIndex,
    required this.totalQuestions,
    required this.answeredCount,
    this.isMobile = false,
    this.remainingSeconds,
    this.onOpenQuestionGrid,
  });

  final int currentIndex;
  final int totalQuestions;
  final int answeredCount;
  final bool isMobile;
  final int? remainingSeconds;
  final VoidCallback? onOpenQuestionGrid;

  @override
  Widget build(BuildContext context) {
    final tokens = ExamThemeTokens.resolve(context);
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final safeTotal = totalQuestions <= 0 ? 1 : totalQuestions;
    final progressValue = ((currentIndex + 1) / safeTotal).clamp(0.0, 1.0);
    final questionLabel = totalQuestions == 0
        ? 'No questions'
        : 'Question ${currentIndex + 1} of $totalQuestions';
    final answeredLabel = '$answeredCount of $totalQuestions answered';

    final progressBar = ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: SizedBox(
        height: isMobile ? 7 : 8,
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(end: progressValue),
          duration: disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          builder: (context, value, _) {
            return LinearProgressIndicator(
              value: value,
              backgroundColor: tokens.lightCyanSurface,
              valueColor: AlwaysStoppedAnimation<Color>(tokens.secondaryTeal),
            );
          },
        ),
      ),
    );

    if (isMobile) {
      return Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(
          color: tokens.cardBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: tokens.border),
          boxShadow: tokens.cardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    questionLabel,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: tokens.primaryText,
                      fontFamilyFallback: StudentArcticPalette.fontFallback,
                    ),
                  ),
                ),
                if (onOpenQuestionGrid != null) ...[
                  Tooltip(
                    message: 'Questions Palette',
                    child: Material(
                      color: tokens.softCyanCard,
                      borderRadius: BorderRadius.circular(10),
                      child: InkWell(
                        key: const ValueKey('exam_mobile_question_grid'),
                        onTap: onOpenQuestionGrid,
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: tokens.border),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            AppIcons.gridView,
                            size: 16,
                            color: tokens.primaryDarkTeal,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                if (remainingSeconds != null)
                  ExamTimer(
                    remainingSeconds: remainingSeconds!,
                    compact: true,
                  ),
              ],
            ),
            const SizedBox(height: 10),
            progressBar,
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                answeredLabel,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: tokens.secondaryText,
                  fontFamilyFallback: StudentArcticPalette.fontFallback,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                questionLabel,
                style: TextStyle(
                  fontSize: 17.5,
                  fontWeight: FontWeight.w800,
                  color: tokens.primaryText,
                  letterSpacing: -0.2,
                  fontFamilyFallback: StudentArcticPalette.fontFallback,
                ),
              ),
            ),
            if (onOpenQuestionGrid != null)
              OutlinedButton.icon(
                key: const ValueKey('exam_tablet_question_grid'),
                onPressed: onOpenQuestionGrid,
                icon: const Icon(AppIcons.gridView, size: 16),
                label: Text(
                  'Questions ($totalQuestions)',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: tokens.primaryDarkTeal,
                  backgroundColor: tokens.cardBackground,
                  side: BorderSide(color: tokens.border),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  minimumSize: const Size(0, 34),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: progressBar),
            const SizedBox(width: 16),
            Text(
              answeredLabel,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: tokens.secondaryText,
                fontFamilyFallback: StudentArcticPalette.fontFallback,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Dedicated left question navigation panel (desktop) or modal palette body
/// (mobile/tablet bottom sheet) highlighting current, answered, unanswered,
/// and current+answered states.
class QuestionNavigationPanel extends StatelessWidget {
  const QuestionNavigationPanel({
    super.key,
    required this.questions,
    required this.selectedAnswers,
    required this.currentIndex,
    required this.onSelectQuestion,
    this.isBottomSheet = false,
  });

  final List<Question> questions;
  final Map<String, String> selectedAnswers;
  final int currentIndex;
  final ValueChanged<int> onSelectQuestion;
  final bool isBottomSheet;

  @override
  Widget build(BuildContext context) {
    final tokens = ExamThemeTokens.resolve(context);
    final total = questions.length;
    final answered = questions
        .where((q) => selectedAnswers.containsKey(q.id))
        .length;
    final useCompactVerticalList = !isBottomSheet && total <= 8;

    final header = Row(
      children: [
        Icon(
          AppIcons.checklist,
          size: 18,
          color: tokens.primaryDarkTeal,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            'Questions ($total)',
            style: TextStyle(
              fontSize: isBottomSheet ? 17 : 15,
              fontWeight: FontWeight.w800,
              color: tokens.primaryText,
              fontFamilyFallback: StudentArcticPalette.fontFallback,
            ),
          ),
        ),
        if (isBottomSheet)
          Text(
            '$answered answered',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: tokens.secondaryTeal,
            ),
          ),
      ],
    );

    final buttonsWidget = useCompactVerticalList
        ? Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (int i = 0; i < total; i++) ...[
                if (i > 0) const SizedBox(height: 10),
                _QuestionNumberButton(
                  index: i,
                  width: 48,
                  height: 40,
                  isCurrent: i == currentIndex,
                  isAnswered: selectedAnswers.containsKey(questions[i].id),
                  onTap: () => onSelectQuestion(i),
                  tokens: tokens,
                ),
              ],
            ],
          )
        : LayoutBuilder(
            builder: (context, constraints) {
              final columns = isBottomSheet
                  ? (constraints.maxWidth >= 420 ? 6 : 5)
                  : 4;
              const spacing = 8.0;
              final tileWidth =
                  (constraints.maxWidth - (spacing * (columns - 1))) / columns;
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  for (int i = 0; i < total; i++)
                    _QuestionNumberButton(
                      index: i,
                      width: tileWidth.clamp(38.0, 56.0),
                      height: 40,
                      isCurrent: i == currentIndex,
                      isAnswered: selectedAnswers.containsKey(questions[i].id),
                      onTap: () => onSelectQuestion(i),
                      tokens: tokens,
                    ),
                ],
              );
            },
          );

    final legend = _buildLegend(tokens);

    if (isBottomSheet) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header,
          const SizedBox(height: 14),
          Flexible(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: buttonsWidget,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Divider(height: 1, color: tokens.border),
          const SizedBox(height: 12),
          legend,
        ],
      );
    }

    return Container(
      width: 236,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: tokens.border),
        boxShadow: tokens.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header,
          const SizedBox(height: 14),
          Expanded(
            child: SingleChildScrollView(
              child: Center(child: buttonsWidget),
            ),
          ),
          const SizedBox(height: 12),
          Divider(height: 1, color: tokens.border),
          const SizedBox(height: 10),
          legend,
        ],
      ),
    );
  }

  Widget _buildLegend(ExamThemeTokens tokens) {
    final items = [
      _LegendItem(
        color: tokens.primaryDarkTeal,
        borderColor: tokens.primaryDarkTeal,
        label: 'Current',
        tokens: tokens,
      ),
      _LegendItem(
        color: tokens.answeredBg,
        borderColor: tokens.answeredBorder,
        label: 'Answered',
        tokens: tokens,
      ),
      _LegendItem(
        color: tokens.unansweredBg,
        borderColor: tokens.unansweredBorder,
        label: 'Not Answered',
        tokens: tokens,
      ),
    ];

    if (isBottomSheet) {
      return Wrap(
        spacing: 16,
        runSpacing: 8,
        children: items,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (int i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(height: 7),
          items[i],
        ],
      ],
    );
  }
}

class _QuestionNumberButton extends StatelessWidget {
  const _QuestionNumberButton({
    required this.index,
    required this.width,
    required this.height,
    required this.isCurrent,
    required this.isAnswered,
    required this.onTap,
    required this.tokens,
  });

  final int index;
  final double width;
  final double height;
  final bool isCurrent;
  final bool isAnswered;
  final VoidCallback onTap;
  final ExamThemeTokens tokens;

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final Color bg;
    final Color border;
    final double borderWidth;
    final Color fg;

    if (isCurrent && isAnswered) {
      // Current & answered: light green fill + teal outline + indicator badge.
      bg = tokens.answeredBg;
      border = tokens.primaryDarkTeal;
      borderWidth = 2.0;
      fg = tokens.primaryDarkTeal;
    } else if (isCurrent) {
      bg = tokens.primaryDarkTeal;
      border = tokens.primaryDarkTeal;
      borderWidth = 1.5;
      fg = Colors.white;
    } else if (isAnswered) {
      bg = tokens.answeredBg;
      border = tokens.answeredBorder;
      borderWidth = 1.2;
      fg = tokens.answeredGreen;
    } else {
      bg = tokens.unansweredBg;
      border = tokens.unansweredBorder;
      borderWidth = 1.0;
      fg = tokens.primaryText;
    }

    return Semantics(
      button: true,
      selected: isCurrent,
      label:
          'Question ${index + 1}${isAnswered ? ', answered' : ', not answered'}',
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(11),
        child: InkWell(
          key: ValueKey('exam_nav_q_${index + 1}'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(11),
          mouseCursor: SystemMouseCursors.click,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              AnimatedContainer(
                duration: disableAnimations
                    ? Duration.zero
                    : const Duration(milliseconds: 150),
                width: width,
                height: height,
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: border, width: borderWidth),
                ),
                alignment: Alignment.center,
                child: Text(
                  '${index + 1}',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: fg,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              if (isCurrent && isAnswered)
                Positioned(
                  top: 3,
                  right: 3,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: tokens.answeredGreen,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1),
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

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.color,
    required this.borderColor,
    required this.label,
    required this.tokens,
  });

  final Color color;
  final Color borderColor;
  final String label;
  final ExamThemeTokens tokens;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: borderColor),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: tokens.secondaryText,
            fontFamilyFallback: StudentArcticPalette.fontFallback,
          ),
        ),
      ],
    );
  }
}

/// Large white rounded card holding the active question text, optional diagram,
/// and all answer option cards with a fast fade transition between questions.
class QuestionCard extends StatelessWidget {
  const QuestionCard({
    super.key,
    required this.question,
    required this.options,
    required this.selectedOptionKey,
    required this.onSelectOption,
    required this.isMobile,
    this.questionImageWidget,
  });

  final Question question;
  final List<ExamOptionItem> options;
  final String? selectedOptionKey;
  final ValueChanged<String> onSelectOption;
  final bool isMobile;
  final Widget? questionImageWidget;

  @override
  Widget build(BuildContext context) {
    final tokens = ExamThemeTokens.resolve(context);
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isMobile ? 16 : 24),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(isMobile ? 18 : 20),
        border: Border.all(color: tokens.border),
        boxShadow: tokens.cardShadow,
      ),
      child: AnimatedSwitcher(
        duration: disableAnimations
            ? Duration.zero
            : const Duration(milliseconds: 170),
        switchInCurve: Curves.easeOut,
        switchOutCurve: Curves.easeIn,
        transitionBuilder: (child, animation) =>
            FadeTransition(opacity: animation, child: child),
        child: Column(
          key: ValueKey(question.id),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            FormulaText(
              question.questionText,
              style: TextStyle(
                fontSize: isMobile ? 17.5 : 20.5,
                fontWeight: FontWeight.w600,
                height: 1.48,
                color: tokens.primaryText,
                fontFamilyFallback: StudentArcticPalette.fontFallback,
              ),
            ),
            ?questionImageWidget,
            SizedBox(height: isMobile ? 16 : 22),
            for (int i = 0; i < options.length; i++) ...[
              if (i > 0) SizedBox(height: isMobile ? 11 : 12),
              AnswerOptionCard(
                identifier: options[i].displayLabel,
                text: options[i].text,
                selected: selectedOptionKey == options[i].optionKey,
                isMobile: isMobile,
                onTap: () => onSelectOption(options[i].optionKey),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Interactive Arctic Ice answer choice card supporting hover states on web,
/// multiline math/chemical/Gujarati text, and selection check indicator.
class AnswerOptionCard extends StatefulWidget {
  const AnswerOptionCard({
    super.key,
    required this.identifier,
    required this.text,
    required this.selected,
    required this.onTap,
    this.isMobile = false,
  });

  final String identifier;
  final String text;
  final bool selected;
  final VoidCallback onTap;
  final bool isMobile;

  @override
  State<AnswerOptionCard> createState() => _AnswerOptionCardState();
}

class _AnswerOptionCardState extends State<AnswerOptionCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final tokens = ExamThemeTokens.resolve(context);
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final selected = widget.selected;

    final bgColor = selected
        ? tokens.optionSelectedBg
        : (_hovered ? tokens.optionHoverBg : tokens.cardBackground);
    final borderColor = selected
        ? tokens.secondaryTeal
        : (_hovered
              ? tokens.secondaryTeal.withValues(alpha: 0.45)
              : tokens.border);

    return Semantics(
      button: true,
      selected: selected,
      label: 'Option ${widget.identifier}: ${widget.text}',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            key: ValueKey('exam_option_${widget.identifier}'),
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(14),
            child: AnimatedContainer(
              duration: disableAnimations
                  ? Duration.zero
                  : const Duration(milliseconds: 150),
              curve: Curves.easeOut,
              constraints: const BoxConstraints(minHeight: 52),
              padding: EdgeInsets.symmetric(
                horizontal: widget.isMobile ? 14 : 18,
                vertical: widget.isMobile ? 12 : 14,
              ),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: borderColor,
                  width: selected ? 2.0 : 1.15,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  AnimatedContainer(
                    duration: disableAnimations
                        ? Duration.zero
                        : const Duration(milliseconds: 150),
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: selected
                          ? tokens.secondaryTeal
                          : tokens.cardBackground,
                      border: Border.all(
                        color: selected
                            ? tokens.secondaryTeal
                            : tokens.secondaryText.withValues(alpha: 0.55),
                        width: 1.5,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      widget.identifier,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: selected ? Colors.white : tokens.primaryText,
                      ),
                    ),
                  ),
                  SizedBox(width: widget.isMobile ? 12 : 16),
                  Expanded(
                    child: FormulaText(
                      widget.text,
                      style: TextStyle(
                        fontSize: widget.isMobile ? 15 : 15.5,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        height: 1.4,
                        color: selected
                            ? tokens.primaryDarkTeal
                            : tokens.primaryText,
                        fontFamilyFallback: StudentArcticPalette.fontFallback,
                      ),
                    ),
                  ),
                  if (selected) ...[
                    const SizedBox(width: 10),
                    Icon(
                      Icons.check_circle_rounded,
                      size: 21,
                      color: tokens.secondaryTeal,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Fixed bottom navigation bar providing `Previous` and `Next Question` /
/// `Submit Test` actions across Desktop/Tablet and Mobile viewports.
class ExamNavigationFooter extends StatelessWidget {
  const ExamNavigationFooter({
    super.key,
    required this.isMobile,
    required this.canGoPrevious,
    required this.isLastQuestion,
    required this.isSubmitting,
    required this.onPrevious,
    required this.onNextOrSubmit,
    this.maxWidth = 1200,
  });

  final bool isMobile;
  final bool canGoPrevious;
  final bool isLastQuestion;
  final bool isSubmitting;
  final VoidCallback onPrevious;
  final VoidCallback onNextOrSubmit;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final tokens = ExamThemeTokens.resolve(context);
    final prevEnabled = canGoPrevious && !isSubmitting;

    final previousButton = OutlinedButton.icon(
      key: const ValueKey('exam_footer_previous'),
      onPressed: prevEnabled ? onPrevious : null,
      icon: const Icon(AppIcons.arrowBack, size: 17),
      label: const Text(
        'Previous',
        style: TextStyle(
          fontSize: 14.5,
          fontWeight: FontWeight.w700,
          fontFamilyFallback: StudentArcticPalette.fontFallback,
        ),
      ),
      style: OutlinedButton.styleFrom(
        backgroundColor: prevEnabled
            ? tokens.cardBackground
            : tokens.disabledNeutralBg,
        foregroundColor: tokens.primaryText,
        disabledForegroundColor: tokens.disabledNeutralText,
        side: BorderSide(
          color: prevEnabled ? tokens.border : tokens.unansweredBorder,
        ),
        minimumSize: Size(isMobile ? 0 : 136, isMobile ? 50 : 46),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
      ),
    );

    final nextLabel = isLastQuestion ? 'Submit Test' : 'Next Question';
    final nextIcon = isLastQuestion
        ? AppIcons.checkCircleOutline
        : AppIcons.arrowForward;

    final nextButton = ElevatedButton(
      key: const ValueKey('exam_footer_next'),
      onPressed: isSubmitting ? null : onNextOrSubmit,
      style: ElevatedButton.styleFrom(
        backgroundColor: tokens.primaryDarkTeal,
        foregroundColor: Colors.white,
        disabledBackgroundColor: tokens.disabledNeutralBg,
        disabledForegroundColor: tokens.disabledNeutralText,
        elevation: 0,
        shadowColor: Colors.transparent,
        minimumSize: Size(isMobile ? 0 : 184, isMobile ? 50 : 46),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(
            child: Text(
              nextLabel,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                fontFamilyFallback: StudentArcticPalette.fontFallback,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Icon(nextIcon, size: 17),
        ],
      ),
    );

    if (isMobile) {
      return Container(
        decoration: BoxDecoration(
          color: tokens.cardBackground,
          border: Border(top: BorderSide(color: tokens.border)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0C3448).withValues(alpha: 0.06),
              blurRadius: 12,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
            child: Row(
              children: [
                Expanded(child: previousButton),
                const SizedBox(width: 12),
                Expanded(flex: 12, child: nextButton),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tokens.border),
        boxShadow: tokens.cardShadow,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          previousButton,
          const SizedBox(width: 16),
          nextButton,
        ],
      ),
    );
  }
}
