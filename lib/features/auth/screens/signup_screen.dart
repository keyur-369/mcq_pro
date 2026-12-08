import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mcq_test_app/core/services/supabase_service.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_theme.dart';
import 'package:mcq_test_app/features/auth/widgets/login_arctic_components.dart';
import 'package:mcq_test_app/features/auth/widgets/registration_arctic_components.dart';
import 'package:mcq_test_app/models/institution_config.dart';

typedef SignupLoadInstitutionsCallback = Future<List<InstitutionConfig>> Function();

typedef SignupSubmitCallback = Future<List<String>> Function({
  required String email,
  required String password,
  required String name,
  required String studentClass,
  required String division,
  required String medium,
  String? studentGroup,
  String institution,
  String academicYear,
});

class SignupScreen extends StatefulWidget {
  const SignupScreen({
    super.key,
    this.loadInstitutionsOverride,
    this.submitSignupOverride,
  });

  /// Optional test seam for supplying institutions without live Supabase.
  @visibleForTesting
  final SignupLoadInstitutionsCallback? loadInstitutionsOverride;

  /// Optional test seam for verifying signup validation, payloads, and errors.
  @visibleForTesting
  final SignupSubmitCallback? submitSignupOverride;

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  final _nameFocus = FocusNode();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final _confirmPasswordFocus = FocusNode();

  List<InstitutionConfig> _institutions = InstitutionConfig.defaultInstitutions;
  String _selectedClass = '11';
  String _selectedDivision = 'A';
  String _selectedMedium = 'English';
  String _selectedGroup = 'Biology';
  String _selectedInstitution = 'Sharda Mandir';
  final String _selectedAcademicYear = '2026-2027';

  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void initState() {
    super.initState();
    _nameFocus.addListener(_onFocusChanged);
    _emailFocus.addListener(_onFocusChanged);
    _passwordFocus.addListener(_onFocusChanged);
    _confirmPasswordFocus.addListener(_onFocusChanged);
    _loadInstitutions();
  }

  void _onFocusChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _loadInstitutions() async {
    try {
      final list = await (widget.loadInstitutionsOverride?.call() ??
          SupabaseService().getInstitutions());
      if (!mounted || list.isEmpty) return;
      setState(() {
        _institutions = list;
        if (!_institutions.any((i) => i.name == _selectedInstitution)) {
          _onInstitutionChanged(_institutions.first.name);
        } else {
          _syncClassAndDivisionForInstitution();
        }
      });
    } catch (e) {
      debugPrint('Notice: unable to load institutions: $e');
    }
  }

  InstitutionConfig get _currentInstitutionConfig => _institutions.firstWhere(
    (i) => i.name == _selectedInstitution,
    orElse: () => InstitutionConfig.defaultInstitutions.first,
  );

  void _syncClassAndDivisionForInstitution() {
    final cfg = _currentInstitutionConfig;
    if (cfg.standards.isNotEmpty && !cfg.standards.contains(_selectedClass)) {
      _selectedClass = cfg.standards.first;
    }
    if (cfg.divisions.isNotEmpty && !cfg.divisions.contains(_selectedDivision)) {
      _selectedDivision = cfg.divisions.first;
    }
    if (cfg.mediums.isNotEmpty && !cfg.mediums.contains(_selectedMedium)) {
      _selectedMedium = cfg.mediums.first;
    }
  }

  @override
  void dispose() {
    _nameFocus.removeListener(_onFocusChanged);
    _emailFocus.removeListener(_onFocusChanged);
    _passwordFocus.removeListener(_onFocusChanged);
    _confirmPasswordFocus.removeListener(_onFocusChanged);
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _nameFocus.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _confirmPasswordFocus.dispose();
    super.dispose();
  }

  List<Map<String, String>> get _divisionOptions {
    final divs = _currentInstitutionConfig.divisions;
    return divs
        .map(
          (d) => {
            'val': d,
            'label': d.toUpperCase() == 'ACC' ? 'ACC' : 'Div $d',
          },
        )
        .toList();
  }

  void _onInstitutionChanged(String newInst) {
    setState(() {
      _selectedInstitution = newInst;
      _syncClassAndDivisionForInstitution();
    });
  }

  void _navigateBackToLogin() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    }
  }

  Future<List<String>> _submitWithSupabase({
    required String email,
    required String password,
    required String name,
    required String studentClass,
    required String division,
    required String medium,
    String? studentGroup,
    String institution = 'Sharda Mandir',
    String academicYear = '2026-2027',
  }) {
    return SupabaseService().submitStudentSignupRequest(
      email: email,
      password: password,
      name: name,
      studentClass: studentClass,
      division: division,
      medium: medium,
      studentGroup: studentGroup,
      institution: institution,
      academicYear: academicYear,
    );
  }

  Future<void> _signup() async {
    if (_isLoading) return;

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final name = _nameController.text.trim();
    final email = _emailController.text.trim().toLowerCase();
    final password = _passwordController.text;
    final confirmPassword = _confirmPasswordController.text;

    if (password != confirmPassword) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: const Text('Passwords do not match'),
            backgroundColor: AdminArcticPalette.error,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final effectiveDivision = _selectedInstitution.toLowerCase().contains('acc')
          ? 'ACC'
          : _selectedDivision;

      // Submit signup request to the assigned teacher(s) for approval.
      // The student account is NOT created until a teacher approves.
      final submitter = widget.submitSignupOverride ?? _submitWithSupabase;
      final assignedTeachers = await submitter(
        email: email,
        password: password,
        name: name,
        studentClass: _selectedClass,
        division: effectiveDivision,
        medium: _selectedMedium,
        studentGroup: _selectedGroup,
        institution: _selectedInstitution,
        academicYear: _selectedAcademicYear,
      );

      if (!mounted) return;

      final teacherNamesStr = assignedTeachers.isNotEmpty
          ? assignedTeachers.join(', ')
          : 'your assigned class teacher';

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          backgroundColor: AdminArcticPalette.cardSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: AdminArcticPalette.cardBorder),
          ),
          title: const Row(
            children: [
              Icon(
                AppIcons.pendingActions,
                color: AdminArcticPalette.oceanBlue,
                size: 26,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Request Sent for Approval',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AdminArcticPalette.deepArctic,
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hello $name!',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                  color: AdminArcticPalette.deepArctic,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Your account request has been sent to $teacherNamesStr. Once your teacher approves it, your student account will be created and you can log in.',
                style: const TextStyle(
                  fontSize: 13.5,
                  height: 1.45,
                  color: AdminArcticPalette.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AdminArcticPalette.frostWhite,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AdminArcticPalette.segmentedBorder),
                ),
                child: Text(
                  '$_selectedInstitution • Std $_selectedClass - Div $effectiveDivision ($_selectedMedium)',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AdminArcticPalette.oceanBlue,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                _navigateBackToLogin();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AdminArcticPalette.oceanBlue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text('Back to Login'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (mounted) {
        String msg = e.toString().replaceAll('Exception:', '').trim();
        if (msg.contains('User already registered') ||
            msg.contains('user_already_exists')) {
          msg =
              'An account with this email address already exists. Please sign in or use another email.';
        } else if (msg.contains('Password should be at least')) {
          msg = 'Password is too weak. Please use at least 6 characters.';
        }

        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(
                    AppIcons.errorOutline,
                    color: Colors.white,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text(msg)),
                ],
              ),
              backgroundColor: AdminArcticPalette.error,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              duration: const Duration(seconds: 4),
            ),
          );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String? _validateName(String? val) {
    if (val == null || val.trim().isEmpty) {
      return 'Please enter your full name';
    }
    return null;
  }

  String? _validateEmail(String? val) {
    if (val == null || val.trim().isEmpty) {
      return 'Please enter your email address';
    }
    if (!val.contains('@') || !val.contains('.')) {
      return 'Please enter a valid email address';
    }
    return null;
  }

  String? _validatePassword(String? val) {
    if (val == null || val.isEmpty) {
      return 'Please enter a password';
    }
    if (val.length < 6) {
      return 'Password must be at least 6 characters';
    }
    return null;
  }

  String? _validateConfirmPassword(String? val) {
    if (val == null || val.isEmpty) {
      return 'Please confirm your password';
    }
    if (val != _passwordController.text) {
      return 'Passwords do not match';
    }
    return null;
  }

  Widget _buildFormCard({
    required bool isMobile,
    required bool compact,
    required bool showHeader,
    required bool preferTwoColumns,
  }) {
    final cfg = _currentInstitutionConfig;
    final divOptions = _divisionOptions;
    if (divOptions.isNotEmpty &&
        !divOptions.any((d) => d['val'] == _selectedDivision)) {
      _selectedDivision = divOptions.first['val']!;
    }
    if (cfg.standards.isNotEmpty && !cfg.standards.contains(_selectedClass)) {
      _selectedClass = cfg.standards.first;
    }
    final mediums = cfg.mediums.isNotEmpty
        ? cfg.mediums
        : const <String>['English', 'Gujarati'];
    if (!mediums.contains(_selectedMedium)) {
      _selectedMedium = mediums.first;
    }

    return RegistrationFormCard(
      formKey: _formKey,
      nameController: _nameController,
      emailController: _emailController,
      passwordController: _passwordController,
      confirmPasswordController: _confirmPasswordController,
      nameFocusNode: _nameFocus,
      emailFocusNode: _emailFocus,
      passwordFocusNode: _passwordFocus,
      confirmPasswordFocusNode: _confirmPasswordFocus,
      obscurePassword: _obscurePassword,
      obscureConfirmPassword: _obscureConfirmPassword,
      onTogglePasswordVisibility: () {
        setState(() => _obscurePassword = !_obscurePassword);
      },
      onToggleConfirmPasswordVisibility: () {
        setState(() => _obscureConfirmPassword = !_obscureConfirmPassword);
      },
      nameValidator: _validateName,
      emailValidator: _validateEmail,
      passwordValidator: _validatePassword,
      confirmPasswordValidator: _validateConfirmPassword,
      institutions: _institutions,
      selectedInstitution: _selectedInstitution,
      standards: cfg.standards,
      selectedClass: _selectedClass,
      divisionOptions: divOptions,
      selectedDivision: _selectedDivision,
      mediums: mediums,
      selectedMedium: _selectedMedium,
      onInstitutionChanged: _onInstitutionChanged,
      onClassChanged: (val) => setState(() => _selectedClass = val),
      onDivisionChanged: (val) => setState(() => _selectedDivision = val),
      onMediumChanged: (val) => setState(() => _selectedMedium = val),
      selectedGroup: _selectedGroup,
      onSelectGroup: (group) => setState(() => _selectedGroup = group),
      isLoading: _isLoading,
      onSubmit: _signup,
      onSignIn: _navigateBackToLogin,
      isMobile: isMobile,
      compact: compact,
      showHeader: showHeader,
      preferTwoColumns: preferTwoColumns,
    );
  }

  Widget _buildCompactLayout({
    required double width,
    required bool isMobile,
  }) {
    final horizontalPad = isMobile ? 16.0 : 28.0;
    final verticalPad = isMobile ? 12.0 : 24.0;
    final maxCardWidth = isMobile ? 480.0 : 640.0;

    return ArcticLoginBackground(
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, inner) {
            return SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.symmetric(
                horizontal: horizontalPad,
                vertical: verticalPad,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: math.max(0.0, inner.maxHeight - verticalPad * 2),
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: maxCardWidth),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isMobile) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Student Registration',
                            style: TextStyle(
                              fontSize: width < 360 ? 22 : 25,
                              fontWeight: FontWeight.w800,
                              color: AdminArcticPalette.deepArctic,
                              letterSpacing: -0.4,
                              height: 1.15,
                              fontFamilyFallback:
                                  AdminArcticPalette.fontFallback,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Enroll with your class and get an automatic roll number',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w500,
                              color: AdminArcticPalette.textSecondary,
                              height: 1.35,
                              fontFamilyFallback:
                                  AdminArcticPalette.fontFallback,
                            ),
                          ),
                          const SizedBox(height: 16),
                        ] else ...[
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Semantics(
                              button: true,
                              label: 'Back to Sign In',
                              child: IconButton(
                                onPressed:
                                    _isLoading ? null : _navigateBackToLogin,
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(
                                  minWidth: 40,
                                  minHeight: 40,
                                ),
                                visualDensity: VisualDensity.compact,
                                icon: const Icon(
                                  AppIcons.backChevron,
                                  size: 22,
                                  color: AdminArcticPalette.deepArctic,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                        _buildFormCard(
                          isMobile: isMobile,
                          compact: false,
                          showHeader: !isMobile,
                          preferTwoColumns: false,
                        ),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildSplitDesktopLayout({
    required double width,
    required double height,
  }) {
    final compact = width < 1300 || height <= 820;
    final padH = width < 1180 ? 18.0 : (compact ? 24.0 : 34.0);
    final padV = compact ? 16.0 : 24.0;

    return ArcticSplitLoginBackground(
      splitRatio: 0.31,
      child: Row(
        children: [
          Expanded(
            flex: 31,
            child: RegistrationBrandingPanel(compact: compact),
          ),
          Expanded(
            flex: 69,
            child: SafeArea(
              left: false,
              child: LayoutBuilder(
                builder: (context, inner) {
                  return SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: EdgeInsets.symmetric(
                      horizontal: padH,
                      vertical: padV,
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: math.max(0.0, inner.maxHeight - padV * 2),
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1040),
                          child: _buildFormCard(
                            isMobile: false,
                            compact: compact,
                            showHeader: true,
                            preferTwoColumns: true,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AdminArcticThemeScope(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final height = constraints.maxHeight;
          final isMobile = width < AdminBreakpoints.mobileMax;
          final isTabletLandscape = width >= 960.0 && width > height;
          final isSplitDesktop =
              width >= AdminBreakpoints.desktopMin || isTabletLandscape;

          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle.dark,
            child: Scaffold(
              backgroundColor: ArcticLoginPalette.mobileBackgroundTop,
              body: isSplitDesktop
                  ? _buildSplitDesktopLayout(width: width, height: height)
                  : _buildCompactLayout(width: width, isMobile: isMobile),
            ),
          );
        },
      ),
    );
  }
}
