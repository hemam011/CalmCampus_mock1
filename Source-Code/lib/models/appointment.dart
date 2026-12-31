class CampusAppointment {
  const CampusAppointment({
    required this.id,
    required this.topic,
    required this.slotLabel,
    required this.mode,
    required this.createdAt,
    this.studentId = '',
    this.dateLabel = '',
    this.counsellorId = '',
    this.counsellorName = '',
    this.notes = '',
    this.status = 'pending',
    this.meetingLink = '',
    this.participantIds = const [],
  });

  final String id;
  final String studentId;
  final String topic;
  final String dateLabel;
  final String slotLabel;
  final String mode; // Online | Offline
  final String counsellorId;
  final String counsellorName;
  final String notes;
  final String status; // pending | confirmed | rescheduled | completed | cancelled | upcoming
  final String meetingLink;
  final List<String> participantIds;
  final DateTime createdAt;

  bool get isUpcoming => status != 'cancelled' && status != 'completed';
  bool get isOnline => mode == 'Online';

  String get statusLabel {
    switch (status) {
      case 'confirmed':
        return 'Confirmed';
      case 'rescheduled':
        return 'Rescheduled';
      case 'completed':
        return 'Completed';
      case 'cancelled':
        return 'Cancelled';
      default:
        return 'Pending';
    }
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'studentId': studentId,
        'topic': topic,
        'dateLabel': dateLabel,
        'slotLabel': slotLabel,
        'mode': mode,
        'counsellorId': counsellorId,
        'counsellorName': counsellorName,
        'notes': notes,
        'status': status,
        'meetingLink': meetingLink,
        'participantIds': participantIds.isNotEmpty
            ? participantIds
            : [
                if (studentId.isNotEmpty) studentId,
                if (counsellorId.isNotEmpty) counsellorId,
              ],
        'createdAt': createdAt.toIso8601String(),
      };

  factory CampusAppointment.fromJson(Map<String, dynamic> json) {
    final studentId = json['studentId'] as String? ?? '';
    final counsellorId = json['counsellorId'] as String? ?? '';
    final rawParticipants = (json['participantIds'] as List<dynamic>?)?.cast<String>();
    return CampusAppointment(
      id: json['id'] as String? ?? '',
      studentId: studentId,
      topic: json['topic'] as String? ?? 'General wellness',
      dateLabel: json['dateLabel'] as String? ?? '',
      slotLabel: json['slotLabel'] as String? ?? '10:00 AM',
      mode: json['mode'] as String? ?? 'Online',
      counsellorId: counsellorId,
      counsellorName: json['counsellorName'] as String? ?? '',
      notes: json['notes'] as String? ?? '',
      status: json['status'] as String? ?? 'pending',
      meetingLink: json['meetingLink'] as String? ?? '',
      participantIds: rawParticipants ??
          [
            if (studentId.isNotEmpty) studentId,
            if (counsellorId.isNotEmpty) counsellorId,
          ],
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
    );
  }

  CampusAppointment copyWith({
    String? id,
    String? studentId,
    String? dateLabel,
    String? slotLabel,
    String? mode,
    String? status,
    String? meetingLink,
    List<String>? participantIds,
  }) {
    return CampusAppointment(
      id: id ?? this.id,
      studentId: studentId ?? this.studentId,
      topic: topic,
      dateLabel: dateLabel ?? this.dateLabel,
      slotLabel: slotLabel ?? this.slotLabel,
      mode: mode ?? this.mode,
      counsellorId: counsellorId,
      counsellorName: counsellorName,
      notes: notes,
      status: status ?? this.status,
      meetingLink: meetingLink ?? this.meetingLink,
      participantIds: participantIds ?? this.participantIds,
      createdAt: createdAt,
    );
  }
}
