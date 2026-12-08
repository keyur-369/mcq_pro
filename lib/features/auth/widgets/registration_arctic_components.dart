import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';
import 'package:mcq_test_app/features/auth/widgets/login_arctic_components.dart';
import 'package:mcq_test_app/models/institution_config.dart';

/// Dark Arctic branding panel rendered on the left ~31% split on desktop & landscape tablet.
class RegistrationBrandingPanel extends StatelessWidget {
  const RegistrationBrandingPanel({super.key, this.compact = false});

  final bool compact;

  static const List<String> _highlights = <String>[
    'Create Your Student Account',
    'Get an Automatic Roll Number',
    'Access Tests & Study Materials',
    'Track Your Learning Progress',
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      right: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final showIllustration = constraints.maxHeight >= 540;
          final horizontalPad = compact ? 22.0 : 30.0;
          final verticalPad = compact ? 20.0 : 28.0;

          return SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: horizontalPad,
              vertical: verticalPad,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: math.max(
                  0.0,
                  constraints.maxHeight - verticalPad * 2,
                ),
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 310),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      McqProArcticLogo(
                        size: compact ? 60 : 68,
                        onDark: true,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'MCQ Pro',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: compact ? 25 : 28,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                          height: 1.1,
                          fontFamilyFallback: AdminArcticPalette.fontFallback,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Online Learning Platform',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AdminArcticPalette.iceBlue.withValues(
                            alpha: 0.92,
                          ),
                          fontSize: compact ? 13 : 14,
                          fontWeight: FontWeight.w600,
                          fontFamilyFallback: AdminArcticPalette.fontFallback,
                        ),
                      ),
                      if (showIllustration) ...[
                        SizedBox(height: compact ? 16 : 22),
                        ArcticEducationIllustration(
                          width: compact ? 148 : 172,
                          height: compact ? 102 : 118,
                        ),
                      ],
                      SizedBox(height: compact ? 18 : 24),
                      for (int i = 0; i < _highlights.length; i++) ...[
                        _RegistrationHighlightItem(
                          label: _highlights[i],
                          compact: compact,
                        ),
                        if (i < _highlights.length - 1)
                          SizedBox(height: compact ? 10 : 12),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _RegistrationHighlightItem extends StatelessWidget {
  const _RegistrationHighlightItem({
    required this.label,
    this.compact = false,
  });

  final String label;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final badgeSize = compact ? 21.0 : 23.0;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: badgeSize,
          height: badgeSize,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AdminArcticPalette.glacierBlue.withValues(alpha: 0.25),
            border: Border.all(
              color: AdminArcticPalette.iceBlue.withValues(alpha: 0.55),
              width: 1,
            ),
          ),
          alignment: Alignment.center,
          child: Icon(
            AppIcons.check,
            size: compact ? 12.5 : 13.5,
            color: Colors.white,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.96),
              fontSize: compact ? 13 : 14,
              fontWeight: FontWeight.w600,
              height: 1.25,
              fontFamilyFallback: AdminArcticPalette.fontFallback,
            ),
          ),
        ),
      ],
    );
  }
}

/// Shared Arctic Ice permanently labeled dropdown matching [ArcticTextFormField].
class ArcticDropdownField<T> extends StatefulWidget {
  const ArcticDropdownField({
    super.key,
    required this.label,
    required this.prefixIcon,
    required this.value,
    required this.items,
    required this.onChanged,
    this.validator,
    this.minHeight = 52.0,
    this.labelFontSize = 13.5,
    this.labelSpacing = 6.0,
    this.verticalPadding = 12.0,
    this.fillColor,
    this.borderRadius = 13.0,
  });

  final String label;
  final IconData prefixIcon;
  final T value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final FormFieldValidator<T>? validator;
  final double minHeight;
  final double labelFontSize;
  final double labelSpacing;
  final double verticalPadding;
  final Color? fillColor;
  final double borderRadius;

  @override
  State<ArcticDropdownField<T>> createState() => _ArcticDropdownFieldState<T>();
}

class _ArcticDropdownFieldState<T> extends State<ArcticDropdownField<T>> {
  final GlobalKey _triggerKey = GlobalKey();
  bool _isOpen = false;
  bool _isHovered = false;
  bool _isFocused = false;

  Widget _resolveSelectedChild() {
    for (final item in widget.items) {
      if (item.value == widget.value) {
        return item.child;
      }
    }
    if (widget.items.isNotEmpty) {
      return widget.items.first.child;
    }
    return const SizedBox.shrink();
  }

  Future<void> _openMenu(FormFieldState<T> field) async {
    if (widget.onChanged == null || widget.items.isEmpty || _isOpen) return;

    final box = _triggerKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;

    FocusManager.instance.primaryFocus?.unfocus();
    final topLeft = box.localToGlobal(Offset.zero);
    final triggerRect = topLeft & box.size;

    setState(() => _isOpen = true);
    final selected = await Navigator.of(context).push<T>(
      _ArcticDropdownMenuRoute<T>(
        triggerRect: triggerRect,
        items: widget.items,
        selectedValue: widget.value,
      ),
    );
    if (!mounted) return;
    setState(() => _isOpen = false);

    if (selected != null) {
      field.didChange(selected);
      if (selected != widget.value) {
        widget.onChanged?.call(selected);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(widget.borderRadius);
    final enabled = widget.onChanged != null;
    final activeBorder = _isOpen || _isFocused;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          widget.label,
          style: TextStyle(
            fontSize: widget.labelFontSize,
            fontWeight: FontWeight.w500,
            color: AdminArcticPalette.deepArctic,
            fontFamilyFallback: AdminArcticPalette.fontFallback,
          ),
        ),
        SizedBox(height: widget.labelSpacing),
        FormField<T>(
          key: ValueKey<String>('${widget.label}_${widget.value}'),
          initialValue: widget.value,
          enabled: enabled,
          validator: widget.validator,
          builder: (field) {
            final hasError = field.hasError;
            final borderColor = hasError
                ? AdminArcticPalette.error
                : activeBorder
                ? ArcticLoginPalette.inputFocusedBorder
                : _isHovered
                ? AdminArcticPalette.glacierBlue
                : ArcticLoginPalette.inputBorder;
            final borderWidth = (activeBorder || hasError) ? 1.7 : 1.0;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                MouseRegion(
                  cursor: enabled
                      ? SystemMouseCursors.click
                      : SystemMouseCursors.basic,
                  onEnter: enabled
                      ? (_) => setState(() => _isHovered = true)
                      : null,
                  onExit: enabled
                      ? (_) => setState(() => _isHovered = false)
                      : null,
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: radius,
                    child: InkWell(
                      key: _triggerKey,
                      onTap: enabled ? () => _openMenu(field) : null,
                      onFocusChange: (focused) {
                        if (_isFocused != focused) {
                          setState(() => _isFocused = focused);
                        }
                      },
                      borderRadius: radius,
                      hoverColor: AdminArcticPalette.frostWhite.withValues(
                        alpha: 0.45,
                      ),
                      splashColor: AdminArcticPalette.iceBlue.withValues(
                        alpha: 0.25,
                      ),
                      highlightColor: AdminArcticPalette.frostWhite.withValues(
                        alpha: 0.35,
                      ),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 140),
                        constraints: BoxConstraints(minHeight: widget.minHeight),
                        padding: EdgeInsets.only(
                          left: 9,
                          right: 8,
                          top: widget.verticalPadding,
                          bottom: widget.verticalPadding,
                        ),
                        decoration: BoxDecoration(
                          color: _isOpen
                              ? AdminArcticPalette.cardSurface
                              : (widget.fillColor ??
                                    ArcticLoginPalette.inputSurface),
                          borderRadius: radius,
                          border: Border.all(
                            color: borderColor,
                            width: borderWidth,
                          ),
                          boxShadow: _isOpen
                              ? [
                                  BoxShadow(
                                    color: ArcticLoginPalette.inputFocusedBorder
                                        .withValues(alpha: 0.14),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ]
                              : null,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              widget.prefixIcon,
                              size: 17,
                              color: activeBorder
                                  ? ArcticLoginPalette.inputFocusedBorder
                                  : AdminArcticPalette.oceanBlue,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: DefaultTextStyle.merge(
                                style: const TextStyle(
                                  color: AdminArcticPalette.deepArctic,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  fontFamilyFallback:
                                      AdminArcticPalette.fontFallback,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                child: _resolveSelectedChild(),
                              ),
                            ),
                            const SizedBox(width: 4),
                            AnimatedRotation(
                              turns: _isOpen ? 0.5 : 0.0,
                              duration: const Duration(milliseconds: 160),
                              curve: Curves.easeOutCubic,
                              child: Icon(
                                AppIcons.arrowDropDown,
                                size: 18,
                                color: activeBorder
                                    ? ArcticLoginPalette.inputFocusedBorder
                                    : AdminArcticPalette.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (hasError && field.errorText != null) ...[
                  const SizedBox(height: 6),
                  Padding(
                    padding: const EdgeInsets.only(left: 12),
                    child: Text(
                      field.errorText!,
                      style: const TextStyle(
                        color: AdminArcticPalette.error,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

class _ArcticDropdownMenuRoute<T> extends PopupRoute<T> {
  _ArcticDropdownMenuRoute({
    required this.triggerRect,
    required this.items,
    required this.selectedValue,
  });

  final Rect triggerRect;
  final List<DropdownMenuItem<T>> items;
  final T selectedValue;

  @override
  Color? get barrierColor => Colors.transparent;

  @override
  bool get barrierDismissible => true;

  @override
  String? get barrierLabel => 'Dismiss dropdown menu';

  @override
  Duration get transitionDuration => const Duration(milliseconds: 150);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    final screenPadding = MediaQuery.paddingOf(context);
    final screenSize = MediaQuery.sizeOf(context);
    const margin = 12.0;
    const gap = 6.0;
    final spaceBelow =
        screenSize.height - screenPadding.bottom - margin - (triggerRect.bottom + gap);
    final spaceAbove =
        triggerRect.top - screenPadding.top - margin - gap;
    final openBelow = spaceBelow >= 190 || spaceBelow >= spaceAbove;
    final availableHeight = math.max(
      110.0,
      openBelow ? spaceBelow : spaceAbove,
    );
    final menuWidth = math.min(
      screenSize.width - margin * 2,
      math.max(triggerRect.width, 160.0),
    );

    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );

    return CustomSingleChildLayout(
      delegate: _ArcticDropdownLayoutDelegate(
        triggerRect: triggerRect,
        screenPadding: screenPadding,
        menuWidth: menuWidth,
        maxHeight: availableHeight,
        openBelow: openBelow,
      ),
      child: FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
          alignment: openBelow ? Alignment.topCenter : Alignment.bottomCenter,
          child: Container(
            width: menuWidth,
            decoration: BoxDecoration(
              color: AdminArcticPalette.cardSurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: AdminArcticPalette.cardBorder,
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: AdminArcticPalette.deepArctic.withValues(alpha: 0.13),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
                BoxShadow(
                  color: AdminArcticPalette.arcticBlue.withValues(alpha: 0.06),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Material(
                color: Colors.transparent,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(6),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (int i = 0; i < items.length; i++) ...[
                        _ArcticDropdownOptionTile<T>(
                          item: items[i],
                          isSelected: items[i].value == selectedValue,
                          onTap: () => Navigator.of(context).pop(items[i].value),
                        ),
                        if (i < items.length - 1) const SizedBox(height: 3),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ArcticDropdownOptionTile<T> extends StatelessWidget {
  const _ArcticDropdownOptionTile({
    required this.item,
    required this.isSelected,
    required this.onTap,
  });

  final DropdownMenuItem<T> item;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(10);
    return Material(
      color: isSelected ? AdminArcticPalette.frostWhite : Colors.transparent,
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        hoverColor: isSelected
            ? AdminArcticPalette.frostWhite
            : AdminArcticPalette.frostWhite.withValues(alpha: 0.8),
        focusColor: AdminArcticPalette.frostWhite,
        splashColor: AdminArcticPalette.iceBlue.withValues(alpha: 0.35),
        highlightColor: AdminArcticPalette.frostWhite,
        child: Container(
          constraints: const BoxConstraints(minHeight: 40),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: radius,
            border: isSelected
                ? Border.all(color: AdminArcticPalette.segmentedBorder)
                : null,
          ),
          child: Row(
            children: [
              Expanded(
                child: DefaultTextStyle.merge(
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                    color: isSelected
                        ? AdminArcticPalette.oceanBlue
                        : AdminArcticPalette.deepArctic,
                    fontFamilyFallback: AdminArcticPalette.fontFallback,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  child: item.child,
                ),
              ),
              if (isSelected) ...[
                const SizedBox(width: 8),
                const Icon(
                  AppIcons.checkCircle,
                  size: 16,
                  color: AdminArcticPalette.oceanBlue,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ArcticDropdownLayoutDelegate extends SingleChildLayoutDelegate {
  _ArcticDropdownLayoutDelegate({
    required this.triggerRect,
    required this.screenPadding,
    required this.menuWidth,
    required this.maxHeight,
    required this.openBelow,
  });

  final Rect triggerRect;
  final EdgeInsets screenPadding;
  final double menuWidth;
  final double maxHeight;
  final bool openBelow;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    return BoxConstraints(
      minWidth: menuWidth,
      maxWidth: menuWidth,
      maxHeight: maxHeight,
    );
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    const margin = 12.0;
    const gap = 6.0;
    final left = triggerRect.left
        .clamp(
          margin,
          math.max<double>(margin, size.width - margin - childSize.width),
        )
        .toDouble();
    final rawTop = openBelow
        ? triggerRect.bottom + gap
        : triggerRect.top - gap - childSize.height;
    final minTop = screenPadding.top + margin;
    final maxTop = math.max<double>(
      minTop,
      size.height - screenPadding.bottom - margin - childSize.height,
    );
    final top = rawTop.clamp(minTop, maxTop).toDouble();
    return Offset(left, top);
  }

  @override
  bool shouldRelayout(covariant _ArcticDropdownLayoutDelegate oldDelegate) {
    return oldDelegate.triggerRect != triggerRect ||
        oldDelegate.menuWidth != menuWidth ||
        oldDelegate.maxHeight != maxHeight ||
        oldDelegate.openBelow != openBelow;
  }
}

/// Account fields section: Full Name, Email Address, Password, Confirm Password.
class AccountDetailsSection extends StatelessWidget {
  const AccountDetailsSection({
    super.key,
    required this.nameController,
    required this.emailController,
    required this.passwordController,
    required this.confirmPasswordController,
    required this.nameFocusNode,
    required this.emailFocusNode,
    required this.passwordFocusNode,
    required this.confirmPasswordFocusNode,
    required this.obscurePassword,
    required this.obscureConfirmPassword,
    required this.onTogglePasswordVisibility,
    required this.onToggleConfirmPasswordVisibility,
    required this.nameValidator,
    required this.emailValidator,
    required this.passwordValidator,
    required this.confirmPasswordValidator,
    this.isMobile = false,
    this.compact = false,
  });

  final TextEditingController nameController;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final TextEditingController confirmPasswordController;
  final FocusNode nameFocusNode;
  final FocusNode emailFocusNode;
  final FocusNode passwordFocusNode;
  final FocusNode confirmPasswordFocusNode;
  final bool obscurePassword;
  final bool obscureConfirmPassword;
  final VoidCallback onTogglePasswordVisibility;
  final VoidCallback onToggleConfirmPasswordVisibility;
  final FormFieldValidator<String> nameValidator;
  final FormFieldValidator<String> emailValidator;
  final FormFieldValidator<String> passwordValidator;
  final FormFieldValidator<String> confirmPasswordValidator;
  final bool isMobile;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final minHeight = isMobile ? 52.0 : (compact ? 47.0 : 48.0);
    final labelFontSize = isMobile ? 13.5 : (compact ? 13.0 : 13.5);
    final labelSpacing = compact ? 5.0 : 6.0;
    final fieldSpacing = isMobile ? 12.0 : (compact ? 9.0 : 11.0);
    final contentPadding = isMobile
        ? const EdgeInsets.symmetric(horizontal: 14, vertical: 14)
        : EdgeInsets.symmetric(horizontal: 14, vertical: compact ? 11 : 12);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        ArcticTextFormField(
          label: 'Full Name',
          hintText: 'Enter your full name',
          controller: nameController,
          focusNode: nameFocusNode,
          prefixIcon: AppIcons.personOutline,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.name],
          minHeight: minHeight,
          labelFontSize: labelFontSize,
          labelSpacing: labelSpacing,
          contentPadding: contentPadding,
          validator: nameValidator,
          onFieldSubmitted: (_) => emailFocusNode.requestFocus(),
        ),
        SizedBox(height: fieldSpacing),
        ArcticTextFormField(
          label: 'Email Address',
          hintText: 'Enter your email address',
          controller: emailController,
          focusNode: emailFocusNode,
          prefixIcon: AppIcons.mailOutline,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.email, AutofillHints.username],
          minHeight: minHeight,
          labelFontSize: labelFontSize,
          labelSpacing: labelSpacing,
          contentPadding: contentPadding,
          validator: emailValidator,
          onFieldSubmitted: (_) => passwordFocusNode.requestFocus(),
        ),
        SizedBox(height: fieldSpacing),
        ArcticPasswordField(
          label: 'Password',
          hintText: 'Create a password',
          controller: passwordController,
          focusNode: passwordFocusNode,
          prefixIcon: AppIcons.lockOutline,
          obscureText: obscurePassword,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.newPassword],
          minHeight: minHeight,
          labelFontSize: labelFontSize,
          labelSpacing: labelSpacing,
          contentPadding: contentPadding,
          onToggleVisibility: onTogglePasswordVisibility,
          validator: passwordValidator,
          onFieldSubmitted: (_) => confirmPasswordFocusNode.requestFocus(),
        ),
        SizedBox(height: fieldSpacing),
        ArcticPasswordField(
          label: 'Confirm Password',
          hintText: 'Re-enter your password',
          controller: confirmPasswordController,
          focusNode: confirmPasswordFocusNode,
          prefixIcon: AppIcons.lockOutline,
          obscureText: obscureConfirmPassword,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.newPassword],
          minHeight: minHeight,
          labelFontSize: labelFontSize,
          labelSpacing: labelSpacing,
          contentPadding: contentPadding,
          onToggleVisibility: onToggleConfirmPasswordVisibility,
          validator: confirmPasswordValidator,
        ),
      ],
    );
  }
}

/// Responsive academic dropdowns: Institution, Standard, Division, Medium.
class AcademicDetailsSection extends StatelessWidget {
  const AcademicDetailsSection({
    super.key,
    required this.institutions,
    required this.selectedInstitution,
    required this.standards,
    required this.selectedClass,
    required this.divisionOptions,
    required this.selectedDivision,
    required this.mediums,
    required this.selectedMedium,
    required this.onInstitutionChanged,
    required this.onClassChanged,
    required this.onDivisionChanged,
    required this.onMediumChanged,
    this.isMobile = false,
    this.compact = false,
  });

  final List<InstitutionConfig> institutions;
  final String selectedInstitution;
  final List<String> standards;
  final String selectedClass;
  final List<Map<String, String>> divisionOptions;
  final String selectedDivision;
  final List<String> mediums;
  final String selectedMedium;
  final ValueChanged<String> onInstitutionChanged;
  final ValueChanged<String> onClassChanged;
  final ValueChanged<String> onDivisionChanged;
  final ValueChanged<String> onMediumChanged;
  final bool isMobile;
  final bool compact;

  DropdownMenuItem<String> _buildMenuItem(String value, String label) {
    return DropdownMenuItem<String>(
      value: value,
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: AdminArcticPalette.deepArctic,
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
          fontFamilyFallback: AdminArcticPalette.fontFallback,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final minHeight = isMobile ? 52.0 : (compact ? 47.0 : 48.0);
    final labelFontSize = isMobile ? 13.5 : (compact ? 13.0 : 13.5);
    final labelSpacing = compact ? 5.0 : 6.0;
    final verticalPad = isMobile ? 13.0 : (compact ? 10.0 : 11.0);
    final rowGap = isMobile ? 12.0 : (compact ? 9.0 : 11.0);

    final effectiveMediums = mediums.isNotEmpty
        ? mediums
        : const <String>['English', 'Gujarati'];

    final institutionField = ArcticDropdownField<String>(
      label: 'Institution',
      prefixIcon: AppIcons.institutionOutline,
      value: selectedInstitution,
      minHeight: minHeight,
      labelFontSize: labelFontSize,
      labelSpacing: labelSpacing,
      verticalPadding: verticalPad,
      items: institutions
          .map((inst) => _buildMenuItem(inst.name, inst.name))
          .toList(),
      onChanged: (val) {
        if (val != null) onInstitutionChanged(val);
      },
    );

    final standardField = ArcticDropdownField<String>(
      label: 'Standard',
      prefixIcon: AppIcons.schoolOutline,
      value: selectedClass,
      minHeight: minHeight,
      labelFontSize: labelFontSize,
      labelSpacing: labelSpacing,
      verticalPadding: verticalPad,
      items: standards.map((std) => _buildMenuItem(std, 'Std $std')).toList(),
      onChanged: (val) {
        if (val != null) onClassChanged(val);
      },
    );

    final divisionField = ArcticDropdownField<String>(
      label: 'Division',
      prefixIcon: AppIcons.groupsOutline,
      value: selectedDivision,
      minHeight: minHeight,
      labelFontSize: labelFontSize,
      labelSpacing: labelSpacing,
      verticalPadding: verticalPad,
      items: divisionOptions
          .map((opt) => _buildMenuItem(opt['val']!, opt['label']!))
          .toList(),
      onChanged: (val) {
        if (val != null) onDivisionChanged(val);
      },
    );

    final mediumField = ArcticDropdownField<String>(
      label: 'Medium',
      prefixIcon: AppIcons.language,
      value: selectedMedium,
      minHeight: minHeight,
      labelFontSize: labelFontSize,
      labelSpacing: labelSpacing,
      verticalPadding: verticalPad,
      items: effectiveMediums
          .map((med) => _buildMenuItem(med, med))
          .toList(),
      onChanged: (val) {
        if (val != null) onMediumChanged(val);
      },
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final useTwoColumns = constraints.maxWidth >= 316.0;

        if (!useTwoColumns) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              institutionField,
              SizedBox(height: rowGap),
              standardField,
              SizedBox(height: rowGap),
              divisionField,
              SizedBox(height: rowGap),
              mediumField,
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 11, child: institutionField),
                const SizedBox(width: 10),
                Expanded(flex: 9, child: standardField),
              ],
            ),
            SizedBox(height: rowGap),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: divisionField),
                const SizedBox(width: 10),
                Expanded(child: mediumField),
              ],
            ),
          ],
        );
      },
    );
  }
}

/// Non-removable compulsory subject chip with Default badge.
class CompulsorySubjectChip extends StatelessWidget {
  const CompulsorySubjectChip({
    super.key,
    required this.label,
    required this.icon,
    this.iconColor = AdminArcticPalette.oceanBlue,
  });

  final String label;
  final IconData icon;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: AdminArcticPalette.cardSurface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AdminArcticPalette.cardBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: iconColor),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AdminArcticPalette.deepArctic,
              fontFamilyFallback: AdminArcticPalette.fontFallback,
            ),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: AdminArcticPalette.success.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(5),
            ),
            child: const Text(
              'Default',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: AdminArcticPalette.success,
                fontFamilyFallback: AdminArcticPalette.fontFallback,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Single-select elective subject card (Biology or Math).
class ElectiveSubjectCard extends StatelessWidget {
  const ElectiveSubjectCard({
    super.key,
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(11);

    return Material(
      color: Colors.transparent,
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          constraints: const BoxConstraints(minHeight: 46),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: isSelected
                ? AdminArcticPalette.oceanBlue
                : AdminArcticPalette.cardSurface,
            borderRadius: radius,
            border: Border.all(
              color: isSelected
                  ? AdminArcticPalette.oceanBlue
                  : AdminArcticPalette.cardBorder,
              width: isSelected ? 1.4 : 1.0,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 17,
                color: isSelected
                    ? Colors.white
                    : AdminArcticPalette.oceanBlue,
              ),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: isSelected
                        ? Colors.white
                        : AdminArcticPalette.deepArctic,
                    fontFamilyFallback: AdminArcticPalette.fontFallback,
                  ),
                ),
              ),
              if (isSelected) ...[
                const SizedBox(width: 7),
                const Icon(
                  AppIcons.checkCircle,
                  size: 16,
                  color: Colors.white,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Dynamic summary banner listing the student's active Physics, Chemistry + elective subjects.
class EnrolledSubjectsBanner extends StatelessWidget {
  const EnrolledSubjectsBanner({super.key, required this.selectedGroup});

  final String selectedGroup;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AdminArcticPalette.frostWhite,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AdminArcticPalette.segmentedBorder),
      ),
      child: Row(
        children: [
          const Icon(
            AppIcons.infoOutline,
            size: 17,
            color: AdminArcticPalette.oceanBlue,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AdminArcticPalette.deepArctic,
                  fontFamilyFallback: AdminArcticPalette.fontFallback,
                ),
                children: [
                  const TextSpan(
                    text: 'Enrolled: ',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  TextSpan(
                    text: 'Physics, Chemistry, $selectedGroup',
                    style: const TextStyle(fontWeight: FontWeight.w600),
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

/// Subjects & Stream Selection card matching the approved Arctic Ice reference.
class SubjectSelectionCard extends StatelessWidget {
  const SubjectSelectionCard({
    super.key,
    required this.selectedGroup,
    required this.onSelectGroup,
    this.compact = false,
  });

  final String selectedGroup;
  final ValueChanged<String> onSelectGroup;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(compact ? 14 : 16),
      decoration: BoxDecoration(
        color: AdminArcticPalette.innerPanelSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AdminArcticPalette.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AdminArcticPalette.frostWhite,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AdminArcticPalette.segmentedBorder),
                ),
                child: const Icon(
                  AppIcons.menuBook,
                  size: 16,
                  color: AdminArcticPalette.oceanBlue,
                ),
              ),
              const SizedBox(width: 9),
              const Expanded(
                child: Text(
                  'Subjects & Stream Selection',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: AdminArcticPalette.deepArctic,
                    fontFamilyFallback: AdminArcticPalette.fontFallback,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: compact ? 10 : 12),
          const Text(
            'Default Subjects (Compulsory):',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AdminArcticPalette.textSecondary,
              fontFamilyFallback: AdminArcticPalette.fontFallback,
            ),
          ),
          const SizedBox(height: 7),
          const Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              CompulsorySubjectChip(
                label: 'Physics',
                icon: AppIcons.bolt,
                iconColor: AdminArcticPalette.success,
              ),
              CompulsorySubjectChip(
                label: 'Chemistry',
                icon: AppIcons.science,
                iconColor: AdminArcticPalette.arcticBlue,
              ),
            ],
          ),
          SizedBox(height: compact ? 10 : 12),
          const Divider(height: 1, color: AdminArcticPalette.innerPanelBorder),
          SizedBox(height: compact ? 10 : 12),
          const Text(
            'Select Elective Subject / Group (Pick One):',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AdminArcticPalette.textSecondary,
              fontFamilyFallback: AdminArcticPalette.fontFallback,
            ),
          ),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, constraints) {
              final sideBySide = constraints.maxWidth >= 230.0;
              final bio = ElectiveSubjectCard(
                label: 'Biology',
                icon: AppIcons.biotech,
                isSelected: selectedGroup == 'Biology',
                onTap: () => onSelectGroup('Biology'),
              );
              final math = ElectiveSubjectCard(
                label: 'Math',
                icon: AppIcons.calculate,
                isSelected: selectedGroup == 'Math',
                onTap: () => onSelectGroup('Math'),
              );

              if (!sideBySide) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [bio, const SizedBox(height: 8), math],
                );
              }

              return Row(
                children: [
                  Expanded(child: bio),
                  const SizedBox(width: 10),
                  Expanded(child: math),
                ],
              );
            },
          ),
          SizedBox(height: compact ? 10 : 12),
          EnrolledSubjectsBanner(selectedGroup: selectedGroup),
        ],
      ),
    );
  }
}

/// Information banner explaining automatic roll number assignment.
class RollNumberInfoBanner extends StatelessWidget {
  const RollNumberInfoBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: AdminArcticPalette.frostWhite,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AdminArcticPalette.segmentedBorder),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(
              AppIcons.infoOutline,
              size: 18,
              color: AdminArcticPalette.oceanBlue,
            ),
          ),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Your official Roll Number will be generated automatically upon registration.',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: AdminArcticPalette.deepArctic,
                height: 1.35,
                fontFamilyFallback: AdminArcticPalette.fontFallback,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Shared Arctic white card wrapping the responsive single-column or two-column registration form.
class RegistrationFormCard extends StatelessWidget {
  const RegistrationFormCard({
    super.key,
    required this.formKey,
    required this.nameController,
    required this.emailController,
    required this.passwordController,
    required this.confirmPasswordController,
    required this.nameFocusNode,
    required this.emailFocusNode,
    required this.passwordFocusNode,
    required this.confirmPasswordFocusNode,
    required this.obscurePassword,
    required this.obscureConfirmPassword,
    required this.onTogglePasswordVisibility,
    required this.onToggleConfirmPasswordVisibility,
    required this.nameValidator,
    required this.emailValidator,
    required this.passwordValidator,
    required this.confirmPasswordValidator,
    required this.institutions,
    required this.selectedInstitution,
    required this.standards,
    required this.selectedClass,
    required this.divisionOptions,
    required this.selectedDivision,
    required this.mediums,
    required this.selectedMedium,
    required this.onInstitutionChanged,
    required this.onClassChanged,
    required this.onDivisionChanged,
    required this.onMediumChanged,
    required this.selectedGroup,
    required this.onSelectGroup,
    required this.isLoading,
    required this.onSubmit,
    required this.onSignIn,
    this.isMobile = false,
    this.compact = false,
    this.showHeader = true,
    this.preferTwoColumns = false,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController nameController;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final TextEditingController confirmPasswordController;
  final FocusNode nameFocusNode;
  final FocusNode emailFocusNode;
  final FocusNode passwordFocusNode;
  final FocusNode confirmPasswordFocusNode;
  final bool obscurePassword;
  final bool obscureConfirmPassword;
  final VoidCallback onTogglePasswordVisibility;
  final VoidCallback onToggleConfirmPasswordVisibility;
  final FormFieldValidator<String> nameValidator;
  final FormFieldValidator<String> emailValidator;
  final FormFieldValidator<String> passwordValidator;
  final FormFieldValidator<String> confirmPasswordValidator;
  final List<InstitutionConfig> institutions;
  final String selectedInstitution;
  final List<String> standards;
  final String selectedClass;
  final List<Map<String, String>> divisionOptions;
  final String selectedDivision;
  final List<String> mediums;
  final String selectedMedium;
  final ValueChanged<String> onInstitutionChanged;
  final ValueChanged<String> onClassChanged;
  final ValueChanged<String> onDivisionChanged;
  final ValueChanged<String> onMediumChanged;
  final String selectedGroup;
  final ValueChanged<String> onSelectGroup;
  final bool isLoading;
  final VoidCallback onSubmit;
  final VoidCallback onSignIn;
  final bool isMobile;
  final bool compact;
  final bool showHeader;
  final bool preferTwoColumns;

  @override
  Widget build(BuildContext context) {
    final radius = isMobile ? 20.0 : 24.0;
    final padding = isMobile
        ? const EdgeInsets.all(18)
        : EdgeInsets.symmetric(
            horizontal: compact ? 24 : 28,
            vertical: compact ? 20 : 26,
          );

    final accountSection = AccountDetailsSection(
      nameController: nameController,
      emailController: emailController,
      passwordController: passwordController,
      confirmPasswordController: confirmPasswordController,
      nameFocusNode: nameFocusNode,
      emailFocusNode: emailFocusNode,
      passwordFocusNode: passwordFocusNode,
      confirmPasswordFocusNode: confirmPasswordFocusNode,
      obscurePassword: obscurePassword,
      obscureConfirmPassword: obscureConfirmPassword,
      onTogglePasswordVisibility: onTogglePasswordVisibility,
      onToggleConfirmPasswordVisibility: onToggleConfirmPasswordVisibility,
      nameValidator: nameValidator,
      emailValidator: emailValidator,
      passwordValidator: passwordValidator,
      confirmPasswordValidator: confirmPasswordValidator,
      isMobile: isMobile,
      compact: compact,
    );

    final academicSection = AcademicDetailsSection(
      institutions: institutions,
      selectedInstitution: selectedInstitution,
      standards: standards,
      selectedClass: selectedClass,
      divisionOptions: divisionOptions,
      selectedDivision: selectedDivision,
      mediums: mediums,
      selectedMedium: selectedMedium,
      onInstitutionChanged: onInstitutionChanged,
      onClassChanged: onClassChanged,
      onDivisionChanged: onDivisionChanged,
      onMediumChanged: onMediumChanged,
      isMobile: isMobile,
      compact: compact,
    );

    final subjectCard = SubjectSelectionCard(
      selectedGroup: selectedGroup,
      onSelectGroup: onSelectGroup,
      compact: compact && !isMobile,
    );

    const rollBanner = RollNumberInfoBanner();

    return Container(
      decoration: BoxDecoration(
        color: AdminArcticPalette.cardSurface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: AdminArcticPalette.cardBorder.withValues(alpha: 0.9),
        ),
        boxShadow: AdminArcticPalette.panelShadow,
      ),
      padding: padding,
      child: AutofillGroup(
        child: Form(
          key: formKey,
          child: LayoutBuilder(
            builder: (context, cardConstraints) {
              final useTwoColumns =
                  preferTwoColumns && cardConstraints.maxWidth >= 560.0;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (showHeader) ...[
                    Text(
                      'Student Registration',
                      style: TextStyle(
                        fontSize: isMobile ? 22 : (compact ? 23 : 26),
                        fontWeight: FontWeight.w800,
                        color: AdminArcticPalette.deepArctic,
                        letterSpacing: -0.3,
                        height: 1.15,
                        fontFamilyFallback: AdminArcticPalette.fontFallback,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Enroll with your class and get an automatic roll number',
                      style: TextStyle(
                        fontSize: isMobile ? 13.5 : 14,
                        fontWeight: FontWeight.w500,
                        color: AdminArcticPalette.textSecondary,
                        fontFamilyFallback: AdminArcticPalette.fontFallback,
                      ),
                    ),
                    SizedBox(height: compact ? 16 : 20),
                  ],
                  if (useTwoColumns)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 53,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              accountSection,
                              SizedBox(height: compact ? 10 : 12),
                              academicSection,
                            ],
                          ),
                        ),
                        SizedBox(width: compact ? 18 : 24),
                        Expanded(
                          flex: 47,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              subjectCard,
                              SizedBox(height: compact ? 12 : 14),
                              rollBanner,
                            ],
                          ),
                        ),
                      ],
                    )
                  else ...[
                    accountSection,
                    SizedBox(height: isMobile ? 12 : 14),
                    academicSection,
                    SizedBox(height: isMobile ? 14 : 16),
                    subjectCard,
                    SizedBox(height: isMobile ? 12 : 14),
                    rollBanner,
                  ],
                  SizedBox(height: isMobile ? 16 : (compact ? 16 : 20)),
                  ArcticPrimaryButton(
                    label: 'Complete Registration',
                    icon: AppIcons.checkCircle,
                    leadingIcon: true,
                    borderRadius: 14.0,
                    height: isMobile ? 54.0 : (compact ? 50.0 : 54.0),
                    isLoading: isLoading,
                    onPressed: onSubmit,
                  ),
                  SizedBox(height: isMobile ? 12 : (compact ? 10 : 14)),
                  Center(
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 4,
                      children: [
                        const Text(
                          'Already registered?',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                            color: AdminArcticPalette.textSecondary,
                            fontFamilyFallback: AdminArcticPalette.fontFallback,
                          ),
                        ),
                        TextButton(
                          onPressed: isLoading ? null : onSignIn,
                          style: TextButton.styleFrom(
                            foregroundColor:
                                ArcticLoginPalette.createAccountLink,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 4,
                            ),
                            minimumSize: const Size(0, 34),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            textStyle: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              fontFamilyFallback:
                                  AdminArcticPalette.fontFallback,
                            ),
                          ),
                          child: const Text('Sign In'),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
