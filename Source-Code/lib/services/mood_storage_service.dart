import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/app_constants.dart';
import '../models/mood_entry.dart';

/// Storage contract used by [AppState] so student and anonymous modes can
/// keep separate local/remote persistence without duplicating UI logic.
abstract class MoodRepository {
  Future<List<MoodEntry>> loadEntries();
  Future<void> saveEntries(List<MoodEntry> entries);
}

class MoodStorageService implements MoodRepository {
  const MoodStorageService({this.storageKey = AppConstants.moodStorageKey});

  final String storageKey;

  @override
  Future<List<MoodEntry>> loadEntries() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(MoodEntry.fromJson)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<void> saveEntries(List<MoodEntry> entries) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = jsonEncode(entries.map((e) => e.toJson()).toList());
    await prefs.setString(storageKey, raw);
  }
}
