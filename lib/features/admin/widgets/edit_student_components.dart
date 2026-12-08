import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/core/theme/app_text_styles.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_arctic_card.dart';
import 'package:mcq_test_app/models/app_user.dart';
import 'package:mcq_test_app/models/institution_config.dart';

/// Primary dark-to-teal accent shared by Edit Student gradients & CTAs.
const Color _editTealBlue = Color(0xFF087FA0);
const Color _editActiveGreenBg = Color(0xFFE8F8EC);
const Color _editEmailSurface = Color(0xFFEDF6FA);

/// Shared Arctic card wrapper with smooth animated mobile expand/collapse while keeping
/// form children mounted (`maintainState: true`) so validation triggers accurately.
class ExpandableFormSection extends StatelessWidget {
  const ExpandableFormSection({
    super.key,
    required this.icon,
    required this.title,
    required this.child,
    this.collapsible = false,
    this.isExpanded = true,
    this.onToggleExpanded,
    this.isMobile = false,
  });

  final IconData icon;
  final String title;
  final Widget child;
  final bool collapsible;
  final bool isExpanded;
  final VoidCallback? onToggleExpanded;
  final bool isMobile;

  @override
  Widget build(BuildContext context) {
    final headerRow = Row(
      children: [
        Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: AdminArcticPalette.frostWhite,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: AdminArcticPalette.segmentedBorder),
          ),
          child: Icon(icon, color: AdminArcticPalette.arcticBlue, size: 18),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.cardTitleBold.copyWith(
              fontSize: isMobile ? 15.5 : 17,
              fontWeight: FontWeight.w700,
              color: AdminArcticPalette.deepArctic,
            ),
          ),
        ),
        if (collapsible) ...[
          const SizedBox(width: 6),
          AnimatedRotation(
            turns: isExpanded ? 0.5 : 0.0,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            child: const Icon(
              AppIcons.arrowDropDown,
              size: 22,
              color: AdminArcticPalette.deepArctic,
            ),
          ),
        ],
      ],
    );

    return AdminArcticCard(
      radius: isMobile ? 16 : 18,
      padding: isMobile
          ? const EdgeInsets.all(16)
          : const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (collapsible)
            InkWell(
              onTap: onToggleExpanded,
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: headerRow,
              ),
            )
          else
            headerRow,
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: Visibility(
              visible: !collapsible || isExpanded,
              maintainState: true,
              child: Padding(
                padding: EdgeInsets.only(top: isMobile ? 12 : 13),
                child: child,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Student profile header card + live Frost White academic summary for Desktop.
class StudentProfileSummaryCard extends StatelessWidget {
  const StudentProfileSummaryCard({
    super.key,
    required this.student,
    required this.currentName,
    required this.currentRollNo,
    required this.currentClass,
    required this.currentDivision,
    required this.currentMedium,
    required this.currentGroup,
    required this.currentInstitution,
    required this.currentAcademicYear,
    required this.isActive,
    this.showAcademicSummary = false,
    this.isMobile = false,
  });

  final AppUser student;
  final String currentName;
  final String currentRollNo;
  final String currentClass;
  final String currentDivision;
  final String currentMedium;
  final String currentGroup;
  final String currentInstitution;
  final String currentAcademicYear;
  final bool isActive;
  final bool showAcademicSummary;
  final bool isMobile;

  String get _shortStudentId {
    final id = student.id.trim();
    if (id.isEmpty) return '-';
    return id.length > 8 ? '${id.substring(0, 8)}...' : id;
  }

  @override
  Widget build(BuildContext context) {
    final name = currentName.trim().isNotEmpty
        ? currentName.trim()
        : (student.name?.trim().isNotEmpty == true
              ? student.name!.trim()
              : 'Student');
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'S';
    final rollLabel = currentRollNo.trim().isNotEmpty
        ? currentRollNo.trim()
        : (student.rollNo?.trim().isNotEmpty == true
              ? student.rollNo!.trim()
              : '-');

    final rollChip = _SummaryHeaderChip(
      icon: AppIcons.badgeOutline,
      label: 'Roll #$rollLabel',
      trailingIcon: AppIcons.edit,
    );
    final statusChip = _SummaryStatusBadge(isActive: isActive);

    if (!showAcademicSummary) {
      return Container(
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AdminArcticPalette.deepArctic, _editTealBlue],
          ),
          borderRadius: BorderRadius.circular(isMobile ? 16 : 18),
          boxShadow: [
            BoxShadow(
              color: AdminArcticPalette.deepArctic.withValues(alpha: 0.14),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        padding: EdgeInsets.symmetric(
          horizontal: isMobile ? 16 : 20,
          vertical: isMobile ? 15 : 18,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(2.5),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.24),
              ),
              child: CircleAvatar(
                radius: isMobile ? 25 : 27,
                backgroundColor: Colors.white,
                child: Text(
                  initial,
                  style: TextStyle(
                    fontSize: isMobile ? 21 : 23,
                    fontWeight: FontWeight.w800,
                    color: isActive
                        ? AdminArcticPalette.deepArctic
                        : AdminArcticPalette.textMuted,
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
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: isMobile ? 19 : 21,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      height: 1.15,
                      fontFamilyFallback: AdminArcticPalette.fontFallback,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    student.email,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white.withValues(alpha: 0.88),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [rollChip, statusChip],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'Student ID: $_shortStudentId',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w500,
                      color: Colors.white.withValues(alpha: 0.72),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    // Desktop unified profile header + 6 academic summary rows + bottom Arctic wave
    return Container(
      decoration: BoxDecoration(
        color: AdminArcticPalette.cardSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AdminArcticPalette.cardBorder),
        boxShadow: AdminArcticPalette.panelShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [AdminArcticPalette.deepArctic, _editTealBlue],
              ),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(18)),
            ),
            padding: const EdgeInsets.fromLTRB(18, 22, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(2.5),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.25),
                  ),
                  child: CircleAvatar(
                    radius: 28,
                    backgroundColor: Colors.white,
                    child: Text(
                      initial,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: isActive
                            ? AdminArcticPalette.deepArctic
                            : AdminArcticPalette.textMuted,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  name,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    height: 1.18,
                    fontFamilyFallback: AdminArcticPalette.fontFallback,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  student.email,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: Colors.white.withValues(alpha: 0.88),
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [rollChip, statusChip],
                ),
                const SizedBox(height: 8),
                Text(
                  'Student ID: $_shortStudentId',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w500,
                    color: Colors.white.withValues(alpha: 0.72),
                  ),
                ),
              ],
            ),
          ),
          StudentAcademicSummary(
            standard: currentClass,
            division: currentDivision,
            medium: currentMedium,
            group: currentGroup,
            institution: currentInstitution,
            academicYear: currentAcademicYear,
          ),
          const SizedBox(
            height: 36,
            width: double.infinity,
            child: IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(painter: _ProfileCardWavePainter()),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryHeaderChip extends StatelessWidget {
  const _SummaryHeaderChip({
    required this.icon,
    required this.label,
    this.trailingIcon,
  });

  final IconData icon;
  final String label;
  final IconData? trailingIcon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: Colors.white),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          if (trailingIcon != null) ...[
            const SizedBox(width: 5),
            Icon(
              trailingIcon,
              size: 11.5,
              color: Colors.white.withValues(alpha: 0.9),
            ),
          ],
        ],
      ),
    );
  }
}

class _SummaryStatusBadge extends StatelessWidget {
  const _SummaryStatusBadge({required this.isActive});

  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final dotColor = isActive
        ? const Color(0xFF4ADE80)
        : const Color(0xFFF87171);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: (isActive ? AdminArcticPalette.success : AdminArcticPalette.error)
            .withValues(alpha: 0.24),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: (isActive ? AdminArcticPalette.success : AdminArcticPalette.error)
              .withValues(alpha: 0.52),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            isActive ? 'Active' : 'Disabled',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

/// Subtle bottom Ice Blue & Frost White wave accent inside the desktop profile card.
class _ProfileCardWavePainter extends CustomPainter {
  const _ProfileCardWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final backPaint = Paint()
      ..color = AdminArcticPalette.iceBlue.withValues(alpha: 0.42)
      ..style = PaintingStyle.fill;
    final backPath = Path()
      ..moveTo(0, h * 0.48)
      ..cubicTo(w * 0.28, h * 0.08, w * 0.65, h * 0.85, w, h * 0.35)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(backPath, backPaint);

    final frontPaint = Paint()
      ..color = AdminArcticPalette.glacierBlue.withValues(alpha: 0.22)
      ..style = PaintingStyle.fill;
    final frontPath = Path()
      ..moveTo(0, h * 0.68)
      ..cubicTo(w * 0.36, h * 0.92, w * 0.70, h * 0.36, w, h * 0.62)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(frontPath, frontPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Six separated ~45px academic summary rows reflecting live form selections without auto-saving.
class StudentAcademicSummary extends StatelessWidget {
  const StudentAcademicSummary({
    super.key,
    required this.standard,
    required this.division,
    required this.medium,
    required this.group,
    required this.institution,
    required this.academicYear,
  });

  final String standard;
  final String division;
  final String medium;
  final String group;
  final String institution;
  final String academicYear;

  @override
  Widget build(BuildContext context) {
    final divText = division.toUpperCase() == 'ACC'
        ? 'Div ACC'
        : 'Div $division';

    final items = <(IconData, String)>[
      (AppIcons.classRoom, 'Std $standard'),
      (AppIcons.groups, divText),
      (AppIcons.translate, '$medium Medium'),
      (AppIcons.schoolOutline, '$group Group'),
      (AppIcons.institutionOutline, institution),
      (AppIcons.eventNote, academicYear),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (int i = 0; i < items.length; i++) ...[
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 45),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Icon(
                      items[i].$1,
                      size: 18,
                      color: AdminArcticPalette.arcticBlue,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        items[i].$2,
                        maxLines: 2,
                        softWrap: true,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: AdminArcticPalette.deepArctic,
                          fontFamilyFallback: AdminArcticPalette.fontFallback,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (i < items.length - 1)
              const Divider(
                height: 1,
                thickness: 1,
                color: AdminArcticPalette.innerPanelBorder,
              ),
          ],
        ],
      ),
    );
  }
}

/// Self-contained Arctic labeled text field supporting white editable & Frost read-only inputs.
class _EditArcticTextField extends StatelessWidget {
  const _EditArcticTextField({
    required this.label,
    required this.hintText,
    required this.controller,
    required this.prefixIcon,
    this.focusNode,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.none,
    this.textInputAction,
    this.enabled = true,
    this.readOnly = false,
    this.helperText,
    this.fillColor = Colors.white,
    this.borderRadius = 11.0,
    this.suffixIcon,
    this.validator,
    this.onFieldSubmitted,
    this.minHeight = 46.0,
    this.labelSpacing = 5.0,
    this.contentPadding = const EdgeInsets.symmetric(
      horizontal: 13,
      vertical: 10,
    ),
  });

  final String label;
  final String hintText;
  final TextEditingController controller;
  final IconData prefixIcon;
  final FocusNode? focusNode;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  final TextInputAction? textInputAction;
  final bool enabled;
  final bool readOnly;
  final String? helperText;
  final Color fillColor;
  final double borderRadius;
  final Widget? suffixIcon;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onFieldSubmitted;
  final double minHeight;
  final double labelSpacing;
  final EdgeInsetsGeometry contentPadding;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    final isFocused = focusNode?.hasFocus ?? false;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
            color: AdminArcticPalette.deepArctic,
            fontFamilyFallback: AdminArcticPalette.fontFallback,
          ),
        ),
        SizedBox(height: labelSpacing),
        TextFormField(
          controller: controller,
          focusNode: focusNode,
          enabled: enabled,
          readOnly: readOnly,
          keyboardType: keyboardType,
          textCapitalization: textCapitalization,
          textInputAction: textInputAction,
          validator: validator,
          onFieldSubmitted: onFieldSubmitted,
          style: TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w500,
            color: enabled
                ? AdminArcticPalette.deepArctic
                : AdminArcticPalette.textSecondary,
            fontFamilyFallback: AdminArcticPalette.fontFallback,
          ),
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
              color: AdminArcticPalette.textMuted,
            ),
            helperText: helperText,
            helperMaxLines: 2,
            helperStyle: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AdminArcticPalette.textSecondary,
            ),
            filled: true,
            fillColor: fillColor,
            constraints: BoxConstraints(minHeight: minHeight),
            contentPadding: contentPadding,
            prefixIcon: Icon(
              prefixIcon,
              size: 19,
              color: !enabled
                  ? AdminArcticPalette.oceanBlue.withValues(alpha: 0.72)
                  : isFocused
                  ? AdminArcticPalette.arcticBlue
                  : AdminArcticPalette.textSecondary,
            ),
            suffixIcon: suffixIcon,
            errorMaxLines: 2,
            border: OutlineInputBorder(
              borderRadius: radius,
              borderSide: const BorderSide(color: AdminArcticPalette.cardBorder),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: radius,
              borderSide: const BorderSide(color: AdminArcticPalette.cardBorder),
            ),
            disabledBorder: OutlineInputBorder(
              borderRadius: radius,
              borderSide: const BorderSide(color: AdminArcticPalette.cardBorder),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: radius,
              borderSide: const BorderSide(
                color: AdminArcticPalette.arcticBlue,
                width: 1.7,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: radius,
              borderSide: const BorderSide(
                color: AdminArcticPalette.error,
                width: 1.3,
              ),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: radius,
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

/// Self-contained white Arctic Ice dropdown with sleek Frost White popup menu.
class _EditArcticDropdownField<T> extends StatefulWidget {
  const _EditArcticDropdownField({
    required this.label,
    required this.prefixIcon,
    required this.value,
    required this.items,
    required this.onChanged,
    this.minHeight = 46.0,
    this.labelSpacing = 5.0,
    this.verticalPadding = 10.0,
    this.borderRadius = 11.0,
  });

  final String label;
  final IconData prefixIcon;
  final T value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final double minHeight;
  final double labelSpacing;
  final double verticalPadding;
  final double borderRadius;

  @override
  State<_EditArcticDropdownField<T>> createState() =>
      _EditArcticDropdownFieldState<T>();
}

class _EditArcticDropdownFieldState<T>
    extends State<_EditArcticDropdownField<T>> {
  final GlobalKey _triggerKey = GlobalKey();
  bool _isOpen = false;
  bool _isHovered = false;
  bool _isFocused = false;

  Widget _resolveSelectedChild() {
    for (final item in widget.items) {
      if (item.value == widget.value) return item.child;
    }
    return widget.items.isNotEmpty
        ? widget.items.first.child
        : const SizedBox.shrink();
  }

  Future<void> _openMenu(FormFieldState<T> field) async {
    if (widget.onChanged == null || widget.items.isEmpty || _isOpen) return;
    final box = _triggerKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;

    FocusManager.instance.primaryFocus?.unfocus();
    final triggerRect = box.localToGlobal(Offset.zero) & box.size;

    setState(() => _isOpen = true);
    final selected = await Navigator.of(context).push<T>(
      _EditDropdownMenuRoute<T>(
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
          style: const TextStyle(
            fontSize: 13.5,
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
          builder: (field) {
            final borderColor = activeBorder
                ? AdminArcticPalette.arcticBlue
                : _isHovered
                ? AdminArcticPalette.glacierBlue
                : AdminArcticPalette.cardBorder;
            final borderWidth = activeBorder ? 1.7 : 1.0;

            return MouseRegion(
              cursor: enabled
                  ? SystemMouseCursors.click
                  : SystemMouseCursors.basic,
              onEnter: enabled ? (_) => setState(() => _isHovered = true) : null,
              onExit: enabled ? (_) => setState(() => _isHovered = false) : null,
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
                      left: 10,
                      right: 8,
                      top: widget.verticalPadding,
                      bottom: widget.verticalPadding,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: radius,
                      border: Border.all(color: borderColor, width: borderWidth),
                      boxShadow: _isOpen
                          ? [
                              BoxShadow(
                                color: AdminArcticPalette.arcticBlue.withValues(
                                  alpha: 0.14,
                                ),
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
                              ? AdminArcticPalette.arcticBlue
                              : AdminArcticPalette.oceanBlue,
                        ),
                        const SizedBox(width: 7),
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
                                ? AdminArcticPalette.arcticBlue
                                : AdminArcticPalette.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _EditDropdownMenuRoute<T> extends PopupRoute<T> {
  _EditDropdownMenuRoute({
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
        screenSize.height -
        screenPadding.bottom -
        margin -
        (triggerRect.bottom + gap);
    final spaceAbove = triggerRect.top - screenPadding.top - margin - gap;
    final openBelow = spaceBelow >= 190 || spaceBelow >= spaceAbove;
    final availableHeight = math.max<double>(
      110.0,
      openBelow ? spaceBelow : spaceAbove,
    );
    final menuWidth = math.min<double>(
      screenSize.width - margin * 2,
      math.max<double>(triggerRect.width, 168.0),
    );

    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );

    return CustomSingleChildLayout(
      delegate: _EditDropdownLayoutDelegate(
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
                        _EditDropdownOptionTile<T>(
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

class _EditDropdownOptionTile<T> extends StatelessWidget {
  const _EditDropdownOptionTile({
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
        hoverColor: AdminArcticPalette.frostWhite.withValues(alpha: 0.8),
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

class _EditDropdownLayoutDelegate extends SingleChildLayoutDelegate {
  _EditDropdownLayoutDelegate({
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
  bool shouldRelayout(covariant _EditDropdownLayoutDelegate oldDelegate) {
    return oldDelegate.triggerRect != triggerRect ||
        oldDelegate.menuWidth != menuWidth ||
        oldDelegate.maxHeight != maxHeight ||
        oldDelegate.openBelow != openBelow;
  }
}

/// Clearly identifiable read-only authentication email field with subtle light-blue fill.
class ReadOnlyEmailField extends StatelessWidget {
  const ReadOnlyEmailField({
    super.key,
    required this.controller,
    this.minHeight = 46.0,
    this.contentPadding = const EdgeInsets.symmetric(
      horizontal: 14,
      vertical: 10,
    ),
  });

  final TextEditingController controller;
  final double minHeight;
  final EdgeInsetsGeometry contentPadding;

  @override
  Widget build(BuildContext context) {
    return _EditArcticTextField(
      label: 'Login Email Address',
      hintText: '',
      controller: controller,
      prefixIcon: AppIcons.mailOutline,
      enabled: false,
      readOnly: true,
      fillColor: _editEmailSurface,
      borderRadius: 11.0,
      minHeight: minHeight,
      labelSpacing: 5.0,
      contentPadding: contentPadding,
      helperText: 'Registered authentication email (managed by auth)',
      suffixIcon: const Padding(
        padding: EdgeInsets.only(right: 8),
        child: Icon(
          AppIcons.lockOutline,
          size: 17,
          color: AdminArcticPalette.textMuted,
        ),
      ),
    );
  }
}

/// Personal & Identity Info section (Name, Roll Number, Read-Only Login Email).
class PersonalIdentityCard extends StatelessWidget {
  const PersonalIdentityCard({
    super.key,
    required this.nameController,
    required this.rollNoController,
    required this.emailController,
    required this.nameFocusNode,
    required this.rollFocusNode,
    this.collapsible = false,
    this.isExpanded = true,
    this.onToggleExpanded,
    this.isMobile = false,
  });

  final TextEditingController nameController;
  final TextEditingController rollNoController;
  final TextEditingController emailController;
  final FocusNode nameFocusNode;
  final FocusNode rollFocusNode;
  final bool collapsible;
  final bool isExpanded;
  final VoidCallback? onToggleExpanded;
  final bool isMobile;

  @override
  Widget build(BuildContext context) {
    final minHeight = isMobile ? 50.0 : 44.0;
    final contentPad = isMobile
        ? const EdgeInsets.symmetric(horizontal: 14, vertical: 13)
        : const EdgeInsets.symmetric(horizontal: 13, vertical: 10);

    final nameField = _EditArcticTextField(
      label: 'Student Full Name *',
      hintText: 'e.g. John Doe',
      controller: nameController,
      focusNode: nameFocusNode,
      prefixIcon: AppIcons.personOutline,
      textCapitalization: TextCapitalization.words,
      textInputAction: TextInputAction.next,
      fillColor: Colors.white,
      borderRadius: 11.0,
      minHeight: minHeight,
      labelSpacing: 5.0,
      contentPadding: contentPad,
      validator: (val) {
        if (val == null || val.trim().isEmpty) {
          return 'Please enter the student\'s name';
        }
        return null;
      },
      onFieldSubmitted: (_) => rollFocusNode.requestFocus(),
    );

    final rollField = _EditArcticTextField(
      label: 'Roll Number *',
      hintText: 'e.g. 1, 14, 25',
      controller: rollNoController,
      focusNode: rollFocusNode,
      prefixIcon: AppIcons.badgeOutline,
      keyboardType: TextInputType.text,
      textInputAction: TextInputAction.done,
      fillColor: Colors.white,
      borderRadius: 11.0,
      minHeight: minHeight,
      labelSpacing: 5.0,
      contentPadding: contentPad,
      helperText: 'Assigned sequential roll number for this student',
      validator: (val) {
        if (val == null || val.trim().isEmpty) {
          return 'Please enter a roll number';
        }
        return null;
      },
    );

    final emailField = ReadOnlyEmailField(
      controller: emailController,
      minHeight: minHeight,
      contentPadding: contentPad,
    );

    return ExpandableFormSection(
      icon: AppIcons.personOutline,
      title: 'Personal & Identity Info',
      collapsible: collapsible,
      isExpanded: isExpanded,
      onToggleExpanded: onToggleExpanded,
      isMobile: isMobile,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final twoColBottom = constraints.maxWidth >= 500;
          if (!twoColBottom) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                nameField,
                const SizedBox(height: 12),
                rollField,
                const SizedBox(height: 12),
                emailField,
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              nameField,
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 4, child: rollField),
                  const SizedBox(width: 14),
                  Expanded(flex: 6, child: emailField),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Compact two-column academic dropdown card with white inputs & calendar button.
class AcademicEnrollmentCard extends StatelessWidget {
  const AcademicEnrollmentCard({
    super.key,
    required this.institutions,
    required this.selectedInstitution,
    required this.standards,
    required this.selectedClass,
    required this.divisions,
    required this.selectedDivision,
    required this.selectedMedium,
    required this.selectedGroup,
    required this.academicYears,
    required this.selectedAcademicYear,
    required this.onInstitutionChanged,
    required this.onClassChanged,
    required this.onDivisionChanged,
    required this.onMediumChanged,
    required this.onGroupChanged,
    required this.onAcademicYearChanged,
    required this.onPickYearFromCalendar,
    this.collapsible = false,
    this.isExpanded = true,
    this.onToggleExpanded,
    this.isMobile = false,
  });

  final List<InstitutionConfig> institutions;
  final String selectedInstitution;
  final List<String> standards;
  final String selectedClass;
  final List<String> divisions;
  final String selectedDivision;
  final String selectedMedium;
  final String selectedGroup;
  final List<String> academicYears;
  final String selectedAcademicYear;
  final ValueChanged<String> onInstitutionChanged;
  final ValueChanged<String> onClassChanged;
  final ValueChanged<String> onDivisionChanged;
  final ValueChanged<String> onMediumChanged;
  final ValueChanged<String> onGroupChanged;
  final ValueChanged<String> onAcademicYearChanged;
  final VoidCallback onPickYearFromCalendar;
  final bool collapsible;
  final bool isExpanded;
  final VoidCallback? onToggleExpanded;
  final bool isMobile;

  DropdownMenuItem<String> _menuItem(String value, String label) {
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
    final minHeight = isMobile ? 50.0 : 44.0;
    final verticalPad = isMobile ? 12.0 : 9.5;
    final rowGap = isMobile ? 12.0 : 12.0;

    final instNames = <String>{
      ...institutions.map((i) => i.name),
      selectedInstitution,
    }.toList();

    final institutionField = _EditArcticDropdownField<String>(
      label: 'Institution / School *',
      prefixIcon: AppIcons.institutionOutline,
      value: selectedInstitution,
      borderRadius: 11.0,
      minHeight: minHeight,
      labelSpacing: 5.0,
      verticalPadding: verticalPad,
      items: instNames.map((n) => _menuItem(n, n)).toList(),
      onChanged: (val) {
        if (val != null) onInstitutionChanged(val);
      },
    );

    final standardField = _EditArcticDropdownField<String>(
      label: 'Standard / Class *',
      prefixIcon: AppIcons.classRoom,
      value: selectedClass,
      borderRadius: 11.0,
      minHeight: minHeight,
      labelSpacing: 5.0,
      verticalPadding: verticalPad,
      items: standards.map((std) => _menuItem(std, 'Std $std')).toList(),
      onChanged: (val) {
        if (val != null) onClassChanged(val);
      },
    );

    final divisionField = _EditArcticDropdownField<String>(
      label: 'Division / Section *',
      prefixIcon: AppIcons.groups,
      value: selectedDivision,
      borderRadius: 11.0,
      minHeight: minHeight,
      labelSpacing: 5.0,
      verticalPadding: verticalPad,
      items: divisions
          .map(
            (div) => _menuItem(
              div,
              div.toUpperCase() == 'ACC' ? 'Div ACC' : 'Div $div',
            ),
          )
          .toList(),
      onChanged: (val) {
        if (val != null) onDivisionChanged(val);
      },
    );

    final mediumField = _EditArcticDropdownField<String>(
      label: 'Medium of Instruction *',
      prefixIcon: AppIcons.language,
      value: selectedMedium,
      borderRadius: 11.0,
      minHeight: minHeight,
      labelSpacing: 5.0,
      verticalPadding: verticalPad,
      items: const ['English', 'Gujarati']
          .map((m) => _menuItem(m, '$m Medium'))
          .toList(),
      onChanged: (val) {
        if (val != null) onMediumChanged(val);
      },
    );

    final groupField = _EditArcticDropdownField<String>(
      label: 'Subject Stream / Elective Group *',
      prefixIcon: AppIcons.scienceOutline,
      value: selectedGroup,
      borderRadius: 11.0,
      minHeight: minHeight,
      labelSpacing: 5.0,
      verticalPadding: verticalPad,
      items: [
        _menuItem('Biology', 'Biology (Group B / Medical)'),
        _menuItem('Math', 'Math (Group A / Engineering)'),
      ],
      onChanged: (val) {
        if (val != null) onGroupChanged(val);
      },
    );

    final yearRow = Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: _EditArcticDropdownField<String>(
            label: 'Academic Session / Year *',
            prefixIcon: AppIcons.calendarToday,
            value: selectedAcademicYear,
            borderRadius: 11.0,
            minHeight: minHeight,
            labelSpacing: 5.0,
            verticalPadding: verticalPad,
            items: academicYears.map((yr) => _menuItem(yr, yr)).toList(),
            onChanged: (val) {
              if (val != null) onAcademicYearChanged(val);
            },
          ),
        ),
        const SizedBox(width: 8),
        Tooltip(
          message: 'Pick Academic Year from Calendar',
          child: Material(
            color: AdminArcticPalette.frostWhite,
            borderRadius: BorderRadius.circular(11),
            child: InkWell(
              onTap: onPickYearFromCalendar,
              borderRadius: BorderRadius.circular(11),
              child: Container(
                width: minHeight,
                height: minHeight,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: AdminArcticPalette.cardBorder),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  AppIcons.dateRange,
                  size: 19,
                  color: AdminArcticPalette.oceanBlue,
                ),
              ),
            ),
          ),
        ),
      ],
    );

    return ExpandableFormSection(
      icon: AppIcons.schoolOutline,
      title: 'Academic & Class Enrollment',
      collapsible: collapsible,
      isExpanded: isExpanded,
      onToggleExpanded: onToggleExpanded,
      isMobile: isMobile,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final twoCol = constraints.maxWidth >= 500;
          if (!twoCol) {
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
                SizedBox(height: rowGap),
                groupField,
                SizedBox(height: rowGap),
                yearRow,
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
                  Expanded(child: institutionField),
                  const SizedBox(width: 14),
                  Expanded(child: standardField),
                ],
              ),
              SizedBox(height: rowGap),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: divisionField),
                  const SizedBox(width: 14),
                  Expanded(child: mediumField),
                ],
              ),
              SizedBox(height: rowGap),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: groupField),
                  const SizedBox(width: 14),
                  Expanded(child: yearRow),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Active / Disabled account banner panel inside [AccountControlsCard].
class AccountStatusCard extends StatelessWidget {
  const AccountStatusCard({
    super.key,
    required this.isActive,
    required this.onChanged,
  });

  final bool isActive;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final bgColor = isActive
        ? _editActiveGreenBg
        : const Color(0xFFFEF2F2);
    final borderColor = (isActive
            ? AdminArcticPalette.success
            : AdminArcticPalette.error)
        .withValues(alpha: 0.35);
    final accent = isActive
        ? AdminArcticPalette.success
        : AdminArcticPalette.error;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(
            isActive ? AppIcons.checkCircle : AppIcons.block,
            color: accent,
            size: 21,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isActive
                      ? 'Student Account is Active'
                      : 'Student Account is Disabled',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: accent,
                  ),
                ),
                const SizedBox(height: 1.5),
                Text(
                  isActive
                      ? 'The student can log in, take tests, view performance, and send messages.'
                      : 'The student is blocked from logging in until re-enabled by an admin.',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AdminArcticPalette.textSecondary,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Switch(
            value: isActive,
            activeThumbColor: Colors.white,
            activeTrackColor: AdminArcticPalette.success,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

/// Separate horizontal Temporary Password panel inside [AccountControlsCard].
class TemporaryPasswordAction extends StatelessWidget {
  const TemporaryPasswordAction({super.key, required this.onResetPassword});

  final VoidCallback onResetPassword;

  @override
  Widget build(BuildContext context) {
    final resetButton = OutlinedButton.icon(
      onPressed: onResetPassword,
      icon: const Icon(AppIcons.lockOutline, size: 15),
      label: const Text('Reset Pass'),
      style: OutlinedButton.styleFrom(
        foregroundColor: AdminArcticPalette.deepArctic,
        backgroundColor: Colors.white,
        minimumSize: const Size(0, 38),
        side: const BorderSide(color: AdminArcticPalette.oceanBlue, width: 1.1),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
      ),
    );

    const details = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(top: 2),
          child: Icon(
            AppIcons.key,
            size: 18,
            color: AdminArcticPalette.arcticBlue,
          ),
        ),
        SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Temporary Password',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AdminArcticPalette.deepArctic,
                ),
              ),
              SizedBox(height: 1.5),
              Text(
                'Issue a new temporary password if student forgot credentials.',
                style: TextStyle(
                  fontSize: 12,
                  color: AdminArcticPalette.textSecondary,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ],
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AdminArcticPalette.innerPanelSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AdminArcticPalette.innerPanelBorder),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 360) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                details,
                const SizedBox(height: 10),
                resetButton,
              ],
            );
          }

          return Row(
            children: [
              const Expanded(child: details),
              const SizedBox(width: 12),
              resetButton,
            ],
          );
        },
      ),
    );
  }
}

/// Account Controls & Status card combining [AccountStatusCard] and [TemporaryPasswordAction].
class AccountControlsCard extends StatelessWidget {
  const AccountControlsCard({
    super.key,
    required this.isActive,
    required this.onStatusChanged,
    required this.onResetPassword,
    this.collapsible = false,
    this.isExpanded = true,
    this.onToggleExpanded,
    this.isMobile = false,
  });

  final bool isActive;
  final ValueChanged<bool> onStatusChanged;
  final VoidCallback onResetPassword;
  final bool collapsible;
  final bool isExpanded;
  final VoidCallback? onToggleExpanded;
  final bool isMobile;

  @override
  Widget build(BuildContext context) {
    return ExpandableFormSection(
      icon: AppIcons.shieldOutline,
      title: 'Account Controls & Status',
      collapsible: collapsible,
      isExpanded: isExpanded,
      onToggleExpanded: onToggleExpanded,
      isMobile: isMobile,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AccountStatusCard(isActive: isActive, onChanged: onStatusChanged),
          const SizedBox(height: 10),
          TemporaryPasswordAction(onResetPassword: onResetPassword),
        ],
      ),
    );
  }
}

Widget _buildCancelButton({
  required bool isSaving,
  required VoidCallback onCancel,
  required double height,
}) {
  return OutlinedButton(
    onPressed: isSaving ? null : onCancel,
    style: OutlinedButton.styleFrom(
      foregroundColor: AdminArcticPalette.deepArctic,
      backgroundColor: AdminArcticPalette.frostWhite.withValues(alpha: 0.6),
      minimumSize: Size(0, height),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      side: const BorderSide(color: AdminArcticPalette.arcticBlue, width: 1.1),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    child: const Text(
      'Cancel',
      style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
    ),
  );
}

Widget _buildSaveButton({
  required bool isSaving,
  required VoidCallback onSave,
  required double height,
}) {
  return DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(12),
      gradient: LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: isSaving
            ? [
                AdminArcticPalette.oceanBlue.withValues(alpha: 0.65),
                _editTealBlue.withValues(alpha: 0.65),
              ]
            : const [AdminArcticPalette.deepArctic, _editTealBlue],
      ),
      boxShadow: [
        BoxShadow(
          color: AdminArcticPalette.deepArctic.withValues(alpha: 0.12),
          blurRadius: 10,
          offset: const Offset(0, 3),
        ),
      ],
    ),
    child: Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: isSaving ? null : onSave,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          height: height,
          child: Center(
            child: isSaving
                ? const SpinKitThreeBounce(color: Colors.white, size: 20)
                : const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        AppIcons.checkCircleOutline,
                        color: Colors.white,
                        size: 18,
                      ),
                      SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'Save Student Data',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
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

/// Centered Desktop / Tablet inline action buttons placed directly below form cards.
class StudentEditDesktopActions extends StatelessWidget {
  const StudentEditDesktopActions({
    super.key,
    required this.isSaving,
    required this.onCancel,
    required this.onSave,
  });

  final bool isSaving;
  final VoidCallback onCancel;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500),
        child: Row(
          children: [
            Expanded(
              flex: 32,
              child: _buildCancelButton(
                isSaving: isSaving,
                onCancel: onCancel,
                height: 48,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              flex: 60,
              child: _buildSaveButton(
                isSaving: isSaving,
                onSave: onSave,
                height: 48,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Fixed bottom action bar used on Mobile (`width < 600`) inside Scaffold.bottomNavigationBar.
class StudentEditActionBar extends StatelessWidget {
  const StudentEditActionBar({
    super.key,
    required this.isSaving,
    required this.onCancel,
    required this.onSave,
  });

  final bool isSaving;
  final VoidCallback onCancel;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AdminArcticPalette.cardSurface,
        border: const Border(
          top: BorderSide(color: AdminArcticPalette.cardBorder),
        ),
        boxShadow: [
          BoxShadow(
            color: AdminArcticPalette.deepArctic.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              Expanded(
                flex: 32,
                child: _buildCancelButton(
                  isSaving: isSaving,
                  onCancel: onCancel,
                  height: 50,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 68,
                child: _buildSaveButton(
                  isSaving: isSaving,
                  onSave: onSave,
                  height: 50,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
