class CounsellorProfile {
  const CounsellorProfile({
    required this.uid,
    required this.name,
    required this.qualifications,
    required this.expertise,
    required this.availability,
    required this.bookingModes,
    this.bio = '',
    this.status = 'active',
  });

  final String uid;
  final String name;
  final String qualifications;
  final List<String> expertise;
  final List<String> availability;
  final List<String> bookingModes;
  final String bio;
  final String status; // active | pending | rejected

  bool get isApproved => status == 'active';

  Map<String, dynamic> toJson() => {
        'uid': uid,
        'name': name,
        'qualifications': qualifications,
        'expertise': expertise,
        'availability': availability,
        'bookingModes': bookingModes,
        'bio': bio,
        'status': status,
      };

  factory CounsellorProfile.fromJson(Map<String, dynamic> json) {
    return CounsellorProfile(
      uid: json['uid'] as String? ?? '',
      name: json['name'] as String? ?? 'Campus Counsellor',
      qualifications: json['qualifications'] as String? ?? 'Licensed Campus Counsellor',
      expertise: (json['expertise'] as List<dynamic>? ?? const ['General support', 'Academic stress'])
          .cast<String>(),
      availability: (json['availability'] as List<dynamic>? ?? const ['Tomorrow · 10:00 AM', 'Fri · 11:00 AM'])
          .cast<String>(),
      bookingModes: (json['bookingModes'] as List<dynamic>? ?? const ['In-person', 'Video'])
          .cast<String>(),
      bio: json['bio'] as String? ?? '',
      status: json['status'] as String? ?? 'active',
    );
  }
}
