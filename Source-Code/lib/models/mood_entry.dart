class MoodEntry {
  const MoodEntry({
    required this.id,
    required this.mood,
    required this.note,
    required this.createdAt,
    this.activities = const [],
  });

  final String id;
  final String mood;
  final String note;
  final DateTime createdAt;
  final List<String> activities;

  Map<String, dynamic> toJson() => {
        'id': id,
        'mood': mood,
        'note': note,
        'createdAt': createdAt.toIso8601String(),
        'activities': activities,
      };

  factory MoodEntry.fromJson(Map<String, dynamic> json) {
    return MoodEntry(
      id: json['id'] as String? ?? '',
      mood: json['mood'] as String? ?? 'Okay',
      note: json['note'] as String? ?? '',
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
      activities: (json['activities'] as List<dynamic>? ?? []).cast<String>(),
    );
  }

  MoodEntry copyWith({
    String? id,
    String? mood,
    String? note,
    DateTime? createdAt,
    List<String>? activities,
  }) {
    return MoodEntry(
      id: id ?? this.id,
      mood: mood ?? this.mood,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
      activities: activities ?? this.activities,
    );
  }
}
