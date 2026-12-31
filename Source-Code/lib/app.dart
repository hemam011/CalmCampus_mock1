import 'package:material_ui/material_ui.dart';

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
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _appState.load();
  }

  @override
  void dispose() {
    _appState.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screens = <Widget>[
      DashboardScreen(onCheckIn: () => setState(() => _selectedIndex = 1)),
      const CalculatorScreen(),
      const HistoryScreen(),
      const GuideScreen(),
    ];

    return AppStateScope(
      notifier: _appState,
      child: MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.system,
        home: Scaffold(
          body: IndexedStack(index: _selectedIndex, children: screens),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (index) => setState(() => _selectedIndex = index),
            destinations: const [
              NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
              NavigationDestination(icon: Icon(Icons.favorite_outline), selectedIcon: Icon(Icons.favorite), label: 'Check-in'),
              NavigationDestination(icon: Icon(Icons.history_outlined), selectedIcon: Icon(Icons.history), label: 'History'),
              NavigationDestination(icon: Icon(Icons.self_improvement_outlined), selectedIcon: Icon(Icons.self_improvement), label: 'Resources'),
            ],
          ),
        ),
      ),
    );
  }
}
