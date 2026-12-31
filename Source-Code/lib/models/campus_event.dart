class CampusEvent {
  const CampusEvent({
    required this.id,
    required this.title,
    required this.location,
    required this.dateLabel,
    required this.category,
    required this.description,
    this.isRsvped = false,
  });

  final String id;
  final String title;
  final String location;
  final String dateLabel;
  final String category;
  final String description;
  final bool isRsvped;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'location': location,
        'dateLabel': dateLabel,
        'category': category,
        'description': description,
      };

  factory CampusEvent.fromJson(Map<String, dynamic> json, {bool isRsvped = false}) {
    return CampusEvent(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      location: json['location'] as String? ?? '',
      dateLabel: json['dateLabel'] as String? ?? '',
      category: json['category'] as String? ?? 'Community',
      description: json['description'] as String? ?? '',
      isRsvped: isRsvped,
    );
  }

  CampusEvent copyWith({bool? isRsvped}) {
    return CampusEvent(
      id: id,
      title: title,
      location: location,
      dateLabel: dateLabel,
      category: category,
      description: description,
      isRsvped: isRsvped ?? this.isRsvped,
    );
  }
}
