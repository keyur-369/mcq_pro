import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_arctic_card.dart';
import 'package:mcq_test_app/models/institution_config.dart';

/// Dark-blue Arctic Ice banner header with native wave artwork and back action.
class ArcticWaveHeader extends StatelessWidget {
  const ArcticWaveHeader({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onBack,
    this.isCompact = false,
    this.actions,
  });

  final String title;
  final String subtitle;
  final VoidCallback onBack;
  final bool isCompact;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    final radius = isCompact
        ? const BorderRadius.vertical(bottom: Radius.circular(22))
        : BorderRadius.zero;

    return Container(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: AdminArcticPalette.headerShadow,
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AdminArcticPalette.deepArctic,
                AdminArcticPalette.oceanBlue,
                Color(0xFF145E84),
              ],
            ),
          ),
          child: Stack(
            children: [
              const Positioned.fill(
                child: IgnorePointer(
                  child: RepaintBoundary(
                    child: CustomPaint(painter: _FormHeaderWavePainter()),
                  ),
                ),
              ),
              SafeArea(
                bottom: false,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1200),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        isCompact ? 8 : 20,
                        isCompact ? 10 : 14,
                        isCompact ? 16 : 24,
                        isCompact ? 16 : 18,
                      ),
                      child: Row(
                        children: [
                          IconButton(
                            onPressed: onBack,
                            tooltip: 'Back',
                            style: IconButton.styleFrom(
                              foregroundColor: Colors.white,
                              backgroundColor: Colors.white.withValues(
                                alpha: 0.12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            icon: const Icon(AppIcons.arrowBack, size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  title,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: isCompact ? 19 : 22,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.3,
                                    height: 1.15,
                                    fontFamilyFallback:
                                        AdminArcticPalette.fontFallback,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  subtitle,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.86),
                                    fontSize: isCompact ? 12.5 : 13.5,
                                    fontWeight: FontWeight.w500,
                                    height: 1.3,
                                    fontFamilyFallback:
                                        AdminArcticPalette.fontFallback,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (actions != null && actions!.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            ...actions!,
                          ],
                        ],
                      ),
                    ),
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

class _FormHeaderWavePainter extends CustomPainter {
  const _FormHeaderWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final backWave = Paint()
      ..color = AdminArcticPalette.arcticBlue.withValues(alpha: 0.28)
      ..style = PaintingStyle.fill;
    final backPath = Path()
      ..moveTo(w * 0.48, 0)
      ..cubicTo(w * 0.65, h * 0.55, w * 0.82, h * 0.12, w, h * 0.52)
      ..lineTo(w, 0)
      ..close();
    canvas.drawPath(backPath, backWave);

    final frontWave = Paint()
      ..color = AdminArcticPalette.glacierBlue.withValues(alpha: 0.16)
      ..style = PaintingStyle.fill;
    final frontPath = Path()
      ..moveTo(w * 0.35, h)
      ..cubicTo(w * 0.56, h * 0.42, w * 0.78, h * 0.92, w, h * 0.38)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(frontPath, frontWave);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Permanently labeled Arctic Ice form input field with multi-line helper/error support.
class ArcticFormField extends StatelessWidget {
  const ArcticFormField({
    super.key,
    required this.label,
    required this.controller,
    required this.prefixIcon,
    this.isRequired = false,
    this.enabled = true,
    this.hintText,
    this.helperText,
    this.errorText,
    this.keyboardType,
    this.textInputAction,
    this.obscureText = false,
    this.suffixIcon,
    this.validator,
    this.onChanged,
    this.autofillHints,
    this.style,
  });

  final String label;
  final TextEditingController controller;
  final IconData prefixIcon;
  final bool isRequired;
  final bool enabled;
  final String? hintText;
  final String? helperText;
  final String? errorText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final bool obscureText;
  final Widget? suffixIcon;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onChanged;
  final Iterable<String>? autofillHints;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(13);
    final fillColor = enabled
        ? AdminArcticPalette.cardSurface
        : AdminArcticPalette.innerPanelSurface;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        RichText(
          text: TextSpan(
            text: label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AdminArcticPalette.deepArctic,
              fontFamilyFallback: AdminArcticPalette.fontFallback,
            ),
            children: [
              if (isRequired)
                const TextSpan(
                  text: ' *',
                  style: TextStyle(
                    color: AdminArcticPalette.error,
                    fontWeight: FontWeight.w800,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          enabled: enabled,
          obscureText: obscureText,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          autofillHints: autofillHints,
          validator: validator,
          onChanged: onChanged,
          style:
              style ??
              TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: enabled
                    ? AdminArcticPalette.deepArctic
                    : AdminArcticPalette.textSecondary,
                fontFamilyFallback: AdminArcticPalette.fontFallback,
              ),
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: const TextStyle(
              fontSize: 13.5,
              color: AdminArcticPalette.textMuted,
              fontWeight: FontWeight.w500,
            ),
            helperText: helperText,
            helperMaxLines: 3,
            helperStyle: const TextStyle(
              fontSize: 12,
              color: AdminArcticPalette.textSecondary,
              height: 1.35,
            ),
            errorText: errorText,
            errorMaxLines: 3,
            errorStyle: const TextStyle(
              fontSize: 12,
              color: AdminArcticPalette.error,
              fontWeight: FontWeight.w600,
              height: 1.3,
            ),
            filled: true,
            fillColor: fillColor,
            prefixIcon: Icon(
              prefixIcon,
              size: 19,
              color: enabled
                  ? AdminArcticPalette.oceanBlue
                  : AdminArcticPalette.textMuted,
            ),
            suffixIcon: suffixIcon,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 13,
            ),
            border: OutlineInputBorder(
              borderRadius: borderRadius,
              borderSide: const BorderSide(
                color: AdminArcticPalette.cardBorder,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: borderRadius,
              borderSide: const BorderSide(
                color: AdminArcticPalette.cardBorder,
              ),
            ),
            disabledBorder: OutlineInputBorder(
              borderRadius: borderRadius,
              borderSide: const BorderSide(
                color: AdminArcticPalette.innerPanelBorder,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: borderRadius,
              borderSide: const BorderSide(
                color: AdminArcticPalette.oceanBlue,
                width: 1.7,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: borderRadius,
              borderSide: const BorderSide(
                color: AdminArcticPalette.error,
                width: 1.3,
              ),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: borderRadius,
              borderSide: const BorderSide(
                color: AdminArcticPalette.error,
                width: 1.7,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Temporary password field with visibility toggle, copy feedback, and regenerate action.
class TemporaryPasswordField extends StatelessWidget {
  const TemporaryPasswordField({
    super.key,
    required this.controller,
    required this.obscureText,
    required this.copiedRecently,
    required this.onToggleVisibility,
    required this.onCopy,
    required this.onRegenerate,
    this.validator,
    this.onChanged,
  });

  final TextEditingController controller;
  final bool obscureText;
  final bool copiedRecently;
  final VoidCallback onToggleVisibility;
  final VoidCallback onCopy;
  final VoidCallback onRegenerate;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(13);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        RichText(
          text: const TextSpan(
            text: 'Temporary Password',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AdminArcticPalette.deepArctic,
            ),
            children: [
              TextSpan(
                text: ' *',
                style: TextStyle(
                  color: AdminArcticPalette.error,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextFormField(
                controller: controller,
                obscureText: obscureText,
                validator: validator,
                onChanged: onChanged,
                textInputAction: TextInputAction.done,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                  color: AdminArcticPalette.deepArctic,
                ),
                decoration: InputDecoration(
                  hintText: 'Enter temporary password',
                  errorMaxLines: 3,
                  errorStyle: const TextStyle(
                    fontSize: 12,
                    color: AdminArcticPalette.error,
                    fontWeight: FontWeight.w600,
                  ),
                  filled: true,
                  fillColor: AdminArcticPalette.innerPanelSurface,
                  prefixIcon: const Icon(
                    AppIcons.key,
                    size: 19,
                    color: AdminArcticPalette.oceanBlue,
                  ),
                  suffixIcon: IconButton(
                    onPressed: onToggleVisibility,
                    tooltip: obscureText ? 'Show password' : 'Hide password',
                    icon: Icon(
                      obscureText
                          ? AppIcons.visibility
                          : AppIcons.visibilityOff,
                      size: 19,
                      color: AdminArcticPalette.oceanBlue,
                    ),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 13,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: borderRadius,
                    borderSide: const BorderSide(
                      color: AdminArcticPalette.cardBorder,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: borderRadius,
                    borderSide: const BorderSide(
                      color: AdminArcticPalette.cardBorder,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: borderRadius,
                    borderSide: const BorderSide(
                      color: AdminArcticPalette.oceanBlue,
                      width: 1.7,
                    ),
                  ),
                  errorBorder: OutlineInputBorder(
                    borderRadius: borderRadius,
                    borderSide: const BorderSide(
                      color: AdminArcticPalette.error,
                      width: 1.3,
                    ),
                  ),
                  focusedErrorBorder: OutlineInputBorder(
                    borderRadius: borderRadius,
                    borderSide: const BorderSide(
                      color: AdminArcticPalette.error,
                      width: 1.7,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            _SquareIconControl(
              icon: copiedRecently ? AppIcons.check : AppIcons.copy,
              tooltip: 'Copy password',
              onTap: onCopy,
              isHighlighted: copiedRecently,
              highlightColor: AdminArcticPalette.success,
            ),
            const SizedBox(width: 6),
            _SquareIconControl(
              icon: AppIcons.refresh,
              tooltip: 'Regenerate password',
              onTap: onRegenerate,
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              copiedRecently ? AppIcons.checkCircle : AppIcons.security,
              size: 15,
              color: copiedRecently
                  ? AdminArcticPalette.success
                  : AdminArcticPalette.arcticBlue,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                copiedRecently
                    ? 'Temporary password copied to clipboard.'
                    : 'Temporary login credentials. Teacher must set a new password on first login.',
                style: TextStyle(
                  fontSize: 12,
                  height: 1.35,
                  fontWeight: copiedRecently
                      ? FontWeight.w700
                      : FontWeight.w500,
                  color: copiedRecently
                      ? AdminArcticPalette.success
                      : AdminArcticPalette.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SquareIconControl extends StatelessWidget {
  const _SquareIconControl({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.isHighlighted = false,
    this.highlightColor = AdminArcticPalette.oceanBlue,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool isHighlighted;
  final Color highlightColor;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: isHighlighted
            ? highlightColor.withValues(alpha: 0.12)
            : AdminArcticPalette.frostWhite,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          mouseCursor: SystemMouseCursors.click,
          child: Container(
            width: 44,
            height: 46,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isHighlighted
                    ? highlightColor
                    : AdminArcticPalette.cardBorder,
              ),
            ),
            alignment: Alignment.center,
            child: Icon(
              icon,
              size: 19,
              color: isHighlighted
                  ? highlightColor
                  : AdminArcticPalette.oceanBlue,
            ),
          ),
        ),
      ),
    );
  }
}

class _CardHeaderRow extends StatelessWidget {
  const _CardHeaderRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AdminArcticPalette.frostWhite,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AdminArcticPalette.iceBlue),
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: 20, color: AdminArcticPalette.oceanBlue),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AdminArcticPalette.deepArctic,
                  letterSpacing: -0.2,
                  fontFamilyFallback: AdminArcticPalette.fontFallback,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AdminArcticPalette.textSecondary,
                  height: 1.35,
                  fontFamilyFallback: AdminArcticPalette.fontFallback,
                ),
              ),
            ],
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: 8), trailing!],
      ],
    );
  }
}

/// Card 1: Teacher account name, email, and temporary password controls.
class TeacherAccountDetailsCard extends StatelessWidget {
  const TeacherAccountDetailsCard({
    super.key,
    required this.isEditing,
    required this.nameController,
    required this.emailController,
    required this.passwordController,
    required this.obscurePassword,
    required this.copiedRecently,
    required this.onTogglePasswordVisibility,
    required this.onCopyPassword,
    required this.onRegeneratePassword,
    this.backendEmailError,
    this.onNameChanged,
    this.onEmailChanged,
    this.onPasswordChanged,
    this.nameValidator,
    this.emailValidator,
    this.passwordValidator,
  });

  final bool isEditing;
  final TextEditingController nameController;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final bool obscurePassword;
  final bool copiedRecently;
  final VoidCallback onTogglePasswordVisibility;
  final VoidCallback onCopyPassword;
  final VoidCallback onRegeneratePassword;
  final String? backendEmailError;
  final ValueChanged<String>? onNameChanged;
  final ValueChanged<String>? onEmailChanged;
  final ValueChanged<String>? onPasswordChanged;
  final FormFieldValidator<String>? nameValidator;
  final FormFieldValidator<String>? emailValidator;
  final FormFieldValidator<String>? passwordValidator;

  @override
  Widget build(BuildContext context) {
    return AdminArcticCard(
      padding: const EdgeInsets.all(18),
      radius: 16,
      borderColor: AdminArcticPalette.cardBorder,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          _CardHeaderRow(
            icon: AppIcons.personOutline,
            title: isEditing ? 'Teacher Account Info' : 'Teacher Account Details',
            subtitle: 'Basic login information for the teacher',
          ),
          const SizedBox(height: 18),
          ArcticFormField(
            label: 'Full Name',
            isRequired: true,
            controller: nameController,
            prefixIcon: AppIcons.personOutline,
            hintText: 'Enter teacher name',
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.name],
            validator: nameValidator,
            onChanged: onNameChanged,
          ),
          const SizedBox(height: 14),
          ArcticFormField(
            label: 'Login Email / ID',
            isRequired: !isEditing,
            controller: emailController,
            enabled: !isEditing,
            prefixIcon: AppIcons.atSign,
            hintText: 'e.g. teacher.patel@school.org',
            helperText: isEditing
                ? 'Login ID cannot be modified once registered.'
                : 'Must be a unique email address not already registered.',
            errorText: backendEmailError,
            keyboardType: TextInputType.emailAddress,
            textInputAction: isEditing
                ? TextInputAction.done
                : TextInputAction.next,
            autofillHints: const [AutofillHints.email],
            validator: emailValidator,
            onChanged: onEmailChanged,
          ),
          if (!isEditing) ...[
            const SizedBox(height: 14),
            TemporaryPasswordField(
              controller: passwordController,
              obscureText: obscurePassword,
              copiedRecently: copiedRecently,
              onToggleVisibility: onTogglePasswordVisibility,
              onCopy: onCopyPassword,
              onRegenerate: onRegeneratePassword,
              validator: passwordValidator,
              onChanged: onPasswordChanged,
            ),
          ] else ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AdminArcticPalette.frostWhite,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AdminArcticPalette.cardBorder),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    AppIcons.infoOutline,
                    size: 16,
                    color: AdminArcticPalette.oceanBlue,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Passwords for existing teachers can be reset from the Teacher Actions menu or Password Vault.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AdminArcticPalette.textSecondary,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Selectable Arctic Ice pill chip with Selected, Unselected, and Disabled states.
class ScopeSelectionChip extends StatefulWidget {
  const ScopeSelectionChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.enabled = true,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final bool enabled;

  @override
  State<ScopeSelectionChip> createState() => _ScopeSelectionChipState();
}

class _ScopeSelectionChipState extends State<ScopeSelectionChip> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final isInteractive = widget.enabled && widget.onTap != null;
    final bgColor = !widget.enabled
        ? const Color(0xFFEFF4F7)
        : widget.selected
        ? AdminArcticPalette.oceanBlue
        : _hovered
        ? AdminArcticPalette.frostWhite
        : AdminArcticPalette.cardSurface;

    final borderColor = !widget.enabled
        ? const Color(0xFFD5E1E8)
        : _focused
        ? AdminArcticPalette.arcticBlue
        : widget.selected
        ? AdminArcticPalette.oceanBlue
        : _hovered
        ? AdminArcticPalette.glacierBlue
        : AdminArcticPalette.cardBorder;

    final textColor = !widget.enabled
        ? const Color(0xFF94A3B8)
        : widget.selected
        ? Colors.white
        : AdminArcticPalette.deepArctic;

    return MouseRegion(
      cursor: isInteractive
          ? SystemMouseCursors.click
          : SystemMouseCursors.forbidden,
      onEnter: isInteractive ? (_) => setState(() => _hovered = true) : null,
      onExit: isInteractive ? (_) => setState(() => _hovered = false) : null,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isInteractive ? widget.onTap : null,
          onFocusChange: (val) {
            if (_focused != val) setState(() => _focused = val);
          },
          borderRadius: BorderRadius.circular(999),
          splashColor: AdminArcticPalette.iceBlue.withValues(alpha: 0.35),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8.5),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: borderColor,
                width: _focused ? 1.8 : 1.0,
              ),
              boxShadow: widget.selected && widget.enabled
                  ? [
                      BoxShadow(
                        color: AdminArcticPalette.oceanBlue.withValues(
                          alpha: 0.18,
                        ),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.selected && widget.enabled) ...[
                  const Icon(AppIcons.check, size: 14.5, color: Colors.white),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: Text(
                    widget.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: widget.selected
                          ? FontWeight.w700
                          : FontWeight.w600,
                      color: textColor,
                      fontFamilyFallback: AdminArcticPalette.fontFallback,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Icon + labeled form section grouping chips/controls and inline error state.
class ScopeSelectionGroup extends StatelessWidget {
  const ScopeSelectionGroup({
    super.key,
    required this.icon,
    required this.title,
    required this.child,
    this.isRequired = false,
    this.errorText,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final Widget child;
  final bool isRequired;
  final String? errorText;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Icon(icon, size: 17, color: AdminArcticPalette.oceanBlue),
            const SizedBox(width: 8),
            Expanded(
              child: RichText(
                text: TextSpan(
                  text: title,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AdminArcticPalette.deepArctic,
                    fontFamilyFallback: AdminArcticPalette.fontFallback,
                  ),
                  children: [
                    if (isRequired)
                      const TextSpan(
                        text: ' *',
                        style: TextStyle(
                          color: AdminArcticPalette.error,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            ?trailing,
          ],
        ),
        const SizedBox(height: 9),
        child,
        if (errorText != null && errorText!.trim().isNotEmpty) ...[
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                AppIcons.errorOutline,
                size: 14,
                color: AdminArcticPalette.error,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  errorText!,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AdminArcticPalette.error,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Academic session dropdown with calendar picker trigger and custom year dialog option.
class AcademicYearSelector extends StatelessWidget {
  const AcademicYearSelector({
    super.key,
    required this.availableYears,
    required this.selectedYear,
    required this.onChanged,
    required this.onPickFromCalendar,
    required this.onRequestCustomYear,
  });

  final List<String> availableYears;
  final String selectedYear;
  final ValueChanged<String> onChanged;
  final VoidCallback onPickFromCalendar;
  final VoidCallback onRequestCustomYear;

  @override
  Widget build(BuildContext context) {
    final activeValue = availableYears.contains(selectedYear)
        ? selectedYear
        : availableYears.first;
    final borderRadius = BorderRadius.circular(13);

    return Row(
      children: [
        Expanded(
          child: DropdownButtonFormField<String>(
            key: ValueKey('academic-year-$activeValue'),
            isExpanded: true,
            initialValue: activeValue,
            dropdownColor: AdminArcticPalette.cardSurface,
            icon: const Icon(
              AppIcons.arrowDropDown,
              color: AdminArcticPalette.oceanBlue,
            ),
            style: const TextStyle(
              color: AdminArcticPalette.deepArctic,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
            decoration: InputDecoration(
              filled: true,
              fillColor: AdminArcticPalette.cardSurface,
              prefixIcon: const Icon(
                AppIcons.calendarToday,
                size: 18,
                color: AdminArcticPalette.oceanBlue,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: borderRadius,
                borderSide: const BorderSide(
                  color: AdminArcticPalette.cardBorder,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: borderRadius,
                borderSide: const BorderSide(
                  color: AdminArcticPalette.cardBorder,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: borderRadius,
                borderSide: const BorderSide(
                  color: AdminArcticPalette.oceanBlue,
                  width: 1.7,
                ),
              ),
            ),
            items: [
              ...availableYears.map(
                (year) => DropdownMenuItem(
                  value: year,
                  child: Text(
                    year,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AdminArcticPalette.deepArctic,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const DropdownMenuItem(
                value: '__custom__',
                child: Row(
                  children: [
                    Icon(
                      AppIcons.addCircleOutline,
                      size: 16,
                      color: AdminArcticPalette.oceanBlue,
                    ),
                    SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        '+ Custom Batch / Year...',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AdminArcticPalette.oceanBlue,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            onChanged: (val) {
              if (val == '__custom__') {
                onRequestCustomYear();
              } else if (val != null) {
                onChanged(val);
              }
            },
          ),
        ),
        const SizedBox(width: 8),
        _SquareIconControl(
          icon: AppIcons.calendarMonth,
          tooltip: 'Pick Academic Year from Calendar',
          onTap: onPickFromCalendar,
        ),
      ],
    );
  }
}

/// Card 2: Standards, Institution, Academic Year, Dynamic Divisions, Mediums, and Subjects.
class TeachingScopeCard extends StatelessWidget {
  const TeachingScopeCard({
    super.key,
    required this.isLoadingScopes,
    required this.standardOptions,
    required this.selectedStandards,
    required this.institutions,
    required this.selectedInstitution,
    required this.availableAcademicYears,
    required this.selectedAcademicYear,
    required this.divisionOptions,
    required this.standardDivisions,
    required this.selectedMediums,
    required this.selectedSubjects,
    required this.onToggleStandard,
    required this.onSelectInstitution,
    required this.onAcademicYearChanged,
    required this.onPickYearFromCalendar,
    required this.onRequestCustomYear,
    required this.onToggleDivision,
    required this.onToggleSelectAllDivisions,
    required this.onToggleMedium,
    required this.onToggleSubject,
    this.validationErrors = const {},
  });

  final bool isLoadingScopes;
  final List<String> standardOptions;
  final Set<String> selectedStandards;
  final List<InstitutionConfig> institutions;
  final String? selectedInstitution;
  final List<String> availableAcademicYears;
  final String selectedAcademicYear;
  final List<Map<String, String>> divisionOptions;
  final Map<String, Set<String>> standardDivisions;
  final Set<String> selectedMediums;
  final Set<String> selectedSubjects;
  final void Function(String std, bool selected) onToggleStandard;
  final ValueChanged<InstitutionConfig> onSelectInstitution;
  final ValueChanged<String> onAcademicYearChanged;
  final VoidCallback onPickYearFromCalendar;
  final VoidCallback onRequestCustomYear;
  final void Function(String std, String division, bool selected)
  onToggleDivision;
  final void Function(String std, bool selectAll) onToggleSelectAllDivisions;
  final void Function(String medium, bool selected) onToggleMedium;
  final void Function(String subject, bool selected) onToggleSubject;
  final Map<String, String> validationErrors;

  @override
  Widget build(BuildContext context) {
    final sortedStandards = selectedStandards.toList()..sort();

    return AdminArcticCard(
      padding: const EdgeInsets.all(18),
      radius: 16,
      borderColor: AdminArcticPalette.cardBorder,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          _CardHeaderRow(
            icon: AppIcons.collections,
            title: 'Assign Teaching Scopes',
            subtitle:
                'Define where this teacher can access tests and manage students.',
            trailing: isLoadingScopes
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: AdminArcticPalette.oceanBlue,
                    ),
                  )
                : null,
          ),
          const SizedBox(height: 18),

          // 1. Standards
          ScopeSelectionGroup(
            icon: AppIcons.schoolOutline,
            title: 'Standards (Classes)',
            isRequired: true,
            errorText: validationErrors['standards'],
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: standardOptions.map((std) {
                final isSelected = selectedStandards.contains(std);
                return ScopeSelectionChip(
                  label: 'Standard $std',
                  selected: isSelected,
                  onTap: () => onToggleStandard(std, !isSelected),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 18),

          // 2. Institution
          ScopeSelectionGroup(
            icon: AppIcons.institutionOutline,
            title: 'Institution',
            isRequired: true,
            errorText: validationErrors['institution'],
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: institutions.map((inst) {
                final isSelected =
                    selectedInstitution?.toLowerCase() ==
                    inst.name.toLowerCase();
                return ScopeSelectionChip(
                  label: inst.name,
                  selected: isSelected,
                  enabled: inst.isActive || isSelected,
                  onTap: () => onSelectInstitution(inst),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 18),

          // 3. Academic Year
          ScopeSelectionGroup(
            icon: AppIcons.calendarToday,
            title: 'Academic Year',
            isRequired: true,
            child: AcademicYearSelector(
              availableYears: availableAcademicYears,
              selectedYear: selectedAcademicYear,
              onChanged: onAcademicYearChanged,
              onPickFromCalendar: onPickYearFromCalendar,
              onRequestCustomYear: onRequestCustomYear,
            ),
          ),
          const SizedBox(height: 18),

          // 4. Divisions / Groups
          ScopeSelectionGroup(
            icon: AppIcons.groupsOutline,
            title: 'Divisions / Groups',
            isRequired: true,
            errorText: validationErrors['divisions'],
            child: selectedInstitution == null
                ? _ScopeHintBanner(
                    icon: AppIcons.touchApp,
                    message:
                        'Please select an institution above to choose divisions',
                  )
                : sortedStandards.isEmpty
                ? _ScopeHintBanner(
                    icon: AppIcons.infoOutline,
                    message:
                        'Please select at least one standard above to configure divisions',
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: sortedStandards.map((std) {
                      final currentDivs = standardDivisions[std] ?? const {};
                      final isAllSelected =
                          divisionOptions.isNotEmpty &&
                          currentDivs.length == divisionOptions.length;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AdminArcticPalette.innerPanelSurface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AdminArcticPalette.cardBorder,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [
                                        AdminArcticPalette.oceanBlue,
                                        AdminArcticPalette.arcticBlue,
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    'Standard $std',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Expanded(
                                  child: Text(
                                    'Divisions',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                      color: AdminArcticPalette.deepArctic,
                                    ),
                                  ),
                                ),
                                TextButton(
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    minimumSize: Size.zero,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  onPressed: () => onToggleSelectAllDivisions(
                                    std,
                                    !isAllSelected,
                                  ),
                                  child: Text(
                                    isAllSelected ? 'Clear All' : 'Select All',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: AdminArcticPalette.oceanBlue,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: divisionOptions.map((div) {
                                final val = div['val']!;
                                final isSelected = currentDivs.contains(val);
                                return ScopeSelectionChip(
                                  label: div['label']!,
                                  selected: isSelected,
                                  onTap: () =>
                                      onToggleDivision(std, val, !isSelected),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
          ),
          const SizedBox(height: 18),

          // 5. Mediums
          ScopeSelectionGroup(
            icon: AppIcons.menuBook,
            title: 'Mediums',
            isRequired: true,
            errorText: validationErrors['mediums'],
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ['Gujarati', 'English', 'Both'].map((med) {
                final isSelected = selectedMediums.contains(med);
                return ScopeSelectionChip(
                  label: med == 'Both' ? 'Both (Gujarati & English)' : med,
                  selected: isSelected,
                  onTap: () => onToggleMedium(med, !isSelected),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 18),

          // 6. Assigned Subjects
          ScopeSelectionGroup(
            icon: AppIcons.scienceOutline,
            title: 'Assigned Subjects',
            isRequired: true,
            errorText: validationErrors['subjects'],
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ['Physics', 'Chemistry', 'Biology', 'Math'].map((sub) {
                final isSelected = selectedSubjects.contains(sub);
                return ScopeSelectionChip(
                  label: sub,
                  selected: isSelected,
                  onTap: () => onToggleSubject(sub, !isSelected),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScopeHintBanner extends StatelessWidget {
  const _ScopeHintBanner({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AdminArcticPalette.frostWhite,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AdminArcticPalette.cardBorder),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AdminArcticPalette.oceanBlue),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 13,
                color: AdminArcticPalette.textSecondary,
                fontWeight: FontWeight.w500,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Adaptive form submit bar: full-width sticky footer on Mobile; Cancel + Submit card bar on Tablet/Desktop.
class ResponsiveFormActionBar extends StatelessWidget {
  const ResponsiveFormActionBar({
    super.key,
    required this.isMobile,
    required this.isEditing,
    required this.isSubmitting,
    required this.onSubmit,
    required this.onCancel,
  });

  final bool isMobile;
  final bool isEditing;
  final bool isSubmitting;
  final VoidCallback onSubmit;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final submitLabel = isEditing
        ? 'Update Teacher & Scope'
        : 'Create Teacher & Assign Permissions';
    final submitIcon = isEditing ? AppIcons.save : AppIcons.personAddAlt;

    final primaryButton = SizedBox(
      height: 48,
      child: ElevatedButton.icon(
        onPressed: isSubmitting ? null : onSubmit,
        style: ElevatedButton.styleFrom(
          backgroundColor: AdminArcticPalette.oceanBlue,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AdminArcticPalette.oceanBlue.withValues(
            alpha: 0.6,
          ),
          disabledForegroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
          elevation: 0,
        ),
        icon: isSubmitting
            ? const SizedBox.shrink()
            : Icon(submitIcon, size: 18),
        label: isSubmitting
            ? const SpinKitThreeBounce(color: Colors.white, size: 18)
            : FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  submitLabel,
                  maxLines: 1,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.1,
                  ),
                ),
              ),
      ),
    );

    if (isMobile) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: AdminArcticPalette.cardSurface,
          border: const Border(
            top: BorderSide(color: AdminArcticPalette.cardBorder),
          ),
          boxShadow: [
            BoxShadow(
              color: AdminArcticPalette.deepArctic.withValues(alpha: 0.08),
              blurRadius: 14,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
            child: SizedBox(width: double.infinity, child: primaryButton),
          ),
        ),
      );
    }

    return AdminArcticCard(
      radius: 16,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isTight = constraints.maxWidth < 680;
          final summaryBlock = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                isEditing
                    ? 'Ready to update teacher scope?'
                    : 'Ready to create teacher?',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AdminArcticPalette.deepArctic,
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'Review the account and assigned permissions.',
                style: TextStyle(
                  fontSize: 12.5,
                  color: AdminArcticPalette.textSecondary,
                ),
              ),
            ],
          );

          final actionsRow = Wrap(
            spacing: 12,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                height: 48,
                child: OutlinedButton(
                  onPressed: isSubmitting ? null : onCancel,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AdminArcticPalette.deepArctic,
                    side: const BorderSide(
                      color: AdminArcticPalette.cardBorder,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              primaryButton,
            ],
          );

          if (isTight) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                summaryBlock,
                const SizedBox(height: 14),
                Align(alignment: Alignment.centerRight, child: actionsRow),
              ],
            );
          }

          return Row(
            children: [
              Expanded(child: summaryBlock),
              const SizedBox(width: 16),
              actionsRow,
            ],
          );
        },
      ),
    );
  }
}

/// Adaptive form container:
/// - Mobile (< 600): single-column scroll with docked bottom primary CTA
/// - Portrait Tablet (600-899): centered single column with bottom Cancel + Submit bar
/// - Landscape Tablet & Desktop (>= 900): centered maxWidth 1200, 40/60 split columns
class ResponsiveTeacherForm extends StatelessWidget {
  const ResponsiveTeacherForm({
    super.key,
    required this.formKey,
    required this.header,
    required this.accountCard,
    required this.scopeCard,
    required this.mobileActionBar,
    required this.desktopActionBar,
  });

  final GlobalKey<FormState> formKey;
  final Widget Function(bool isMobile) header;
  final Widget accountCard;
  final Widget scopeCard;
  final Widget mobileActionBar;
  final Widget desktopActionBar;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final isMobile = width < AdminBreakpoints.mobileMax;
        final isTwoColumn = width >= AdminBreakpoints.tabletLandscapeMin;

        return Column(
          children: [
            header(isMobile),
            Expanded(
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: EdgeInsets.fromLTRB(
                    isMobile ? 16 : 24,
                    isMobile ? 16 : 22,
                    isMobile ? 16 : 24,
                    isMobile ? 28 : 32,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: isTwoColumn ? 1200 : 720,
                      ),
                      child: isTwoColumn
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(flex: 4, child: accountCard),
                                    const SizedBox(width: 22),
                                    Expanded(flex: 6, child: scopeCard),
                                  ],
                                ),
                                const SizedBox(height: 20),
                                desktopActionBar,
                              ],
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                accountCard,
                                const SizedBox(height: 16),
                                scopeCard,
                                if (!isMobile) ...[
                                  const SizedBox(height: 20),
                                  desktopActionBar,
                                ],
                              ],
                            ),
                    ),
                  ),
                ),
              ),
            ),
            if (isMobile) mobileActionBar,
          ],
        );
      },
    );
  }
}
