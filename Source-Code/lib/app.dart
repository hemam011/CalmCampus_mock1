import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import 'core/app_constants.dart';
import 'providers/app_state.dart';
import 'routes/app_routes.dart';
import 'screens/admin_screen.dart';
import 'screens/anonymous_screen.dart';
import 'screens/auth_screen.dart';
import 'screens/calculator_screen.dart';
import 'screens/counsellor_pending_screen.dart';
import 'screens/counsellor_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/guide_screen.dart';
import 'screens/history_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/role_selection_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/student_shell_screen.dart';
import 'services/auth_service.dart';
import 'services/firestore_service.dart';
import 'services/session_service.dart';
import 'theme/app_theme.dart';

class CalmCampusApp extends StatefulWidget {
  const CalmCampusApp({super.key});

  @override
  State<CalmCampusApp> createState() => _CalmCampusAppState();
}

class _CalmCampusAppState extends State<CalmCampusApp> {
  final AppState _appState = AppState();
  final SessionService _sessionService = SessionService();
  late final GoRouter _router;

  Future<void> _authenticated(String role) async {
    await _sessionService.setOnboardingSeen();
    await _sessionService.setSelectedRole(role);
  }

  bool _isProtected(String location) {
    return location.startsWith(AppRoutes.student) ||
        location == AppRoutes.counsellor ||
        location == AppRoutes.admin;
  }

  String _loginFor(String location) {
    if (location == AppRoutes.counsellor) return AppRoutes.counsellorLogin;
    if (location == AppRoutes.admin) return AppRoutes.adminLogin;
    return AppRoutes.studentLogin;
  }

  /// Verifies the signed-in Firestore profile before granting access to a role
  /// workspace, so a stale local session cannot open an unapproved portal.
  Future<String?> _verifyRoleAccess(BuildContext context, GoRouterState state) async {
    final location = state.matchedLocation;
    if (!_isProtected(location)) return null;

    final auth = AuthService();
    final firestore = FirestoreService();
    if (!auth.isAvailable || !firestore.isAvailable) return null;

    final user = auth.currentUser;
    if (user == null || user.isAnonymous) {
      await _sessionService.clearRole();
      return _loginFor(location);
    }

    final profile = await firestore.fetchProfile(user.uid);
    if (profile == null) {
      await _sessionService.clearRole();
      return _loginFor(location);
    }

    if (location == AppRoutes.counsellor) {
      if (!profile.isCounsellor) {
        await _sessionService.clearRole();
        return _loginFor(location);
      }
      if (profile.isPending) return AppRoutes.counsellorPending;
      if (!profile.isActive) {
        await _sessionService.clearRole();
        return AppRoutes.counsellorPending;
      }
      return null;
    }

    if (location == AppRoutes.admin) {
      if (!profile.isAdmin || !profile.isActive) {
        await _sessionService.clearRole();
        return AppRoutes.adminLogin;
      }
      return null;
    }

    if (!profile.isStudent || !profile.isActive) {
      await _sessionService.clearRole();
      return _loginFor(location);
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _appState.load();
    _router = GoRouter(
      initialLocation: AppRoutes.splash,
      redirect: _verifyRoleAccess,
      routes: [
        GoRoute(
          path: AppRoutes.splash,
          builder: (context, state) => SplashScreen(sessionService: _sessionService),
        ),
        GoRoute(
          path: AppRoutes.onboarding,
          builder: (context, state) => OnboardingScreen(
            onComplete: _sessionService.setOnboardingSeen,
            onAnonymous: () async {
              await _sessionService.setOnboardingSeen();
              await _sessionService.setSelectedRole('anonymous');
            },
          ),
        ),
        GoRoute(
          path: AppRoutes.studentLogin,
          builder: (context, state) => AuthScreen(
            mode: AuthMode.studentLogin,
            onAuthenticated: _authenticated,
          ),
        ),
        GoRoute(
          path: AppRoutes.studentRegister,
          builder: (context, state) => AuthScreen(
            mode: AuthMode.studentRegister,
            onAuthenticated: _authenticated,
          ),
        ),
        GoRoute(
          path: AppRoutes.counsellorLogin,
          builder: (context, state) => AuthScreen(
            mode: AuthMode.counsellorLogin,
            onAuthenticated: _authenticated,
          ),
        ),
        GoRoute(
          path: AppRoutes.counsellorRegister,
          builder: (context, state) => AuthScreen(
            mode: AuthMode.counsellorRegister,
            onAuthenticated: _authenticated,
          ),
        ),
        GoRoute(
          path: AppRoutes.adminLogin,
          builder: (context, state) => AuthScreen(
            mode: AuthMode.adminLogin,
            onAuthenticated: _authenticated,
          ),
        ),
        GoRoute(
          path: AppRoutes.register,
          redirect: (context, state) => AppRoutes.studentRegister,
        ),
        GoRoute(
          path: AppRoutes.resetPassword,
          builder: (context, state) => AuthScreen(
            mode: AuthMode.resetPassword,
            onAuthenticated: _authenticated,
          ),
        ),
        GoRoute(
          path: AppRoutes.counsellorPending,
          builder: (context, state) => CounsellorPendingScreen(
            onBackToLogin: _sessionService.clearRole,
          ),
        ),
        GoRoute(
          path: AppRoutes.roleSelection,
          builder: (context, state) => RoleSelectionScreen(
            onSelectRole: (role, _) => _authenticated(role),
          ),
        ),
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) => StudentShellScreen(
            navigationShell: navigationShell,
            onSwitchRole: _sessionService.clearRole,
          ),
          branches: [
            StatefulShellBranch(routes: [
              GoRoute(
                path: AppRoutes.studentHome,
                builder: (context, state) => DashboardScreen(onCheckIn: () => context.go(AppRoutes.studentCheckIn)),
              ),
            ]),
            StatefulShellBranch(routes: [
              GoRoute(path: AppRoutes.studentCheckIn, builder: (context, state) => const CalculatorScreen()),
            ]),
            StatefulShellBranch(routes: [
              GoRoute(path: AppRoutes.studentHistory, builder: (context, state) => const HistoryScreen()),
            ]),
            StatefulShellBranch(routes: [
              GoRoute(path: AppRoutes.studentResources, builder: (context, state) => const GuideScreen()),
            ]),
          ],
        ),
        GoRoute(
          path: AppRoutes.anonymous,
          builder: (context, state) => AnonymousScreen(onSwitchRole: _sessionService.clearRole),
        ),
        GoRoute(
          path: AppRoutes.counsellor,
          builder: (context, state) => CounsellorScreen(onSwitchRole: _sessionService.clearRole),
        ),
        GoRoute(
          path: AppRoutes.admin,
          builder: (context, state) => AdminScreen(onSwitchRole: _sessionService.clearRole),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _appState.dispose();
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppStateScope(
      notifier: _appState,
      child: MaterialApp.router(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.system,
        routerConfig: _router,
      ),
    );
  }
}
