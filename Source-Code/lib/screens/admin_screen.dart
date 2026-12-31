import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../routes/app_routes.dart';
import '../widgets/common_widgets.dart';
import '../theme/app_theme.dart';

class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key, required this.onSwitchRole});

  final Future<void> Function() onSwitchRole;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      body: ScreenContainer(
        child: ListView(
          children: [
            Row(
              children: [
                const Expanded(child: CalmCampusHeader(subtitle: 'Admin overview')),
                TextButton.icon(
                  onPressed: () async {
                    await onSwitchRole();
                    if (context.mounted) context.go(AppRoutes.roleSelection);
                  },
                  icon: const Icon(Icons.swap_horiz_rounded),
                  label: const Text('Switch role'),
                ),
              ],
            ),
            const SizedBox(height: 20),
            SectionCard(
              color: Theme.of(context).brightness == Brightness.dark ? null : AppColors.peach.withValues(alpha: 0.45),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Program snapshot', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 8),
                  Text(
                    'This dashboard is prepared for managing wellness resources, app configuration, and usage insights.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            const ResourceTile(
              title: 'Resource management',
              description: 'Manage campus wellness content and supportive guides.',
              meta: 'Planned',
              icon: Icons.menu_book_outlined,
              tint: AppColors.lavenderLight,
            ),
            const SizedBox(height: 12),
            const ResourceTile(
              title: 'User roles',
              description: 'Configure student, counsellor, and admin access.',
              meta: 'Planned',
              icon: Icons.manage_accounts_outlined,
              tint: AppColors.mint,
            ),
            const SizedBox(height: 12),
            const ResourceTile(
              title: 'Wellness insights',
              description: 'View anonymized trends to improve campus support.',
              meta: 'Planned',
              icon: Icons.bar_chart_rounded,
              tint: AppColors.blush,
            ),
          ],
        ),
      ),
    );
  }
}
