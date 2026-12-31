import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../routes/app_routes.dart';
import '../services/auth_service.dart';
import 'profile_settings_screen.dart';

class StudentShellScreen extends StatelessWidget {
  const StudentShellScreen({
    super.key,
    required this.navigationShell,
    required this.onSwitchRole,
  });

  final StatefulNavigationShell navigationShell;
  final Future<void> Function() onSwitchRole;

  void _onTap(int index) {
    navigationShell.goBranch(index, initialLocation: index == navigationShell.currentIndex);
  }

  Future<void> _signOut(BuildContext context) async {
    final auth = AuthService();
    await auth.signOut();
    await onSwitchRole();
    if (context.mounted) context.go(AppRoutes.studentLogin);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Student space'),
        actions: [
          IconButton(
            tooltip: 'Profile & settings',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const ProfileSettingsScreen(roleLabel: 'Student'),
                ),
              );
            },
            icon: const Icon(Icons.settings_outlined),
          ),
          TextButton.icon(
            onPressed: () async {
              await onSwitchRole();
              if (context.mounted) context.go(AppRoutes.roleSelection);
            },
            icon: const Icon(Icons.swap_horiz_rounded),
            label: const Text('Switch role'),
          ),
          IconButton(
            tooltip: 'Sign out',
            onPressed: () => _signOut(context),
            icon: const Icon(Icons.logout_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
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
