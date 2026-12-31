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
    required this.createdAt,
  });

  final String uid;
  final String name;
  final String email;
  final String role;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
        'uid': uid,
        'name': name,
        'email': email,
        'role': role,
        'createdAt': Timestamp.fromDate(createdAt),
      };

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final created = json['createdAt'];
    return UserProfile(
      uid: json['uid'] as String? ?? '',
      name: json['name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      role: json['role'] as String? ?? 'student',
      createdAt: created is Timestamp ? created.toDate() : DateTime.now(),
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
    if (!snapshot.exists || snapshot.data() == null) return null;
    return UserProfile.fromJson(snapshot.data()!);
  }

  Stream<UserProfile?> watchProfile(String userId) {
    final doc = _profileDoc(userId);
    if (doc == null) return const Stream<UserProfile?>.empty();
    return doc.snapshots().map((snapshot) => snapshot.exists && snapshot.data() != null
        ? UserProfile.fromJson(snapshot.data()!)
        : null);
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
