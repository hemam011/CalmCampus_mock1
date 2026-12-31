import 'package:material_ui/material_ui.dart';

import '../models/notification_preferences.dart';
import '../services/notification_service.dart';
import '../widgets/common_widgets.dart';

class NotificationPreferencesSheet extends StatefulWidget {
  const NotificationPreferencesSheet({super.key, this.notificationService});

  final NotificationService? notificationService;

  @override
  State<NotificationPreferencesSheet> createState() => _NotificationPreferencesSheetState();
}

class _NotificationPreferencesSheetState extends State<NotificationPreferencesSheet> {
  late final NotificationService _service;
  NotificationPreferences _prefs = const NotificationPreferences();
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _service = widget.notificationService ?? NotificationService.instance;
    _load();
  }

  Future<void> _load() async {
    final loaded = await _service.loadPreferences();
    if (!mounted) return;
    setState(() {
      _prefs = loaded;
      _loading = false;
    });
  }

  Future<void> _update(NotificationPreferences updated) async {
    setState(() => _prefs = updated);
    await _service.savePreferences(updated);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final preview = NotificationService.formatAppointmentMessage(
      event: 'reminder',
      preferences: _prefs,
      dateLabel: 'Fri, Jan 2',
      slotLabel: '10:00 AM',
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      child: _loading
          ? const SizedBox(height: 180, child: Center(child: CircularProgressIndicator()))
          : SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text('Notification preferences', style: Theme.of(context).textTheme.titleLarge),
                      ),
                      IconButton(
                        tooltip: 'Close preferences',
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  Text(
                    'Control which appointment alerts you receive and keep previews private.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Discreet previews'),
                    subtitle: const Text('Hide session topics and times on lock-screen alerts'),
                    value: _prefs.discreetMode,
                    onChanged: (v) => _update(_prefs.copyWith(discreetMode: v)),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Appointment confirmations'),
                    subtitle: const Text('Notify when a booking is confirmed'),
                    value: _prefs.confirmationsEnabled,
                    onChanged: (v) => _update(_prefs.copyWith(confirmationsEnabled: v)),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Appointment cancellations'),
                    subtitle: const Text('Notify when a session is cancelled'),
                    value: _prefs.cancellationsEnabled,
                    onChanged: (v) => _update(_prefs.copyWith(cancellationsEnabled: v)),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Upcoming reminders'),
                    subtitle: const Text('Send gentle reminders before scheduled sessions'),
                    value: _prefs.remindersEnabled,
                    onChanged: (v) => _update(_prefs.copyWith(remindersEnabled: v)),
                  ),
                  const SizedBox(height: 12),
                  SectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Preview alert',
                          style: Theme.of(context).textTheme.labelMedium?.copyWith(color: colors.primary),
                        ),
                        const SizedBox(height: 4),
                        Text(preview.title, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 2),
                        Text(preview.body, style: Theme.of(context).textTheme.bodyMedium),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
