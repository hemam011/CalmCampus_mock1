import 'package:material_ui/material_ui.dart';

import '../models/counsellor_profile.dart';
import '../services/counsellor_directory_service.dart';
import '../services/student_dashboard_service.dart';
import '../widgets/common_widgets.dart';
import '../widgets/counselling_booking_dialog.dart';

class CounsellorDirectoryScreen extends StatefulWidget {
  const CounsellorDirectoryScreen({
    super.key,
    this.directoryService,
    this.dashboardService,
    this.onBooked,
  });

  final CounsellorDirectoryService? directoryService;
  final StudentDashboardService? dashboardService;
  final VoidCallback? onBooked;

  @override
  State<CounsellorDirectoryScreen> createState() => _CounsellorDirectoryScreenState();
}

class _CounsellorDirectoryScreenState extends State<CounsellorDirectoryScreen> {
  late final CounsellorDirectoryService _directoryService;
  late final StudentDashboardService _dashboardService;
  List<CounsellorProfile> _counsellors = [];
  String _selectedExpertise = 'All';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _directoryService = widget.directoryService ?? CounsellorDirectoryService();
    _dashboardService = widget.dashboardService ?? StudentDashboardService();
    _load();
  }

  Future<void> _load() async {
    final items = await _directoryService.loadApprovedCounsellors();
    if (!mounted) return;
    setState(() {
      _counsellors = items;
      _loading = false;
    });
  }

  List<String> get _expertiseFilters {
    final tags = <String>{'All'};
    for (final c in _counsellors) {
      tags.addAll(c.expertise);
    }
    return tags.toList();
  }

  List<CounsellorProfile> get _filtered {
    if (_selectedExpertise == 'All') return _counsellors;
    return _counsellors.where((c) => c.expertise.contains(_selectedExpertise)).toList();
  }

  Future<void> _bookWith(CounsellorProfile counsellor) async {
    final existing = await _dashboardService.loadAppointments();
    if (!mounted) return;
    final result = await showDialog<CounsellingBookingResult>(
      context: context,
      builder: (_) => CounsellingBookingDialog(
        counsellors: _counsellors,
        existingAppointments: existing,
        dashboardService: _dashboardService,
        initialCounsellor: counsellor,
      ),
    );

    if (result != null) {
      await _dashboardService.bookAppointment(
        topic: result.topic,
        dateLabel: result.dateLabel,
        slotLabel: result.slotLabel,
        mode: result.mode,
        counsellorId: result.counsellor.uid,
        counsellorName: result.counsellor.name,
        notes: result.notes,
      );
      widget.onBooked?.call();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Booked with ${result.counsellor.name} on ${result.dateLabel} at ${result.slotLabel} (${result.mode}).',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final items = _filtered;

    return Scaffold(
      appBar: AppBar(title: const Text('Approved counsellors')),
      body: ScreenContainer(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                children: [
                  const CalmCampusHeader(subtitle: 'Verified campus counsellors, qualifications, and open slots.'),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final tag in _expertiseFilters)
                        ChoiceChip(
                          label: Text(tag),
                          selected: _selectedExpertise == tag,
                          onSelected: (_) => setState(() => _selectedExpertise = tag),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (items.isEmpty)
                    const SectionCard(child: Text('No approved counsellors match this filter.'))
                  else
                    ...items.map(
                      (counsellor) => Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: SectionCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    backgroundColor: colors.primaryContainer,
                                    child: Icon(Icons.verified_user_outlined, color: colors.primary),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          counsellor.name,
                                          style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                                        ),
                                        Text(
                                          counsellor.qualifications,
                                          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              if (counsellor.bio.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                Text(counsellor.bio, style: Theme.of(context).textTheme.bodyMedium),
                              ],
                              const SizedBox(height: 10),
                              Text('Expertise', style: Theme.of(context).textTheme.labelMedium?.copyWith(color: colors.onSurfaceVariant)),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  for (final item in counsellor.expertise)
                                    Chip(visualDensity: VisualDensity.compact, label: Text(item)),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'Availability: ${counsellor.availability.join(' · ')}',
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.primary, fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Booking options: ${counsellor.bookingModes.join(' / ')}',
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                              ),
                              const SizedBox(height: 12),
                              SizedBox(
                                width: double.infinity,
                                child: FilledButton.icon(
                                  onPressed: () => _bookWith(counsellor),
                                  icon: const Icon(Icons.event_available_rounded, size: 18),
                                  label: const Text('Book session'),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}
