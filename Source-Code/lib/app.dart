import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import 'core/app_constants.dart';
import 'providers/app_state.dart';
import 'screens/calculator_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/guide_screen.dart';
import 'screens/history_screen.dart';
import 'theme/app_theme.dart';

class CalmCampusApp extends StatefulWidget {
  const CalmCampusApp({super.key});

  @override
  State<CalmCampusApp> createState() => _CalmCampusAppState();
}

class _CalmCampusAppState extends State<CalmCampusApp> {
  final AppState _appState = AppState();
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _appState.load();
    _router = GoRouter(
      initialLocation: '/',
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) => _AppShell(navigationShell: navigationShell),
          branches: [
            StatefulShellBranch(routes: [
              GoRoute(path: '/', builder: (context, state) => DashboardScreen(onCheckIn: () => context.go('/check-in'))),
            ]),
            StatefulShellBranch(routes: [
              GoRoute(path: '/check-in', builder: (context, state) => const CalculatorScreen()),
            ]),
            StatefulShellBranch(routes: [
              GoRoute(path: '/history', builder: (context, state) => const HistoryScreen()),
            ]),
            StatefulShellBranch(routes: [
              GoRoute(path: '/resources', builder: (context, state) => const GuideScreen()),
            ]),
          ],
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

class _AppShell extends StatelessWidget {
  const _AppShell({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _onTap(int index) {
    navigationShell.goBranch(index, initialLocation: index == navigationShell.currentIndex);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: _onTap,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.favorite_outline), selectedIcon: Icon(Icons.favorite), label: 'Check-in'),
          NavigationDestination(icon: Icon(Icons.history_outlined), selectedIcon: Icon(Icons.history), label: 'History'),
          NavigationDestination(icon: Icon(Icons.self_improvement_outlined), selectedIcon: Icon(Icons.self_improvement), label: 'Resources'),
        ],
      ),
    );
  }
}
