import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../routes/app_routes.dart';
import '../services/auth_service.dart';
import '../widgets/common_widgets.dart';
import '../theme/app_theme.dart';

class CounsellorScreen extends StatelessWidget {
  const CounsellorScreen({super.key, required this.onSwitchRole});

  final Future<void> Function() onSwitchRole;

  Future<void> _signOut(BuildContext context) async {
    await AuthService().signOut();
    await onSwitchRole();
    if (context.mounted) context.go(AppRoutes.counsellorLogin);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      body: ScreenContainer(
        child: ListView(
          children: [
            Row(
              children: [
                const Expanded(child: CalmCampusHeader(subtitle: 'Verified counsellor workspace')),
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
              ],
            ),
            const SizedBox(height: 20),
            SectionCard(
              color: Theme.of(context).brightness == Brightness.dark ? null : AppColors.blush.withValues(alpha: 0.35),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.verified_rounded, color: colors.primary),
                      const SizedBox(width: 8),
                      Text('Approved counsellor access', style: Theme.of(context).textTheme.titleLarge),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'This workspace is only available to counsellor accounts approved by an administrator.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            const ResourceTile(
              title: 'Student check-ins',
              description: 'Review recent mood trends and identify students who may need support.',
              meta: 'Coming next',
              icon: Icons.insights_rounded,
              tint: AppColors.lavenderLight,
            ),
            const SizedBox(height: 12),
            const ResourceTile(
              title: 'Follow-up notes',
              description: 'Keep supportive notes and next steps in one private place.',
              meta: 'Planned',
              icon: Icons.edit_note_rounded,
              tint: AppColors.mint,
            ),
            const SizedBox(height: 12),
            const ResourceTile(
              title: 'Resource sharing',
              description: 'Share calming exercises and campus resources with students.',
              meta: 'Planned',
              icon: Icons.library_books_outlined,
              tint: AppColors.peach,
            ),
          ],
        ),
      ),
    );
  }
}
