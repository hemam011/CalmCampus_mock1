import 'dart:math';

/// A pseudonymous identity for anonymous CalmCampus sessions.
/// Contains no name, email, phone number, or other personally identifying data.
class AnonymousIdentity {
  const AnonymousIdentity({
    required this.uid,
    required this.pseudonym,
    required this.createdAt,
  });

  final String uid;
  final String pseudonym;
  final DateTime createdAt;

  static const _alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

  /// Generates a readable, non-identifying code such as `CC-7K2Q-9M4P`.
  static String generatePseudonym([Random? random]) {
    final rng = random ?? Random.secure();
    String block() => String.fromCharCodes(
          List<int>.generate(4, (_) => _alphabet.codeUnitAt(rng.nextInt(_alphabet.length))),
        );
    return 'CC-${block()}-${block()}';
  }

  factory AnonymousIdentity.create({required String uid, Random? random}) {
    return AnonymousIdentity(
      uid: uid,
      pseudonym: generatePseudonym(random),
      createdAt: DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'uid': uid,
        'pseudonym': pseudonym,
        'role': 'anonymous',
        'createdAt': createdAt.toIso8601String(),
      };

  factory AnonymousIdentity.fromJson(Map<String, dynamic> json) {
    return AnonymousIdentity(
      uid: json['uid'] as String? ?? '',
      pseudonym: json['pseudonym'] as String? ?? '',
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
    );
  }
}
