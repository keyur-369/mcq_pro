import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mcq_test_app/core/services/supabase_service.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/core/theme/app_text_styles.dart';
import 'package:mcq_test_app/core/utils/academic_year_utils.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_theme.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_arctic_background.dart';
import 'package:mcq_test_app/features/admin/widgets/edit_student_components.dart';
import 'package:mcq_test_app/models/app_user.dart';
import 'package:mcq_test_app/models/institution_config.dart';

typedef EditStudentUpdateCallback =
    Future<void> Function({
      required String studentId,
      required String name,
      required String studentClass,
      required String division,
      required String medium,
      required String studentGroup,
      required String rollNo,
      required String institution,
      required String academicYear,
      bool? isActive,
    });

class AdminEditStudentScreen extends StatefulWidget {
  final AppUser student;

  /// Optional test seams used in offline widget tests without touching live Supabase.
  @visibleForTesting
  final Future<List<InstitutionConfig>> Function()? loadInstitutionsOverride;
  @visibleForTesting
  final EditStudentUpdateCallback? updateStudentOverride;
  @visibleForTesting
  final Future<void> Function({
    required String userId,
    required String email,
    required String newPassword,
    required bool mustChangePassword,
  })?
  resetPasswordOverride;
  @visibleForTesting
  final Future<int?> Function(int initialStartYear)? pickYearOverride;

  const AdminEditStudentScreen({
    super.key,
    required this.student,
    this.loadInstitutionsOverride,
    this.updateStudentOverride,
    this.resetPasswordOverride,
    this.pickYearOverride,
  });

  @override
  State<AdminEditStudentScreen> createState() => _AdminEditStudentScreenState();
}

class _AdminEditStudentScreenState extends State<AdminEditStudentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _personalSectionKey = GlobalKey();
  final _academicSectionKey = GlobalKey();
  final _controlsSectionKey = GlobalKey();
  final _supabase = SupabaseService();

  late TextEditingController _nameController;
  late TextEditingController _emailController;
  late TextEditingController _rollNoController;

  final FocusNode _nameFocus = FocusNode();
  final FocusNode _rollFocus = FocusNode();

  late String _selectedClass;
  late String _selectedDivision;
  late String _selectedMedium;
  late String _selectedGroup;
  late String _selectedInstitution;
  late String _selectedAcademicYear;
  late bool _isActive;
  late List<String> _availableAcademicYears;
  List<InstitutionConfig> _institutions = InstitutionConfig.defaultInstitutions;

  bool _isSaving = false;

  // Mobile expandable section states preserved across keyboard & browser resize
  bool _academicExpandedMobile = false;
  bool _controlsExpandedMobile = false;

  static const double _mobileMaxWidth = 600.0;
  static const double _desktopMinWidth = 1024.0;
  static const double _maxContentWidth = 1440.0;

  InstitutionConfig get _currentInstitutionConfig => _institutions.firstWhere(
    (i) => i.name.toLowerCase() == _selectedInstitution.toLowerCase(),
    orElse: () => InstitutionConfig(
      name: _selectedInstitution,
      standards: [_selectedClass],
      divisions: [_selectedDivision],
    ),
  );

  @override
  void initState() {
    super.initState();
    _loadInstitutions();
    final student = widget.student;

    _nameController = TextEditingController(text: student.name ?? '');
    _emailController = TextEditingController(text: student.email);
    _rollNoController = TextEditingController(text: student.rollNo ?? '');

    _nameController.addListener(_onLiveSummaryChanged);
    _rollNoController.addListener(_onLiveSummaryChanged);
    _nameFocus.addListener(_onLiveSummaryChanged);
    _rollFocus.addListener(_onLiveSummaryChanged);

    _selectedClass = (student.studentClass ?? '').trim().isNotEmpty
        ? student.studentClass!.trim()
        : '11';

    final inst = (student.institution ?? '').trim();
    _selectedInstitution = inst.isNotEmpty ? inst : 'Sharda Mandir';

    final rawDiv = (student.division ?? 'A').trim().toUpperCase();
    _selectedDivision = rawDiv.isNotEmpty ? rawDiv : 'A';

    final rawMedium = (student.medium ?? 'English').trim();
    _selectedMedium = rawMedium.toLowerCase().contains('guj')
        ? 'Gujarati'
        : 'English';

    final rawGroup = (student.studentGroup ?? 'Biology').trim().toLowerCase();
    _selectedGroup = (rawGroup.contains('math') || rawGroup == 'a')
        ? 'Math'
        : 'Biology';

    _availableAcademicYears = AcademicYearUtils.getDynamicAcademicYears(
      extraYear: student.academicYear,
    );
    final currentYear = student.academicYear?.trim();
    if (currentYear != null && currentYear.isNotEmpty) {
      _selectedAcademicYear = currentYear;
      if (!_availableAcademicYears.contains(_selectedAcademicYear)) {
        _availableAcademicYears.add(_selectedAcademicYear);
        _availableAcademicYears.sort();
      }
    } else {
      _selectedAcademicYear = _availableAcademicYears.contains('2026-2027')
          ? '2026-2027'
          : AcademicYearUtils.getCurrentAcademicYear();
    }

    _isActive = student.isActive;
  }

  void _onLiveSummaryChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _nameController.removeListener(_onLiveSummaryChanged);
    _rollNoController.removeListener(_onLiveSummaryChanged);
    _nameFocus.removeListener(_onLiveSummaryChanged);
    _rollFocus.removeListener(_onLiveSummaryChanged);
    _nameController.dispose();
    _emailController.dispose();
    _rollNoController.dispose();
    _nameFocus.dispose();
    _rollFocus.dispose();
    super.dispose();
  }

  Future<void> _loadInstitutions() async {
    try {
      final list =
          await (widget.loadInstitutionsOverride?.call() ??
              _supabase.getInstitutions());
      if (!mounted || list.isEmpty) return;
      setState(() {
        _institutions = list;
      });
    } catch (e) {
      debugPrint('Notice: unable to load institutions: $e');
    }
  }

  void _onInstitutionChanged(String? newInst) {
    if (newInst == null) return;
    setState(() {
      _selectedInstitution = newInst;
      final cfg = _currentInstitutionConfig;
      if (cfg.standards.isNotEmpty && !cfg.standards.contains(_selectedClass)) {
        _selectedClass = cfg.standards.first;
      }
      if (cfg.divisions.isNotEmpty &&
          !cfg.divisions.contains(_selectedDivision)) {
        _selectedDivision = cfg.divisions.first;
      }
    });
  }

  Future<void> _pickAcademicYearFromCalendar() async {
    final now = DateTime.now();
    int initialYear = now.year;
    final match = RegExp(r'^(\d{4})').firstMatch(_selectedAcademicYear);
    if (match != null) {
      final parsed = int.tryParse(match.group(1)!);
      if (parsed != null && parsed >= 2020 && parsed <= 2045) {
        initialYear = parsed;
      }
    }

    int? pickedYear;
    if (widget.pickYearOverride != null) {
      pickedYear = await widget.pickYearOverride!(initialYear);
    } else {
      final pickedDate = await showDatePicker(
        context: context,
        initialDate: DateTime(initialYear, 6),
        firstDate: DateTime(2020),
        lastDate: DateTime(2045),
        initialDatePickerMode: DatePickerMode.year,
        helpText: 'Select Academic Session Start Year',
      );
      pickedYear = pickedDate?.year;
    }

    if (pickedYear != null && mounted) {
      final formattedYear = AcademicYearUtils.formatFromStartYear(pickedYear);
      setState(() {
        if (!_availableAcademicYears.contains(formattedYear)) {
          _availableAcademicYears.add(formattedYear);
          _availableAcademicYears.sort();
        }
        _selectedAcademicYear = formattedYear;
      });
    }
  }

  void _showResetPasswordDialog() {
    final passController = TextEditingController(text: '123456');
    showDialog<void>(
      context: context,
      builder: (ctx) => AdminArcticThemeScope(
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: Text(
            'Reset Password: ${widget.student.name ?? widget.student.email}',
          ),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Set a temporary password. The student will be prompted to change it upon their next login:',
                  style: AppTextStyles.supporting,
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: passController,
                        decoration: InputDecoration(
                          labelText: 'Temporary Password',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          prefixIcon: const Icon(AppIcons.lockOutline),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    IconButton(
                      icon: const Icon(
                        AppIcons.copy,
                        color: AdminArcticPalette.oceanBlue,
                      ),
                      tooltip: 'Copy',
                      onPressed: () {
                        Clipboard.setData(
                          ClipboardData(text: passController.text.trim()),
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Password copied to clipboard'),
                            duration: Duration(seconds: 2),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AdminArcticPalette.oceanBlue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () async {
                Navigator.pop(ctx);
                final newPass = passController.text.trim();
                try {
                  if (widget.resetPasswordOverride != null) {
                    await widget.resetPasswordOverride!(
                      userId: widget.student.id,
                      email: widget.student.email,
                      newPassword: newPass,
                      mustChangePassword: true,
                    );
                  } else {
                    await _supabase.adminSetUserPassword(
                      userId: widget.student.id,
                      email: widget.student.email,
                      newPassword: newPass,
                      mustChangePassword: true,
                    );
                  }
                  Clipboard.setData(
                    ClipboardData(
                      text:
                          'Email: ${widget.student.email}\nTemporary Password: $newPass',
                    ),
                  );

                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Password reset for ${widget.student.email}. Credentials copied!',
                        ),
                        backgroundColor: AdminArcticPalette.success,
                        duration: const Duration(seconds: 4),
                      ),
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Error resetting password: $e'),
                        backgroundColor: AdminArcticPalette.error,
                      ),
                    );
                  }
                }
              },
              child: const Text('Reset & Copy'),
            ),
          ],
        ),
      ),
    );
  }

  bool _subtreeHasValidationError(BuildContext? root) {
    if (root == null) return false;
    bool foundError = false;
    void visitor(Element element) {
      if (foundError) return;
      if (element is StatefulElement && element.state is FormFieldState) {
        final fieldState = element.state as FormFieldState;
        if (fieldState.hasError) {
          foundError = true;
          return;
        }
      }
      element.visitChildren(visitor);
    }

    root.visitChildElements(visitor);
    return foundError;
  }

  Future<void> _saveChanges() async {
    if (_isSaving) return;

    if (!(_formKey.currentState?.validate() ?? false)) {
      final academicError = _subtreeHasValidationError(
        _academicSectionKey.currentContext,
      );
      final controlsError = _subtreeHasValidationError(
        _controlsSectionKey.currentContext,
      );

      setState(() {
        if (academicError) _academicExpandedMobile = true;
        if (controlsError) _controlsExpandedMobile = true;
      });

      WidgetsBinding.instance.addPostFrameCallback((_) {
        final personalError = _subtreeHasValidationError(
          _personalSectionKey.currentContext,
        );
        final targetCtx = personalError
            ? _personalSectionKey.currentContext
            : academicError
            ? _academicSectionKey.currentContext
            : _controlsSectionKey.currentContext;
        if (targetCtx != null) {
          Scrollable.ensureVisible(
            targetCtx,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
          );
        }
      });
      return;
    }

    final name = _nameController.text.trim();
    final rollNo = _rollNoController.text.trim();

    setState(() => _isSaving = true);

    try {
      final saver = widget.updateStudentOverride ?? _supabase.updateStudent;
      await saver(
        studentId: widget.student.id,
        name: name,
        studentClass: _selectedClass,
        division: _selectedDivision,
        medium: _selectedMedium,
        studentGroup: _selectedGroup,
        rollNo: rollNo,
        institution: _selectedInstitution,
        academicYear: _selectedAcademicYear,
        isActive: _isActive,
      );

      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('Student data updated successfully!'),
              backgroundColor: AdminArcticPalette.success,
              duration: Duration(seconds: 3),
            ),
          );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text('Failed to update student: $e'),
              backgroundColor: AdminArcticPalette.error,
            ),
          );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cfg = _currentInstitutionConfig;
    final stdList = <String>{...cfg.standards, _selectedClass}.toList();
    final divList = <String>{...cfg.divisions, _selectedDivision}.toList();

    return AdminArcticThemeScope(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final isMobile = width < _mobileMaxWidth;
          final isDesktop = width >= _desktopMinWidth;

          final summaryCard = StudentProfileSummaryCard(
            student: widget.student,
            currentName: _nameController.text,
            currentRollNo: _rollNoController.text,
            currentClass: _selectedClass,
            currentDivision: _selectedDivision,
            currentMedium: _selectedMedium,
            currentGroup: _selectedGroup,
            currentInstitution: _selectedInstitution,
            currentAcademicYear: _selectedAcademicYear,
            isActive: _isActive,
            showAcademicSummary: isDesktop,
            isMobile: isMobile,
          );

          final personalCard = PersonalIdentityCard(
            key: _personalSectionKey,
            nameController: _nameController,
            rollNoController: _rollNoController,
            emailController: _emailController,
            nameFocusNode: _nameFocus,
            rollFocusNode: _rollFocus,
            collapsible: false,
            isExpanded: true,
            isMobile: isMobile,
          );

          final academicCard = AcademicEnrollmentCard(
            key: _academicSectionKey,
            institutions: _institutions,
            selectedInstitution: _selectedInstitution,
            standards: stdList,
            selectedClass: _selectedClass,
            divisions: divList,
            selectedDivision: _selectedDivision,
            selectedMedium: _selectedMedium,
            selectedGroup: _selectedGroup,
            academicYears: _availableAcademicYears,
            selectedAcademicYear: _selectedAcademicYear,
            onInstitutionChanged: _onInstitutionChanged,
            onClassChanged: (val) => setState(() => _selectedClass = val),
            onDivisionChanged: (val) => setState(() => _selectedDivision = val),
            onMediumChanged: (val) => setState(() => _selectedMedium = val),
            onGroupChanged: (val) => setState(() => _selectedGroup = val),
            onAcademicYearChanged: (val) =>
                setState(() => _selectedAcademicYear = val),
            onPickYearFromCalendar: _pickAcademicYearFromCalendar,
            collapsible: isMobile,
            isExpanded: !isMobile || _academicExpandedMobile,
            onToggleExpanded: () {
              setState(
                () => _academicExpandedMobile = !_academicExpandedMobile,
              );
            },
            isMobile: isMobile,
          );

          final controlsCard = AccountControlsCard(
            key: _controlsSectionKey,
            isActive: _isActive,
            onStatusChanged: (val) => setState(() => _isActive = val),
            onResetPassword: _showResetPasswordDialog,
            collapsible: isMobile,
            isExpanded: !isMobile || _controlsExpandedMobile,
            onToggleExpanded: () {
              setState(
                () => _controlsExpandedMobile = !_controlsExpandedMobile,
              );
            },
            isMobile: isMobile,
          );

          final hPad = isMobile ? 16.0 : (isDesktop ? 28.0 : 22.0);
          final vPad = isMobile ? 14.0 : 18.0;
          final sectionGap = isMobile ? 14.0 : 16.0;
          final colGap = width >= 1200 ? 22.0 : 18.0;

          final Widget formBody;
          if (isDesktop) {
            final innerW = math.min(_maxContentWidth, width - hPad * 2);
            final leftWidth = (innerW * 0.295).clamp(276.0, 410.0);

            formBody = Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: leftWidth, child: summaryCard),
                SizedBox(width: colGap),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      personalCard,
                      SizedBox(height: sectionGap),
                      academicCard,
                      SizedBox(height: sectionGap),
                      controlsCard,
                      SizedBox(height: sectionGap),
                      StudentEditDesktopActions(
                        isSaving: _isSaving,
                        onCancel: () => Navigator.maybePop(context),
                        onSave: _saveChanges,
                      ),
                    ],
                  ),
                ),
              ],
            );
          } else {
            formBody = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                summaryCard,
                SizedBox(height: sectionGap),
                personalCard,
                SizedBox(height: sectionGap),
                academicCard,
                SizedBox(height: sectionGap),
                controlsCard,
                if (!isMobile) ...[
                  const SizedBox(height: 20),
                  StudentEditDesktopActions(
                    isSaving: _isSaving,
                    onCancel: () => Navigator.maybePop(context),
                    onSave: _saveChanges,
                  ),
                ],
              ],
            );
          }

          return Scaffold(
            backgroundColor: AdminArcticPalette.pageBackgroundTop,
            appBar: AppBar(
              flexibleSpace: const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AdminArcticPalette.deepArctic,
                      AdminArcticPalette.oceanBlue,
                    ],
                  ),
                ),
              ),
              leading: IconButton(
                icon: const Icon(AppIcons.arrowBack),
                tooltip: 'Back',
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                onPressed: _isSaving ? null : () => Navigator.maybePop(context),
              ),
              title: const Text(
                'Edit Student Data',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              actions: [
                IconButton(
                  icon: const Icon(AppIcons.lockReset),
                  tooltip: 'Reset Password',
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  onPressed: _showResetPasswordDialog,
                ),
              ],
            ),
            body: AdminArcticBackground(
              constrainContent: false,
              child: SafeArea(
                top: false,
                bottom: !isMobile,
                child: Scrollbar(
                  child: SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: EdgeInsets.fromLTRB(
                      hPad,
                      vPad,
                      hPad,
                      isMobile ? 24 : 20,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: isDesktop ? _maxContentWidth : 740.0,
                        ),
                        child: Form(key: _formKey, child: formBody),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            bottomNavigationBar: isMobile
                ? StudentEditActionBar(
                    isSaving: _isSaving,
                    onCancel: () => Navigator.maybePop(context),
                    onSave: _saveChanges,
                  )
                : null,
          );
        },
      ),
    );
  }
}
