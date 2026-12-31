import 'package:flutter_test/flutter_test.dart';

import 'package:calm_campus/services/firestore_service.dart';

void main() {
  UserProfile profile({
    String role = 'student',
    String status = 'active',
  }) {
    return UserProfile(
      uid: 'uid-1',
      name: 'Alex Doe',
      email: 'alex@campus.edu',
      role: role,
      status: status,
      createdAt: DateTime(2026, 1, 1),
    );
  }

  test('UserProfile reports role and approval status', () {
    final student = profile();
    expect(student.isStudent, isTrue);
    expect(student.isActive, isTrue);
    expect(student.isCounsellor, isFalse);
    expect(student.isAdmin, isFalse);

    final pending = profile(role: 'counsellor', status: 'pending');
    expect(pending.isCounsellor, isTrue);
    expect(pending.isPending, isTrue);
    expect(pending.isActive, isFalse);

    final rejected = profile(role: 'counsellor', status: 'rejected');
    expect(rejected.isRejected, isTrue);
    expect(rejected.isActive, isFalse);

    final admin = profile(role: 'admin');
    expect(admin.isAdmin, isTrue);
    expect(admin.isActive, isTrue);
  });

  test('UserProfile serializes role and status for Firestore', () {
    final json = profile(role: 'counsellor', status: 'pending').toJson();
    expect(json['role'], 'counsellor');
    expect(json['status'], 'pending');
    expect(json['uid'], 'uid-1');
  });
}
