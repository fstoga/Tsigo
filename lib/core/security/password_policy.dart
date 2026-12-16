/// Password strength classification for client-side account signup guidance.
enum PasswordStrength { weak, fair, strong }

/// Evaluation result returned by [PasswordPolicy.evaluate].
final class PasswordEvaluation {
  const PasswordEvaluation({
    required this.strength,
    required this.isAcceptable,
    required this.meetsMinLength,
    required this.hasMixedCase,
    required this.hasDigitOrSymbol,
    required this.isCommonPassword,
  });

  final PasswordStrength strength;

  /// `true` when the password satisfies Tsigo's minimum security baseline.
  final bool isAcceptable;

  final bool meetsMinLength;
  final bool hasMixedCase;
  final bool hasDigitOrSymbol;
  final bool isCommonPassword;
}

/// Enforces a pragmatic, NIST SP 800-63B-aligned password policy for email
/// sign-ups without relying on arbitrary frustrating rules.
abstract final class PasswordPolicy {
  static const int minLength = 10;
  static const int passphraseLength = 16;

  static final RegExp _upper = RegExp(r'[A-Z]');
  static final RegExp _lower = RegExp(r'[a-z]');
  static final RegExp _digitOrSymbol = RegExp(r'[^A-Za-z]');

  static const Set<String> _commonPasswords = <String>{
    'password123',
    'password1234',
    '1234567890',
    '12345678901',
    'qwerty1234',
    'qwerty12345',
    'admin12345',
    'letmein123',
    'contraseña1',
    'contrasena1',
  };

  /// Evaluates [password] and returns actionable security indicators.
  static PasswordEvaluation evaluate(String password) {
    final trimmedLower = password.trim().toLowerCase();
    final isCommon = _commonPasswords.contains(trimmedLower);
    final meetsLength = password.length >= minLength;
    final hasMixedCase = _upper.hasMatch(password) && _lower.hasMatch(password);
    final hasDigitOrSymbol = _digitOrSymbol.hasMatch(password);
    final isLongPassphrase = password.length >= passphraseLength && !isCommon;

    final isAcceptable =
        meetsLength &&
        !isCommon &&
        (isLongPassphrase || (hasMixedCase && hasDigitOrSymbol));

    final PasswordStrength strength;
    if (!meetsLength || isCommon) {
      strength = PasswordStrength.weak;
    } else if (isLongPassphrase ||
        (password.length >= 12 && hasMixedCase && hasDigitOrSymbol)) {
      strength = PasswordStrength.strong;
    } else if (hasMixedCase || hasDigitOrSymbol) {
      strength = PasswordStrength.fair;
    } else {
      strength = PasswordStrength.weak;
    }

    return PasswordEvaluation(
      strength: strength,
      isAcceptable: isAcceptable,
      meetsMinLength: meetsLength,
      hasMixedCase: hasMixedCase,
      hasDigitOrSymbol: hasDigitOrSymbol,
      isCommonPassword: isCommon,
    );
  }
}
