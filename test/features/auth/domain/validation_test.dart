import 'package:aqdy/features/auth/domain/entities/profile.dart';
import 'package:aqdy/features/auth/domain/validation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('validateEmail', () {
    test('empty is required', () {
      expect(validateEmail(''), FieldError.required);
      expect(validateEmail('   '), FieldError.required);
    });

    test('malformed is invalid', () {
      expect(validateEmail('user'), FieldError.invalidEmail);
      expect(validateEmail('user@'), FieldError.invalidEmail);
      expect(validateEmail('user@site'), FieldError.invalidEmail);
      expect(validateEmail('a b@site.com'), FieldError.invalidEmail);
    });

    test('well formed passes, surrounding spaces ignored', () {
      expect(validateEmail('user@example.com'), isNull);
      expect(validateEmail(' user@example.com '), isNull);
    });
  });

  group('validatePassword', () {
    test('empty is required', () {
      expect(validatePassword(''), FieldError.required);
    });

    test('under 6 characters is too short', () {
      expect(validatePassword('12345'), FieldError.passwordTooShort);
    });

    test('6 characters passes', () {
      expect(validatePassword('123456'), isNull);
    });
  });

  group('validateFullName', () {
    test('blank is required', () {
      expect(validateFullName(''), FieldError.required);
      expect(validateFullName('  '), FieldError.required);
    });

    test('a name passes', () {
      expect(validateFullName('Sara Ali'), isNull);
    });
  });

  group('validateGender', () {
    test('null is required', () {
      expect(validateGender(null), FieldError.genderRequired);
    });

    test('a choice passes', () {
      expect(validateGender(Gender.female), isNull);
    });
  });

  group('validateAge / parseAge', () {
    test('empty is required', () {
      expect(validateAge(''), FieldError.required);
    });

    test('not a whole number or out of 13-120 is out of range', () {
      for (final input in ['abc', '12', '121', '20.5', '-20']) {
        expect(validateAge(input), FieldError.ageOutOfRange, reason: input);
      }
    });

    test('13 and 120 pass and parse', () {
      expect(validateAge('13'), isNull);
      expect(validateAge(' 120 '), isNull);
      expect(parseAge(' 120 '), 120);
    });
  });
}
