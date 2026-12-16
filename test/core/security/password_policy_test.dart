import 'package:flutter_test/flutter_test.dart';
import 'package:tsigo/core/security/password_policy.dart';

void main() {
  group('PasswordPolicy', () {
    test('rejects short and common passwords', () {
      expect(PasswordPolicy.evaluate('Ab1!short').isAcceptable, isFalse);
      expect(PasswordPolicy.evaluate('1234567890').isCommonPassword, isTrue);
      expect(PasswordPolicy.evaluate('1234567890').isAcceptable, isFalse);
      expect(PasswordPolicy.evaluate('password123').isAcceptable, isFalse);
    });

    test('accepts strong mixed passwords', () {
      final result = PasswordPolicy.evaluate('TsigoHabit#2026');
      expect(result.isAcceptable, isTrue);
      expect(result.strength, PasswordStrength.strong);
    });

    test('accepts long NIST-style passphrases even without symbols', () {
      final result = PasswordPolicy.evaluate('correct horse battery staple');
      expect(result.isAcceptable, isTrue);
      expect(result.strength, PasswordStrength.strong);
    });

    test('marks 10-char lowercase-only password as weak and unacceptable', () {
      final result = PasswordPolicy.evaluate('abcdefghij');
      expect(result.meetsMinLength, isTrue);
      expect(result.isAcceptable, isFalse);
      expect(result.strength, PasswordStrength.weak);
    });
  });
}
