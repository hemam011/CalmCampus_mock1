import 'package:material_ui/material_ui.dart';

import '../core/app_constants.dart';
import '../models/mood_entry.dart';
import '../providers/app_state.dart';
import '../widgets/common_widgets.dart';

class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({super.key});

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  String _selectedMood = 'Okay';
  final Set<String> _selectedActivities = {};
  final TextEditingController _noteController = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final entry = MoodEntry(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      mood: _selectedMood,
      note: _noteController.text.trim(),
      createdAt: DateTime.now(),
      activities: _selectedActivities.toList()..sort(),
    );
    await AppStateScope.read(context).addEntry(entry);
    if (!mounted) return;
    setState(() {
      _saving = false;
      _selectedMood = 'Okay';
      _selectedActivities.clear();
      _noteController.clear();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Check-in saved. Take it one step at a time.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      body: ScreenContainer(
        child: ListView(
          children: [
            const CalmCampusHeader(subtitle: 'A small check-in can make a big difference.'),
            const SizedBox(height: 24),
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('How are you feeling right now?', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 6),
                  Text('Choose the option that feels closest.', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant)),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (final entry in AppConstants.moodOptions.entries)
                        MoodChip(
                          label: entry.key,
                          emoji: entry.value,
                          selected: _selectedMood == entry.key,
                          onTap: () => setState(() => _selectedMood = entry.key),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('What supported you today?', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Text('Optional — select any that apply.', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant)),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final activity in AppConstants.supportActivities)
                        FilterChip(
                          label: Text(activity),
                          selected: _selectedActivities.contains(activity),
                          onSelected: (selected) {
                            setState(() {
                              if (selected) {
                                _selectedActivities.add(activity);
                              } else {
                                _selectedActivities.remove(activity);
                              }
                            });
                          },
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Add a note', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Text('Optional — write anything you want to remember.', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant)),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _noteController,
                    maxLines: 4,
                    maxLength: 2000,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(hintText: 'What is on your mind?'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.check_rounded),
                label: Text(_saving ? 'Saving...' : 'Save check-in'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
