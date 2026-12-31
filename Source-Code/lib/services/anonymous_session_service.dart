import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/app_constants.dart';
import '../models/anonymous_identity.dart';
import '../models/counselling_request.dart';
import '../models/mood_entry.dart';
import 'auth_service.dart';
import 'firestore_service.dart';

/// Manages Firebase anonymous authentication, pseudonymous IDs, and local
/// caching so anonymous mood check-ins and counselling requests keep working
/// when Firebase is not configured or the device is offline.
class AnonymousSessionService {
  AnonymousSessionService({
    AuthService? authService,
    FirestoreService? firestoreService,
  })  : _auth = authService ?? AuthService(),
        _firestore = firestoreService ?? FirestoreService();

  final AuthService _auth;
  final FirestoreService _firestore;

  bool get isFirebaseBacked => _firestore.isAvailable && _auth.isAvailable;

  Future<AnonymousIdentity> ensureAnonymousSession() async {
    final prefs = await SharedPreferences.getInstance();

    if (isFirebaseBacked) {
      User? user = _auth.currentUser;
      if (user == null || !user.isAnonymous) {
        final cred = await _auth.signInAnonymously();
        user = cred?.user;
      }
      if (user != null) {
        var identity = await _firestore.fetchAnonymousIdentity(user.uid);
        if (identity == null) {
          identity = AnonymousIdentity.create(uid: user.uid);
          await _firestore.createAnonymousIdentity(identity);
        }
        await _cacheIdentity(prefs, identity);
        return identity;
      }
    }

    final cached = prefs.getString(AppConstants.anonymousIdentityKey);
    if (cached != null && cached.isNotEmpty) {
      try {
        return AnonymousIdentity.fromJson(jsonDecode(cached) as Map<String, dynamic>);
      } catch (_) {
        // Fall through and issue a fresh pseudonymous ID.
      }
    }
    final identity = AnonymousIdentity.create(uid: 'local-anonymous');
    await _cacheIdentity(prefs, identity);
    return identity;
  }

  Future<AnonymousIdentity?> cachedIdentity() async {
    final prefs = await SharedPreferences.getInstance();
    final cached = prefs.getString(AppConstants.anonymousIdentityKey);
    if (cached == null || cached.isEmpty) return null;
    try {
      return AnonymousIdentity.fromJson(jsonDecode(cached) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<List<MoodEntry>> fetchRemoteMoodEntries(String uid) {
    if (!isFirebaseBacked || uid == 'local-anonymous') return Future.value(const []);
    return _firestore.fetchAnonymousMoodEntries(uid);
  }

  Future<void> saveMoodEntry({required String uid, required MoodEntry entry}) async {
    if (!isFirebaseBacked || uid == 'local-anonymous') return;
    await _firestore.saveAnonymousMoodEntry(uid: uid, entry: entry);
  }

  Future<void> deleteMoodEntry({required String uid, required String entryId}) async {
    if (!isFirebaseBacked || uid == 'local-anonymous') return;
    await _firestore.deleteAnonymousMoodEntry(uid: uid, entryId: entryId);
  }

  Future<CounsellingRequest> submitRequest({
    required AnonymousIdentity identity,
    required String topic,
    required String message,
  }) async {
    var request = CounsellingRequest(
      id: 'req-${DateTime.now().microsecondsSinceEpoch}',
      uid: identity.uid,
      pseudonym: identity.pseudonym,
      topic: topic.trim(),
      message: message.trim(),
      createdAt: DateTime.now(),
    );

    if (isFirebaseBacked) {
      final docId = await _firestore.createCounsellingRequest(request);
      if (docId.isNotEmpty) request = request.copyWith(id: docId);
    }

    final requests = await _loadLocalRequests();
    requests.removeWhere((r) => r.id == request.id);
    requests.insert(0, request);
    await _saveLocalRequests(requests);
    return request;
  }

  Future<List<CounsellingRequest>> loadRequests(AnonymousIdentity identity) async {
    final local = await _loadLocalRequests();
    final merged = <String, CounsellingRequest>{
      for (final r in local)
        if (r.uid == identity.uid || r.pseudonym == identity.pseudonym) r.id: r,
    };

    if (isFirebaseBacked && identity.uid != 'local-anonymous') {
      final remote = await _firestore.fetchCounsellingRequests(uid: identity.uid);
      for (final r in remote) {
        merged[r.id] = r;
      }
    }

    final result = merged.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    await _saveLocalRequests(result);
    return result;
  }

  /// Leaves anonymous mode and removes local anonymous data from this device.
  Future<void> endAnonymousSession() async {
    await _auth.signOut();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(AppConstants.anonymousIdentityKey);
    await prefs.remove(AppConstants.anonymousMoodStorageKey);
    await prefs.remove(AppConstants.anonymousRequestsStorageKey);
  }

  Future<void> _cacheIdentity(SharedPreferences prefs, AnonymousIdentity identity) async {
    await prefs.setString(AppConstants.anonymousIdentityKey, jsonEncode(identity.toJson()));
  }

  Future<List<CounsellingRequest>> _loadLocalRequests() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(AppConstants.anonymousRequestsStorageKey);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(CounsellingRequest.fromJson)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Future<void> _saveLocalRequests(List<CounsellingRequest> requests) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      AppConstants.anonymousRequestsStorageKey,
      jsonEncode(requests.map((r) => r.toJson()).toList()),
    );
  }
}
