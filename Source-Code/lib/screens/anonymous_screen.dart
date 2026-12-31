import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../routes/app_routes.dart';
import '../widgets/common_widgets.dart';
import '../theme/app_theme.dart';

class AnonymousScreen extends StatelessWidget {
  const AnonymousScreen({super.key, required this.onSwitchRole});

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
                const Expanded(child: CalmCampusHeader(subtitle: 'Anonymous support space')),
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
              color: Theme.of(context).brightness == Brightness.dark ? null : AppColors.mint.withValues(alpha: 0.45),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('You are in anonymous mode', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 8),
                  Text(
                    'No account or name is required here. Explore calming tools at your own pace.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            const ResourceTile(
              title: 'Quick breathing',
              description: 'Inhale slowly for 4, hold for 4, exhale for 4. Repeat 4 times.',
              meta: '2 minutes',
              icon: Icons.air_rounded,
              tint: AppColors.lavenderLight,
            ),
            const SizedBox(height: 12),
            const ResourceTile(
              title: 'Grounding check',
              description: 'Name 5 things you can see and 4 things you can feel right now.',
              meta: 'Mindful reset',
              icon: Icons.spa_outlined,
              tint: AppColors.peach,
            ),
            const SizedBox(height: 12),
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Need to talk to someone?', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Text(
                    'If you feel unsafe or in crisis, contact local emergency services or your campus emergency line immediately.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
