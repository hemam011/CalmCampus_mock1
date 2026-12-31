import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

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
      createdAt: created is Timestamp ? created.toDate() : DateTime.tryParse(created?.toString() ?? '') ?? DateTime.now(),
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
    final items = snapshot.docs.map((d) => UserProfile.fromJson(d.data())).toList();
    items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return items;
  }

  Future<void> updateCounsellorStatus({required String uid, required String status}) async {
    final doc = _profileDoc(uid);
    if (doc == null) return;
    await doc.set({'status': status, 'updatedAt': FieldValue.serverTimestamp()}, SetOptions(merge: true));
  }

  Future<void> saveMoodEntry({required String userId, required MoodEntry entry}) async {
    final col = _entriesCollection(userId);
    if (col == null) return;
    await col.doc(entry.id).set(entry.toJson(), SetOptions(merge: true));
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
    return col.orderBy('createdAt', descending: true).snapshots().map(
          (snapshot) => snapshot.docs.map((d) => MoodEntry.fromJson(d.data())).toList(),
        );
  }

  void debugLogStatus() {
    if (!kDebugMode) return;
    debugPrint('Firestore ready: ${_instance != null}');
  }
}
