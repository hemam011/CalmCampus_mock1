import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../routes/app_routes.dart';
import '../widgets/common_widgets.dart';
import '../theme/app_theme.dart';

class RoleSelectionScreen extends StatelessWidget {
  const RoleSelectionScreen({super.key, required this.onSelectRole});

  final Future<void> Function(String role, String route) onSelectRole;

  Future<void> _select(BuildContext context, String role, String route) async {
    await onSelectRole(role, route);
    if (!context.mounted) return;
    context.go(route);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      body: ScreenContainer(
        child: ListView(
          children: [
            const CalmCampusHeader(subtitle: 'Choose how you want to continue.'),
            const SizedBox(height: 24),
            _RoleCard(
              icon: Icons.school_rounded,
              tint: AppColors.lavenderLight,
              title: 'Student',
              description: 'Sign in or register to check in, track your mood, and access wellness resources.',
              onTap: () => _select(context, 'student', AppRoutes.studentLogin),
            ),
            const SizedBox(height: 12),
            _RoleCard(
              icon: Icons.visibility_off_rounded,
              tint: AppColors.mint,
              title: 'Continue anonymously',
              description: 'Explore calming tools without signing in or saving an identity.',
              onTap: () => _select(context, 'anonymous', AppRoutes.anonymous),
            ),
            const SizedBox(height: 12),
            _RoleCard(
              icon: Icons.support_agent_rounded,
              tint: AppColors.blush,
              title: 'Counsellor',
              description: 'Separate sign-in requiring administrator approval before workspace access.',
              onTap: () => _select(context, 'counsellor', AppRoutes.counsellorLogin),
            ),
            const SizedBox(height: 12),
            _RoleCard(
              icon: Icons.admin_panel_settings_rounded,
              tint: AppColors.peach,
              title: 'Admin',
              description: 'Administrator sign-in for reviewing counsellor approval requests.',
              onTap: () => _select(context, 'admin', AppRoutes.adminLogin),
            ),
            const SizedBox(height: 16),
            Text(
              'Role access is verified against your Firestore profile on every protected screen.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.icon,
    required this.tint,
    required this.title,
    required this.description,
    required this.onTap,
  });

  final IconData icon;
  final Color tint;
  final String title;
  final String description;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(16)),
                child: Icon(icon, color: colors.primary),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(description, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right_rounded, color: colors.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}
