class CounsellingRequest {
  const CounsellingRequest({
    required this.id,
    required this.pseudonym,
    required this.topic,
    required this.message,
    required this.createdAt,
    this.uid = '',
    this.status = 'pending',
  });

  final String id;
  final String uid;
  final String pseudonym;
  final String topic;
  final String message;
  final String status; // pending | reviewed
  final DateTime createdAt;

  bool get isPending => status == 'pending';

  Map<String, dynamic> toJson() => {
        'id': id,
        'uid': uid,
        'pseudonym': pseudonym,
        'topic': topic,
        'message': message,
        'status': status,
        'createdAt': createdAt.toIso8601String(),
      };

  factory CounsellingRequest.fromJson(Map<String, dynamic> json) {
    return CounsellingRequest(
      id: json['id'] as String? ?? '',
      uid: json['uid'] as String? ?? '',
      pseudonym: json['pseudonym'] as String? ?? '',
      topic: json['topic'] as String? ?? 'General support',
      message: json['message'] as String? ?? '',
      status: json['status'] as String? ?? 'pending',
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
    );
  }

  CounsellingRequest copyWith({
    String? id,
    String? status,
  }) {
    return CounsellingRequest(
      id: id ?? this.id,
      uid: uid,
      pseudonym: pseudonym,
      topic: topic,
      message: message,
      status: status ?? this.status,
      createdAt: createdAt,
    );
  }
}
