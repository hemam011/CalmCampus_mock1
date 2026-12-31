import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/appointment.dart';
import '../models/campus_event.dart';
import '../models/counsellor_profile.dart';
import '../models/wellness_resource.dart';
import 'auth_service.dart';
import 'firestore_service.dart';
import 'notification_service.dart';

/// Persists student appointments (with Firestore sync when signed in) and
/// campus event RSVPs locally, and provides mood-aware recommendations.
class StudentDashboardService {
  StudentDashboardService({
    AuthService? authService,
    FirestoreService? firestoreService,
  }) : _auth = authService ?? AuthService(),
       _firestore = firestoreService ?? FirestoreService();

  static const _appointmentsKey = 'calm_campus_student_appointments';
  static const _eventRsvpsKey = 'calm_campus_event_rsvps';

  final AuthService _auth;
  final FirestoreService _firestore;

  String? get _activeStudentUid {
    if (!_auth.isAvailable || !_firestore.isAvailable) return null;
    final user = _auth.currentUser;
    if (user == null || user.isAnonymous) return null;
    return user.uid;
  }

  static const List<CampusEvent> defaultEvents = [
    CampusEvent(
      id: 'evt-mindful-walk',
      title: 'Mindful Campus Walk',
      location: 'Botanical Quad',
      dateLabel: 'Thu · 4:30 PM',
      category: 'Movement',
      description: 'A gentle 25-minute guided walk to unwind between lectures.',
    ),
    CampusEvent(
      id: 'evt-peer-circle',
      title: 'Peer Support Tea Circle',
      location: 'Student Union Room 204',
      dateLabel: 'Fri · 2:00 PM',
      category: 'Community',
      description:
          'Warm tea and low-pressure conversation with trained peer listeners.',
    ),
    CampusEvent(
      id: 'evt-sleep-reset',
      title: 'Sleep & Study Balance Workshop',
      location: 'Wellness Center · Hall B',
      dateLabel: 'Mon · 5:00 PM',
      category: 'Workshop',
      description: 'Practical habits for resting well during busy exam weeks.',
    ),
  ];

  static const List<WellnessResource> _calmingResources = [
    WellnessResource(
      id: 'res-box-breathing',
      title: 'Box breathing reset',
      description: 'Inhale 4 counts, hold 4, exhale 4, hold 4 to settle your nervous system.',
      category: 'Breathing',
      durationLabel: '2 min',
    ),
    WellnessResource(
      id: 'res-grounding',
      title: '5-4-3-2-1 grounding',
      description:
          'Notice 5 things you see, 4 you feel, and 3 you hear right now.',
      category: 'Grounding',
      durationLabel: '3 min',
    ),
  ];

  static const List<WellnessResource> _steadyResources = [
    WellnessResource(
      id: 'res-study-reset',
      title: 'Pomodoro study reset',
      description: 'Step away from your screen, stretch, and hydrate before your next block.',
      category: 'Focus',
      durationLabel: '5 min',
    ),
    WellnessResource(
      id: 'res-gratitude',
      title: 'One-line reflection',
      description: 'Jot down one small thing that went well today to build steady momentum.',
      category: 'Reflection',
      durationLabel: '2 min',
    ),
  ];

  /// Returns resources tailored to the student's latest mood check-in.
  List<WellnessResource> recommendedResourcesForMood(String? mood) {
    if (mood == 'Stressed' || mood == 'Low') {
      return [..._calmingResources, _steadyResources.first];
    }
    return [..._steadyResources, _calmingResources.first];
  }

  /// Generates a supportive CalmBot response using the message and latest mood.
  String calmBotReply(String message, {String? latestMood}) {
    final text = message.trim().toLowerCase();
    final moodNote = latestMood == null
        ? ''
        : ' (I see your latest check-in was $latestMood.)';

    if (text.contains('breath') ||
        text.contains('calm') ||
        text.contains('panic') ||
        text.contains('stress')) {
      return 'Let us take one slow breath together$moodNote\n'
          '1. Inhale gently for 4 seconds.\n'
          '2. Hold for 4 seconds.\n'
          '3. Exhale slowly for 6 seconds.\n'
          'Would you also like to book a counselling check-in or try a 2-minute grounding resource?';
    }
    if (text.contains('appoint') ||
        text.contains('counsellor') ||
        text.contains('counselor') ||
        text.contains('talk')) {
      return 'Reaching out is a strong step$moodNote You can book an In-person or Video session directly from the Appointments section on your dashboard.';
    }
    if (text.contains('event') ||
        text.contains('club') ||
        text.contains('friend') ||
        text.contains('lonely')) {
      return 'Connecting on campus can really help$moodNote Check out the Peer Support Tea Circle or Mindful Campus Walk under Campus Events—you can RSVP in one tap.';
    }
    if (text.contains('sleep') ||
        text.contains('tired') ||
        text.contains('exam') ||
        text.contains('study')) {
      return 'When coursework piles up, small breaks protect your focus$moodNote Try the 5-minute Pomodoro study reset or join the Sleep & Study Balance Workshop.';
    }
    return 'I am here with you$moodNote You can ask me for a quick breathing exercise, campus events to join, or help booking a counselling appointment.';
  }

  Future<List<CampusAppointment>> loadAppointments() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_appointmentsKey);
    final local = <CampusAppointment>[];
    if (raw != null && raw.isNotEmpty) {
      final decoded = jsonDecode(raw) as List<dynamic>;
      local.addAll(
        decoded.whereType<Map<String, dynamic>>().map(
          CampusAppointment.fromJson,
        ),
      );
    }

    final merged = <String, CampusAppointment>{
      for (final apt in local) apt.id: apt,
    };

    final uid = _activeStudentUid;
    if (uid != null) {
      final remote = await _firestore.fetchAppointments(studentId: uid);
      for (final apt in remote) {
        merged[apt.id] = apt;
      }
    }

    final result = merged.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    await _saveAppointments(result);
    return result;
  }

  Stream<List<CampusAppointment>> watchAppointments() {
    final uid = _activeStudentUid;
    if (uid == null) return const Stream<List<CampusAppointment>>.empty();
    return _firestore.watchAppointments(studentId: uid).asyncMap((
      remote,
    ) async {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_appointmentsKey);
      final merged = <String, CampusAppointment>{};
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as List<dynamic>;
        for (final value in decoded.whereType<Map<String, dynamic>>()) {
          final appointment = CampusAppointment.fromJson(value);
          merged[appointment.id] = appointment;
        }
      }
      for (final appointment in remote) {
        merged[appointment.id] = appointment;
      }
      final result = merged.values.toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      await _saveAppointments(result);
      return result;
    });
  }

  List<String> availableSlotsFor({
    required CounsellorProfile counsellor,
    required String dateLabel,
    required List<CampusAppointment> existingAppointments,
  }) {
    final taken = existingAppointments
        .where(
          (a) =>
              a.isUpcoming &&
              a.counsellorId == counsellor.uid &&
              a.dateLabel == dateLabel,
        )
        .map((a) => a.slotLabel)
        .toSet();
    return counsellor.availability
        .where((slot) => !taken.contains(slot))
        .toList();
  }

  Future<CampusAppointment> bookAppointment({
    required String topic,
    required String slotLabel,
    required String mode,
    String dateLabel = '',
    String counsellorId = '',
    String counsellorName = '',
    String notes = '',
  }) async {
    final uid = _activeStudentUid;
    final appointment = CampusAppointment(
      id: 'apt-${DateTime.now().microsecondsSinceEpoch}',
      studentId: uid ?? 'local-student',
      topic: topic.trim(),
      dateLabel: dateLabel,
      slotLabel: slotLabel,
      mode: mode,
      counsellorId: counsellorId,
      counsellorName: counsellorName,
      notes: notes.trim(),
      status: 'pending',
      createdAt: DateTime.now(),
    );
    if (uid != null) {
      await _firestore.createAppointment(appointment);
    }
    final current = await loadAppointments();
    current.removeWhere((a) => a.id == appointment.id);
    current.insert(0, appointment);
    await _saveAppointments(current);
    await NotificationService.instance.notifyAppointmentConfirmed(
      dateLabel: dateLabel,
      slotLabel: slotLabel,
    );
    return appointment;
  }

  Future<void> rescheduleAppointment({
    required String id,
    required String dateLabel,
    required String slotLabel,
    required String mode,
  }) async {
    if (_activeStudentUid != null) {
      await _firestore.rescheduleAppointment(
        id: id,
        dateLabel: dateLabel,
        slotLabel: slotLabel,
        mode: mode,
      );
    }
    final current = await loadAppointments();
    final updated = current
        .map(
          (a) => a.id == id
              ? a.copyWith(
                  dateLabel: dateLabel,
                  slotLabel: slotLabel,
                  mode: mode,
                  status: 'rescheduled',
                )
              : a,
        )
        .toList();
    await _saveAppointments(updated);
    await NotificationService.instance.notifyAppointmentReminder(
      dateLabel: dateLabel,
      slotLabel: slotLabel,
    );
  }

  Future<void> cancelAppointment(String id) async {
    if (_activeStudentUid != null) {
      await _firestore.updateAppointmentStatus(id: id, status: 'cancelled');
    }
    final current = await loadAppointments();
    CampusAppointment? cancelled;
    final updated = current.map((a) {
      if (a.id == id) {
        cancelled = a.copyWith(status: 'cancelled');
        return cancelled!;
      }
      return a;
    }).toList();
    await _saveAppointments(updated);
    await NotificationService.instance.notifyAppointmentCancelled(
      dateLabel: cancelled?.dateLabel,
      slotLabel: cancelled?.slotLabel,
    );
  }

  Future<void> _saveAppointments(List<CampusAppointment> appointments) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _appointmentsKey,
      jsonEncode(appointments.map((a) => a.toJson()).toList()),
    );
  }

  Future<List<CampusEvent>> loadEvents() async {
    final uid = _activeStudentUid;
    if (_firestore.isAvailable && uid != null) {
      final rsvpedIds = await _firestore.fetchEventRsvps(uid);
      final remote = await _firestore.fetchCampusEvents(rsvpedIds: rsvpedIds);
      return remote;
    }
    final prefs = await SharedPreferences.getInstance();
    final rsvpedIds = (prefs.getStringList(_eventRsvpsKey) ?? const []).toSet();
    return defaultEvents
        .map((e) => e.copyWith(isRsvped: rsvpedIds.contains(e.id)))
        .toList();
  }

  Future<List<CampusEvent>> toggleEventRsvp(String eventId) async {
    final uid = _activeStudentUid;
    if (_firestore.isAvailable && uid != null) {
      final current = await _firestore.fetchEventRsvps(uid);
      await _firestore.setEventRsvp(
        userId: uid,
        eventId: eventId,
        going: !current.contains(eventId),
      );
      return loadEvents();
    }
    final prefs = await SharedPreferences.getInstance();
    final rsvpedIds = (prefs.getStringList(_eventRsvpsKey) ?? const []).toSet();
    if (rsvpedIds.contains(eventId)) {
      rsvpedIds.remove(eventId);
    } else {
      rsvpedIds.add(eventId);
    }
    await prefs.setStringList(_eventRsvpsKey, rsvpedIds.toList());
    return loadEvents();
  }
}
