import 'package:flutter/material.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/features/auth/widgets/login_arctic_components.dart';
import 'package:mcq_test_app/features/student/widgets/student_dashboard_components.dart';
import 'package:mcq_test_app/models/test.dart';

/// Theme tokens scoped to the Arctic Ice Performance Report while remaining
/// compatible with custom dark/light [ThemeData].
@immutable
class ResultThemeTokens {
  const ResultThemeTokens({
    required this.darkNavy,
    required this.primaryTeal,
    required this.secondaryBlue,
    required this.lightBlueBg,
    required this.softBlueSurface,
    required this.cardBackground,
    required this.border,
    required this.primaryText,
    required this.secondaryText,
    required this.correctGreen,
    required this.correctBg,
    required this.correctBorder,
    required this.incorrectRed,
    required this.incorrectBg,
    required this.incorrectBorder,
    required this.infoBlueBg,
    required this.infoBlueBorder,
    required this.tealStatBg,
    required this.tealStatBorder,
    required this.cardShadow,
  });

  final Color darkNavy;
  final Color primaryTeal;
  final Color secondaryBlue;
  final Color lightBlueBg;
  final Color softBlueSurface;
  final Color cardBackground;
  final Color border;
  final Color primaryText;
  final Color secondaryText;
  final Color correctGreen;
  final Color correctBg;
  final Color correctBorder;
  final Color incorrectRed;
  final Color incorrectBg;
  final Color incorrectBorder;
  final Color infoBlueBg;
  final Color infoBlueBorder;
  final Color tealStatBg;
  final Color tealStatBorder;
  final List<BoxShadow> cardShadow;

  factory ResultThemeTokens.resolve(BuildContext context) {
    final theme = Theme.of(context);
    if (theme.brightness == Brightness.dark) {
      final cs = theme.colorScheme;
      final surface = cs.surface;
      const teal = Color(0xFF0E7490);
      return ResultThemeTokens(
        darkNavy: const Color(0xFF0D3548),
        primaryTeal: const Color(0xFF006D85),
        secondaryBlue: teal,
        lightBlueBg: cs.surface,
        softBlueSurface: Color.lerp(surface, teal, 0.16) ?? surface,
        cardBackground: cs.surfaceContainer,
        border: cs.outline.withValues(alpha: 0.45),
        primaryText: cs.onSurface,
        secondaryText: cs.onSurfaceVariant,
        correctGreen: const Color(0xFF22C55E),
        correctBg: const Color(0xFF133322),
        correctBorder: const Color(0xFF22C55E).withValues(alpha: 0.45),
        incorrectRed: const Color(0xFFEF4444),
        incorrectBg: const Color(0xFF3B1316),
        incorrectBorder: const Color(0xFFEF4444).withValues(alpha: 0.45),
        infoBlueBg: Color.lerp(surface, teal, 0.16) ?? surface,
        infoBlueBorder: teal.withValues(alpha: 0.4),
        tealStatBg: Color.lerp(surface, const Color(0xFF006D85), 0.18) ?? surface,
        tealStatBorder: const Color(0xFF006D85).withValues(alpha: 0.45),
        cardShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.24),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      );
    }

    return ResultThemeTokens(
      darkNavy: const Color(0xFF0D3548),
      primaryTeal: const Color(0xFF006D85),
      secondaryBlue: const Color(0xFF0E7490),
      lightBlueBg: const Color(0xFFEAF7FC),
      softBlueSurface: const Color(0xFFF3FAFD),
      cardBackground: Colors.white,
      border: const Color(0xFFD5E6EC),
      primaryText: const Color(0xFF102B3B),
      secondaryText: const Color(0xFF647B86),
      correctGreen: const Color(0xFF16A34A),
      correctBg: const Color(0xFFEAF8EF),
      correctBorder: const Color(0xFFBBE7CB),
      incorrectRed: const Color(0xFFDC2626),
      incorrectBg: const Color(0xFFFEF0F0),
      incorrectBorder: const Color(0xFFF5C6C6),
      infoBlueBg: const Color(0xFFEEF7FB),
      infoBlueBorder: const Color(0xFFC8E3EE),
      tealStatBg: const Color(0xFFE9F7F9),
      tealStatBorder: const Color(0xFFBFE3EA),
      cardShadow: [
        BoxShadow(
          color: const Color(0xFF0D3548).withValues(alpha: 0.05),
          blurRadius: 12,
          offset: const Offset(0, 3),
        ),
      ],
    );
  }
}

/// Consistent Arctic Ice header for the Performance Report screen.
class ResultReportHeader extends StatelessWidget {
  const ResultReportHeader({
    super.key,
    required this.isMobile,
    required this.embeddedInShell,
    required this.studentInitial,
    required this.onBack,
    this.maxWidth = 1100,
  });

  final bool isMobile;
  final bool embeddedInShell;
  final String studentInitial;
  final VoidCallback onBack;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final tokens = ResultThemeTokens.resolve(context);

    if (embeddedInShell && !isMobile) {
      return _buildSubHeader(tokens, horizontalPad: 0);
    }

    if (isMobile) {
      return DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [
              tokens.darkNavy,
              const Color(0xFF0E4D68),
              tokens.primaryTeal,
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: tokens.darkNavy.withValues(alpha: 0.16),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 4, 14, 10),
            child: Row(
              children: [
                IconButton(
                  key: const ValueKey('result_header_back'),
                  onPressed: onBack,
                  tooltip: 'Back',
                  icon: const Icon(
                    AppIcons.arrowBack,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Performance Report',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                          fontFamilyFallback: StudentArcticPalette.fontFallback,
                        ),
                      ),
                      SizedBox(height: 1),
                      Text(
                        'Your test results and performance summary',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Color(0xFFD5EFF7),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          fontFamilyFallback: StudentArcticPalette.fontFallback,
                        ),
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

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildDesktopTopBar(tokens),
        Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth + 48),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 18, 24, 0),
              child: _buildSubHeader(tokens, horizontalPad: 0),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDesktopTopBar(ResultThemeTokens tokens) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            tokens.darkNavy,
            const Color(0xFF0E4D68),
            tokens.primaryTeal,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: tokens.darkNavy.withValues(alpha: 0.16),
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
                        color: tokens.darkNavy,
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

  Widget _buildSubHeader(
    ResultThemeTokens tokens, {
    required double horizontalPad,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: horizontalPad),
      child: Row(
        children: [
          Tooltip(
            message: 'Back',
            child: Material(
              color: tokens.cardBackground,
              borderRadius: BorderRadius.circular(11),
              child: InkWell(
                key: const ValueKey('result_header_back'),
                onTap: onBack,
                borderRadius: BorderRadius.circular(11),
                mouseCursor: SystemMouseCursors.click,
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(11),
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
                  'Performance Report',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    color: tokens.primaryText,
                    letterSpacing: -0.3,
                    fontFamilyFallback: StudentArcticPalette.fontFallback,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Your test results and performance summary',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                    color: tokens.secondaryText,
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
}

/// Compact Arctic Ice success banner shown immediately after test submission.
class ResultSubmissionBanner extends StatelessWidget {
  const ResultSubmissionBanner({super.key, required this.isMobile});

  final bool isMobile;

  @override
  Widget build(BuildContext context) {
    final tokens = ResultThemeTokens.resolve(context);

    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [tokens.cardBackground, tokens.softBlueSurface],
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: tokens.border),
          boxShadow: tokens.cardShadow,
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _BannerWavePainter(
                      waveColor: StudentArcticPalette.cyanAccent.withValues(
                        alpha: 0.16,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: isMobile ? 16 : 24,
                vertical: isMobile ? 14 : 18,
              ),
              child: Row(
                children: [
                  Container(
                    width: isMobile ? 44 : 52,
                    height: isMobile ? 44 : 52,
                    decoration: BoxDecoration(
                      color: tokens.primaryTeal,
                      borderRadius: BorderRadius.circular(14),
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
                      AppIcons.checkCircleOutline,
                      color: Colors.white,
                      size: isMobile ? 24 : 28,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Test Submitted Successfully',
                          style: TextStyle(
                            fontSize: isMobile ? 17 : 20,
                            fontWeight: FontWeight.w800,
                            color: tokens.primaryText,
                            letterSpacing: -0.25,
                            fontFamilyFallback:
                                StudentArcticPalette.fontFallback,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Your answers have been recorded.',
                          style: TextStyle(
                            fontSize: isMobile ? 13 : 14,
                            fontWeight: FontWeight.w500,
                            color: tokens.secondaryText,
                            fontFamilyFallback:
                                StudentArcticPalette.fontFallback,
                          ),
                        ),
                      ],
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

/// Arctic Ice Performance Score Overview card with animated circular indicator
/// and tier-matched motivational copy.
class ResultScoreOverviewCard extends StatelessWidget {
  const ResultScoreOverviewCard({
    super.key,
    required this.score,
    required this.total,
    required this.percentage,
    required this.isMobile,
    required this.isTeacher,
    this.studentName,
    this.test,
  });

  final int score;
  final int total;
  final double percentage;
  final bool isMobile;
  final bool isTeacher;
  final String? studentName;
  final Test? test;

  @override
  Widget build(BuildContext context) {
    final tokens = ResultThemeTokens.resolve(context);
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final roundedAccuracy = percentage.round().clamp(0, 100);
    final ratio = total <= 0 ? 0.0 : (score / total).clamp(0.0, 1.0);

    final String remark;
    final String subMotivation;
    final IconData remarkIcon;
    final Color ringColor;

    if (percentage >= 80) {
      remark = 'Exceptional Work!';
      subMotivation = 'Outstanding mastery of the concepts.';
      remarkIcon = AppIcons.trophy;
      ringColor = tokens.correctGreen;
    } else if (percentage >= 50) {
      remark = 'Good Effort!';
      subMotivation = 'You are building a strong foundation.';
      remarkIcon = AppIcons.thumbUp;
      ringColor = tokens.secondaryBlue;
    } else {
      remark = 'Keep Practicing!';
      subMotivation = 'Every attempt is a step towards improvement.';
      remarkIcon = AppIcons.trendingUp;
      ringColor = tokens.primaryTeal;
    }

    final cleanStudent = (studentName ?? '').trim();
    final answeredLine = isTeacher
        ? (cleanStudent.isNotEmpty
              ? '$cleanStudent answered $score out of $total questions correctly.'
              : 'Student correctly answered $score out of $total questions.')
        : 'You correctly answered $score out of $total questions.';

    final testTitle = test == null
        ? null
        : ((test!.title != null && test!.title!.trim().isNotEmpty)
              ? test!.title!.trim()
              : '${test!.subject} \u2022 ${test!.topic}');

    final circularIndicator = Semantics(
      label: 'Score $score out of $total, Accuracy $roundedAccuracy percent',
      child: SizedBox(
        width: isMobile ? 124 : 134,
        height: isMobile ? 124 : 134,
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0, end: ratio),
          duration: disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 700),
          curve: Curves.easeOutCubic,
          builder: (context, animatedRatio, _) {
            return Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: isMobile ? 114 : 122,
                  height: isMobile ? 114 : 122,
                  child: CircularProgressIndicator(
                    value: animatedRatio,
                    strokeWidth: 10,
                    strokeCap: StrokeCap.round,
                    backgroundColor: const Color(0xFFDDF3FA),
                    valueColor: AlwaysStoppedAnimation<Color>(ringColor),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$score/$total',
                      style: TextStyle(
                        fontSize: isMobile ? 23 : 25,
                        fontWeight: FontWeight.w800,
                        color: tokens.primaryText,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    Text(
                      '$roundedAccuracy% Accuracy',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: tokens.secondaryText,
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );

    final motivationalDetails = Column(
      crossAxisAlignment: isMobile
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (testTitle != null) ...[
          Text(
            testTitle,
            textAlign: isMobile ? TextAlign.center : TextAlign.start,
            style: TextStyle(
              fontSize: isMobile ? 15.5 : 17,
              fontWeight: FontWeight.w800,
              color: tokens.darkNavy,
              fontFamilyFallback: StudentArcticPalette.fontFallback,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            alignment: isMobile ? WrapAlignment.center : WrapAlignment.start,
            spacing: 12,
            runSpacing: 4,
            children: [
              _MiniMetaChip(
                icon: AppIcons.scienceOutline,
                text: test!.subject,
                tokens: tokens,
              ),
              _MiniMetaChip(
                icon: AppIcons.classRoom,
                text: test!.studentClass.trim().toLowerCase().startsWith('std')
                    ? test!.studentClass.trim()
                    : 'Std ${test!.studentClass.trim()}',
                tokens: tokens,
              ),
              _MiniMetaChip(
                icon: AppIcons.schedule,
                text:
                    '${test!.duration} min${test!.duration == 1 ? '' : 's'}',
                tokens: tokens,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(height: 1, color: tokens.border),
          const SizedBox(height: 12),
        ],
        Row(
          mainAxisAlignment: isMobile
              ? MainAxisAlignment.center
              : MainAxisAlignment.start,
          mainAxisSize: isMobile ? MainAxisSize.max : MainAxisSize.min,
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: tokens.infoBlueBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: tokens.infoBlueBorder),
              ),
              alignment: Alignment.center,
              child: Icon(remarkIcon, size: 18, color: tokens.primaryTeal),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                remark,
                style: TextStyle(
                  fontSize: isMobile ? 18 : 20,
                  fontWeight: FontWeight.w800,
                  color: tokens.primaryText,
                  letterSpacing: -0.25,
                  fontFamilyFallback: StudentArcticPalette.fontFallback,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          answeredLine,
          textAlign: isMobile ? TextAlign.center : TextAlign.start,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: tokens.primaryText,
            height: 1.4,
            fontFamilyFallback: StudentArcticPalette.fontFallback,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subMotivation,
          textAlign: isMobile ? TextAlign.center : TextAlign.start,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
            color: tokens.secondaryText,
            height: 1.4,
            fontFamilyFallback: StudentArcticPalette.fontFallback,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          alignment: isMobile ? WrapAlignment.center : WrapAlignment.start,
          spacing: 10,
          runSpacing: 8,
          children: [
            _MetricPillTag(
              label: 'Score: $score/$total',
              bgColor: tokens.softBlueSurface,
              borderColor: tokens.border,
              textColor: tokens.darkNavy,
            ),
            _MetricPillTag(
              label: 'Accuracy: $roundedAccuracy%',
              bgColor: tokens.tealStatBg,
              borderColor: tokens.tealStatBorder,
              textColor: tokens.primaryTeal,
            ),
          ],
        ),
      ],
    );

    return Container(
      padding: EdgeInsets.all(isMobile ? 18 : 24),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: tokens.border),
        boxShadow: tokens.cardShadow,
      ),
      child: isMobile
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                circularIndicator,
                const SizedBox(height: 16),
                motivationalDetails,
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(child: motivationalDetails),
                Container(
                  height: 112,
                  width: 1,
                  margin: const EdgeInsets.symmetric(horizontal: 24),
                  color: tokens.border,
                ),
                circularIndicator,
              ],
            ),
    );
  }
}

/// Four compact Arctic Ice result statistic cards arranged in a single horizontal
/// row on Desktop/Web and a clean 2x2 grid on Mobile.
class ResultStatsGrid extends StatelessWidget {
  const ResultStatsGrid({
    super.key,
    required this.totalQuestions,
    required this.correctAnswers,
    required this.incorrectAnswers,
    required this.accuracyPercent,
    required this.isMobile,
    this.unansweredCount = 0,
  });

  final int totalQuestions;
  final int correctAnswers;
  final int incorrectAnswers;
  final int accuracyPercent;
  final bool isMobile;
  final int unansweredCount;

  @override
  Widget build(BuildContext context) {
    final tokens = ResultThemeTokens.resolve(context);

    final cards = [
      _StatTileCard(
        icon: AppIcons.quizOutline,
        value: '$totalQuestions',
        label: 'Total Questions',
        accentColor: tokens.secondaryBlue,
        backgroundColor: tokens.infoBlueBg,
        borderColor: tokens.infoBlueBorder,
        tokens: tokens,
        compact: isMobile,
      ),
      _StatTileCard(
        icon: AppIcons.checkCircle,
        value: '$correctAnswers',
        label: 'Correct Answers',
        accentColor: tokens.correctGreen,
        backgroundColor: tokens.correctBg,
        borderColor: tokens.correctBorder,
        tokens: tokens,
        compact: isMobile,
      ),
      _StatTileCard(
        icon: AppIcons.cancel,
        value: '$incorrectAnswers',
        label: 'Incorrect Answers',
        accentColor: tokens.incorrectRed,
        backgroundColor: tokens.incorrectBg,
        borderColor: tokens.incorrectBorder,
        tokens: tokens,
        compact: isMobile,
      ),
      _StatTileCard(
        icon: AppIcons.showChart,
        value: '$accuracyPercent%',
        label: 'Accuracy',
        accentColor: tokens.primaryTeal,
        backgroundColor: tokens.tealStatBg,
        borderColor: tokens.tealStatBorder,
        tokens: tokens,
        compact: isMobile,
      ),
    ];

    Widget gridWidget;
    if (isMobile) {
      gridWidget = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(child: cards[0]),
              const SizedBox(width: 12),
              Expanded(child: cards[1]),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: cards[2]),
              const SizedBox(width: 12),
              Expanded(child: cards[3]),
            ],
          ),
        ],
      );
    } else {
      gridWidget = Row(
        children: [
          for (int i = 0; i < cards.length; i++) ...[
            if (i > 0) const SizedBox(width: 14),
            Expanded(child: cards[i]),
          ],
        ],
      );
    }

    if (unansweredCount <= 0) return gridWidget;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        gridWidget,
        const SizedBox(height: 10),
        Align(
          alignment: isMobile ? Alignment.center : Alignment.centerRight,
          child: Text(
            '$unansweredCount question${unansweredCount == 1 ? '' : 's'} unanswered',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: tokens.secondaryText,
              fontFamilyFallback: StudentArcticPalette.fontFallback,
            ),
          ),
        ),
      ],
    );
  }
}

/// Primary dark teal `Back to Dashboard` action button supporting centered
/// desktop sizing and SafeArea full-width mobile placement.
class ResultBackToDashboardButton extends StatelessWidget {
  const ResultBackToDashboardButton({
    super.key,
    required this.isMobile,
    required this.isNavigating,
    required this.onPressed,
  });

  final bool isMobile;
  final bool isNavigating;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = ResultThemeTokens.resolve(context);
    final button = ElevatedButton.icon(
      key: const ValueKey('result_back_to_dashboard'),
      onPressed: isNavigating ? null : onPressed,
      icon: const Icon(AppIcons.home, size: 19),
      label: const Text(
        'Back to Dashboard',
        style: TextStyle(
          fontSize: 14.5,
          fontWeight: FontWeight.w700,
          fontFamilyFallback: StudentArcticPalette.fontFallback,
        ),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: tokens.primaryTeal,
        foregroundColor: Colors.white,
        disabledBackgroundColor: tokens.primaryTeal.withValues(alpha: 0.6),
        disabledForegroundColor: Colors.white,
        elevation: 0,
        shadowColor: Colors.transparent,
        minimumSize: Size(isMobile ? double.infinity : 230, 50),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );

    if (isMobile) {
      return SizedBox(width: double.infinity, child: button);
    }

    return Center(child: button);
  }
}

class _StatTileCard extends StatelessWidget {
  const _StatTileCard({
    required this.icon,
    required this.value,
    required this.label,
    required this.accentColor,
    required this.backgroundColor,
    required this.borderColor,
    required this.tokens,
    required this.compact,
  });

  final IconData icon;
  final String value;
  final String label;
  final Color accentColor;
  final Color backgroundColor;
  final Color borderColor;
  final ResultThemeTokens tokens;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 12 : 16,
        vertical: compact ? 14 : 16,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
        boxShadow: tokens.cardShadow,
      ),
      child: Row(
        children: [
          Container(
            width: compact ? 36 : 42,
            height: compact ? 36 : 42,
            decoration: BoxDecoration(
              color: tokens.cardBackground,
              shape: BoxShape.circle,
              border: Border.all(color: borderColor),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: compact ? 18 : 20, color: accentColor),
          ),
          SizedBox(width: compact ? 10 : 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: compact ? 19 : 22,
                    fontWeight: FontWeight.w800,
                    color: accentColor,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: compact ? 11.5 : 12.5,
                    fontWeight: FontWeight.w600,
                    color: tokens.secondaryText,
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
}

class _MiniMetaChip extends StatelessWidget {
  const _MiniMetaChip({
    required this.icon,
    required this.text,
    required this.tokens,
  });

  final IconData icon;
  final String text;
  final ResultThemeTokens tokens;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: tokens.secondaryBlue),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            text,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: tokens.secondaryText,
              fontFamilyFallback: StudentArcticPalette.fontFallback,
            ),
          ),
        ),
      ],
    );
  }
}

class _MetricPillTag extends StatelessWidget {
  const _MetricPillTag({
    required this.label,
    required this.bgColor,
    required this.borderColor,
    required this.textColor,
  });

  final String label;
  final Color bgColor;
  final Color borderColor;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: textColor,
          fontFamilyFallback: StudentArcticPalette.fontFallback,
        ),
      ),
    );
  }
}

class _BannerWavePainter extends CustomPainter {
  const _BannerWavePainter({required this.waveColor});

  final Color waveColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final p = Paint()
      ..color = waveColor
      ..style = PaintingStyle.fill;
    final path = Path()
      ..moveTo(w * 0.56, h)
      ..cubicTo(w * 0.72, h * 0.44, w * 0.86, h * 0.16, w, h * 0.44)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(covariant _BannerWavePainter oldDelegate) =>
      waveColor != oldDelegate.waveColor;
}
