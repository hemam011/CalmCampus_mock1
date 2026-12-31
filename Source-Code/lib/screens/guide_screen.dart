import 'package:material_ui/material_ui.dart';

import '../widgets/common_widgets.dart';
import '../theme/app_theme.dart';

class GuideScreen extends StatelessWidget {
  const GuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      body: ScreenContainer(
        child: ListView(
          children: [
            const CalmCampusHeader(subtitle: 'Small practices for busy campus days.'),
            const SizedBox(height: 24),
            Text('Wellness resources', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              'Try one small action when things feel heavy. You do not have to do everything at once.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            const ResourceTile(
              title: 'Box breathing',
              description: 'Inhale 4 counts, hold 4, exhale 4, hold 4. Repeat a few rounds.',
              meta: '2-3 minutes',
              icon: Icons.air_rounded,
              tint: AppColors.lavenderLight,
            ),
            const SizedBox(height: 12),
            const ResourceTile(
              title: 'Study reset',
              description: 'Step away from your screen, stretch, and drink water before your next task.',
              meta: '5 minutes',
              icon: Icons.local_cafe_outlined,
              tint: AppColors.peach,
            ),
            const SizedBox(height: 12),
            const ResourceTile(
              title: 'Reach out',
              description: 'Talking with a trusted friend, mentor, or counselor can lighten the load.',
              meta: 'Connection matters',
              icon: Icons.people_outline_rounded,
              tint: AppColors.mint,
            ),
            const SizedBox(height: 12),
            SectionCard(
              color: Theme.of(context).brightness == Brightness.dark ? null : const Color(0xFFF8F1F8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.volunteer_activism_outlined, color: colors.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('When you need more help', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 6),
                        Text(
                          'CalmCampus is not an emergency service. If you or someone else is in immediate danger, contact local emergency services or your campus emergency line right away.',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
                        ),
                      ],
                    ),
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
