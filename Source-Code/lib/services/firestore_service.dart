import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/mood_entry.dart';
import 'firebase_bootstrap.dart';

/// Firestore data access for mood check-ins.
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

  CollectionReference<Map<String, dynamic>>? _entriesCollection(String userId) {
    final db = _instance;
    if (db == null) return null;
    return db.collection('users').doc(userId).collection('mood_entries');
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
