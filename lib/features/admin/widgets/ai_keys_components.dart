import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/core/theme/app_text_styles.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_theme.dart';
import 'package:mcq_test_app/models/api_key.dart';

/// Color and layout tokens tailored to the AI Keys Arctic Ice redesign.
class AiKeysPalette {
  AiKeysPalette._();

  static const Color primaryNavy = Color(0xFF0C3448);
  static const Color primaryBlue = Color(0xFF0E506D);
  static const Color tealAccent = Color(0xFF087F9C);
  static const Color lightCyan = Color(0xFFDDF3FA);
  static const Color softBlueCard = Color(0xFFEAF7FC);
  static const Color pageBackground = Color(0xFFEDF8FC);
  static const Color cardBackground = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFCDE3EB);
  static const Color rowDivider = Color(0xFFE6F2F6);
  static const Color rowHover = Color(0xFFF4FAFD);
  static const Color primaryText = Color(0xFF102B3F);
  static const Color secondaryText = Color(0xFF607D8B);
  static const Color activeGreen = Color(0xFF16A34A);
  static const Color activeBackground = Color(0xFFE7F7ED);
  static const Color activeBorder = Color(0xFFC2E7D0);
  static const Color inactiveBackground = Color(0xFFF1F5F9);
  static const Color inactiveTrack = Color(0xFFCBD5E1);
  static const Color deleteRed = Color(0xFFDC2626);
  static const Color deleteSoftBg = Color(0xFFFEE2E2);
}

enum AiProviderKind { chatGpt, gemini, other }

class AiProviderMeta {
  const AiProviderMeta({
    required this.kind,
    required this.displayName,
    required this.searchKeywords,
  });

  final AiProviderKind kind;
  final String displayName;
  final String searchKeywords;
}

/// Resolves AI provider metadata using existing key prefix rules and key label.
AiProviderMeta detectAiProvider(ApiKey apiKey) {
  return detectAiProviderFromRaw(rawKey: apiKey.key, keyName: apiKey.name);
}

AiProviderMeta detectAiProviderFromRaw({
  required String rawKey,
  required String keyName,
}) {
  final cleanKey = rawKey.trim();
  final lowerKey = cleanKey.toLowerCase();
  final lowerName = keyName.trim().toLowerCase();

  if (lowerKey.startsWith('sk-') ||
      (!lowerKey.startsWith('aiza') &&
          (lowerName.contains('chatgpt') ||
              lowerName.contains('openai') ||
              lowerName.contains('gpt')))) {
    return const AiProviderMeta(
      kind: AiProviderKind.chatGpt,
      displayName: 'ChatGPT',
      searchKeywords: 'chatgpt openai gpt',
    );
  }

  if (lowerKey.startsWith('aiza') ||
      lowerKey.startsWith('aq.') ||
      lowerName.contains('gemini') ||
      lowerName.contains('google')) {
    return const AiProviderMeta(
      kind: AiProviderKind.gemini,
      displayName: 'Gemini',
      searchKeywords: 'gemini google ai',
    );
  }

  return const AiProviderMeta(
    kind: AiProviderKind.other,
    displayName: 'AI Provider',
    searchKeywords: 'ai provider key',
  );
}

/// Masks an API credential cleanly without exposing the middle secret.
String maskApiKey(String raw) {
  final clean = raw.trim();
  if (clean.length <= 10) return '••••••••';
  return '${clean.substring(0, 7)}••••••••${clean.substring(clean.length - 4)}';
}

/// Compact human-readable token formatter (e.g. `4.9M`, `4.19M`, `125K`, `0`).
String formatCompactTokens(int count) {
  if (count <= 0) return '0';
  if (count >= 1000000) {
    final val = (count / 1000000)
        .toStringAsFixed(2)
        .replaceFirst(RegExp(r'\.?0+$'), '');
    return '${val}M';
  }
  if (count >= 1000) {
    final val = (count / 1000)
        .toStringAsFixed(1)
        .replaceFirst(RegExp(r'\.?0+$'), '');
    return '${val}K';
  }
  return '$count';
}

/// Full comma-separated integer format for tooltips.
String formatExactTokens(int count) {
  final str = count.toString();
  final buffer = StringBuffer();
  for (int i = 0; i < str.length; i++) {
    final posFromRight = str.length - i;
    buffer.write(str[i]);
    if (posFromRight > 1 && posFromRight % 3 == 1) {
      buffer.write(',');
    }
  }
  return buffer.toString();
}

/// Renders an authentic provider badge icon for ChatGPT, Gemini, or fallback AI.
class AiProviderIcon extends StatelessWidget {
  const AiProviderIcon({
    super.key,
    required this.kind,
    this.size = 22,
  });

  final AiProviderKind kind;
  final double size;

  @override
  Widget build(BuildContext context) {
    switch (kind) {
      case AiProviderKind.chatGpt:
        return SizedBox(
          width: size,
          height: size,
          child: const CustomPaint(painter: _OpenAiLogoPainter()),
        );
      case AiProviderKind.gemini:
        return SizedBox(
          width: size,
          height: size,
          child: const CustomPaint(painter: _GeminiSparklePainter()),
        );
      case AiProviderKind.other:
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: AiKeysPalette.lightCyan,
            borderRadius: BorderRadius.circular(size * 0.3),
          ),
          alignment: Alignment.center,
          child: Icon(
            AppIcons.autoAwesome,
            size: size * 0.62,
            color: AiKeysPalette.tealAccent,
          ),
        );
    }
  }
}

class _GeminiSparklePainter extends CustomPainter {
  const _GeminiSparklePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w * 0.5;
    final cy = h * 0.5;
    final r = math.min(w, h) * 0.48;

    final path = Path()
      ..moveTo(cx, cy - r)
      ..quadraticBezierTo(cx, cy, cx + r, cy)
      ..quadraticBezierTo(cx, cy, cx, cy + r)
      ..quadraticBezierTo(cx, cy, cx - r, cy)
      ..quadraticBezierTo(cx, cy, cx, cy - r)
      ..close();

    final paint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFF4285F4),
          Color(0xFF34A853),
          Color(0xFFFBBC05),
          Color(0xFFEA4335),
        ],
        stops: [0.0, 0.36, 0.68, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, w, h))
      ..style = PaintingStyle.fill;

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _OpenAiLogoPainter extends CustomPainter {
  const _OpenAiLogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerR = math.min(size.width, size.height) * 0.42;
    final strokeW = math.max(1.3, size.width * 0.082);
    final paint = Paint()
      ..color = AiKeysPalette.primaryText
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final loopR = outerR * 0.48;
    for (int i = 0; i < 6; i++) {
      final angle = (math.pi / 3) * i - (math.pi / 6);
      final offset = Offset(
        center.dx + math.cos(angle) * (outerR * 0.42),
        center.dy + math.sin(angle) * (outerR * 0.42),
      );
      canvas.drawArc(
        Rect.fromCircle(center: offset, radius: loopR),
        angle - math.pi * 0.68,
        math.pi * 1.15,
        false,
        paint,
      );
    }

    canvas.drawCircle(
      center,
      outerR * 0.16,
      Paint()
        ..color = AiKeysPalette.primaryText
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW * 0.85,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Top Arctic dark navy header and contextual sub-header across Mobile, Tablet, and Desktop.
class AiKeysHeader extends StatelessWidget {
  const AiKeysHeader({
    super.key,
    required this.isMobile,
    required this.isDesktop,
    required this.isLoading,
    required this.onBack,
    required this.onRefresh,
    required this.onAddKey,
    this.maxContentWidth = 1360,
    this.horizontalPadding = 24,
  });

  final bool isMobile;
  final bool isDesktop;
  final bool isLoading;
  final VoidCallback onBack;
  final VoidCallback onRefresh;
  final VoidCallback onAddKey;
  final double maxContentWidth;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    if (isMobile) {
      return Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AiKeysPalette.primaryNavy,
              AiKeysPalette.primaryBlue,
              Color(0xFF0E4A65),
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: AiKeysPalette.primaryNavy.withValues(alpha: 0.18),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Stack(
          children: [
            const Positioned.fill(
              child: IgnorePointer(
                child: RepaintBoundary(
                  child: CustomPaint(painter: _HeaderBannerWavePainter()),
                ),
              ),
            ),
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(6, 6, 8, 10),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: onBack,
                      tooltip: 'Back',
                      color: Colors.white,
                      icon: const Icon(AppIcons.arrowBack, size: 21),
                    ),
                    const SizedBox(width: 2),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'AI Keys',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                              height: 1.15,
                              fontFamilyFallback:
                                  AdminArcticPalette.fontFallback,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            'Manage AI provider keys. Only admins can manage keys.',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.84),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                              height: 1.25,
                              fontFamilyFallback:
                                  AdminArcticPalette.fontFallback,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: isLoading ? null : onRefresh,
                      tooltip: 'Refresh',
                      color: Colors.white,
                      icon: const Icon(AppIcons.refresh, size: 21),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    // Desktop (>= 1024) and Tablet (600..1023): compact Dark Navy brand bar + clean sub-header
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                AiKeysPalette.primaryNavy,
                AiKeysPalette.primaryBlue,
                Color(0xFF0B4662),
              ],
            ),
          ),
          child: Stack(
            children: [
              const Positioned.fill(
                child: IgnorePointer(
                  child: RepaintBoundary(
                    child: CustomPaint(painter: _HeaderBannerWavePainter()),
                  ),
                ),
              ),
              SafeArea(
                bottom: false,
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: maxContentWidth),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: horizontalPadding,
                        vertical: 11,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.22),
                              ),
                            ),
                            alignment: Alignment.center,
                            child: const Icon(
                              AppIcons.school,
                              color: Colors.white,
                              size: 19,
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Text(
                            'MCQ Pro',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 17.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.2,
                              fontFamilyFallback:
                                  AdminArcticPalette.fontFallback,
                            ),
                          ),
                          Container(
                            height: 18,
                            width: 1,
                            margin: const EdgeInsets.symmetric(horizontal: 14),
                            color: Colors.white.withValues(alpha: 0.24),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.20),
                              ),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  AppIcons.adminPanel,
                                  color: Colors.white,
                                  size: 14,
                                ),
                                SizedBox(width: 6),
                                Text(
                                  'Admin',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxContentWidth),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                16,
                horizontalPadding,
                0,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Material(
                    color: Colors.white.withValues(alpha: 0.82),
                    borderRadius: BorderRadius.circular(11),
                    child: InkWell(
                      onTap: onBack,
                      borderRadius: BorderRadius.circular(11),
                      mouseCursor: SystemMouseCursors.click,
                      child: Tooltip(
                        message: 'Back to Dashboard',
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(11),
                            border: Border.all(color: AiKeysPalette.border),
                          ),
                          alignment: Alignment.center,
                          child: const Icon(
                            AppIcons.arrowBack,
                            color: AiKeysPalette.primaryText,
                            size: 19,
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
                          'AI Keys',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AiKeysPalette.primaryText,
                            fontSize: isDesktop ? 24 : 21,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                            height: 1.15,
                            fontFamilyFallback:
                                AdminArcticPalette.fontFallback,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Manage AI provider keys. Only admins can manage keys.',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AiKeysPalette.secondaryText,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            fontFamilyFallback:
                                AdminArcticPalette.fontFallback,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Tooltip(
                    message: 'Refresh AI Keys',
                    child: Material(
                      color: AiKeysPalette.cardBackground,
                      borderRadius: BorderRadius.circular(11),
                      child: InkWell(
                        onTap: isLoading ? null : onRefresh,
                        borderRadius: BorderRadius.circular(11),
                        mouseCursor: SystemMouseCursors.click,
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(11),
                            border: Border.all(color: AiKeysPalette.border),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            AppIcons.refresh,
                            size: 18,
                            color: isLoading
                                ? AiKeysPalette.secondaryText.withValues(
                                    alpha: 0.5,
                                  )
                                : AiKeysPalette.primaryBlue,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  _AddAiKeyPrimaryButton(
                    onPressed: onAddKey,
                    compact: !isDesktop,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _AddAiKeyPrimaryButton extends StatefulWidget {
  const _AddAiKeyPrimaryButton({
    required this.onPressed,
    this.compact = false,
  });

  final VoidCallback onPressed;
  final bool compact;

  @override
  State<_AddAiKeyPrimaryButton> createState() => _AddAiKeyPrimaryButtonState();
}

class _AddAiKeyPrimaryButtonState extends State<_AddAiKeyPrimaryButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: _hovered
                ? const [AiKeysPalette.primaryNavy, AiKeysPalette.primaryBlue]
                : const [AiKeysPalette.primaryBlue, AiKeysPalette.tealAccent],
          ),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: AiKeysPalette.primaryBlue.withValues(alpha: 0.22),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: widget.onPressed,
            borderRadius: BorderRadius.circular(12),
            mouseCursor: SystemMouseCursors.click,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: widget.compact ? 14 : 18,
                vertical: 10,
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(AppIcons.add, size: 17, color: Colors.white),
                  SizedBox(width: 6),
                  Text(
                    'Add AI Key',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.1,
                      fontFamilyFallback: AdminArcticPalette.fontFallback,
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
}

class _HeaderBannerWavePainter extends CustomPainter {
  const _HeaderBannerWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final wave1 = Paint()
      ..color = Colors.white.withValues(alpha: 0.06)
      ..style = PaintingStyle.fill;
    final p1 = Path()
      ..moveTo(w * 0.52, 0)
      ..cubicTo(w * 0.68, h * 0.45, w * 0.85, h * 0.12, w, h * 0.68)
      ..lineTo(w, 0)
      ..close();
    canvas.drawPath(p1, wave1);

    final wave2 = Paint()
      ..color = AdminArcticPalette.iceBlue.withValues(alpha: 0.08)
      ..style = PaintingStyle.fill;
    final p2 = Path()
      ..moveTo(0, h)
      ..quadraticBezierTo(w * 0.24, h * 0.62, w * 0.56, h)
      ..close();
    canvas.drawPath(p2, wave2);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Statistic KPI card (`Total Keys`, `Active Keys`, `Total Tokens`) across Mobile, Tablet, and Desktop.
class AiKeyStatCard extends StatelessWidget {
  const AiKeyStatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.isActiveVariant,
    this.isCompact = false,
    this.tooltip,
  });

  final String label;
  final String value;
  final IconData icon;
  final bool isActiveVariant;
  final bool isCompact;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final bgColor = isActiveVariant
        ? AiKeysPalette.activeBackground
        : AiKeysPalette.softBlueCard;
    final borderColor = isActiveVariant
        ? AiKeysPalette.activeBorder
        : AiKeysPalette.border;
    final iconColor = isActiveVariant
        ? AiKeysPalette.activeGreen
        : AiKeysPalette.primaryBlue;
    final valueColor = isActiveVariant
        ? AiKeysPalette.activeGreen
        : AiKeysPalette.primaryNavy;

    final Widget cardContent;
    if (isCompact) {
      cardContent = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: iconColor),
              const SizedBox(width: 5),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AiKeysPalette.primaryText,
                      fontFamilyFallback: AdminArcticPalette.fontFallback,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: valueColor,
                height: 1.05,
                fontFamilyFallback: AdminArcticPalette.fontFallback,
              ),
            ),
          ),
        ],
      );
    } else {
      cardContent = Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.78),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isActiveVariant
                    ? AiKeysPalette.activeGreen.withValues(alpha: 0.25)
                    : AiKeysPalette.border,
              ),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 22, color: iconColor),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AiKeysPalette.primaryText,
                    fontFamilyFallback: AdminArcticPalette.fontFallback,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: valueColor,
                    height: 1.1,
                    fontFamilyFallback: AdminArcticPalette.fontFallback,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    final box = Container(
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? 10 : 16,
        vertical: isCompact ? 10 : 14,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(isCompact ? 12 : 14),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: AiKeysPalette.primaryNavy.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: cardContent,
    );

    if (tooltip != null && tooltip!.isNotEmpty) {
      return Tooltip(message: tooltip!, child: box);
    }
    return box;
  }
}

/// Three equal-width KPI statistics cards arranged responsively.
class AiKeysStatsRow extends StatelessWidget {
  const AiKeysStatsRow({
    super.key,
    required this.totalKeys,
    required this.activeKeys,
    required this.totalTokens,
    required this.isMobile,
  });

  final int totalKeys;
  final int activeKeys;
  final int totalTokens;
  final bool isMobile;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final ultraNarrow = constraints.maxWidth < 305;
        final gap = isMobile ? 8.0 : 16.0;
        final cards = <Widget>[
          AiKeyStatCard(
            label: 'Total Keys',
            value: '$totalKeys',
            icon: AppIcons.vpnKey,
            isActiveVariant: false,
            isCompact: isMobile,
          ),
          AiKeyStatCard(
            label: 'Active Keys',
            value: '$activeKeys',
            icon: AppIcons.checkCircle,
            isActiveVariant: true,
            isCompact: isMobile,
          ),
          AiKeyStatCard(
            label: 'Total Tokens',
            value: formatCompactTokens(totalTokens),
            icon: AppIcons.bolt,
            isActiveVariant: false,
            isCompact: isMobile,
            tooltip: '${formatExactTokens(totalTokens)} total tokens used',
          ),
        ];

        if (ultraNarrow) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: cards[0]),
                  SizedBox(width: gap),
                  Expanded(child: cards[1]),
                ],
              ),
              SizedBox(height: gap),
              cards[2],
            ],
          );
        }

        return Row(
          children: [
            Expanded(child: cards[0]),
            SizedBox(width: gap),
            Expanded(child: cards[1]),
            SizedBox(width: gap),
            Expanded(child: cards[2]),
          ],
        );
      },
    );
  }
}

/// Search field for filtering keys by label, snippet, or AI provider.
class AiKeySearchBar extends StatelessWidget {
  const AiKeySearchBar({
    super.key,
    required this.controller,
    required this.onChanged,
    required this.onClear,
    this.isMobile = false,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final bool isMobile;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: isMobile ? 42 : 44,
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        style: TextStyle(
          fontSize: isMobile ? 13 : 13.5,
          fontWeight: FontWeight.w500,
          color: AiKeysPalette.primaryText,
          fontFamilyFallback: AdminArcticPalette.fontFallback,
        ),
        decoration: InputDecoration(
          hintText: 'Search by key name or provider...',
          hintStyle: TextStyle(
            fontSize: isMobile ? 12.5 : 13.5,
            fontWeight: FontWeight.w500,
            color: AiKeysPalette.secondaryText,
          ),
          filled: true,
          fillColor: AiKeysPalette.cardBackground,
          prefixIcon: Icon(
            AppIcons.search,
            size: isMobile ? 17 : 18,
            color: AiKeysPalette.secondaryText,
          ),
          suffixIcon: controller.text.isNotEmpty
              ? IconButton(
                  tooltip: 'Clear search',
                  icon: const Icon(AppIcons.clear, size: 17),
                  color: AiKeysPalette.secondaryText,
                  onPressed: onClear,
                )
              : null,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 10,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AiKeysPalette.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(
              color: AiKeysPalette.primaryBlue,
              width: 1.5,
            ),
          ),
        ),
      ),
    );
  }
}

/// Segmented status filter pills: `All (N)`, `Active (N)`, `Inactive (N)`.
class AiKeyStatusFilter extends StatelessWidget {
  const AiKeyStatusFilter({
    super.key,
    required this.selectedFilter,
    required this.totalCount,
    required this.activeCount,
    required this.inactiveCount,
    required this.onChanged,
    this.isMobile = false,
  });

  final String selectedFilter;
  final int totalCount;
  final int activeCount;
  final int inactiveCount;
  final ValueChanged<String> onChanged;
  final bool isMobile;

  @override
  Widget build(BuildContext context) {
    final chips = [
      (label: 'All', value: 'all', count: totalCount),
      (label: 'Active', value: 'active', count: activeCount),
      (label: 'Inactive', value: 'inactive', count: inactiveCount),
    ];

    if (isMobile) {
      return Row(
        children: [
          for (int i = 0; i < chips.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(
              child: _StatusFilterChip(
                label: '${chips[i].label} (${chips[i].count})',
                selected: selectedFilter == chips[i].value,
                compact: true,
                onTap: () => onChanged(chips[i].value),
              ),
            ),
          ],
        ],
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (int i = 0; i < chips.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          _StatusFilterChip(
            label: '${chips[i].label} (${chips[i].count})',
            selected: selectedFilter == chips[i].value,
            compact: false,
            onTap: () => onChanged(chips[i].value),
          ),
        ],
      ],
    );
  }
}

class _StatusFilterChip extends StatefulWidget {
  const _StatusFilterChip({
    required this.label,
    required this.selected,
    required this.compact,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool compact;
  final VoidCallback onTap;

  @override
  State<_StatusFilterChip> createState() => _StatusFilterChipState();
}

class _StatusFilterChipState extends State<_StatusFilterChip> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final bg = widget.selected
        ? AiKeysPalette.primaryNavy
        : _hovered
        ? AiKeysPalette.softBlueCard
        : AiKeysPalette.cardBackground;
    final border = widget.selected
        ? AiKeysPalette.primaryNavy
        : AiKeysPalette.border;
    final fg = widget.selected ? Colors.white : AiKeysPalette.primaryText;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(999),
          mouseCursor: SystemMouseCursors.click,
          child: Container(
            height: widget.compact ? 36 : 42,
            padding: EdgeInsets.symmetric(
              horizontal: widget.compact ? 8 : 16,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: border),
            ),
            alignment: Alignment.center,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                widget.label,
                maxLines: 1,
                style: TextStyle(
                  fontSize: widget.compact ? 12 : 13,
                  fontWeight: widget.selected ? FontWeight.w700 : FontWeight.w600,
                  color: fg,
                  fontFamilyFallback: AdminArcticPalette.fontFallback,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Masked credential container with authorized reveal toggle and copy action.
class AiKeyCredentialField extends StatelessWidget {
  const AiKeyCredentialField({
    super.key,
    required this.apiKey,
    required this.isRevealed,
    required this.onToggleReveal,
    required this.onCopy,
    this.compact = false,
  });

  final ApiKey apiKey;
  final bool isRevealed;
  final VoidCallback onToggleReveal;
  final VoidCallback onCopy;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final displayText = isRevealed ? apiKey.key : maskApiKey(apiKey.key);

    return Container(
      height: compact ? 38 : 36,
      padding: EdgeInsets.only(left: compact ? 10 : 12, right: 4),
      decoration: BoxDecoration(
        color: AiKeysPalette.lightCyan.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(
          color: AiKeysPalette.border.withValues(alpha: 0.85),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: isRevealed
                ? SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SelectableText(
                      displayText,
                      maxLines: 1,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AiKeysPalette.primaryText,
                      ),
                    ),
                  )
                : Text(
                    displayText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AiKeysPalette.primaryText,
                      letterSpacing: 0.4,
                    ),
                  ),
          ),
          const SizedBox(width: 4),
          _CredentialMiniIconButton(
            icon: isRevealed ? AppIcons.visibilityOff : AppIcons.visibility,
            tooltip: isRevealed ? 'Hide Key' : 'Reveal Key',
            onPressed: onToggleReveal,
          ),
          _CredentialMiniIconButton(
            icon: AppIcons.copy,
            tooltip: 'Copy Key',
            onPressed: onCopy,
          ),
        ],
      ),
    );
  }
}

class _CredentialMiniIconButton extends StatelessWidget {
  const _CredentialMiniIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(7),
        mouseCursor: SystemMouseCursors.click,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(
            icon,
            size: 16,
            color: AiKeysPalette.secondaryText,
          ),
        ),
      ),
    );
  }
}

/// Active green / inactive gray toggle switch for API keys.
class AiKeyStatusSwitch extends StatelessWidget {
  const AiKeyStatusSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.tooltip,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final sw = SizedBox(
      height: 28,
      child: FittedBox(
        fit: BoxFit.contain,
        child: Switch(
          value: value,
          onChanged: onChanged,
          thumbColor: const WidgetStatePropertyAll<Color>(Colors.white),
          trackColor: WidgetStateProperty.resolveWith<Color>((states) {
            return states.contains(WidgetState.selected)
                ? AiKeysPalette.activeGreen
                : AiKeysPalette.inactiveTrack;
          }),
          trackOutlineColor: const WidgetStatePropertyAll<Color>(
            Colors.transparent,
          ),
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
      ),
    );

    if (tooltip != null && tooltip!.isNotEmpty) {
      return Tooltip(message: tooltip!, child: sw);
    }
    return sw;
  }
}

/// Action buttons group: Outlined `Test Key`, `Edit`, and `Delete`.
class AiKeyActionButtons extends StatelessWidget {
  const AiKeyActionButtons({
    super.key,
    required this.testStatus,
    required this.onTest,
    required this.onEdit,
    required this.onDelete,
    this.fillHorizontal = false,
  });

  final String? testStatus;
  final VoidCallback onTest;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final bool fillHorizontal;

  @override
  Widget build(BuildContext context) {
    final isTesting = testStatus == 'testing';
    final isValid = testStatus == 'valid';
    final isInvalid = testStatus == 'invalid';

    final Color borderColor = isValid
        ? AiKeysPalette.activeGreen.withValues(alpha: 0.55)
        : isInvalid
        ? AiKeysPalette.deleteRed.withValues(alpha: 0.55)
        : AiKeysPalette.border;
    final Color bgColor = isValid
        ? AiKeysPalette.activeBackground
        : isInvalid
        ? AiKeysPalette.deleteSoftBg.withValues(alpha: 0.55)
        : AiKeysPalette.cardBackground;
    final Color labelColor = isValid
        ? AiKeysPalette.activeGreen
        : isInvalid
        ? AiKeysPalette.deleteRed
        : AiKeysPalette.primaryText;

    final testButton = Tooltip(
      message: 'Test AI key connection',
      child: Material(
        color: bgColor,
        borderRadius: BorderRadius.circular(9),
        child: InkWell(
          onTap: isTesting ? null : onTest,
          borderRadius: BorderRadius.circular(9),
          mouseCursor: isTesting
              ? SystemMouseCursors.basic
              : SystemMouseCursors.click,
          child: Container(
            height: 33,
            padding: const EdgeInsets.symmetric(horizontal: 11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: borderColor),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isTesting)
                  const SizedBox(
                    width: 13,
                    height: 13,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AiKeysPalette.primaryBlue,
                    ),
                  )
                else if (isValid)
                  const Icon(
                    AppIcons.checkCircle,
                    color: AiKeysPalette.activeGreen,
                    size: 15,
                  )
                else if (isInvalid)
                  const Icon(
                    AppIcons.errorOutline,
                    color: AiKeysPalette.deleteRed,
                    size: 15,
                  )
                else
                  const Icon(
                    AppIcons.playCircleOutline,
                    color: AiKeysPalette.primaryBlue,
                    size: 15,
                  ),
                const SizedBox(width: 6),
                Text(
                  isTesting
                      ? 'Testing...'
                      : isValid
                      ? 'Working'
                      : isInvalid
                      ? 'Failed'
                      : 'Test Key',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: labelColor,
                    fontFamilyFallback: AdminArcticPalette.fontFallback,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    final editBtn = _ActionIconBtn(
      icon: AppIcons.editOutline,
      color: AiKeysPalette.primaryBlue,
      tooltip: 'Edit Key',
      onPressed: onEdit,
    );

    final deleteBtn = _ActionIconBtn(
      icon: AppIcons.deleteOutline,
      color: AiKeysPalette.deleteRed,
      tooltip: 'Delete Key',
      onPressed: onDelete,
    );

    if (fillHorizontal) {
      return Row(
        children: [
          testButton,
          const Spacer(),
          editBtn,
          const SizedBox(width: 4),
          deleteBtn,
        ],
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        testButton,
        const SizedBox(width: 6),
        editBtn,
        const SizedBox(width: 2),
        deleteBtn,
      ],
    );
  }
}

class _ActionIconBtn extends StatefulWidget {
  const _ActionIconBtn({
    required this.icon,
    required this.color,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final Color color;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  State<_ActionIconBtn> createState() => _ActionIconBtnState();
}

class _ActionIconBtnState extends State<_ActionIconBtn> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: InkWell(
          onTap: widget.onPressed,
          borderRadius: BorderRadius.circular(8),
          mouseCursor: SystemMouseCursors.click,
          child: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: _hovered
                  ? widget.color.withValues(alpha: 0.1)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
            ),
            alignment: Alignment.center,
            child: Icon(widget.icon, size: 18, color: widget.color),
          ),
        ),
      ),
    );
  }
}

/// Desktop Web table view for AI Keys (`>= 1024px`).
class AiKeyDesktopTable extends StatefulWidget {
  const AiKeyDesktopTable({
    super.key,
    required this.keys,
    required this.revealedKeyIds,
    required this.testStatusById,
    required this.onToggleReveal,
    required this.onCopyKey,
    required this.onToggleStatus,
    required this.onTestKey,
    required this.onEditKey,
    required this.onDeleteKey,
  });

  final List<ApiKey> keys;
  final Set<String> revealedKeyIds;
  final Map<String, String> testStatusById;
  final ValueChanged<String> onToggleReveal;
  final ValueChanged<ApiKey> onCopyKey;
  final void Function(ApiKey key, bool isActive) onToggleStatus;
  final ValueChanged<ApiKey> onTestKey;
  final ValueChanged<ApiKey> onEditKey;
  final ValueChanged<ApiKey> onDeleteKey;

  @override
  State<AiKeyDesktopTable> createState() => _AiKeyDesktopTableState();
}

class _AiKeyDesktopTableState extends State<AiKeyDesktopTable> {
  final ScrollController _hController = ScrollController();

  @override
  void dispose() {
    _hController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const double minTableWidth = 900.0;
    const radius = BorderRadius.all(Radius.circular(16));

    return Container(
      decoration: BoxDecoration(
        color: AiKeysPalette.cardBackground,
        borderRadius: radius,
        border: Border.all(color: AiKeysPalette.border),
        boxShadow: [
          BoxShadow(
            color: AiKeysPalette.primaryNavy.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final needsScroll = constraints.maxWidth < minTableWidth;
            final tableWidth = needsScroll
                ? minTableWidth
                : constraints.maxWidth;

            final tableColumn = SizedBox(
              width: tableWidth,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Header row
                  Container(
                    height: 48,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    decoration: const BoxDecoration(
                      color: AiKeysPalette.lightCyan,
                      border: Border(
                        bottom: BorderSide(color: AiKeysPalette.border),
                      ),
                    ),
                    child: const Row(
                      children: [
                        Expanded(
                          flex: 14,
                          child: _TableHeadLabel('Provider'),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          flex: 17,
                          child: _TableHeadLabel('Key Name'),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          flex: 26,
                          child: _TableHeadLabel('Credential (Masked)'),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          flex: 11,
                          child: _TableHeadLabel('Token Usage'),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          flex: 9,
                          child: _TableHeadLabel(
                            'Status',
                            textAlign: TextAlign.center,
                          ),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          flex: 23,
                          child: _TableHeadLabel(
                            'Actions',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Data rows
                  for (int i = 0; i < widget.keys.length; i++)
                    _AiKeyDesktopTableRow(
                      key: ValueKey('ai-row-${widget.keys[i].id}'),
                      apiKey: widget.keys[i],
                      isLast: i == widget.keys.length - 1,
                      isRevealed: widget.revealedKeyIds.contains(
                        widget.keys[i].id,
                      ),
                      testStatus: widget.testStatusById[widget.keys[i].id],
                      onToggleReveal: () =>
                          widget.onToggleReveal(widget.keys[i].id),
                      onCopy: () => widget.onCopyKey(widget.keys[i]),
                      onToggleStatus: (val) =>
                          widget.onToggleStatus(widget.keys[i], val),
                      onTest: () => widget.onTestKey(widget.keys[i]),
                      onEdit: () => widget.onEditKey(widget.keys[i]),
                      onDelete: () => widget.onDeleteKey(widget.keys[i]),
                    ),
                ],
              ),
            );

            if (!needsScroll) return tableColumn;

            return Scrollbar(
              controller: _hController,
              thumbVisibility: true,
              child: SingleChildScrollView(
                controller: _hController,
                scrollDirection: Axis.horizontal,
                child: tableColumn,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _TableHeadLabel extends StatelessWidget {
  const _TableHeadLabel(this.text, {this.textAlign = TextAlign.left});

  final String text;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: textAlign,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: AiKeysPalette.primaryText,
        fontFamilyFallback: AdminArcticPalette.fontFallback,
      ),
    );
  }
}

class _AiKeyDesktopTableRow extends StatefulWidget {
  const _AiKeyDesktopTableRow({
    super.key,
    required this.apiKey,
    required this.isLast,
    required this.isRevealed,
    required this.testStatus,
    required this.onToggleReveal,
    required this.onCopy,
    required this.onToggleStatus,
    required this.onTest,
    required this.onEdit,
    required this.onDelete,
  });

  final ApiKey apiKey;
  final bool isLast;
  final bool isRevealed;
  final String? testStatus;
  final VoidCallback onToggleReveal;
  final VoidCallback onCopy;
  final ValueChanged<bool> onToggleStatus;
  final VoidCallback onTest;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  State<_AiKeyDesktopTableRow> createState() => _AiKeyDesktopTableRowState();
}

class _AiKeyDesktopTableRowState extends State<_AiKeyDesktopTableRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final provider = detectAiProvider(widget.apiKey);
    final formattedTokens = formatCompactTokens(widget.apiKey.tokensUsed);
    final exactTokens = formatExactTokens(widget.apiKey.tokensUsed);

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        constraints: const BoxConstraints(minHeight: 68),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: _hovered
              ? AiKeysPalette.rowHover
              : AiKeysPalette.cardBackground,
          border: widget.isLast
              ? null
              : const Border(
                  bottom: BorderSide(color: AiKeysPalette.rowDivider),
                ),
        ),
        child: Row(
          children: [
            // Provider column
            Expanded(
              flex: 14,
              child: Row(
                children: [
                  AiProviderIcon(kind: provider.kind, size: 22),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      provider.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AiKeysPalette.primaryText,
                        fontFamilyFallback: AdminArcticPalette.fontFallback,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),

            // Key Name column
            Expanded(
              flex: 17,
              child: Text(
                widget.apiKey.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: widget.apiKey.isActive
                      ? AiKeysPalette.primaryText
                      : AiKeysPalette.secondaryText,
                  fontFamilyFallback: AdminArcticPalette.fontFallback,
                ),
              ),
            ),
            const SizedBox(width: 12),

            // Credential (Masked)
            Expanded(
              flex: 26,
              child: AiKeyCredentialField(
                apiKey: widget.apiKey,
                isRevealed: widget.isRevealed,
                onToggleReveal: widget.onToggleReveal,
                onCopy: widget.onCopy,
              ),
            ),
            const SizedBox(width: 12),

            // Token Usage
            Expanded(
              flex: 11,
              child: Tooltip(
                message: '$exactTokens tokens used',
                child: Text(
                  formattedTokens,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AiKeysPalette.primaryText,
                    fontFamilyFallback: AdminArcticPalette.fontFallback,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),

            // Status Switch
            Expanded(
              flex: 9,
              child: Center(
                child: AiKeyStatusSwitch(
                  value: widget.apiKey.isActive,
                  tooltip: widget.apiKey.isActive
                      ? 'Active (click to deactivate)'
                      : 'Inactive (click to activate)',
                  onChanged: widget.onToggleStatus,
                ),
              ),
            ),
            const SizedBox(width: 12),

            // Actions
            Expanded(
              flex: 23,
              child: Align(
                alignment: Alignment.centerRight,
                child: AiKeyActionButtons(
                  testStatus: widget.testStatus,
                  onTest: widget.onTest,
                  onEdit: widget.onEdit,
                  onDelete: widget.onDelete,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Compact provider card used on Mobile (`< 600px`) and Tablet (`600-1023px`) views.
class AiKeyMobileCard extends StatelessWidget {
  const AiKeyMobileCard({
    super.key,
    required this.apiKey,
    required this.isRevealed,
    required this.testStatus,
    required this.onToggleReveal,
    required this.onCopyKey,
    required this.onToggleStatus,
    required this.onTestKey,
    required this.onEditKey,
    required this.onDeleteKey,
  });

  final ApiKey apiKey;
  final bool isRevealed;
  final String? testStatus;
  final VoidCallback onToggleReveal;
  final VoidCallback onCopyKey;
  final ValueChanged<bool> onToggleStatus;
  final VoidCallback onTestKey;
  final VoidCallback onEditKey;
  final VoidCallback onDeleteKey;

  @override
  Widget build(BuildContext context) {
    final provider = detectAiProvider(apiKey);
    final compactTokens = formatCompactTokens(apiKey.tokensUsed);
    final exactTokens = formatExactTokens(apiKey.tokensUsed);

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AiKeysPalette.cardBackground,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: AiKeysPalette.border),
        boxShadow: [
          BoxShadow(
            color: AiKeysPalette.primaryNavy.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Top row: Provider icon, key name, status badge, token usage, switch
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AiKeysPalette.pageBackground,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AiKeysPalette.rowDivider),
                ),
                alignment: Alignment.center,
                child: AiProviderIcon(kind: provider.kind, size: 22),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      apiKey.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: AiKeysPalette.primaryText,
                        height: 1.15,
                        fontFamilyFallback: AdminArcticPalette.fontFallback,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: apiKey.isActive
                                ? AiKeysPalette.activeBackground
                                : AiKeysPalette.inactiveBackground,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            apiKey.isActive ? 'Active' : 'Inactive',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: apiKey.isActive
                                  ? AiKeysPalette.activeGreen
                                  : AiKeysPalette.secondaryText,
                            ),
                          ),
                        ),
                        const SizedBox(width: 7),
                        Flexible(
                          child: Tooltip(
                            message: '$exactTokens tokens used',
                            child: Text(
                              '$compactTokens tokens used',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                                color: AiKeysPalette.secondaryText,
                                fontFamilyFallback:
                                    AdminArcticPalette.fontFallback,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              AiKeyStatusSwitch(
                value: apiKey.isActive,
                onChanged: onToggleStatus,
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Middle row: Masked credential container + visibility + copy
          AiKeyCredentialField(
            apiKey: apiKey,
            isRevealed: isRevealed,
            onToggleReveal: onToggleReveal,
            onCopy: onCopyKey,
            compact: true,
          ),
          const SizedBox(height: 9),

          // Bottom row: Test Key on left, Edit & Delete on right
          AiKeyActionButtons(
            testStatus: testStatus,
            onTest: onTestKey,
            onEdit: onEditKey,
            onDelete: onDeleteKey,
            fillHorizontal: true,
          ),
        ],
      ),
    );
  }
}

/// Loading skeleton matching the responsive table / card structure.
class AiKeysLoadingSkeleton extends StatelessWidget {
  const AiKeysLoadingSkeleton({
    super.key,
    required this.isDesktop,
  });

  final bool isDesktop;

  @override
  Widget build(BuildContext context) {
    if (isDesktop) {
      return Container(
        decoration: BoxDecoration(
          color: AiKeysPalette.cardBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AiKeysPalette.border),
        ),
        child: Column(
          children: [
            Container(
              height: 46,
              decoration: const BoxDecoration(
                color: AiKeysPalette.lightCyan,
                borderRadius: BorderRadius.vertical(top: Radius.circular(15)),
              ),
            ),
            for (int i = 0; i < 4; i++)
              Container(
                height: 66,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                decoration: BoxDecoration(
                  border: i == 3
                      ? null
                      : const Border(
                          bottom: BorderSide(color: AiKeysPalette.rowDivider),
                        ),
                ),
                child: const Row(
                  children: [
                    _SkeletonBar(width: 84, height: 14),
                    SizedBox(width: 28),
                    _SkeletonBar(width: 110, height: 14),
                    SizedBox(width: 28),
                    Expanded(child: _SkeletonBar(height: 30, radius: 8)),
                    SizedBox(width: 28),
                    _SkeletonBar(width: 52, height: 14),
                    SizedBox(width: 28),
                    _SkeletonBar(width: 44, height: 22, radius: 11),
                    SizedBox(width: 28),
                    _SkeletonBar(width: 130, height: 30, radius: 8),
                  ],
                ),
              ),
          ],
        ),
      );
    }

    return Column(
      children: [
        for (int i = 0; i < 3; i++)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AiKeysPalette.cardBackground,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: AiKeysPalette.border),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _SkeletonBar(width: 34, height: 34, radius: 10),
                    SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _SkeletonBar(width: 120, height: 14),
                          SizedBox(height: 6),
                          _SkeletonBar(width: 90, height: 11),
                        ],
                      ),
                    ),
                    _SkeletonBar(width: 44, height: 22, radius: 11),
                  ],
                ),
                SizedBox(height: 12),
                _SkeletonBar(height: 36, radius: 9),
                SizedBox(height: 10),
                Row(
                  children: [
                    _SkeletonBar(width: 92, height: 30, radius: 8),
                    Spacer(),
                    _SkeletonBar(width: 64, height: 30, radius: 8),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _SkeletonBar extends StatelessWidget {
  const _SkeletonBar({
    this.width,
    required this.height,
    this.radius = 6,
  });

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AiKeysPalette.lightCyan.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

/// Empty state card for no keys or zero search/filter matches.
class AiKeysEmptyState extends StatelessWidget {
  const AiKeysEmptyState({
    super.key,
    required this.hasAnyKeys,
    required this.onAddKey,
    required this.onResetFilters,
  });

  final bool hasAnyKeys;
  final VoidCallback onAddKey;
  final VoidCallback onResetFilters;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
      decoration: BoxDecoration(
        color: AiKeysPalette.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AiKeysPalette.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: AiKeysPalette.lightCyan,
              shape: BoxShape.circle,
            ),
            child: Icon(
              hasAnyKeys ? AppIcons.searchOff : AppIcons.vpnKey,
              size: 36,
              color: AiKeysPalette.primaryBlue,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            hasAnyKeys ? 'No Matching Keys Found' : 'No AI Keys Found',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AiKeysPalette.primaryText,
              fontFamilyFallback: AdminArcticPalette.fontFallback,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            hasAnyKeys
                ? 'Try clearing your search query or switching the status filter.'
                : 'Add an OpenAI or Gemini API key to enable AI test generation.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13.5,
              color: AiKeysPalette.secondaryText,
              fontFamilyFallback: AdminArcticPalette.fontFallback,
            ),
          ),
          const SizedBox(height: 18),
          if (hasAnyKeys)
            OutlinedButton.icon(
              onPressed: onResetFilters,
              icon: const Icon(AppIcons.filterOff, size: 17),
              label: const Text('Reset Filters'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AiKeysPalette.primaryBlue,
                side: const BorderSide(color: AiKeysPalette.border),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            )
          else
            ElevatedButton.icon(
              onPressed: onAddKey,
              icon: const Icon(AppIcons.add, size: 17),
              label: const Text('Add AI Key'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AiKeysPalette.primaryBlue,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Network or loading failure card with retry button.
class AiKeysErrorState extends StatelessWidget {
  const AiKeysErrorState({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      decoration: BoxDecoration(
        color: AiKeysPalette.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AiKeysPalette.deleteRed.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            AppIcons.errorOutline,
            size: 38,
            color: AiKeysPalette.deleteRed,
          ),
          const SizedBox(height: 12),
          const Text(
            'Unable to Load AI Keys',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AiKeysPalette.primaryText,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              color: AiKeysPalette.secondaryText,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: onRetry,
            icon: const Icon(AppIcons.refresh, size: 17),
            label: const Text('Retry'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AiKeysPalette.primaryBlue,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Delete confirmation dialog styled in Arctic Ice.
class AiKeyDeleteDialog extends StatelessWidget {
  const AiKeyDeleteDialog({super.key, required this.keyName});

  final String keyName;

  static Future<bool> show(BuildContext context, {required String keyName}) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => AdminArcticThemeScope(
        child: AiKeyDeleteDialog(keyName: keyName),
      ),
    );
    return result == true;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AiKeysPalette.cardBackground,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AiKeysPalette.border),
      ),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AiKeysPalette.deleteSoftBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              AppIcons.deleteForever,
              color: AiKeysPalette.deleteRed,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Delete AI Key?',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 17.5,
                color: AiKeysPalette.primaryText,
              ),
            ),
          ),
        ],
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Text(
          'Are you sure you want to permanently delete "$keyName"? Teachers will no longer be able to generate tests with this key.',
          style: const TextStyle(
            fontSize: 13.5,
            color: AiKeysPalette.secondaryText,
            height: 1.45,
          ),
        ),
      ),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.pop(context, false),
          style: OutlinedButton.styleFrom(
            foregroundColor: AiKeysPalette.primaryText,
            side: const BorderSide(color: AiKeysPalette.border),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, true),
          style: ElevatedButton.styleFrom(
            backgroundColor: AiKeysPalette.deleteRed,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: const Text('Delete'),
        ),
      ],
    );
  }
}

/// Responsive Add / Edit AI Key form: centered modal on Desktop/Tablet (`>= 600px`),
/// keyboard-safe bottom sheet on Mobile (`< 600px`).
class AiKeyFormDialog extends StatefulWidget {
  const AiKeyFormDialog({
    super.key,
    this.existingKey,
    required this.suggestedDefaultName,
    required this.onVerifyKey,
    required this.onSaveKey,
    required this.isMobileSheet,
  });

  final ApiKey? existingKey;
  final String suggestedDefaultName;
  final Future<bool> Function(String key) onVerifyKey;
  final Future<void> Function({
    required String name,
    required String key,
    required bool isActive,
  })
  onSaveKey;
  final bool isMobileSheet;

  static Future<bool> show({
    required BuildContext context,
    ApiKey? existingKey,
    required String suggestedDefaultName,
    required Future<bool> Function(String key) onVerifyKey,
    required Future<void> Function({
      required String name,
      required String key,
      required bool isActive,
    })
    onSaveKey,
  }) async {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isMobile = screenWidth < AdminBreakpoints.mobileMax;

    if (isMobile) {
      final res = await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        isDismissible: false,
        enableDrag: false,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
        builder: (ctx) => AdminArcticThemeScope(
          child: Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(ctx).bottom,
            ),
            child: AiKeyFormDialog(
              existingKey: existingKey,
              suggestedDefaultName: suggestedDefaultName,
              onVerifyKey: onVerifyKey,
              onSaveKey: onSaveKey,
              isMobileSheet: true,
            ),
          ),
        ),
      );
      return res == true;
    }

    final res = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AdminArcticThemeScope(
        child: Dialog(
          backgroundColor: AiKeysPalette.cardBackground,
          surfaceTintColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 24,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: AiKeysPalette.border),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: AiKeyFormDialog(
              existingKey: existingKey,
              suggestedDefaultName: suggestedDefaultName,
              onVerifyKey: onVerifyKey,
              onSaveKey: onSaveKey,
              isMobileSheet: false,
            ),
          ),
        ),
      ),
    );
    return res == true;
  }

  @override
  State<AiKeyFormDialog> createState() => _AiKeyFormDialogState();
}

class _AiKeyFormDialogState extends State<AiKeyFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _keyController;
  late bool _isActive;
  bool _obscureSecret = false;
  bool _isVerifying = false;
  bool _isSaving = false;
  String? _verifyResult; // 'valid' | 'invalid'
  String? _formError;

  bool get _isEdit => widget.existingKey != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.existingKey?.name ?? widget.suggestedDefaultName,
    );
    _keyController = TextEditingController(
      text: widget.existingKey?.key ?? '',
    );
    _isActive = widget.existingKey?.isActive ?? true;
    _obscureSecret = _isEdit;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _keyController.dispose();
    super.dispose();
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final pasted = data?.text?.trim() ?? '';
    if (pasted.isNotEmpty && mounted) {
      setState(() {
        _keyController.text = pasted;
        _verifyResult = null;
        _formError = null;
      });
    }
  }

  Future<void> _verifyConnection() async {
    final keyText = _keyController.text.trim();
    if (keyText.isEmpty) {
      setState(() {
        _formError = 'Please enter an API key to test.';
      });
      return;
    }

    setState(() {
      _isVerifying = true;
      _verifyResult = null;
      _formError = null;
    });

    try {
      final valid = await widget.onVerifyKey(keyText);
      if (mounted) {
        setState(() {
          _isVerifying = false;
          _verifyResult = valid ? 'valid' : 'invalid';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isVerifying = false;
          _verifyResult = 'invalid';
        });
      }
    }
  }

  Future<void> _submit() async {
    if (_isSaving) return;
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() {
      _isSaving = true;
      _formError = null;
    });

    try {
      await widget.onSaveKey(
        name: _nameController.text.trim(),
        key: _keyController.text.trim(),
        isActive: _isActive,
      );
      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _formError = 'Failed to save key: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = detectAiProviderFromRaw(
      rawKey: _keyController.text,
      keyName: _nameController.text,
    );

    final content = SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        widget.isMobileSheet ? 14 : 20,
        20,
        20,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.isMobileSheet) ...[
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AiKeysPalette.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
            ],

            // Dialog Title Header
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AiKeysPalette.lightCyan,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    _isEdit ? AppIcons.edit : AppIcons.addCircleOutline,
                    color: AiKeysPalette.primaryBlue,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _isEdit ? 'Edit AI Key' : 'Add AI Key',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AiKeysPalette.primaryText,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          AiProviderIcon(kind: provider.kind, size: 14),
                          const SizedBox(width: 5),
                          Text(
                            'Detected: ${provider.displayName}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AiKeysPalette.secondaryText,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: _isSaving
                      ? null
                      : () => Navigator.pop(context, false),
                  tooltip: 'Close',
                  icon: const Icon(
                    AppIcons.close,
                    size: 19,
                    color: AiKeysPalette.secondaryText,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            // Key Label Field
            const Text('Key Name *', style: AppTextStyles.supportingStrong),
            const SizedBox(height: 6),
            TextFormField(
              controller: _nameController,
              enabled: !_isSaving,
              onChanged: (_) => setState(() {}),
              validator: (val) {
                if (val == null || val.trim().isEmpty) {
                  return 'Please enter a key name';
                }
                return null;
              },
              decoration: InputDecoration(
                hintText: 'e.g. Gemini Key 1 or ChatGPT',
                prefixIcon: const Icon(AppIcons.labelOutline, size: 19),
                filled: true,
                fillColor: const Color(0xFFF5FAFC),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(11),
                  borderSide: const BorderSide(color: AiKeysPalette.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(11),
                  borderSide: const BorderSide(
                    color: AiKeysPalette.primaryBlue,
                    width: 1.5,
                  ),
                ),
                errorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(11),
                  borderSide: const BorderSide(color: AiKeysPalette.deleteRed),
                ),
              ),
            ),
            const SizedBox(height: 14),

            // API Key String Header + Paste
            Row(
              children: [
                const Text('API Key *', style: AppTextStyles.supportingStrong),
                const Spacer(),
                TextButton.icon(
                  onPressed: _isSaving ? null : _pasteFromClipboard,
                  style: TextButton.styleFrom(
                    foregroundColor: AiKeysPalette.primaryBlue,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: const Icon(AppIcons.paste, size: 15),
                  label: const Text(
                    'Paste',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            TextFormField(
              controller: _keyController,
              enabled: !_isSaving,
              obscureText: _obscureSecret,
              onChanged: (_) {
                setState(() {
                  _verifyResult = null;
                  _formError = null;
                });
              },
              validator: (val) {
                if (val == null || val.trim().isEmpty) {
                  return 'Please enter the API key';
                }
                return null;
              },
              decoration: InputDecoration(
                hintText: 'AIza... or sk-...',
                prefixIcon: const Icon(AppIcons.key, size: 19),
                suffixIcon: IconButton(
                  tooltip: _obscureSecret ? 'Show key' : 'Hide key',
                  onPressed: () =>
                      setState(() => _obscureSecret = !_obscureSecret),
                  icon: Icon(
                    _obscureSecret
                        ? AppIcons.visibility
                        : AppIcons.visibilityOff,
                    size: 18,
                    color: AiKeysPalette.secondaryText,
                  ),
                ),
                filled: true,
                fillColor: const Color(0xFFF5FAFC),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(11),
                  borderSide: const BorderSide(color: AiKeysPalette.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(11),
                  borderSide: const BorderSide(
                    color: AiKeysPalette.primaryBlue,
                    width: 1.5,
                  ),
                ),
                errorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(11),
                  borderSide: const BorderSide(color: AiKeysPalette.deleteRed),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Connection Verification Row
            Wrap(
              spacing: 10,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                OutlinedButton.icon(
                  onPressed: (_isVerifying || _isSaving)
                      ? null
                      : _verifyConnection,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AiKeysPalette.primaryBlue,
                    side: const BorderSide(
                      color: AiKeysPalette.primaryBlue,
                      width: 1.2,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  icon: _isVerifying
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(AppIcons.checkCircleOutline, size: 16),
                  label: Text(
                    _isVerifying ? 'Verifying...' : 'Test Connection',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (_verifyResult == 'valid')
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AiKeysPalette.activeBackground,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          AppIcons.checkCircle,
                          color: AiKeysPalette.activeGreen,
                          size: 14,
                        ),
                        SizedBox(width: 5),
                        Text(
                          'Valid Key',
                          style: TextStyle(
                            color: AiKeysPalette.activeGreen,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  )
                else if (_verifyResult == 'invalid')
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AiKeysPalette.deleteSoftBg,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          AppIcons.cancel,
                          color: AiKeysPalette.deleteRed,
                          size: 14,
                        ),
                        SizedBox(width: 5),
                        Text(
                          'Invalid or Unreachable',
                          style: TextStyle(
                            color: AiKeysPalette.deleteRed,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),

            // Active Status Switch Tile
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
              decoration: BoxDecoration(
                color: _isActive
                    ? AiKeysPalette.activeBackground
                    : AiKeysPalette.inactiveBackground,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _isActive
                      ? AiKeysPalette.activeBorder
                      : AiKeysPalette.border,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isActive ? 'Key is Active' : 'Key is Inactive',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: _isActive
                                ? AiKeysPalette.activeGreen
                                : AiKeysPalette.primaryText,
                          ),
                        ),
                        const SizedBox(height: 1),
                        const Text(
                          'Teachers can only select active keys',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AiKeysPalette.secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  AiKeyStatusSwitch(
                    value: _isActive,
                    onChanged: _isSaving
                        ? (_) {}
                        : (val) => setState(() => _isActive = val),
                  ),
                ],
              ),
            ),

            if (_formError != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: AiKeysPalette.deleteSoftBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  _formError!,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AiKeysPalette.deleteRed,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 20),

            // Form Actions
            if (widget.isMobileSheet)
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: 48,
                    child: ElevatedButton(
                      onPressed: _isSaving ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AiKeysPalette.primaryBlue,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: _isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              _isEdit ? 'Save AI Key' : 'Add AI Key',
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 44,
                    child: OutlinedButton(
                      onPressed: _isSaving
                          ? null
                          : () => Navigator.pop(context, false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AiKeysPalette.primaryText,
                        side: const BorderSide(color: AiKeysPalette.border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Cancel',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              )
            else
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: _isSaving
                        ? null
                        : () => Navigator.pop(context, false),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AiKeysPalette.primaryText,
                      side: const BorderSide(color: AiKeysPalette.border),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton(
                    onPressed: _isSaving ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AiKeysPalette.primaryBlue,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: _isSaving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            _isEdit ? 'Save AI Key' : 'Add AI Key',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );

    if (!widget.isMobileSheet) return content;

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AiKeysPalette.cardBackground,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: content,
    );
  }
}
