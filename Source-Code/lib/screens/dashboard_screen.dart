import 'package:material_ui/material_ui.dart';

import '../providers/app_state.dart';
import '../utils/date_format.dart';
import '../widgets/common_widgets.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.onCheckIn});

  final VoidCallback onCheckIn;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final state = AppStateScope.of(context);
    final latest = state.latestEntry;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
        children: [
          const CalmCampusHeader(),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [colors.primary, colors.tertiary]),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('HOW ARE YOU FEELING?', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                const Text('Take a moment to check in with yourself', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                Text(
                  latest == null
                      ? 'No check-ins yet. Your first one takes less than a minute.'
                      : 'Last check-in: ${latest.mood} • ${formatDateTime(latest.createdAt)}',
                  style: const TextStyle(color: Colors.white),
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: onCheckIn,
                  style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: colors.primary),
                  icon: const Icon(Icons.favorite),
                  label: const Text('Start check-in'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text('Quick support', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          const ResourceTile(
            title: 'Breathe for calm',
            description: 'A short breathing pause can help reset your mind between classes.',
            meta: '2 minutes',
            icon: Icons.air,
          ),
          const SizedBox(height: 10),
          const ResourceTile(
            title: 'Ground yourself',
            description: 'Notice 5 things you see, 4 you feel, 3 you hear, 2 you smell, 1 you taste.',
            meta: 'Mindful reset',
            icon: Icons.spa_outlined,
          ),
          const SizedBox(height: 10),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Campus reminder', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Text(
                  'CalmCampus supports reflection and self-care. If you feel unsafe or in crisis, contact local emergency services or your campus support line.',
                  style: TextStyle(color: colors.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
