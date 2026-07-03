import 'package:flutter_test/flutter_test.dart';
import 'package:astralift/core/security/input_validator.dart';

void main() {
  group('InputValidator', () {
    test('validateEmail rejects invalid addresses', () {
      expect(InputValidator.validateEmail(null), isNotNull);
      expect(InputValidator.validateEmail(''), isNotNull);
      expect(InputValidator.validateEmail('not-an-email'), isNotNull);
      expect(InputValidator.validateEmail('user@domain.com'), isNull);
    });

    test('validatePassword enforces minimum length', () {
      expect(InputValidator.validatePassword('short'), isNotNull);
      expect(InputValidator.validatePassword('longenough'), isNull);
    });

    test('validatePassword for sign up requires letter and digit', () {
      expect(
        InputValidator.validatePassword('abcdefgh', forSignUp: true),
        isNotNull,
      );
      expect(
        InputValidator.validatePassword('12345678', forSignUp: true),
        isNotNull,
      );
      expect(
        InputValidator.validatePassword('abc12345', forSignUp: true),
        isNull,
      );
    });

    test('validateDisplayName requires first and last name', () {
      expect(InputValidator.validateDisplayName('Ali'), isNotNull);
      expect(InputValidator.validateDisplayName('Ali Veli'), isNull);
    });

    test('clamp helpers enforce safe ranges', () {
      expect(InputValidator.clampWeight(999), 500);
      expect(InputValidator.clampReps(0), 1);
      expect(InputValidator.clampBodyWeight(10), 30);
      expect(InputValidator.clampBodyWeight(999), 350);
      expect(InputValidator.clampHeight(50), 100);
    });

    test('sanitizeDisplayName trims extra whitespace', () {
      expect(
        InputValidator.sanitizeDisplayName('  Ali   Veli  '),
        'Ali Veli',
      );
    });
  });
}
