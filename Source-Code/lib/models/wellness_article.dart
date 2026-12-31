class WellnessArticle {
  const WellnessArticle({
    required this.id,
    required this.title,
    required this.category,
    required this.summary,
    required this.content,
    required this.readTime,
    required this.updatedAt,
  });

  static const categories = [
    'Stress',
    'Relationships',
    'Anxiety',
    'Self-care',
  ];

  final String id;
  final String title;
  final String category; // Stress | Relationships | Anxiety | Self-care
  final String summary;
  final String content;
  final String readTime;
  final DateTime updatedAt;

  bool matchesQuery(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return title.toLowerCase().contains(q) ||
        category.toLowerCase().contains(q) ||
        summary.toLowerCase().contains(q) ||
        content.toLowerCase().contains(q);
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'category': category,
        'summary': summary,
        'content': content,
        'readTime': readTime,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory WellnessArticle.fromJson(Map<String, dynamic> json) {
    return WellnessArticle(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      category: json['category'] as String? ?? 'Self-care',
      summary: json['summary'] as String? ?? '',
      content: json['content'] as String? ?? '',
      readTime: json['readTime'] as String? ?? '3 min read',
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? DateTime.now(),
    );
  }

  WellnessArticle copyWith({
    String? id,
    String? title,
    String? category,
    String? summary,
    String? content,
    String? readTime,
    DateTime? updatedAt,
  }) {
    return WellnessArticle(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      summary: summary ?? this.summary,
      content: content ?? this.content,
      readTime: readTime ?? this.readTime,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
