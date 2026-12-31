import 'package:material_ui/material_ui.dart';

import '../models/appointment.dart';
import '../models/counsellor_profile.dart';
import '../services/student_dashboard_service.dart';

class CounsellingBookingResult {
  const CounsellingBookingResult({
    required this.counsellor,
    required this.topic,
    required this.dateLabel,
    required this.slotLabel,
    required this.mode,
    required this.notes,
  });

  final CounsellorProfile counsellor;
  final String topic;
  final String dateLabel;
  final String slotLabel;
  final String mode;
  final String notes;
}

class CounsellingBookingDialog extends StatefulWidget {
  const CounsellingBookingDialog({
    super.key,
    required this.counsellors,
    required this.existingAppointments,
    required this.dashboardService,
    this.initialCounsellor,
  });

  final List<CounsellorProfile> counsellors;
  final List<CampusAppointment> existingAppointments;
  final StudentDashboardService dashboardService;
  final CounsellorProfile? initialCounsellor;

  @override
  State<CounsellingBookingDialog> createState() => _CounsellingBookingDialogState();
}

class _CounsellingBookingDialogState extends State<CounsellingBookingDialog> {
  final _notesController = TextEditingController();
  late CounsellorProfile _counsellor;
  late String _topic;
  late DateTime _selectedDate;
  late String _mode;
  String? _slot;

  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  void initState() {
    super.initState();
    _counsellor = widget.initialCounsellor ?? widget.counsellors.first;
    _topic = _counsellor.expertise.first;
    _selectedDate = DateTime.now().add(const Duration(days: 1));
    _mode = _counsellor.bookingModes.first;
    _syncSlot();
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime date) {
    final dayName = _weekdays[date.weekday - 1];
    final monthName = _months[date.month - 1];
    return '$dayName, $monthName ${date.day}';
  }

  List<DateTime> get _quickDates {
    final base = DateTime.now();
    return List<DateTime>.generate(4, (i) => base.add(Duration(days: i + 1)));
  }

  List<String> get _availableSlots => widget.dashboardService.availableSlotsFor(
        counsellor: _counsellor,
        dateLabel: _formatDate(_selectedDate),
        existingAppointments: widget.existingAppointments,
      );

  void _syncSlot() {
    final slots = _availableSlots;
    _slot = slots.isEmpty ? null : slots.first;
  }

  Future<void> _pickCustomDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: now,
      lastDate: now.add(const Duration(days: 60)),
    );
    if (picked == null) return;
    setState(() {
      _selectedDate = picked;
      _syncSlot();
    });
  }

  @override
  Widget build(BuildContext context) {
    final dateLabel = _formatDate(_selectedDate);
    final slots = _availableSlots;

    return AlertDialog(
      title: Text(
        widget.initialCounsellor != null
            ? 'Book with ${_counsellor.name}'
            : 'Book counselling session',
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.counsellors.length > 1) ...[
              Text('Counsellor', style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final c in widget.counsellors)
                    ChoiceChip(
                      label: Text(c.name),
                      selected: _counsellor.uid == c.uid,
                      onSelected: (_) => setState(() {
                        _counsellor = c;
                        _topic = c.expertise.first;
                        if (!c.bookingModes.contains(_mode)) {
                          _mode = c.bookingModes.first;
                        }
                        _syncSlot();
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 12),
            ],
            Text('Focus area', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final item in _counsellor.expertise)
                  ChoiceChip(
                    label: Text(item),
                    selected: _topic == item,
                    onSelected: (_) => setState(() => _topic = item),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: Text('Date', style: Theme.of(context).textTheme.labelLarge)),
                TextButton.icon(
                  onPressed: _pickCustomDate,
                  icon: const Icon(Icons.calendar_month_outlined, size: 16),
                  label: const Text('Pick date'),
                ),
              ],
            ),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final d in _quickDates)
                  ChoiceChip(
                    label: Text(_formatDate(d)),
                    selected: _formatDate(d) == dateLabel,
                    onSelected: (_) => setState(() {
                      _selectedDate = d;
                      _syncSlot();
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text('Available slots', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 6),
            if (slots.isEmpty)
              const Text('No open slots for this date. Please choose another date or counsellor.')
            else
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final slot in slots)
                    ChoiceChip(
                      label: Text(slot),
                      selected: _slot == slot,
                      onSelected: (_) => setState(() => _slot = slot),
                    ),
                ],
              ),
            const SizedBox(height: 12),
            Text('Session format', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: [
                for (final mode in _counsellor.bookingModes)
                  ChoiceChip(
                    label: Text(mode),
                    selected: _mode == mode,
                    onSelected: (_) => setState(() => _mode = mode),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _notesController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Optional note',
                hintText: 'Anything you want your counsellor to know',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _slot == null
              ? null
              : () => Navigator.of(context).pop(
                    CounsellingBookingResult(
                      counsellor: _counsellor,
                      topic: _topic,
                      dateLabel: dateLabel,
                      slotLabel: _slot!,
                      mode: _mode,
                      notes: _notesController.text,
                    ),
                  ),
          child: const Text('Confirm booking'),
        ),
      ],
    );
  }
}
