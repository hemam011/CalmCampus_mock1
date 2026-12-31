import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../routes/app_routes.dart';
import '../widgets/common_widgets.dart';

class CounsellorPendingScreen extends StatelessWidget {
  const CounsellorPendingScreen({super.key, required this.onBackToLogin});

  final Future<void> Function() onBackToLogin;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      body: ScreenContainer(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: SectionCard(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(color: colors.primaryContainer, shape: BoxShape.circle),
                    child: Icon(Icons.hourglass_top_rounded, color: colors.primary, size: 36),
                  ),
                  const SizedBox(height: 16),
                  Text('Approval pending', style: Theme.of(context).textTheme.headlineSmall, textAlign: TextAlign.center),
                  const SizedBox(height: 10),
                  Text(
                    'Your counsellor account has been created and is waiting for administrator approval. You can sign in once an admin approves your access.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: () async {
                      await onBackToLogin();
                      if (context.mounted) context.go(AppRoutes.counsellorLogin);
                    },
                    child: const Text('Back to counsellor login'),
                  ),
                  TextButton(
                    onPressed: () => context.go(AppRoutes.onboarding),
                    child: const Text('Go to onboarding'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
