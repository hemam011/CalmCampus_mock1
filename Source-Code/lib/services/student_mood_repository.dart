import '../models/mood_entry.dart';
import 'auth_service.dart';
import 'firestore_service.dart';
import 'mood_storage_service.dart';

/// Bridges [AppState] to local SharedPreferences plus Firestore
/// `users/{uid}/mood_entries` when a student is signed in.
class StudentMoodRepository implements MoodRepository {
  StudentMoodRepository({
    AuthService? authService,
    FirestoreService? firestoreService,
    MoodStorageService? local,
  })  : _auth = authService ?? AuthService(),
        _firestore = firestoreService ?? FirestoreService(),
        _local = local ?? const MoodStorageService();

  final AuthService _auth;
  final FirestoreService _firestore;
  final MoodStorageService _local;

  List<MoodEntry> _previous = [];
  bool _initialized = false;

  String? get _activeStudentUid {
    if (!_auth.isAvailable || !_firestore.isAvailable) return null;
    final user = _auth.currentUser;
    if (user == null || user.isAnonymous) return null;
    return user.uid;
  }

  @override
  Future<List<MoodEntry>> loadEntries() async {
    final localEntries = await _local.loadEntries();
    final uid = _activeStudentUid;
    final remoteEntries = uid == null ? const <MoodEntry>[] : await _firestore.fetchMoodEntries(uid);

    final merged = <String, MoodEntry>{
      for (final entry in localEntries) entry.id: entry,
    };
    for (final entry in remoteEntries) {
      merged[entry.id] = entry;
    }

    final sorted = merged.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    await _local.saveEntries(sorted);
    _previous = sorted;
    _initialized = true;
    return sorted;
  }

  @override
  Future<void> saveEntries(List<MoodEntry> entries) async {
    if (!_initialized) {
      _previous = await _local.loadEntries();
      _initialized = true;
    }

    final uid = _activeStudentUid;
    if (uid != null) {
      final previousIds = _previous.map((e) => e.id).toSet();
      final currentIds = entries.map((e) => e.id).toSet();

      for (final id in previousIds.difference(currentIds)) {
        await _firestore.deleteMoodEntry(userId: uid, entryId: id);
      }
      for (final entry in entries.where((e) => !previousIds.contains(e.id))) {
        await _firestore.saveMoodEntry(userId: uid, entry: entry);
      }
    }

    await _local.saveEntries(entries);
    _previous = entries;
  }
}
