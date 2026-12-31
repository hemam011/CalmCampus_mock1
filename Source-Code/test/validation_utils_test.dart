import 'package:flutter_test/flutter_test.dart';

import 'package:calm_campus/utils/validation_utils.dart';

void main() {
  test('email validation accepts valid addresses', () {
    expect(ValidationUtils.email('student@campus.edu'), isNull);
    expect(ValidationUtils.email('bad-email'), isNotNull);
    expect(ValidationUtils.email(''), isNotNull);
  });

  test('registration password validation requires length, letter and number', () {
    expect(ValidationUtils.password('Calm2026'), isNull);
    expect(ValidationUtils.password('short'), isNotNull);
    expect(ValidationUtils.password('lettersonly'), isNotNull);
    expect(ValidationUtils.password('12345678'), isNotNull);
  });

  test('name validation checks non-empty and minimum length', () {
    expect(ValidationUtils.name('A'), isNotNull);
    expect(ValidationUtils.name('Ava'), isNull);
  });

  test('authError maps Firebase auth codes to friendly messages', () {
    expect(ValidationUtils.authError('FirebaseAuthException(weak-password)'), contains('too weak'));
    expect(ValidationUtils.authError('FirebaseAuthException(email-already-in-use)'), contains('already registered'));
    expect(ValidationUtils.authError('FirebaseAuthException(invalid-credential)'), contains('Incorrect'));
  });
}
