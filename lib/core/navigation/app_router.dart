import 'package:flutter/material.dart';
import 'package:mcq_test_app/features/auth/screens/splash_screen.dart';
import 'package:mcq_test_app/features/student/navigation/student_web_navigation.dart';
import 'package:mcq_test_app/models/app_user.dart';

/// Top-level authentication/workspace stages tracked across browser history.
enum AppStage { splash, login, changePassword, admin, teacher, student }

/// Parsed route configuration used for URL sync and browser back/forward state.
@immutable
class AppRouteConfiguration {
  const AppRouteConfiguration({required this.uri, this.studentLocation});

  final Uri uri;
  final StudentWebLocation? studentLocation;

  String get normalizedPath => uri.path.isEmpty ? '/' : uri.path;
}

/// Parses incoming web URLs and serializes the active route for browser history.
class AppRouteInformationParser
    extends RouteInformationParser<AppRouteConfiguration> {
  const AppRouteInformationParser();

  @override
  Future<AppRouteConfiguration> parseRouteInformation(
    RouteInformation routeInformation,
  ) async {
    final uri = routeInformation.uri;
    final path = uri.path.trim().toLowerCase();
    StudentWebLocation? studentLoc;
    if (path.startsWith('/student')) {
      studentLoc = StudentWebLocation.fromUri(uri);
    }
    return AppRouteConfiguration(uri: uri, studentLocation: studentLoc);
  }

  @override
  RouteInformation restoreRouteInformation(
    AppRouteConfiguration configuration,
  ) {
    return RouteInformation(uri: configuration.uri);
  }
}

/// Inherited accessor exposing [AppNavigationCoordinator] without requiring
/// standalone widget tests to wrap screens inside `MyApp`.
class AppNavigationScope extends InheritedNotifier<AppNavigationCoordinator> {
  const AppNavigationScope({
    super.key,
    required AppNavigationCoordinator coordinator,
    required super.child,
  }) : super(notifier: coordinator);

  static AppNavigationCoordinator? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<AppNavigationScope>()
        ?.notifier;
  }

  /// Non-subscribing lookup safe inside button/tap callbacks.
  static AppNavigationCoordinator? read(BuildContext context) {
    final element = context
        .getElementForInheritedWidgetOfExactType<AppNavigationScope>();
    final widget = element?.widget;
    if (widget is AppNavigationScope) {
      return widget.notifier;
    }
    return null;
  }
}

/// Global coordinator synchronizing active stage, student URL path, browser
/// back/forward transitions, and post-auth deep-link restoration.
class AppNavigationCoordinator extends ChangeNotifier {
  AppStage _stage = AppStage.splash;
  AppUser? _user;
  StudentWebLocation _studentLocation = const StudentWebLocation.dashboard();
  String? _pendingStudentPath;

  StudentChatTarget? _lastChatTarget;
  StudentResultTarget? _lastResultTarget;

  AppStage get stage => _stage;
  AppUser? get user => _user;
  StudentWebLocation get studentLocation => _studentLocation;
  String? get pendingStudentPath => _pendingStudentPath;

  AppRouteConfiguration get currentConfiguration {
    switch (_stage) {
      case AppStage.splash:
        if (_pendingStudentPath != null && _pendingStudentPath!.isNotEmpty) {
          return AppRouteConfiguration(uri: Uri(path: _pendingStudentPath!));
        }
        return AppRouteConfiguration(uri: Uri(path: '/'));
      case AppStage.login:
        return AppRouteConfiguration(uri: Uri(path: '/login'));
      case AppStage.changePassword:
        return AppRouteConfiguration(uri: Uri(path: '/change-password'));
      case AppStage.admin:
        return AppRouteConfiguration(uri: Uri(path: '/admin'));
      case AppStage.teacher:
        return AppRouteConfiguration(uri: Uri(path: '/teacher'));
      case AppStage.student:
        return AppRouteConfiguration(
          uri: _studentLocation.uri,
          studentLocation: _studentLocation,
        );
    }
  }

  void enterLogin({bool preservePendingPath = false}) {
    _stage = AppStage.login;
    _user = null;
    if (!preservePendingPath) {
      _pendingStudentPath = null;
    }
    notifyListeners();
  }

  void enterChangePassword(AppUser user) {
    _stage = AppStage.changePassword;
    _user = user;
    notifyListeners();
  }

  void enterAdmin([AppUser? user]) {
    _stage = AppStage.admin;
    _user = user;
    _pendingStudentPath = null;
    notifyListeners();
  }

  void enterTeacher([AppUser? user]) {
    _stage = AppStage.teacher;
    _user = user;
    _pendingStudentPath = null;
    notifyListeners();
  }

  /// Resolves the initial student destination after Splash/Login verification.
  StudentWebLocation enterStudent(
    AppUser? user, {
    StudentWebLocation? initialLocation,
  }) {
    _stage = AppStage.student;
    _user = user;

    if (initialLocation != null) {
      _studentLocation = initialLocation;
    } else if (_pendingStudentPath != null &&
        _pendingStudentPath!.startsWith('/student')) {
      _studentLocation = StudentWebLocation.fromUri(
        Uri(path: _pendingStudentPath!),
      );
    } else {
      _studentLocation = const StudentWebLocation.dashboard();
    }
    _pendingStudentPath = null;
    notifyListeners();
    return _studentLocation;
  }

  void navigateStudent(StudentWebLocation location) {
    if (location.chatTarget != null) {
      _lastChatTarget = location.chatTarget;
    }
    if (location.resultTarget != null) {
      _lastResultTarget = location.resultTarget;
    }
    if (_stage == AppStage.student && _studentLocation == location) return;
    _stage = AppStage.student;
    _studentLocation = location;
    notifyListeners();
  }

  void navigateDestination(StudentWebDestination destination) {
    switch (destination) {
      case StudentWebDestination.dashboard:
        navigateStudent(const StudentWebLocation.dashboard());
        break;
      case StudentWebDestination.tests:
        navigateStudent(const StudentWebLocation.tests());
        break;
      case StudentWebDestination.materials:
        navigateStudent(const StudentWebLocation.materials());
        break;
      case StudentWebDestination.messages:
        navigateStudent(const StudentWebLocation.messages());
        break;
      case StudentWebDestination.performance:
        navigateStudent(const StudentWebLocation.performance());
        break;
      case StudentWebDestination.profile:
        navigateStudent(const StudentWebLocation.profile());
        break;
    }
  }

  void syncStageFromRouteName(String? routeName) {
    final name = (routeName ?? '').trim().toLowerCase();
    if (name == '/login') {
      if (_stage != AppStage.login) {
        _stage = AppStage.login;
        _user = null;
        notifyListeners();
      }
    } else if (name == '/admin') {
      if (_stage != AppStage.admin) {
        _stage = AppStage.admin;
        notifyListeners();
      }
    } else if (name == '/teacher') {
      if (_stage != AppStage.teacher) {
        _stage = AppStage.teacher;
        notifyListeners();
      }
    } else if (name == '/change-password') {
      if (_stage != AppStage.changePassword) {
        _stage = AppStage.changePassword;
        notifyListeners();
      }
    } else if (name.startsWith('/student')) {
      if (_stage != AppStage.student) {
        _stage = AppStage.student;
        notifyListeners();
      }
    }
  }

  void handleBrowserConfiguration(AppRouteConfiguration configuration) {
    final path = configuration.normalizedPath.trim().toLowerCase();
    if (_stage == AppStage.splash || _stage == AppStage.login) {
      if (path.startsWith('/student')) {
        _pendingStudentPath = path;
      }
      return;
    }

    if (_stage == AppStage.student && configuration.studentLocation != null) {
      final restored = StudentWebLocation.fromUri(
        configuration.uri,
        preservedChat: _lastChatTarget,
        preservedResult: _lastResultTarget,
      );
      if (_studentLocation != restored) {
        _studentLocation = restored;
        notifyListeners();
      }
    }
  }
}

class _AppRouteObserver extends NavigatorObserver {
  _AppRouteObserver(this.coordinator);

  final AppNavigationCoordinator coordinator;

  void _sync(Route<dynamic>? route) {
    if (route == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      coordinator.syncStageFromRouteName(route.settings.name);
    });
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _sync(route);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    _sync(newRoute);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _sync(previousRoute);
  }
}

/// Root Flutter `RouterDelegate` hosting a standard imperative `Navigator` so
/// existing `Navigator.push` / `pushReplacement` / `pushAndRemoveUntil` calls
/// across Auth, Admin, Teacher, Mobile, and TestTakingScreen work untouched,
/// while Student Web navigation stays inside one persistent `StudentWebShell`
/// synchronized with browser URLs and history.
class AppRouterDelegate extends RouterDelegate<AppRouteConfiguration>
    with ChangeNotifier, PopNavigatorRouterDelegateMixin<AppRouteConfiguration> {
  AppRouterDelegate({AppNavigationCoordinator? coordinator})
    : coordinator = coordinator ?? AppNavigationCoordinator(),
      _navigatorKey = GlobalKey<NavigatorState>() {
    _routeObserver = _AppRouteObserver(this.coordinator);
  }

  final AppNavigationCoordinator coordinator;
  final GlobalKey<NavigatorState> _navigatorKey;
  late final _AppRouteObserver _routeObserver;

  @override
  GlobalKey<NavigatorState> get navigatorKey => _navigatorKey;

  @override
  AppRouteConfiguration get currentConfiguration =>
      coordinator.currentConfiguration;

  void _onCoordinatorChanged() {
    notifyListeners();
  }

  @override
  void addListener(VoidCallback listener) {
    final hadListeners = hasListeners;
    super.addListener(listener);
    if (!hadListeners) {
      coordinator.addListener(_onCoordinatorChanged);
    }
  }

  @override
  void removeListener(VoidCallback listener) {
    super.removeListener(listener);
    if (!hasListeners) {
      coordinator.removeListener(_onCoordinatorChanged);
    }
  }

  @override
  Future<void> setNewRoutePath(AppRouteConfiguration configuration) async {
    coordinator.handleBrowserConfiguration(configuration);
  }

  @override
  Widget build(BuildContext context) {
    return AppNavigationScope(
      coordinator: coordinator,
      child: Navigator(
        key: _navigatorKey,
        observers: [_routeObserver],
        onGenerateInitialRoutes: (_, initialRoute) => [
          MaterialPageRoute<void>(
            settings: const RouteSettings(name: '/'),
            builder: (_) => const SplashScreen(),
          ),
        ],
        onGenerateRoute: (settings) => MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const SplashScreen(),
        ),
      ),
    );
  }
}
