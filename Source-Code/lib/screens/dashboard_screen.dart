import 'package:material_ui/material_ui.dart';

import '../providers/app_state.dart';
import '../utils/date_format.dart';
import '../widgets/common_widgets.dart';
import '../theme/app_theme.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.onCheckIn});

  final VoidCallback onCheckIn;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final state = AppStateScope.of(context);
    final latest = state.latestEntry;

    return Scaffold(
      body: ScreenContainer(
        child: ListView(
          children: [
            const CalmCampusHeader(),
            const SizedBox(height: 24),
            GradientHeroCard(
              eyebrow: 'DAILY CHECK-IN',
              title: 'Take a gentle moment for yourself',
              subtitle: latest == null
                  ? 'No check-ins yet. Your first reflection takes less than a minute.'
                  : 'Last check-in: ${latest.mood} • ${formatDateTime(latest.createdAt)}',
              buttonLabel: 'Start check-in',
              icon: Icons.favorite_rounded,
              onPressed: onCheckIn,
            ),
            const SizedBox(height: 24),
            Text('Quick support', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth > 700;
                final cards = [
                  const ResourceTile(
                    title: 'Breathe for calm',
                    description: 'A short breathing pause can help reset your mind between classes.',
                    meta: '2 minutes',
                    icon: Icons.air_rounded,
                    tint: AppColors.lavenderLight,
                  ),
                  const ResourceTile(
                    title: 'Ground yourself',
                    description: 'Use your senses to come back to the present moment with kindness.',
                    meta: 'Mindful reset',
                    icon: Icons.spa_outlined,
                    tint: AppColors.mint,
                  ),
                ];
                if (wide) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: cards[0]),
                      const SizedBox(width: 12),
                      Expanded(child: cards[1]),
                    ],
                  );
                }
                return Column(children: [cards[0], const SizedBox(height: 12), cards[1]]);
              },
            ),
            const SizedBox(height: 12),
            SectionCard(
              color: Theme.of(context).brightness == Brightness.dark ? null : AppColors.peach.withValues(alpha: 0.45),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.favorite_border_rounded, color: colors.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Campus reminder', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 6),
                        Text(
                          'CalmCampus supports reflection and self-care. If you feel unsafe or in crisis, contact local emergency services or your campus support line.',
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
