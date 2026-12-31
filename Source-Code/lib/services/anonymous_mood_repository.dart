import '../core/app_constants.dart';
import '../models/mood_entry.dart';
import 'anonymous_session_service.dart';
import 'mood_storage_service.dart';

/// Bridges [AppState] to anonymous local storage plus Firestore
/// `anonymous_sessions/{uid}/mood_entries`, keeping existing check-in/history
/// screens reusable for anonymous users.
class AnonymousMoodRepository implements MoodRepository {
  AnonymousMoodRepository(
    this.sessionService, {
    MoodStorageService? local,
  }) : local = local ??
            const MoodStorageService(storageKey: AppConstants.anonymousMoodStorageKey);

  final AnonymousSessionService sessionService;
  final MoodStorageService local;

  List<MoodEntry> _previous = [];
  bool _initialized = false;

  @override
  Future<List<MoodEntry>> loadEntries() async {
    final identity = await sessionService.ensureAnonymousSession();
    final localEntries = await local.loadEntries();
    final remoteEntries = await sessionService.fetchRemoteMoodEntries(identity.uid);

    final merged = <String, MoodEntry>{
      for (final entry in localEntries) entry.id: entry,
    };
    for (final entry in remoteEntries) {
      merged[entry.id] = entry;
    }
    final sorted = merged.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    await local.saveEntries(sorted);
    _previous = sorted;
    _initialized = true;
    return sorted;
  }

  @override
  Future<void> saveEntries(List<MoodEntry> entries) async {
    if (!_initialized) {
      _previous = await local.loadEntries();
      _initialized = true;
    }
    final identity = await sessionService.ensureAnonymousSession();
    final previousIds = _previous.map((e) => e.id).toSet();
    final currentIds = entries.map((e) => e.id).toSet();

    for (final id in previousIds.difference(currentIds)) {
      await sessionService.deleteMoodEntry(uid: identity.uid, entryId: id);
    }
    for (final entry in entries.where((e) => !previousIds.contains(e.id))) {
      await sessionService.saveMoodEntry(uid: identity.uid, entry: entry);
    }
    await local.saveEntries(entries);
    _previous = entries;
  }
}
