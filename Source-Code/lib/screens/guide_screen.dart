import 'package:material_ui/material_ui.dart';

import '../widgets/common_widgets.dart';

class GuideScreen extends StatelessWidget {
  const GuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Wellness resources')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text('Support for busy campus days', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text(
              'Small, practical actions can make stressful moments feel more manageable.',
              style: TextStyle(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            const ResourceTile(
              title: 'Box breathing',
              description: 'Inhale 4 counts, hold 4, exhale 4, hold 4. Repeat a few rounds.',
              meta: '2-3 minutes',
              icon: Icons.air,
            ),
            const SizedBox(height: 10),
            const ResourceTile(
              title: 'Study reset',
              description: 'Step away from your screen, stretch, and drink water before your next task.',
              meta: '5 minutes',
              icon: Icons.local_cafe_outlined,
            ),
            const SizedBox(height: 10),
            const ResourceTile(
              title: 'Reach out',
              description: 'Talking with a trusted friend, mentor, or counselor can lighten the load.',
              meta: 'Connection matters',
              icon: Icons.people_outline,
            ),
            const SizedBox(height: 10),
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('When you need more help', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Text(
                    'CalmCampus is not an emergency service. If you or someone else is in immediate danger, contact local emergency services or your campus emergency line right away.',
                    style: TextStyle(color: colors.onSurfaceVariant),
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
