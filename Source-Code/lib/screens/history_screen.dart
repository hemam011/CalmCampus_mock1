import 'package:material_ui/material_ui.dart';

import '../core/app_constants.dart';
import '../providers/app_state.dart';
import '../utils/date_format.dart';
import '../widgets/common_widgets.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final entries = state.entries;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      body: ScreenContainer(
        child: state.isLoading
            ? const Center(child: CircularProgressIndicator())
            : entries.isEmpty
                ? ListView(
                    children: const [
                      CalmCampusHeader(subtitle: 'Your reflections, in one place.'),
                      SizedBox(height: 40),
                      EmptyState(
                        icon: Icons.self_improvement_outlined,
                        title: 'No check-ins yet',
                        message: 'Your saved mood check-ins will appear here so you can notice patterns over time.',
                      ),
                    ],
                  )
                : ListView.separated(
                    itemCount: entries.length + 1,
                    separatorBuilder: (context, index) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return const Padding(
                          padding: EdgeInsets.only(bottom: 8),
                          child: CalmCampusHeader(subtitle: 'Your reflections, in one place.'),
                        );
                      }
                      final entry = entries[index - 1];
                      final emoji = AppConstants.moodOptions[entry.mood] ?? '🙂';
                      return SectionCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 46,
                                  height: 46,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(color: colors.primaryContainer, borderRadius: BorderRadius.circular(14)),
                                  child: Text(emoji, style: const TextStyle(fontSize: 22)),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(entry.mood, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                                      const SizedBox(height: 2),
                                      Text(formatDateTime(entry.createdAt), style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant)),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Delete entry',
                                  onPressed: () async {
                                    final messenger = ScaffoldMessenger.of(context);
                                    await AppStateScope.read(context).deleteEntry(entry.id);
                                    messenger.showSnackBar(
                                      const SnackBar(content: Text('Check-in deleted.')),
                                    );
                                  },
                                  icon: const Icon(Icons.delete_outline_rounded),
                                ),
                              ],
                            ),
                            if (entry.note.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              Text(entry.note, style: Theme.of(context).textTheme.bodyMedium),
                            ],
                            if (entry.activities.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  for (final activity in entry.activities)
                                    Chip(label: Text(activity), visualDensity: VisualDensity.compact),
                                ],
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}
