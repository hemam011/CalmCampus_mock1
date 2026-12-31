import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/appointment.dart';
import '../models/campus_event.dart';
import '../providers/app_state.dart';
import '../services/auth_service.dart';
import '../services/counsellor_directory_service.dart';
import '../services/online_session_service.dart';
import '../services/student_dashboard_service.dart';
import '../theme/app_theme.dart';
import '../utils/date_format.dart';
import '../widgets/common_widgets.dart';
import '../widgets/counselling_booking_dialog.dart';
import '../widgets/notification_preferences_sheet.dart';
import 'calm_bot_sheet.dart';
import 'counsellor_directory_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    required this.onCheckIn,
    this.onOpenHistory,
    this.onOpenResources,
    this.dashboardService,
  });

  final VoidCallback onCheckIn;
  final VoidCallback? onOpenHistory;
  final VoidCallback? onOpenResources;
  final StudentDashboardService? dashboardService;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late final StudentDashboardService _service;
  List<CampusAppointment> _appointments = [];
  List<CampusEvent> _events = [];
  bool _loading = true;
  StreamSubscription<List<CampusAppointment>>? _appointmentSubscription;

  @override
  void initState() {
    super.initState();
    _service = widget.dashboardService ?? StudentDashboardService();
    _appointmentSubscription = _service.watchAppointments().listen(
      (appointments) {
        if (mounted) setState(() => _appointments = appointments);
      },
      onError: (Object error) {
        if (mounted) _showAppointmentError(error);
      },
    );
    _loadDashboardData();
  }

  @override
  void dispose() {
    _appointmentSubscription?.cancel();
    super.dispose();
  }

  void _showAppointmentError(Object error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Appointment update failed: $error')),
    );
  }

  Future<void> _loadDashboardData() async {
    try {
      final appointments = await _service.loadAppointments();
      final events = await _service.loadEvents();
      if (!mounted) return;
      setState(() {
        _appointments = appointments;
        _events = events;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _loading = false);
      _showAppointmentError(error);
    }
  }

  void _openCalmBot(String? latestMood) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => CalmBotSheet(service: _service, latestMood: latestMood),
    );
  }

  Future<void> _openBookAppointmentDialog() async {
    final counsellors = await CounsellorDirectoryService()
        .loadApprovedCounsellors();
    if (!mounted) return;
    final result = await showDialog<CounsellingBookingResult>(
      context: context,
      builder: (_) => CounsellingBookingDialog(
        counsellors: counsellors,
        existingAppointments: _appointments,
        dashboardService: _service,
      ),
    );

    if (result != null) {
      try {
        await _service.bookAppointment(
          topic: result.topic,
          dateLabel: result.dateLabel,
          slotLabel: result.slotLabel,
          mode: result.mode,
          counsellorId: result.counsellor.uid,
          counsellorName: result.counsellor.name,
          notes: result.notes,
        );
        await _loadDashboardData();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Booked with ${result.counsellor.name} on ${result.dateLabel} at ${result.slotLabel} (${result.mode}).',
            ),
          ),
        );
      } catch (error) {
        if (mounted) _showAppointmentError(error);
      }
    }
  }

  Future<void> _rescheduleAppointment(CampusAppointment appointment) async {
    final counsellors = await CounsellorDirectoryService()
        .loadApprovedCounsellors();
    if (!mounted) return;
    final initial = counsellors
        .where((c) => c.uid == appointment.counsellorId)
        .firstOrNull;
    final result = await showDialog<CounsellingBookingResult>(
      context: context,
      builder: (_) => CounsellingBookingDialog(
        counsellors: initial == null ? counsellors : [initial],
        existingAppointments: _appointments
            .where((a) => a.id != appointment.id)
            .toList(),
        dashboardService: _service,
        initialCounsellor: initial,
      ),
    );
    if (result != null) {
      try {
        await _service.rescheduleAppointment(
          id: appointment.id,
          dateLabel: result.dateLabel,
          slotLabel: result.slotLabel,
          mode: result.mode,
        );
        await _loadDashboardData();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Rescheduled to ${result.dateLabel} at ${result.slotLabel} (${result.mode}).',
            ),
          ),
        );
      } catch (error) {
        if (mounted) _showAppointmentError(error);
      }
    }
  }

  Future<void> _cancelAppointment(CampusAppointment appointment) async {
    try {
      await _service.cancelAppointment(appointment.id);
      await _loadDashboardData();
    } catch (error) {
      if (mounted) _showAppointmentError(error);
    }
  }

  Future<void> _toggleRsvp(CampusEvent event) async {
    final updated = await _service.toggleEventRsvp(event.id);
    if (!mounted) return;
    setState(() => _events = updated);
  }

  String _personalizedSubtitle(String? latestMood) {
    switch (latestMood) {
      case 'Stressed':
      case 'Low':
        return 'Take things gently today — calming tools, CalmBot, and counsellor support are one tap away.';
      case 'Great':
      case 'Good':
        return 'Glad you are feeling steady. Keep your momentum with a reflection, campus event, or study break.';
      default:
        return 'Your personalized hub for mood check-ins, appointments, CalmBot, resources, and campus events.';
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final state = AppStateScope.of(context);
    final latest = state.latestEntry;
    final visibleAppointments = _appointments;
    final recommendedResources = _service.recommendedResourcesForMood(
      latest?.mood,
    );
    final rsvpedCount = _events.where((e) => e.isRsvped).length;

    return Scaffold(
      body: ScreenContainer(
        child: ListView(
          children: [
            CalmCampusHeader(subtitle: _personalizedSubtitle(latest?.mood)),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: SectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Check-ins',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: colors.onSurfaceVariant),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${state.entries.length}',
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Latest mood',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: colors.onSurfaceVariant),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          latest?.mood ?? 'None yet',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Events',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: colors.onSurfaceVariant),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$rsvpedCount going',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            GradientHeroCard(
              eyebrow: 'MOOD TRACKING',
              title: latest == null
                  ? 'How are you feeling today?'
                  : 'Latest check-in: ${latest.mood}',
              subtitle: latest == null
                  ? 'No check-ins yet. Your first reflection takes less than a minute.'
                  : 'Recorded ${formatDateTime(latest.createdAt)} · Personalized suggestions updated below.',
              buttonLabel: 'Start check-in',
              icon: Icons.favorite_rounded,
              onPressed: widget.onCheckIn,
            ),
            const SizedBox(height: 14),
            SectionCard(
              color: Theme.of(context).brightness == Brightness.dark
                  ? null
                  : AppColors.lavenderLight.withValues(alpha: 0.4),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: colors.primaryContainer,
                    child: Icon(
                      Icons.smart_toy_outlined,
                      color: colors.primary,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'CalmBot companion',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          latest?.mood == null
                              ? 'Chat for quick breathing, study resets, or campus support.'
                              : 'Tailored to your ${latest!.mood} check-in — ask for a reset or event ideas.',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: colors.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilledButton.tonal(
                    onPressed: () => _openCalmBot(latest?.mood),
                    child: const Text('Chat'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Appointments',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: 'Notification preferences',
                  onPressed: () {
                    showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      showDragHandle: true,
                      builder: (_) => const NotificationPreferencesSheet(),
                    );
                  },
                  icon: const Icon(Icons.notifications_outlined),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => CounsellorDirectoryScreen(
                          dashboardService: _service,
                          onBooked: _loadDashboardData,
                        ),
                      ),
                    );
                  },
                  child: const Text('Counsellors'),
                ),
                const SizedBox(width: 6),
                FilledButton.icon(
                  onPressed: _openBookAppointmentDialog,
                  icon: const Icon(Icons.event_available_rounded, size: 18),
                  label: const Text('Book'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (_loading)
              const Center(child: CircularProgressIndicator())
            else if (visibleAppointments.isEmpty)
              const SectionCard(
                child: Text(
                  'No counselling appointments yet. Tap Book to schedule an online or offline session.',
                ),
              )
            else
              ...visibleAppointments.map(
                (apt) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: SectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.calendar_today_rounded,
                              color: colors.primary,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    apt.topic,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    [
                                      if (apt.counsellorName.isNotEmpty)
                                        apt.counsellorName,
                                      if (apt.dateLabel.isNotEmpty)
                                        apt.dateLabel,
                                      apt.slotLabel,
                                      apt.mode,
                                    ].join(' · '),
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(
                                          color: colors.onSurfaceVariant,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                            Chip(
                              visualDensity: VisualDensity.compact,
                              label: Text(apt.statusLabel),
                            ),
                          ],
                        ),
                        if (apt.isOnline && apt.isUpcoming) ...[
                          const SizedBox(height: 8),
                          Builder(
                            builder: (context) {
                              final currentUid = AuthService().currentUser?.uid ?? apt.studentId;
                              final authorized = apt.meetingLink.isNotEmpty &&
                                  OnlineSessionService.isAuthorizedMeetingLink(apt.meetingLink) &&
                                  OnlineSessionService.canAccessMeetingLink(
                                    appointment: apt,
                                    userId: currentUid,
                                  );
                              return Row(
                                children: [
                                  Icon(
                                    authorized ? Icons.lock_outline_rounded : Icons.schedule_rounded,
                                    size: 16,
                                    color: colors.primary,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      authorized
                                          ? 'Participant-only online link ready'
                                          : 'Online link pending counsellor authorization',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(color: colors.onSurfaceVariant),
                                    ),
                                  ),
                                  if (authorized)
                                    TextButton.icon(
                                      onPressed: () async {
                                        await Clipboard.setData(ClipboardData(text: apt.meetingLink));
                                        if (!context.mounted) return;
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(content: Text('Authorized meeting link copied.')),
                                        );
                                      },
                                      icon: const Icon(Icons.copy_all_outlined, size: 16),
                                      label: const Text('Copy link'),
                                    ),
                                ],
                              );
                            },
                          ),
                        ],
                        if (apt.isUpcoming) ...[
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              OutlinedButton(
                                onPressed: () => _rescheduleAppointment(apt),
                                child: const Text('Reschedule'),
                              ),
                              const SizedBox(width: 8),
                              TextButton(
                                onPressed: () => _cancelAppointment(apt),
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
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: Text(
                    latest == null
                        ? 'Recommended resources'
                        : 'For your ${latest.mood} mood',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                if (widget.onOpenResources != null)
                  TextButton(
                    onPressed: widget.onOpenResources,
                    child: const Text('All resources'),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            ...recommendedResources.map(
              (resource) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: ResourceTile(
                  title: resource.title,
                  description: resource.description,
                  meta: '${resource.category} · ${resource.durationLabel}',
                  icon: resource.category == 'Breathing'
                      ? Icons.air_rounded
                      : Icons.spa_outlined,
                  tint: resource.category == 'Breathing'
                      ? AppColors.lavenderLight
                      : AppColors.mint,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Campus events',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                if (widget.onOpenHistory != null)
                  TextButton(
                    onPressed: widget.onOpenHistory,
                    child: const Text('Mood history'),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            ..._events.map(
              (event) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: SectionCard(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              event.title,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${event.dateLabel} · ${event.location}',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: colors.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              event.description,
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(color: colors.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      event.isRsvped
                          ? FilledButton.tonalIcon(
                              onPressed: () => _toggleRsvp(event),
                              icon: const Icon(Icons.check_rounded, size: 18),
                              label: const Text('Going'),
                            )
                          : OutlinedButton(
                              onPressed: () => _toggleRsvp(event),
                              child: const Text('RSVP'),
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
