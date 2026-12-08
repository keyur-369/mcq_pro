import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mcq_test_app/core/navigation/app_router.dart';
import 'package:mcq_test_app/core/services/supabase_service.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/features/admin/screens/admin_dashboard.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_theme.dart';
import 'package:mcq_test_app/features/auth/screens/change_password_screen.dart';
import 'package:mcq_test_app/features/auth/screens/signup_screen.dart';
import 'package:mcq_test_app/features/auth/widgets/login_arctic_components.dart';
import 'package:mcq_test_app/features/student/screens/student_dashboard.dart';
import 'package:mcq_test_app/features/teacher/screens/teacher_dashboard.dart';
import 'package:mcq_test_app/models/app_user.dart';

typedef LoginAuthenticateCallback =
    Future<AppUser> Function(String email, String password);

typedef LoginDestinationBuilder =
    Widget Function(String normalizedRole, AppUser user);

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({
    super.key,
    this.authenticateOverride,
    this.destinationBuilderOverride,
  });

  /// Optional override used in offline widget tests to exercise authentication
  /// errors, loading states, and role-based redirects without live Supabase.
  @visibleForTesting
  final LoginAuthenticateCallback? authenticateOverride;

  /// Optional route destination override used alongside [authenticateOverride].
  @visibleForTesting
  final LoginDestinationBuilder? destinationBuilderOverride;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();

  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    _emailFocus.addListener(_onFocusChanged);
    _passwordFocus.addListener(_onFocusChanged);
  }

  void _onFocusChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _emailFocus.removeListener(_onFocusChanged);
    _passwordFocus.removeListener(_onFocusChanged);
    _emailController.dispose();
    _passwordController.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  // ───────────────────────── LOGIC (preserved) ─────────────────────────

  Future<AppUser> _authenticateWithSupabase(
    String email,
    String password,
  ) async {
    // 1. Authenticate with Supabase Auth (verifies both email and password)
    final response = await SupabaseService().login(email, password);
    final userId = response.user?.id;

    if (userId == null) {
      throw 'Authentication failed: User ID not returned by server.';
    }

    // 2. Retrieve user's trusted profile from public.users using authenticated Supabase user ID
    var profile = await SupabaseService().getUserProfile(userId);

    // Auto-heal / complete profile if student signed up with email confirmation enabled
    if (profile == null && response.user != null) {
      final authUser = response.user!;
      final metaRole = authUser.userMetadata?['role']
          ?.toString()
          .toLowerCase()
          .trim();
      if (metaRole == 'student') {
        try {
          await SupabaseService().completeStudentProfileIfMissing(authUser);
          profile = await SupabaseService().getUserProfile(userId);
        } catch (e) {
          debugPrint('Could not complete student profile: $e');
        }
      }
    }

    // 3. Security verification: Profile must exist in trusted database table
    if (profile == null) {
      await SupabaseService().logout();
      throw 'User profile not found in database. Please contact the administrator.';
    }

    // 4. Security verification: Account must be active
    if (!profile.isActive) {
      await SupabaseService().logout();
      throw 'This account has been deactivated. Please contact the administrator.';
    }

    final role = profile.role.toLowerCase().trim();
    if (role == 'student') {
      await SupabaseService().registerSingleDeviceSession(profile.id);
    }

    return profile;
  }

  Future<void> _login() async {
    // Prevent multiple submissions
    if (_isLoading) return;

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    setState(() => _isLoading = true);

    try {
      final authenticator =
          widget.authenticateOverride ?? _authenticateWithSupabase;
      final profile = await authenticator(email, password);

      if (!mounted) return;

      final role = profile.role.toLowerCase().trim();

      if (role != 'admin' && role != 'teacher' && role != 'student') {
        if (widget.authenticateOverride == null) {
          await SupabaseService().logout();
        }
        throw 'Unrecognized user role ("${profile.role}"). Access denied.';
      }

      if (widget.destinationBuilderOverride != null) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => widget.destinationBuilderOverride!(role, profile),
          ),
        );
        return;
      }

      final coordinator = AppNavigationScope.read(context);

      if (role == 'admin') {
        coordinator?.enterAdmin(profile);
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            settings: const RouteSettings(name: '/admin'),
            builder: (_) => const AdminDashboard(),
          ),
        );
      } else if (role == 'teacher') {
        // First-time teacher login requires password change before dashboard access
        if (profile.mustChangePassword) {
          coordinator?.enterChangePassword(profile);
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              settings: const RouteSettings(name: '/change-password'),
              builder: (_) => ChangePasswordScreen(user: profile),
            ),
          );
        } else {
          coordinator?.enterTeacher(profile);
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              settings: const RouteSettings(name: '/teacher'),
              builder: (_) => TeacherDashboard(user: profile),
            ),
          );
        }
      } else {
        if (profile.mustChangePassword) {
          coordinator?.enterChangePassword(profile);
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              settings: const RouteSettings(name: '/change-password'),
              builder: (_) => ChangePasswordScreen(user: profile),
            ),
          );
        } else {
          final initialLoc = coordinator?.enterStudent(profile);
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              settings: RouteSettings(
                name: initialLoc?.path ?? '/student/dashboard',
              ),
              builder: (_) => StudentDashboard(
                user: profile,
                initialLocation: initialLoc,
              ),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        String msg = e.toString().replaceAll('Exception:', '').trim();
        final lowerMsg = msg.toLowerCase();
        if (lowerMsg.contains('invalid_credentials') ||
            lowerMsg.contains('invalid login credentials') ||
            lowerMsg.contains('invalid-credentials') ||
            lowerMsg.contains('invalid_grant') ||
            lowerMsg.contains('invalid email or password')) {
          msg =
              'Invalid email or password. Please verify your credentials or check with the administrator.';
        } else if (msg.contains('Database error querying schema') ||
            msg.contains('unexpected_failure')) {
          msg =
              'Supabase database error querying schema. Please run the updated supabase/admin_teacher_auth_setup.sql in your Supabase SQL Editor.';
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
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _openSignup() {
    Navigator.push(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 280),
        pageBuilder: (context, _, _) => const SignupScreen(),
        transitionsBuilder: (context, anim, _, child) {
          final curved = CurvedAnimation(
            parent: anim,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(opacity: curved, child: child);
        },
      ),
    );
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
      return 'Please enter your password';
    }
    if (val.length < 6) {
      return 'Password must be at least 6 characters';
    }
    return null;
  }

  // ───────────────────────── BUILD ─────────────────────────

  Widget _buildCenteredBrandHeader({required double logoSize}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        McqProArcticLogo(size: logoSize),
        const SizedBox(height: 14),
        const Text(
          'MCQ Pro',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.w800,
            color: AdminArcticPalette.deepArctic,
            letterSpacing: -0.4,
            height: 1.15,
            fontFamilyFallback: AdminArcticPalette.fontFallback,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Online Learning Platform',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: AdminArcticPalette.textSecondary,
            fontFamilyFallback: AdminArcticPalette.fontFallback,
          ),
        ),
      ],
    );
  }

  Widget _buildCompactLayout({
    required double width,
    required Widget formCard,
  }) {
    final isMobile = width < AdminBreakpoints.mobileMax;
    final horizontalPad = isMobile ? (width < 360 ? 18.0 : 22.0) : 32.0;
    final verticalPad = isMobile ? 20.0 : 32.0;
    final logoSize = width < 360 ? 72.0 : 78.0;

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
                    constraints: BoxConstraints(
                      maxWidth: isMobile ? 460.0 : 496.0,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildCenteredBrandHeader(logoSize: logoSize),
                        SizedBox(height: isMobile ? 20 : 26),
                        formCard,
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
    required Widget formCard,
  }) {
    final isCompactSplit = width < 1180;
    final padH = isCompactSplit ? 24.0 : 44.0;
    const padV = 28.0;

    return ArcticSplitLoginBackground(
      child: Row(
        children: [
          Expanded(
            flex: 45,
            child: LoginBrandingPanel(compact: isCompactSplit),
          ),
          Expanded(
            flex: 55,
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
                          constraints: const BoxConstraints(maxWidth: 492),
                          child: formCard,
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
          final isMobile = width < AdminBreakpoints.mobileMax;
          final isSplitDesktop = width >= 1024.0;

          final formCard = LoginFormCard(
            formKey: _formKey,
            emailController: _emailController,
            passwordController: _passwordController,
            emailFocusNode: _emailFocus,
            passwordFocusNode: _passwordFocus,
            obscurePassword: _obscurePassword,
            isLoading: _isLoading,
            isMobile: isMobile,
            centerHeading: isSplitDesktop,
            onTogglePasswordVisibility: () {
              setState(() => _obscurePassword = !_obscurePassword);
            },
            onSubmit: _login,
            onCreateAccount: _openSignup,
            emailValidator: _validateEmail,
            passwordValidator: _validatePassword,
          );

          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle.dark,
            child: Scaffold(
              backgroundColor: ArcticLoginPalette.mobileBackgroundTop,
              body: isSplitDesktop
                  ? _buildSplitDesktopLayout(width: width, formCard: formCard)
                  : _buildCompactLayout(width: width, formCard: formCard),
            ),
          );
        },
      ),
    );
  }
}
