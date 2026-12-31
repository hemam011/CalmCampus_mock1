import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../routes/app_routes.dart';
import '../services/session_service.dart';
import '../widgets/common_widgets.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.sessionService});

  final SessionService sessionService;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    final seen = await widget.sessionService.hasSeenOnboarding();
    final role = await widget.sessionService.getSelectedRole();
    if (!mounted) return;
    if (!seen) {
      context.go(AppRoutes.onboarding);
      return;
    }
    context.go(_routeForRole(role));
  }

  String _routeForRole(String? role) {
    switch (role) {
      case 'student':
        return AppRoutes.studentHome;
      case 'anonymous':
        return AppRoutes.anonymous;
      case 'counsellor':
        return AppRoutes.counsellor;
      case 'admin':
        return AppRoutes.admin;
      default:
        return AppRoutes.roleSelection;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [colors.primaryContainer, Theme.of(context).scaffoldBackgroundColor, colors.secondaryContainer],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: SectionCard(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(color: colors.primaryContainer, shape: BoxShape.circle),
                    child: Icon(Icons.spa_rounded, size: 42, color: colors.primary),
                  ),
                  const SizedBox(height: 18),
                  Text('CalmCampus', style: Theme.of(context).textTheme.headlineMedium),
                  const SizedBox(height: 8),
                  Text(
                    'A gentle space for campus well-being.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
                  ),
                  const SizedBox(height: 20),
                  const LinearProgressIndicator(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
