import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:calm_campus/models/anonymous_identity.dart';
import 'package:calm_campus/models/counselling_request.dart';
import 'package:calm_campus/utils/validation_utils.dart';

void main() {
  test('Anonymous identity uses a pseudonym with no personal fields', () {
    final identity = AnonymousIdentity.create(uid: 'anon-uid-1', random: Random(42));
    final pattern = RegExp(r'^CC-[A-HJ-NP-Z2-9]{4}-[A-HJ-NP-Z2-9]{4}$');
    expect(identity.pseudonym, matches(pattern));

    final json = identity.toJson();
    expect(json.keys, containsAll(['uid', 'pseudonym', 'role', 'createdAt']));
    expect(json.keys, isNot(contains('email')));
    expect(json.keys, isNot(contains('name')));
    expect(json['role'], 'anonymous');

    final restored = AnonymousIdentity.fromJson(json);
    expect(restored.pseudonym, identity.pseudonym);
    expect(restored.uid, 'anon-uid-1');

    final another = AnonymousIdentity.generatePseudonym(Random(43));
    expect(another, isNot(identity.pseudonym));
    expect(another, matches(pattern));
  });

  test('Counselling request serializes pseudonym, topic, message and status', () {
    final created = DateTime(2026, 12, 31);
    final request = CounsellingRequest(
      id: 'req-1',
      uid: 'anon-uid-1',
      pseudonym: 'CC-7K2Q-9M4P',
      topic: 'Academic stress',
      message: 'I have been feeling overwhelmed with deadlines.',
      createdAt: created,
    );
    expect(request.isPending, isTrue);

    final restored = CounsellingRequest.fromJson(request.toJson());
    expect(restored.pseudonym, 'CC-7K2Q-9M4P');
    expect(restored.topic, 'Academic stress');
    expect(restored.status, 'pending');
    expect(restored.createdAt, created);

    final reviewed = restored.copyWith(status: 'reviewed');
    expect(reviewed.isPending, isFalse);
    expect(reviewed.message, request.message);
  });

  test('Counselling message validation enforces length bounds', () {
    expect(ValidationUtils.counsellingMessage('too short'), isNotNull);
    expect(ValidationUtils.counsellingMessage('I could use support with stress'), isNull);
    expect(ValidationUtils.counsellingMessage('x' * 2001), isNotNull);
  });
}
