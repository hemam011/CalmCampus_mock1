import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/appointment.dart';
import '../models/counselling_request.dart';
import '../routes/app_routes.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/online_session_service.dart';
import '../services/student_dashboard_service.dart';
import '../theme/app_theme.dart';
import '../utils/date_format.dart';
import '../widgets/common_widgets.dart';
import 'profile_settings_screen.dart';

class CounsellorScreen extends StatefulWidget {
  const CounsellorScreen({
    super.key,
    required this.onSwitchRole,
    this.firestoreService,
    this.authService,
    this.dashboardService,
  });

  final Future<void> Function() onSwitchRole;
  final FirestoreService? firestoreService;
  final AuthService? authService;
  final StudentDashboardService? dashboardService;

  @override
  State<CounsellorScreen> createState() => _CounsellorScreenState();
}

class _CounsellorScreenState extends State<CounsellorScreen> {
  static const _scheduleSlotsKey = 'calm_campus_counsellor_slots';
  static const _scheduleModesKey = 'calm_campus_counsellor_modes';
  static const _defaultSlots = [
    '9:30 AM',
    '10:00 AM',
    '11:00 AM',
    '1:00 PM',
    '2:30 PM',
    '4:00 PM',
  ];
  static const _allModes = ['Online', 'Offline'];

  late final FirestoreService _firestore;
  late final AuthService _auth;
  late final StudentDashboardService _dashboardService;

  bool _loading = true;
  String? _error;
  int _tabIndex = 0;

  List<CounsellingRequest> _requests = [];
  List<CampusAppointment> _appointments = [];
  List<String> _slots = List<String>.from(_defaultSlots);
  Set<String> _modes = {'Online', 'Offline'};

  String _requestFilter = 'all'; // all | pending | reviewed
  String _appointmentFilter = 'all'; // all | pending | confirmed | rescheduled | completed | cancelled

  @override
  void initState() {
    super.initState();
    _firestore = widget.firestoreService ?? FirestoreService();
    _auth = widget.authService ?? AuthService();
    _dashboardService = widget.dashboardService ??
        StudentDashboardService(
          authService: _auth,
          firestoreService: _firestore,
        );
    _load();
  }

  List<CounsellingRequest> get _filteredRequests {
    if (_requestFilter == 'pending') return _requests.where((r) => r.isPending).toList();
    if (_requestFilter == 'reviewed') return _requests.where((r) => !r.isPending).toList();
    return _requests;
  }

  List<CampusAppointment> get _filteredAppointments {
    if (_appointmentFilter == 'all') return _appointments;
    return _appointments.where((a) => a.status == _appointmentFilter).toList();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedSlotsRaw = prefs.getString(_scheduleSlotsKey);
      if (savedSlotsRaw != null && savedSlotsRaw.isNotEmpty) {
        final decoded = (jsonDecode(savedSlotsRaw) as List<dynamic>).cast<String>();
        if (decoded.isNotEmpty) _slots = decoded;
      }
      final savedModes = prefs.getStringList(_scheduleModesKey);
      if (savedModes != null && savedModes.isNotEmpty) {
        _modes = savedModes.toSet();
      }

      final requests = await _firestore.fetchCounsellingRequests();
      final appointments = _firestore.isAvailable
          ? await _firestore.fetchAppointments(counsellorId: _auth.currentUser?.uid)
          : await _dashboardService.loadAppointments();

      if (!mounted) return;
      setState(() {
        _requests = requests;
        _appointments = appointments;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Could not load counsellor dashboard: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _saveSchedule() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_scheduleSlotsKey, jsonEncode(_slots));
    await prefs.setStringList(_scheduleModesKey, _modes.toList());

    final uid = _auth.currentUser?.uid;
    if (_firestore.isAvailable && uid != null && uid.isNotEmpty) {
      try {
        await _firestore.updateCounsellorSchedule(
          uid: uid,
          availability: _slots,
          bookingModes: _modes.toList(),
        );
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not sync schedule to Firestore: $e')),
        );
        return;
      }
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Schedule updated.')),
    );
  }

  Future<void> _addSlotDialog() async {
    final added = await showDialog<String>(
      context: context,
      builder: (_) => const _AddSlotDialog(),
    );

    if (added == null || _slots.contains(added)) return;
    setState(() => _slots = [..._slots, added]);
    await _saveSchedule();
  }

  Future<void> _removeSlot(String slot) async {
    if (_slots.length <= 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Keep at least one available time slot.')),
      );
      return;
    }
    setState(() => _slots = _slots.where((s) => s != slot).toList());
    await _saveSchedule();
  }

  Future<void> _toggleMode(String mode, bool selected) async {
    if (!selected && _modes.length <= 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Keep at least one session format enabled.')),
      );
      return;
    }
    setState(() {
      if (selected) {
        _modes.add(mode);
      } else {
        _modes.remove(mode);
      }
    });
    await _saveSchedule();
  }

  Future<void> _authorizeMeetingLink(CampusAppointment appointment) async {
    final defaultLink = appointment.meetingLink.isNotEmpty
        ? appointment.meetingLink
        : OnlineSessionService.createAuthorizedLink(appointment.id);
    final link = await showDialog<String>(
      context: context,
      builder: (_) => _MeetingLinkDialog(initialLink: defaultLink),
    );
    if (link == null) return;

    try {
      if (_firestore.isAvailable) {
        await _firestore.setOnlineSessionLink(
          appointment: appointment,
          meetingLink: link,
        );
      } else {
        final prefs = await SharedPreferences.getInstance();
        final updated = _appointments
            .map((a) => a.id == appointment.id ? a.copyWith(meetingLink: link) : a)
            .toList();
        await prefs.setString(
          'calm_campus_student_appointments',
          jsonEncode(updated.map((a) => a.toJson()).toList()),
        );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Authorized meeting link saved for participants only.')),
      );
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save meeting link: $e')),
      );
    }
  }

  Future<void> _updateAppointmentStatus(CampusAppointment appointment, String status) async {
    try {
      if (_firestore.isAvailable) {
        await _firestore.updateAppointmentStatus(id: appointment.id, status: status);
      } else {
        final prefs = await SharedPreferences.getInstance();
        final updated = _appointments
            .map((a) => a.id == appointment.id ? a.copyWith(status: status) : a)
            .toList();
        await prefs.setString(
          'calm_campus_student_appointments',
          jsonEncode(updated.map((a) => a.toJson()).toList()),
        );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Appointment marked $status.')),
      );
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Update failed: $e')));
    }
  }

  Future<void> _markReviewed(CounsellingRequest request) async {
    if (!_firestore.isAvailable) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Firebase not configured. Updating requests requires Firestore access.')),
      );
      return;
    }
    try {
      await _firestore.updateCounsellingRequestStatus(id: request.id, status: 'reviewed');
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Update failed: $e')));
    }
  }

  Future<void> _signOut() async {
    await _auth.signOut();
    await widget.onSwitchRole();
    if (mounted) context.go(AppRoutes.counsellorLogin);
  }

  Widget _buildOverviewBanner(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final pendingRequests = _requests.where((r) => r.isPending).length;
    final pendingBookings = _appointments.where((a) => a.status == 'pending').length;
    final confirmedBookings = _appointments.where((a) => a.status == 'confirmed').length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionCard(
          color: Theme.of(context).brightness == Brightness.dark
              ? null
              : AppColors.blush.withValues(alpha: 0.35),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.verified_rounded, color: colors.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Approved counsellor dashboard',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Refresh dashboard',
                    onPressed: _load,
                    icon: const Icon(Icons.refresh_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Manage pseudonymous booking requests, appointment statuses, and your available schedule.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _MetricTile(label: 'Requests', value: '$pendingRequests')),
            const SizedBox(width: 10),
            Expanded(child: _MetricTile(label: 'Pending', value: '$pendingBookings')),
            const SizedBox(width: 10),
            Expanded(child: _MetricTile(label: 'Confirmed', value: '$confirmedBookings')),
            const SizedBox(width: 10),
            Expanded(child: _MetricTile(label: 'Open slots', value: '${_slots.length}')),
          ],
        ),
      ],
    );
  }

  Widget _buildRequestsTab(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final filtered = _filteredRequests;
    return ListView(
      children: [
        const CalmCampusHeader(subtitle: 'Counsellor dashboard · Booking requests'),
        const SizedBox(height: 16),
        _buildOverviewBanner(context),
        const SizedBox(height: 20),
        Text('Anonymous counselling requests', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 6),
        Text(
          'Requests carry a pseudonymous ID only, with no personal contact details.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          children: [
            for (final entry in const {'all': 'All', 'pending': 'Pending', 'reviewed': 'Reviewed'}.entries)
              ChoiceChip(
                label: Text(entry.value),
                selected: _requestFilter == entry.key,
                onSelected: (_) => setState(() => _requestFilter = entry.key),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (_loading)
          const Center(child: CircularProgressIndicator())
        else if (_error != null)
          SectionCard(child: Text(_error!, style: TextStyle(color: colors.error)))
        else if (filtered.isEmpty)
          const SectionCard(child: Text('No anonymous counselling requests in this view.'))
        else
          ...filtered.map(
            (request) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${request.topic} · ${request.pseudonym}',
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        Chip(
                          visualDensity: VisualDensity.compact,
                          label: Text(request.isPending ? 'Pending' : 'Reviewed'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      formatDateTime(request.createdAt),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                    ),
                    const SizedBox(height: 8),
                    Text(request.message, style: Theme.of(context).textTheme.bodyMedium),
                    if (request.isPending) ...[
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () => _markReviewed(request),
                        icon: const Icon(Icons.check_circle_outline_rounded),
                        label: const Text('Mark reviewed'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildAppointmentsTab(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final filtered = _filteredAppointments;
    return ListView(
      children: [
        const CalmCampusHeader(subtitle: 'Counsellor dashboard · Appointments'),
        const SizedBox(height: 16),
        _buildOverviewBanner(context),
        const SizedBox(height: 20),
        Text('Booked appointments', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 6),
        Text(
          'Filter by status and confirm, complete, or cancel student bookings.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final entry in const {
              'all': 'All',
              'pending': 'Pending',
              'confirmed': 'Confirmed',
              'rescheduled': 'Rescheduled',
              'completed': 'Completed',
              'cancelled': 'Cancelled',
            }.entries)
              ChoiceChip(
                label: Text(entry.value),
                selected: _appointmentFilter == entry.key,
                onSelected: (_) => setState(() => _appointmentFilter = entry.key),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (_loading)
          const Center(child: CircularProgressIndicator())
        else if (filtered.isEmpty)
          const SectionCard(child: Text('No appointments match this status filter.'))
        else
          ...filtered.map(
            (apt) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${apt.topic}${apt.counsellorName.isEmpty ? '' : ' · ${apt.counsellorName}'}',
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        Chip(visualDensity: VisualDensity.compact, label: Text(apt.statusLabel)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      [
                        if (apt.dateLabel.isNotEmpty) apt.dateLabel,
                        apt.slotLabel,
                        apt.mode,
                      ].join(' · '),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                    ),
                    if (apt.notes.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(apt.notes, style: Theme.of(context).textTheme.bodyMedium),
                    ],
                    if (apt.isOnline && apt.isUpcoming) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(
                            apt.meetingLink.isNotEmpty ? Icons.lock_outline_rounded : Icons.link_off_rounded,
                            size: 16,
                            color: colors.primary,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              apt.meetingLink.isNotEmpty
                                  ? 'Participant-only link ready'
                                  : 'No meeting link authorized yet',
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                            ),
                          ),
                          TextButton(
                            onPressed: () => _authorizeMeetingLink(apt),
                            child: Text(apt.meetingLink.isNotEmpty ? 'Update link' : 'Authorize link'),
                          ),
                          if (apt.meetingLink.isNotEmpty)
                            IconButton(
                              tooltip: 'Copy meeting link',
                              onPressed: () async {
                                await Clipboard.setData(ClipboardData(text: apt.meetingLink));
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Authorized meeting link copied.')),
                                );
                              },
                              icon: const Icon(Icons.copy_all_outlined, size: 18),
                            ),
                        ],
                      ),
                    ],
                    if (apt.isUpcoming) ...[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (apt.status != 'confirmed')
                            FilledButton.tonal(
                              onPressed: () => _updateAppointmentStatus(apt, 'confirmed'),
                              child: const Text('Confirm'),
                            ),
                          OutlinedButton(
                            onPressed: () => _updateAppointmentStatus(apt, 'completed'),
                            child: const Text('Complete'),
                          ),
                          TextButton(
                            onPressed: () => _updateAppointmentStatus(apt, 'cancelled'),
                            child: const Text('Cancel'),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildScheduleTab(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ListView(
      children: [
        const CalmCampusHeader(subtitle: 'Counsellor dashboard · Schedule'),
        const SizedBox(height: 16),
        _buildOverviewBanner(context),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: Text('Available time slots', style: Theme.of(context).textTheme.titleLarge),
            ),
            FilledButton.icon(
              onPressed: _addSlotDialog,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Add slot'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'These slots appear when students book or reschedule sessions with you.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
        ),
        const SizedBox(height: 12),
        SectionCard(
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final slot in _slots)
                InputChip(
                  label: Text(slot),
                  onDeleted: () => _removeSlot(slot),
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text('Session formats', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 6),
        Text(
          'Choose whether you accept Online, Offline, or both session formats.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
        ),
        const SizedBox(height: 12),
        SectionCard(
          child: Wrap(
            spacing: 10,
            children: [
              for (final mode in _allModes)
                FilterChip(
                  label: Text(mode),
                  selected: _modes.contains(mode),
                  onSelected: (selected) => _toggleMode(mode, selected),
                ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Counsellor space'),
        actions: [
          IconButton(
            tooltip: 'Profile & settings',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const ProfileSettingsScreen(roleLabel: 'Counsellor'),
                ),
              );
            },
            icon: const Icon(Icons.settings_outlined),
          ),
          TextButton.icon(
            onPressed: () async {
              await widget.onSwitchRole();
              if (context.mounted) context.go(AppRoutes.roleSelection);
            },
            icon: const Icon(Icons.swap_horiz_rounded),
            label: const Text('Switch role'),
          ),
          IconButton(
            tooltip: 'Sign out',
            onPressed: _signOut,
            icon: const Icon(Icons.logout_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ScreenContainer(
        child: IndexedStack(
          index: _tabIndex,
          children: [
            _buildRequestsTab(context),
            _buildAppointmentsTab(context),
            _buildScheduleTab(context),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.inbox_outlined),
            selectedIcon: Icon(Icons.inbox),
            label: 'Requests',
          ),
          NavigationDestination(
            icon: Icon(Icons.event_note_outlined),
            selectedIcon: Icon(Icons.event_note),
            label: 'Appointments',
          ),
          NavigationDestination(
            icon: Icon(Icons.schedule_outlined),
            selectedIcon: Icon(Icons.schedule),
            label: 'Schedule',
          ),
        ],
      ),
    );
  }
}

class _MeetingLinkDialog extends StatefulWidget {
  const _MeetingLinkDialog({required this.initialLink});

  final String initialLink;

  @override
  State<_MeetingLinkDialog> createState() => _MeetingLinkDialogState();
}

class _MeetingLinkDialogState extends State<_MeetingLinkDialog> {
  late final TextEditingController _controller;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialLink);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Authorize meeting link'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Enter an HTTPS link from Google Meet, Zoom, Microsoft Teams, or meet.calmcampus.edu. Only the student and assigned counsellor can access it.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            decoration: InputDecoration(
              labelText: 'Authorized HTTPS link',
              errorText: _error,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final value = _controller.text.trim();
            if (!OnlineSessionService.isAuthorizedMeetingLink(value)) {
              setState(() => _error = 'Use an HTTPS link from an approved conferencing domain.');
              return;
            }
            Navigator.of(context).pop(value);
          },
          child: const Text('Save link'),
        ),
      ],
    );
  }
}

class _AddSlotDialog extends StatefulWidget {
  const _AddSlotDialog();

  @override
  State<_AddSlotDialog> createState() => _AddSlotDialogState();
}

class _AddSlotDialogState extends State<_AddSlotDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add available time slot'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: const InputDecoration(
          labelText: 'Time slot',
          hintText: 'e.g. 5:00 PM',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final value = _controller.text.trim();
            if (value.isNotEmpty) Navigator.of(context).pop(value);
          },
          child: const Text('Add slot'),
        ),
      ],
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SectionCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant)),
          const SizedBox(height: 4),
          Text(value, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
