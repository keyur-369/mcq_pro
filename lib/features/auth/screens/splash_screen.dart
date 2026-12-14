import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mcq_test_app/core/navigation/app_router.dart';
import 'package:mcq_test_app/core/services/supabase_service.dart';
import 'package:mcq_test_app/features/admin/screens/admin_dashboard.dart';
import 'package:mcq_test_app/features/admin/theme/admin_arctic_palette.dart';
import 'package:mcq_test_app/features/auth/screens/change_password_screen.dart';
import 'package:mcq_test_app/features/auth/screens/login_screen.dart';
import 'package:mcq_test_app/features/auth/widgets/login_arctic_components.dart';
import 'package:mcq_test_app/features/auth/widgets/splash_arctic_components.dart';
import 'package:mcq_test_app/features/student/screens/student_dashboard.dart';
import 'package:mcq_test_app/features/teacher/screens/teacher_dashboard.dart';

/// Destination resolved by initialization & authentication checks on startup.
class SplashResolution {
  const SplashResolution({
    required this.destination,
    this.snackBarMessage,
    this.isErrorMessage = false,
  });

  final Widget destination;
  final String? snackBarMessage;
  final bool isErrorMessage;
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    this.authResolverOverride,
    this.introDurationOverride,
    this.exitDurationOverride,
  });

  /// Optional auth/navigation resolver for deterministic widget testing.
  @visibleForTesting
  final Future<SplashResolution> Function()? authResolverOverride;

  /// Optional entrance duration override for tests. Defaults to 2200ms.
  @visibleForTesting
  final Duration? introDurationOverride;

  /// Optional Phase 6 exit duration override for tests. Defaults to 520ms.
  @visibleForTesting
  final Duration? exitDurationOverride;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  static const String _title = 'MCQ PRO';
  static const double _mobileMaxWidth = 600.0;
  static const double _desktopMinWidth = 1024.0;

  // Coordinated Phase 1-4 entrance controller (0-2200ms).
  late final AnimationController _introController;
  // Ambient background drift and indeterminate loader motion.
  late final AnimationController _ambientController;
  // Phase 6 cinematic logo zoom + circular reveal exit (520ms).
  late final AnimationController _exitController;

  late final Animation<double> _bgFade;
  late final Animation<double> _waveReveal;
  late final Animation<double> _logoFade;
  late final Animation<double> _logoScale;
  late final Animation<double> _typingProgress;
  late final Animation<double> _taglineFade;
  late final Animation<Offset> _taglineSlide;
  late final Animation<double> _loaderFade;
  late final Animation<double> _exitLogoZoom;
  late final Animation<double> _exitTextFade;
  late final Animation<double> _exitReveal;

  final GlobalKey _stackKey = GlobalKey();
  final GlobalKey _logoKey = GlobalKey();

  late final Future<SplashResolution> _authFuture;
  final Completer<void> _introDone = Completer<void>();
  bool _initializedSequence = false;
  bool _reduceMotion = false;
  bool _introCompleted = false;
  bool _hasNavigated = false;
  bool _authReady = false;
  Offset? _capturedLogoCenter;
  double _currentLogoSize = 108.0;

  @override
  void initState() {
    super.initState();

    _introController = AnimationController(
      vsync: this,
      duration: widget.introDurationOverride ??
          const Duration(milliseconds: 2200),
    );
    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 7),
    );
    _exitController = AnimationController(
      vsync: this,
      duration: widget.exitDurationOverride ?? const Duration(milliseconds: 520),
    );

    // Phase 1 (0-400ms -> 0.000..0.182)
    _bgFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.0, 0.182, curve: Curves.easeOut),
      ),
    );
    _waveReveal = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.0, 0.250, curve: Curves.easeOutCubic),
      ),
    );

    // Phase 2 (400-1000ms -> 0.182..0.455): 25% -> 108% -> 100%
    _logoFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.182, 0.300, curve: Curves.easeOut),
      ),
    );
    _logoScale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 0.25,
          end: 1.08,
        ).chain(CurveTween(curve: Curves.easeOutCubic)),
        weight: 68,
      ),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 1.08,
          end: 1.0,
        ).chain(CurveTween(curve: Curves.easeOutSine)),
        weight: 32,
      ),
    ]).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.182, 0.455),
      ),
    );

    // Phase 3 (1000-1800ms -> 0.455..0.818): sequential character reveal
    _typingProgress = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.455, 0.818, curve: Curves.linear),
      ),
    );

    // Phase 4 (1800-2200ms -> 0.818..1.000): tagline fade + upward glide
    _taglineFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.818, 1.0, curve: Curves.easeOut),
      ),
    );
    _taglineSlide = Tween<Offset>(
      begin: const Offset(0, 12),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.818, 1.0, curve: Curves.easeOutCubic),
      ),
    );

    // Phase 5: Loader bar & caption settle in quietly after logo lands.
    _loaderFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.36, 0.56, curve: Curves.easeOut),
      ),
    );

    // Phase 6: Cinematic logo zoom + branding fade + circular reveal.
    _exitLogoZoom = Tween<double>(begin: 1.0, end: 1.18).animate(
      CurvedAnimation(
        parent: _exitController,
        curve: const Interval(0.0, 0.72, curve: Curves.easeInOutCubic),
      ),
    );
    _exitTextFade = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _exitController,
        curve: const Interval(0.0, 0.45, curve: Curves.easeOut),
      ),
    );
    _exitReveal = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _exitController,
        curve: const Interval(0.10, 1.0, curve: Curves.easeInOutCubic),
      ),
    );

    // Begin auth/session resolution immediately alongside entrance animation.
    _authFuture = _resolveAuthSafely();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final platformReduceMotion = WidgetsBinding
        .instance
        .platformDispatcher
        .accessibilityFeatures
        .disableAnimations;
    final disableAnimations =
        MediaQuery.disableAnimationsOf(context) || platformReduceMotion;

    if (!_initializedSequence) {
      _initializedSequence = true;
      _reduceMotion = disableAnimations;
      _startCoordinator();
    } else if (disableAnimations && !_reduceMotion) {
      // Respect live reduced-motion toggle without ever restarting on resize.
      _reduceMotion = true;
      _ambientController.stop();
      _introController.value = 1.0;
      _introCompleted = true;
    }
  }

  void _startCoordinator() {
    if (_reduceMotion) {
      _introController.value = 1.0;
      _introCompleted = true;
      if (!_introDone.isCompleted) _introDone.complete();
      _awaitReadyAndTransition();
      return;
    }

    _ambientController.repeat();
    _introController.forward().whenCompleteOrCancel(() {
      _introCompleted = true;
      if (!_introDone.isCompleted) {
        _introDone.complete();
      }
    });
    _awaitReadyAndTransition();
  }

  Future<void> _awaitReadyAndTransition() async {
    final resolution = await _authFuture;
    if (!mounted || _hasNavigated) return;
    _authReady = true;

    if (!_reduceMotion && !_introCompleted) {
      await _introDone.future;
    }

    if (!mounted || _hasNavigated) return;
    await _runExitAndNavigate(resolution);
  }

  /// Allows tapping once authentication has already completed to finish entrance promptly.
  void _handleUserSkipIfAuthReady() {
    if (_hasNavigated || !_authReady || _introCompleted) return;
    if (!mounted) return;
    _introController.animateTo(
      1.0,
      duration: const Duration(milliseconds: 140),
      curve: Curves.easeOut,
    );
  }

  Future<void> _runExitAndNavigate(SplashResolution resolution) async {
    if (!mounted || _hasNavigated) return;
    _hasNavigated = true;

    if (resolution.snackBarMessage != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(resolution.snackBarMessage!),
            backgroundColor: resolution.isErrorMessage
                ? AdminArcticPalette.error
                : AdminArcticPalette.oceanBlue,
          ),
        );
    }

    if (!_reduceMotion) {
      _captureLogoCenter();
      _ambientController.stop();
      try {
        await _exitController.forward();
      } catch (_) {}
    } else {
      _exitController.value = 1.0;
    }

    if (!mounted) return;

    final coordinator = AppNavigationScope.read(context);
    var destination = resolution.destination;
    String routeName = '/';

    if (destination is StudentDashboard) {
      final initialLoc = coordinator?.enterStudent(destination.user);
      routeName = initialLoc?.path ?? '/student/dashboard';
    } else if (destination is LoginScreen) {
      coordinator?.enterLogin(preservePendingPath: true);
      routeName = '/login';
    } else if (destination is AdminDashboard) {
      coordinator?.enterAdmin();
      routeName = '/admin';
    } else if (destination is TeacherDashboard) {
      coordinator?.enterTeacher(destination.user);
      routeName = '/teacher';
    } else if (destination is ChangePasswordScreen) {
      coordinator?.enterChangePassword(destination.user);
      routeName = '/change-password';
    }

    await Navigator.pushReplacement<void, void>(
      context,
      PageRouteBuilder<void>(
        settings: RouteSettings(name: routeName),
        transitionDuration: _reduceMotion
            ? const Duration(milliseconds: 160)
            : const Duration(milliseconds: 380),
        reverseTransitionDuration: Duration.zero,
        pageBuilder: (_, _, _) => destination,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final fade = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          final scale = _reduceMotion
              ? const AlwaysStoppedAnimation<double>(1.0)
              : Tween<double>(begin: 0.985, end: 1.0).animate(fade);
          return ColoredBox(
            color: _reduceMotion
                ? SplashArcticPalette.background
                : SplashArcticPalette.darkNavy,
            child: FadeTransition(
              opacity: fade,
              child: ScaleTransition(scale: scale, child: child),
            ),
          );
        },
      ),
    );
  }

  void _captureLogoCenter() {
    final stackBox = _stackKey.currentContext?.findRenderObject() as RenderBox?;
    final logoBox = _logoKey.currentContext?.findRenderObject() as RenderBox?;
    if (stackBox != null &&
        stackBox.hasSize &&
        logoBox != null &&
        logoBox.hasSize) {
      final globalCenter = logoBox.localToGlobal(
        logoBox.size.center(Offset.zero),
      );
      _capturedLogoCenter = stackBox.globalToLocal(globalCenter);
    }
  }

  Future<SplashResolution> _resolveAuthSafely() async {
    if (widget.authResolverOverride != null) {
      try {
        return await widget.authResolverOverride!();
      } catch (e) {
        debugPrint('Splash auth check failed: $e');
        return const SplashResolution(destination: LoginScreen());
      }
    }

    try {
      final supabase = SupabaseService();
      var user = supabase.currentUser;
      if (user == null && supabase.supabase.auth.currentSession != null) {
        try {
          final refreshed = await supabase.supabase.auth.refreshSession();
          user = refreshed.user ?? supabase.currentUser;
        } catch (_) {}
      }

      if (user == null) {
        return const SplashResolution(destination: LoginScreen());
      }

      var profile = await supabase.getUserProfile(user.id);
      profile ??= supabase.getFallbackUserProfileFromAuth(user);

      if (!profile.isActive) {
        await supabase.logout();
        return const SplashResolution(
          destination: LoginScreen(),
          snackBarMessage:
              'Your account has been deactivated. Please contact administrator.',
          isErrorMessage: true,
        );
      }

      if (profile.isAdmin) {
        if (profile.mustChangePassword) {
          try {
            await supabase.supabase
                .from('users')
                .update({
                  'must_change_password': false,
                  'temporary_password': null,
                })
                .eq('id', user.id);
          } catch (_) {}
        }
        return const SplashResolution(destination: AdminDashboard());
      }

      if (profile.isTeacher) {
        if (profile.mustChangePassword) {
          return SplashResolution(
            destination: ChangePasswordScreen(user: profile),
          );
        }
        return SplashResolution(
          destination: TeacherDashboard(user: profile),
        );
      }

      if (profile.isStudent) {
        if (profile.mustChangePassword) {
          return SplashResolution(
            destination: ChangePasswordScreen(user: profile),
          );
        }
        return SplashResolution(
          destination: StudentDashboard(user: profile),
        );
      }

      await supabase.logout();
      return const SplashResolution(destination: LoginScreen());
    } catch (e) {
      debugPrint('Splash auth check failed: $e');
      return const SplashResolution(destination: LoginScreen());
    }
  }

  @override
  void dispose() {
    _introController.dispose();
    _ambientController.dispose();
    _exitController.dispose();
    super.dispose();
  }

  double _responsiveLogoSize(double width, double height) {
    final base = width < _mobileMaxWidth
        ? 108.0
        : width < _desktopMinWidth
        ? 132.0
        : 152.0;
    if (height < 480) {
      return math.min(base, math.max(76.0, height * 0.25));
    }
    return base;
  }

  double _responsiveTitleSize(double width) {
    if (width < _mobileMaxWidth) return 32.0;
    if (width < _desktopMinWidth) return 38.0;
    return 46.0;
  }

  double _responsiveTaglineSize(double width) {
    if (width < _mobileMaxWidth) return 13.5;
    if (width < _desktopMinWidth) return 15.5;
    return 17.0;
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: SplashArcticPalette.lightCyan,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: SplashArcticPalette.background,
        body: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: _handleUserSkipIfAuthReady,
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0.0, 0.55, 1.0],
                colors: [
                  SplashArcticPalette.background,
                  Color(0xFFF3FAFD),
                  SplashArcticPalette.lightCyan,
                ],
              ),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final height = constraints.maxHeight;
                final isMobile = width < _mobileMaxWidth;
                final isDesktop = width >= _desktopMinWidth;

                final logoSize = _responsiveLogoSize(width, height);
                _currentLogoSize = logoSize;
                final titleSize = _responsiveTitleSize(width);
                final taglineSize = _responsiveTaglineSize(width);
                final loaderWidth = isMobile ? 176.0 : (isDesktop ? 228.0 : 204.0);
                final fallbackCenter = Offset(width * 0.5, height * 0.43);

                final titleTextStyle =
                    textTheme.headlineMedium ?? const TextStyle();
                final taglineTextStyle =
                    textTheme.titleSmall ?? const TextStyle();
                final statusTextStyle =
                    textTheme.bodySmall ?? const TextStyle();

                return Stack(
                  key: _stackKey,
                  children: [
                    // Phase 1 + ambient waves and subtle radial highlight
                    Positioned.fill(
                      child: IgnorePointer(
                        child: RepaintBoundary(
                          child: AnimatedBuilder(
                            animation: Listenable.merge([
                              _introController,
                              _ambientController,
                            ]),
                            builder: (context, _) {
                              return Opacity(
                                opacity: _bgFade.value,
                                child: CustomPaint(
                                  painter: ArcticSplashBackgroundPainter(
                                    entranceProgress: _waveReveal.value,
                                    ambientProgress: _ambientController.value,
                                    logoCenter: fallbackCenter,
                                    logoSize: logoSize,
                                    reduceMotion: _reduceMotion,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),

                    // Centered Logo + MCQ PRO typing + Tagline
                    SafeArea(
                      child: Center(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                            isMobile ? 20 : 32,
                            height < 500 ? 10 : 16,
                            isMobile ? 20 : 32,
                            height < 500 ? 64 : (isMobile ? 84 : 96),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              // Phase 2 Logo Zoom + Phase 6 Exit Zoom
                              AnimatedBuilder(
                                animation: Listenable.merge([
                                  _introController,
                                  _exitController,
                                ]),
                                builder: (context, child) {
                                  final combinedScale =
                                      _logoScale.value * _exitLogoZoom.value;
                                  final fadeOut = _exitController.value > 0.65
                                      ? (1.0 -
                                              ((_exitController.value - 0.65) /
                                                  0.30))
                                          .clamp(0.0, 1.0)
                                      : 1.0;

                                  return Opacity(
                                    opacity: _logoFade.value * fadeOut,
                                    child: Transform.scale(
                                      scale: combinedScale,
                                      child: child,
                                    ),
                                  );
                                },
                                child: RepaintBoundary(
                                  child: Container(
                                    key: _logoKey,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(
                                        logoSize * 0.27,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: SplashArcticPalette.primaryBlue
                                              .withValues(alpha: 0.18),
                                          blurRadius: logoSize * 0.28,
                                          spreadRadius: 2,
                                          offset: Offset(0, logoSize * 0.10),
                                        ),
                                      ],
                                    ),
                                    child: McqProArcticLogo(size: logoSize),
                                  ),
                                ),
                              ),
                              SizedBox(
                                height: height < 500
                                    ? 12
                                    : (isMobile ? 20 : 26),
                              ),

                              // Phase 3 MCQ PRO Typing Animation + Exit Fade
                              AnimatedBuilder(
                                animation: Listenable.merge([
                                  _introController,
                                  _ambientController,
                                  _exitController,
                                ]),
                                builder: (context, _) {
                                  final introVal = _introController.value;
                                  final typingActive =
                                      !_reduceMotion &&
                                      introVal >= 0.455 &&
                                      introVal < 0.818 &&
                                      _exitController.value == 0.0;

                                  return Opacity(
                                    opacity: _exitTextFade.value,
                                    child: SplashTypingTitle(
                                      title: _title,
                                      typingProgress: _reduceMotion
                                          ? 1.0
                                          : _typingProgress.value,
                                      ambientProgress:
                                          _ambientController.value,
                                      fontSize: titleSize,
                                      showCursor: typingActive,
                                      baseStyle: titleTextStyle,
                                    ),
                                  );
                                },
                              ),
                              SizedBox(height: isMobile ? 8 : 10),

                              // Phase 4 Tagline Fade + Upward Glide + Exit Fade
                              AnimatedBuilder(
                                animation: Listenable.merge([
                                  _introController,
                                  _exitController,
                                ]),
                                builder: (context, child) {
                                  return Opacity(
                                    opacity: _taglineFade.value *
                                        _exitTextFade.value,
                                    child: Transform.translate(
                                      offset: _taglineSlide.value,
                                      child: child,
                                    ),
                                  );
                                },
                                child: Text(
                                  'Smart Tests. Strong Outcomes.',
                                  textAlign: TextAlign.center,
                                  style: taglineTextStyle.copyWith(
                                    fontSize: taglineSize,
                                    fontWeight: FontWeight.w600,
                                    color: SplashArcticPalette.secondaryText,
                                    letterSpacing: 0.35,
                                    fontFamilyFallback:
                                        AdminArcticPalette.fontFallback,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // Phase 5 Minimal Bottom Loader + Status
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: SafeArea(
                        top: false,
                        child: Padding(
                          padding: EdgeInsets.only(
                            bottom: isMobile ? 28 : 38,
                            left: 24,
                            right: 24,
                          ),
                          child: AnimatedBuilder(
                            animation: Listenable.merge([
                              _introController,
                              _ambientController,
                              _exitController,
                            ]),
                            builder: (context, _) {
                              final opacity =
                                  _loaderFade.value * _exitTextFade.value;
                              if (opacity <= 0) {
                                return const SizedBox.shrink();
                              }
                              return Opacity(
                                opacity: opacity,
                                child: Center(
                                  child: SplashLoadingIndicator(
                                    ambientProgress: _ambientController.value,
                                    width: loaderWidth,
                                    reduceMotion: _reduceMotion,
                                    textStyle: statusTextStyle,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),

                    // Phase 6 Circular Navy/Cyan Reveal Overlay
                    Positioned.fill(
                      child: IgnorePointer(
                        child: RepaintBoundary(
                          child: AnimatedBuilder(
                            animation: _exitController,
                            builder: (context, _) {
                              if (_exitReveal.value <= 0.0 || _reduceMotion) {
                                return const SizedBox.shrink();
                              }
                              return CustomPaint(
                                painter: CircularRevealTransitionPainter(
                                  progress: _exitReveal.value,
                                  center:
                                      _capturedLogoCenter ?? fallbackCenter,
                                  initialRadius: _currentLogoSize * 0.42,
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
