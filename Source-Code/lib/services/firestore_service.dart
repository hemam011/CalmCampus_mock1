import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/anonymous_identity.dart';
import '../models/appointment.dart';
import '../models/campus_event.dart';
import '../models/counselling_request.dart';
import '../models/mood_entry.dart';
import 'firebase_bootstrap.dart';

class UserProfile {
  const UserProfile({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    required this.status,
    required this.createdAt,
  });

  final String uid;
  final String name;
  final String email;
  final String role; // student | counsellor | admin
  final String status; // active | pending | rejected
  final DateTime createdAt;

  bool get isActive => status == 'active';
  bool get isPending => status == 'pending';
  bool get isRejected => status == 'rejected';
  bool get isStudent => role == 'student';
  bool get isCounsellor => role == 'counsellor';
  bool get isAdmin => role == 'admin';

  Map<String, dynamic> toJson() => {
    'uid': uid,
    'name': name,
    'email': email,
    'role': role,
    'status': status,
    'createdAt': Timestamp.fromDate(createdAt),
    'updatedAt': FieldValue.serverTimestamp(),
  };

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final created = json['createdAt'];
    return UserProfile(
      uid: json['uid'] as String? ?? '',
      name: json['name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      role: json['role'] as String? ?? 'student',
      status: json['status'] as String? ?? 'active',
      createdAt: created is Timestamp
          ? created.toDate()
          : DateTime.tryParse(created?.toString() ?? '') ?? DateTime.now(),
    );
  }
}

/// Firestore data access for user profiles and mood check-ins.
/// Safe to keep in the app before Firebase config is added.
class FirestoreService {
  FirestoreService({FirebaseFirestore? firestore}) {
    _firestore = firestore;
  }

  FirebaseFirestore? _firestore;

  FirebaseFirestore? get _instance {
    if (!FirebaseBootstrap.initialized) return null;
    return _firestore ??= FirebaseFirestore.instance;
  }

  bool get isAvailable => _instance != null;

  DocumentReference<Map<String, dynamic>>? _profileDoc(String userId) {
    final db = _instance;
    if (db == null) return null;
    return db.collection('users').doc(userId);
  }

  CollectionReference<Map<String, dynamic>>? _entriesCollection(String userId) {
    final db = _instance;
    if (db == null) return null;
    return db.collection('users').doc(userId).collection('mood_entries');
  }

  Future<void> createOrUpdateProfile(UserProfile profile) async {
    final doc = _profileDoc(profile.uid);
    if (doc == null) return;
    await doc.set(profile.toJson(), SetOptions(merge: true));
  }

  Future<UserProfile?> fetchProfile(String userId) async {
    final doc = _profileDoc(userId);
    if (doc == null) return null;
    final snapshot = await doc.get();
    final data = snapshot.data();
    if (!snapshot.exists || data == null) return null;
    return UserProfile.fromJson(data);
  }

  Stream<UserProfile?> watchProfile(String userId) {
    final doc = _profileDoc(userId);
    if (doc == null) return const Stream<UserProfile?>.empty();
    return doc.snapshots().map((snapshot) {
      final data = snapshot.data();
      if (!snapshot.exists || data == null) return null;
      return UserProfile.fromJson(data);
    });
  }

  Future<List<UserProfile>> fetchPendingCounsellors() async {
    final db = _instance;
    if (db == null) return const [];
    final snapshot = await db
        .collection('users')
        .where('role', isEqualTo: 'counsellor')
        .where('status', isEqualTo: 'pending')
        .get();
    final items = snapshot.docs
        .map((d) => UserProfile.fromJson(d.data()))
        .toList();
    items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return items;
  }

  Future<void> updateCounsellorStatus({
    required String uid,
    required String status,
  }) async {
    final doc = _profileDoc(uid);
    if (doc == null) return;
    await doc.set({
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> updateCounsellorSchedule({
    required String uid,
    required List<String> availability,
    required List<String> bookingModes,
  }) async {
    final doc = _profileDoc(uid);
    if (doc == null) return;
    await doc.set({
      'availability': availability,
      'bookingModes': bookingModes,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> saveMoodEntry({
    required String userId,
    required MoodEntry entry,
  }) async {
    final col = _entriesCollection(userId);
    if (col == null) return;
    await col.doc(entry.id).set(entry.toJson(), SetOptions(merge: true));
  }

  Future<void> deleteMoodEntry({
    required String userId,
    required String entryId,
  }) async {
    final col = _entriesCollection(userId);
    if (col == null) return;
    await col.doc(entryId).delete();
  }

  Future<List<MoodEntry>> fetchMoodEntries(String userId) async {
    final col = _entriesCollection(userId);
    if (col == null) return const [];
    final snapshot = await col.orderBy('createdAt', descending: true).get();
    return snapshot.docs.map((d) => MoodEntry.fromJson(d.data())).toList();
  }

  Stream<List<MoodEntry>> watchMoodEntries(String userId) {
    final col = _entriesCollection(userId);
    if (col == null) return const Stream<List<MoodEntry>>.empty();
    return col
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((d) => MoodEntry.fromJson(d.data())).toList(),
        );
  }

  DocumentReference<Map<String, dynamic>>? _anonymousSessionDoc(String uid) {
    final db = _instance;
    if (db == null) return null;
    return db.collection('anonymous_sessions').doc(uid);
  }

  CollectionReference<Map<String, dynamic>>? _anonymousEntriesCollection(
    String uid,
  ) {
    return _anonymousSessionDoc(uid)?.collection('mood_entries');
  }

  Future<AnonymousIdentity?> fetchAnonymousIdentity(String uid) async {
    final doc = _anonymousSessionDoc(uid);
    if (doc == null) return null;
    final snapshot = await doc.get();
    final data = snapshot.data();
    if (!snapshot.exists || data == null) return null;
    return AnonymousIdentity.fromJson({...data, 'uid': uid});
  }

  Future<void> createAnonymousIdentity(AnonymousIdentity identity) async {
    final doc = _anonymousSessionDoc(identity.uid);
    if (doc == null) return;
    await doc.set(identity.toJson());
  }

  Future<void> saveAnonymousMoodEntry({
    required String uid,
    required MoodEntry entry,
  }) async {
    final col = _anonymousEntriesCollection(uid);
    if (col == null) return;
    await col.doc(entry.id).set(entry.toJson(), SetOptions(merge: true));
  }

  Future<void> deleteAnonymousMoodEntry({
    required String uid,
    required String entryId,
  }) async {
    final col = _anonymousEntriesCollection(uid);
    if (col == null) return;
    await col.doc(entryId).delete();
  }

  Future<List<MoodEntry>> fetchAnonymousMoodEntries(String uid) async {
    final col = _anonymousEntriesCollection(uid);
    if (col == null) return const [];
    final snapshot = await col.get();
    final entries = snapshot.docs
        .map((d) => MoodEntry.fromJson(d.data()))
        .toList();
    entries.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return entries;
  }

  Future<String> createCounsellingRequest(CounsellingRequest request) async {
    final db = _instance;
    if (db == null) return request.id;
    final doc = await db
        .collection('counselling_requests')
        .add(request.toJson());
    return doc.id;
  }

  Future<List<CounsellingRequest>> fetchCounsellingRequests({
    String? uid,
  }) async {
    final db = _instance;
    if (db == null) return const [];
    Query<Map<String, dynamic>> query = db.collection('counselling_requests');
    if (uid != null) query = query.where('uid', isEqualTo: uid);
    final snapshot = await query.get();
    final items = snapshot.docs
        .map((d) => CounsellingRequest.fromJson({...d.data(), 'id': d.id}))
        .toList();
    items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return items;
  }

  Future<void> updateCounsellingRequestStatus({
    required String id,
    required String status,
  }) async {
    final db = _instance;
    if (db == null) return;
    await db.collection('counselling_requests').doc(id).set({
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<String> createAppointment(CampusAppointment appointment) async {
    final db = _instance;
    if (db == null) return appointment.id;
    await db
        .collection('appointments')
        .doc(appointment.id)
        .set(appointment.toJson());
    return appointment.id;
  }

  Future<List<CampusAppointment>> fetchAppointments({
    String? studentId,
    String? counsellorId,
  }) async {
    final query = _appointmentsQuery(
      studentId: studentId,
      counsellorId: counsellorId,
    );
    if (query == null) return const [];
    final snapshot = await query.get();
    return _appointmentsFromDocuments(snapshot.docs);
  }

  Stream<List<CampusAppointment>> watchAppointments({
    String? studentId,
    String? counsellorId,
  }) {
    final query = _appointmentsQuery(
      studentId: studentId,
      counsellorId: counsellorId,
    );
    if (query == null) return const Stream<List<CampusAppointment>>.empty();
    return query.snapshots().map(
      (snapshot) => _appointmentsFromDocuments(snapshot.docs),
    );
  }

  Query<Map<String, dynamic>>? _appointmentsQuery({
    String? studentId,
    String? counsellorId,
  }) {
    final db = _instance;
    if (db == null) return null;
    Query<Map<String, dynamic>> query = db.collection('appointments');
    if (studentId != null) {
      query = query.where('studentId', isEqualTo: studentId);
    }
    if (counsellorId != null) {
      query = query.where('counsellorId', isEqualTo: counsellorId);
    }
    return query;
  }

  List<CampusAppointment> _appointmentsFromDocuments(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> documents,
  ) {
    final items = documents
        .map(
          (document) => CampusAppointment.fromJson({
            ...document.data(),
            'id': document.id,
          }),
        )
        .toList();
    items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return items;
  }

  Future<void> rescheduleAppointment({
    required String id,
    required String dateLabel,
    required String slotLabel,
    required String mode,
  }) async {
    final db = _instance;
    if (db == null) return;
    await db.collection('appointments').doc(id).update({
      'dateLabel': dateLabel,
      'slotLabel': slotLabel,
      'mode': mode,
      'status': 'rescheduled',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateAppointmentStatus({
    required String id,
    required String status,
  }) async {
    final db = _instance;
    if (db == null) return;
    await db.collection('appointments').doc(id).update({
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Stores an authorized HTTPS meeting link in the participant-only
  /// `online_sessions/{appointmentId}` collection.
  Future<void> setOnlineSessionLink({
    required CampusAppointment appointment,
    required String meetingLink,
  }) async {
    final db = _instance;
    if (db == null) return;
    final participants = <String>{
      if (appointment.studentId.isNotEmpty) appointment.studentId,
      if (appointment.counsellorId.isNotEmpty) appointment.counsellorId,
      ...appointment.participantIds,
    }.toList();
    await db.collection('online_sessions').doc(appointment.id).set({
      'appointmentId': appointment.id,
      'meetingLink': meetingLink,
      'participantIds': participants,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await db.collection('appointments').doc(appointment.id).update({
      'meetingLink': meetingLink,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<String?> fetchOnlineSessionLink(String appointmentId) async {
    final db = _instance;
    if (db == null) return null;
    final snapshot = await db.collection('online_sessions').doc(appointmentId).get();
    final data = snapshot.data();
    if (!snapshot.exists || data == null) return null;
    return data['meetingLink'] as String?;
  }

  Future<List<CampusEvent>> fetchCampusEvents({Set<String> rsvpedIds = const {}}) async {
    final db = _instance;
    if (db == null) return const [];
    final snapshot = await db.collection('campus_events').get();
    return snapshot.docs
        .map((d) => CampusEvent.fromJson({...d.data(), 'id': d.id}, isRsvped: rsvpedIds.contains(d.id)))
        .toList();
  }

  Future<void> saveCampusEvent(CampusEvent event) async {
    final db = _instance;
    if (db == null) return;
    await db.collection('campus_events').doc(event.id).set(event.toJson(), SetOptions(merge: true));
  }

  Future<void> deleteCampusEvent(String eventId) async {
    final db = _instance;
    if (db == null) return;
    await db.collection('campus_events').doc(eventId).delete();
  }

  Future<Set<String>> fetchEventRsvps(String userId) async {
    final db = _instance;
    if (db == null) return const {};
    final snapshot = await db.collection('users').doc(userId).collection('event_rsvps').get();
    return snapshot.docs.map((d) => d.id).toSet();
  }

  Future<void> setEventRsvp({
    required String userId,
    required String eventId,
    required bool going,
  }) async {
    final db = _instance;
    if (db == null) return;
    final ref = db.collection('users').doc(userId).collection('event_rsvps').doc(eventId);
    if (going) {
      await ref.set({'eventId': eventId, 'updatedAt': FieldValue.serverTimestamp()});
    } else {
      await ref.delete();
    }
  }

  void debugLogStatus() {
    if (!kDebugMode) return;
    debugPrint('Firestore ready: ${_instance != null}');
  }
}
