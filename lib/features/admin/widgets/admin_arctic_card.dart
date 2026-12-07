import 'package:flutter/material.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';

/// Reusable crisp white card with Arctic Ice hairline border, subtle shadow,
/// and Web hover/focus polish when interactive.
class AdminArcticCard extends StatefulWidget {
  const AdminArcticCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin,
    this.onTap,
    this.radius = AdminArcticPalette.cardRadius,
    this.color = AdminArcticPalette.cardSurface,
    this.borderColor = AdminArcticPalette.cardBorder,
    this.backgroundDecoration,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final double radius;
  final Color color;
  final Color borderColor;
  final Widget? backgroundDecoration;

  @override
  State<AdminArcticCard> createState() => _AdminArcticCardState();
}

class _AdminArcticCardState extends State<AdminArcticCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(widget.radius);
    final isInteractive = widget.onTap != null;
    final activeBorderColor = isInteractive && _hovered
        ? AdminArcticPalette.glacierBlue
        : widget.borderColor;

    final content = Stack(
      children: [
        if (widget.backgroundDecoration != null)
          Positioned.fill(
            child: IgnorePointer(child: widget.backgroundDecoration!),
          ),
        Padding(padding: widget.padding, child: widget.child),
      ],
    );

    final card = AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOutCubic,
      margin: widget.margin,
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: isInteractive && _hovered
            ? [
                BoxShadow(
                  color: AdminArcticPalette.oceanBlue.withValues(alpha: 0.10),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ]
            : AdminArcticPalette.cardShadow,
      ),
      child: Material(
        color: widget.color,
        borderRadius: borderRadius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: borderRadius,
          mouseCursor: isInteractive
              ? SystemMouseCursors.click
              : MouseCursor.defer,
          splashColor: AdminArcticPalette.iceBlue.withValues(alpha: 0.35),
          highlightColor: AdminArcticPalette.frostWhite.withValues(alpha: 0.5),
          hoverColor: AdminArcticPalette.frostWhite.withValues(alpha: 0.35),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: borderRadius,
              border: Border.all(color: activeBorderColor, width: 1),
            ),
            child: content,
          ),
        ),
      ),
    );

    if (!isInteractive) return card;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: card,
    );
  }
}
