import 'package:material_ui/material_ui.dart';

import '../models/mood_entry.dart';
import '../services/mood_storage_service.dart';

class AppState extends ChangeNotifier {
  AppState({MoodRepository? repository})
      : _repository = repository ?? const MoodStorageService();

  final MoodRepository _repository;

  final List<MoodEntry> _entries = [];
  bool _isLoading = true;

  List<MoodEntry> get entries => List.unmodifiable(_entries);
  bool get isLoading => _isLoading;

  MoodEntry? get latestEntry => _entries.isEmpty ? null : _entries.first;

  Future<void> load() async {
    _isLoading = true;
    notifyListeners();
    final loaded = await _repository.loadEntries();
    _entries
      ..clear()
      ..addAll(loaded);
    _isLoading = false;
    notifyListeners();
  }

  Future<void> addEntry(MoodEntry entry) async {
    _entries.insert(0, entry);
    notifyListeners();
    await _repository.saveEntries(_entries);
  }

  Future<void> deleteEntry(String id) async {
    _entries.removeWhere((e) => e.id == id);
    notifyListeners();
    await _repository.saveEntries(_entries);
  }

  Map<String, int> get moodCounts {
    final counts = <String, int>{};
    for (final entry in _entries) {
      counts[entry.mood] = (counts[entry.mood] ?? 0) + 1;
    }
    return counts;
  }
}

class AppStateScope extends InheritedNotifier<AppState> {
  const AppStateScope({
    super.key,
    required AppState notifier,
    required super.child,
  }) : super(notifier: notifier);

  static AppState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppStateScope>();
    assert(scope != null, 'AppStateScope not found in context');
    return scope!.notifier!;
  }

  static AppState read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppStateScope>();
    assert(scope != null, 'AppStateScope not found in context');
    return scope!.notifier!;
  }
}
