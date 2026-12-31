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
      appBar: AppBar(title: const Text('Mood history')),
      body: SafeArea(
        child: state.isLoading
            ? const Center(child: CircularProgressIndicator())
            : entries.isEmpty
                ? const EmptyState(
                    icon: Icons.history,
                    title: 'No check-ins yet',
                    message: 'Your saved mood check-ins will appear here so you can notice patterns over time.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(20),
                    itemCount: entries.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final entry = entries[index];
                      final emoji = AppConstants.moodOptions[entry.mood] ?? '🙂';
                      return SectionCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(emoji, style: const TextStyle(fontSize: 24)),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(entry.mood, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                                      Text(formatDateTime(entry.createdAt), style: TextStyle(color: colors.onSurfaceVariant)),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Delete entry',
                                  onPressed: () => AppStateScope.read(context).deleteEntry(entry.id),
                                  icon: const Icon(Icons.delete_outline),
                                ),
                              ],
                            ),
                            if (entry.note.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Text(entry.note),
                            ],
                            if (entry.activities.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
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
