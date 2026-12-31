import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import 'core/app_constants.dart';
import 'providers/app_state.dart';
import 'routes/app_routes.dart';
import 'screens/admin_screen.dart';
import 'screens/anonymous_screen.dart';
import 'screens/auth_screen.dart';
import 'screens/calculator_screen.dart';
import 'screens/counsellor_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/guide_screen.dart';
import 'screens/history_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/role_selection_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/student_shell_screen.dart';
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

  @override
  void initState() {
    super.initState();
    _appState.load();
    _router = GoRouter(
      initialLocation: AppRoutes.splash,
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
            onAuthenticated: (role) async {
              await _sessionService.setOnboardingSeen();
              await _sessionService.setSelectedRole(role);
            },
          ),
        ),
        GoRoute(
          path: AppRoutes.counsellorLogin,
          builder: (context, state) => AuthScreen(
            mode: AuthMode.counsellorLogin,
            onAuthenticated: (role) async {
              await _sessionService.setOnboardingSeen();
              await _sessionService.setSelectedRole(role);
            },
          ),
        ),
        GoRoute(
          path: AppRoutes.register,
          builder: (context, state) => AuthScreen(
            mode: AuthMode.register,
            onAuthenticated: (role) async {
              await _sessionService.setOnboardingSeen();
              await _sessionService.setSelectedRole(role);
            },
          ),
        ),
        GoRoute(
          path: AppRoutes.resetPassword,
          builder: (context, state) => AuthScreen(
            mode: AuthMode.resetPassword,
            onAuthenticated: (role) async {
              await _sessionService.setOnboardingSeen();
              await _sessionService.setSelectedRole(role);
            },
          ),
        ),
        GoRoute(
          path: AppRoutes.roleSelection,
          builder: (context, state) => RoleSelectionScreen(
            onSelectRole: (role, _) async {
              await _sessionService.setOnboardingSeen();
              await _sessionService.setSelectedRole(role);
            },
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
