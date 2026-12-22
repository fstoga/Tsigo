import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tsigo/app/providers/settings_provider.dart';
import 'package:tsigo/app/theme.dart';
import 'package:tsigo/core/l10n/app_strings.dart';
import 'package:tsigo/core/security/password_policy.dart';
import 'package:tsigo/features/auth/presentation/providers/auth_provider.dart';

/// Result returned when [EmailAuthDialog] closes.
enum EmailAuthOutcome { signedIn, needsEmailConfirmation, cancelled }

/// Unified, reusable email/password authentication modal shared by Onboarding,
/// HabitsScreen, and Settings (DRY).
///
/// Features inline error & success feedback inside the modal, show/hide
/// password toggle, NIST-aligned password strength meter on sign-up, and
/// in-app 6-digit OTP password recovery (works reliably on iPhone PWA even
/// when Gmail opens links in another browser).
class EmailAuthDialog extends ConsumerStatefulWidget {
  const EmailAuthDialog({
    super.key,
    required this.strings,
    required this.isSignUp,
  });

  final AppStrings strings;
  final bool isSignUp;

  static Future<EmailAuthOutcome> show(
    BuildContext context, {
    required AppStrings strings,
    required bool isSignUp,
  }) async {
    final result = await showDialog<EmailAuthOutcome>(
      context: context,
      builder: (context) =>
          EmailAuthDialog(strings: strings, isSignUp: isSignUp),
    );
    return result ?? EmailAuthOutcome.cancelled;
  }

  @override
  ConsumerState<EmailAuthDialog> createState() => _EmailAuthDialogState();
}

class _EmailAuthDialogState extends ConsumerState<EmailAuthDialog> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();

  bool _submitting = false;
  bool _obscurePassword = true;
  bool _recoveryCodeMode = false;
  String? _errorMessage;
  String? _infoMessage;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _codeCtrl.dispose();
    super.dispose();
  }

  String _friendlyError(Object error) {
    final strings = widget.strings;
    final raw = error is AuthException ? error.message : '$error';
    final lower = raw.toLowerCase();

    if (lower.contains('invalid login credentials') ||
        lower.contains('invalid_credentials')) {
      return strings.invalidCredentialsError;
    }
    if (lower.contains('token has expired') ||
        lower.contains('otp_expired') ||
        lower.contains('invalid token') ||
        lower.contains('invalid otp')) {
      return strings.invalidRecoveryCodeError;
    }
    if (lower.contains('email not confirmed')) {
      return strings.emailNotConfirmedError;
    }
    if (lower.contains('already registered') ||
        lower.contains('already exists')) {
      return strings.userAlreadyExistsError;
    }
    if (lower.contains('rate limit') || lower.contains('too many')) {
      return strings.rateLimitError;
    }
    if (lower.contains('invalid email') ||
        lower.contains('unable to validate')) {
      return strings.invalidEmailError;
    }
    return raw;
  }

  Future<void> _submit() async {
    if (_recoveryCodeMode) {
      await _verifyRecoveryCode();
      return;
    }

    final email = _emailCtrl.text.trim();
    final password = _passCtrl.text;
    final strings = widget.strings;

    if (email.isEmpty || !email.contains('@')) {
      setState(() {
        _errorMessage = strings.invalidEmailError;
        _infoMessage = null;
      });
      return;
    }

    if (widget.isSignUp) {
      final evaluation = PasswordPolicy.evaluate(password);
      if (!evaluation.isAcceptable) {
        setState(() {
          _errorMessage = evaluation.isCommonPassword
              ? strings.passwordTooCommon
              : strings.passwordRequirements;
          _infoMessage = null;
        });
        return;
      }
    } else if (password.isEmpty) {
      setState(() {
        _errorMessage = strings.invalidCredentialsError;
        _infoMessage = null;
      });
      return;
    }

    setState(() {
      _submitting = true;
      _errorMessage = null;
      _infoMessage = null;
    });

    try {
      final auth = ref.read(authActionsProvider);
      if (widget.isSignUp) {
        final needsConfirmation = await auth.signUpWithEmail(
          email: email,
          password: password,
        );
        if (mounted) {
          Navigator.of(context).pop(
            needsConfirmation
                ? EmailAuthOutcome.needsEmailConfirmation
                : EmailAuthOutcome.signedIn,
          );
        }
      } else {
        await auth.signInWithEmail(email: email, password: password);
        if (mounted) {
          Navigator.of(context).pop(EmailAuthOutcome.signedIn);
        }
      }
    } on Object catch (error) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _errorMessage = _friendlyError(error);
        });
      }
    }
  }

  Future<void> _resetPassword() async {
    final email = _emailCtrl.text.trim();
    final strings = widget.strings;

    if (email.isEmpty || !email.contains('@')) {
      setState(() {
        _errorMessage = strings.enterEmailFirst;
        _infoMessage = null;
      });
      return;
    }

    setState(() {
      _submitting = true;
      _errorMessage = null;
      _infoMessage = null;
    });

    try {
      await ref.read(authActionsProvider).sendPasswordReset(email);
      if (mounted) {
        setState(() {
          _submitting = false;
          _infoMessage = strings.passwordResetSent;
        });
      }
    } on Object catch (error) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _errorMessage = _friendlyError(error);
        });
      }
    }
  }

  Future<void> _verifyRecoveryCode() async {
    final email = _emailCtrl.text.trim();
    final code = _codeCtrl.text.trim();
    final strings = widget.strings;

    if (code.length < 6) {
      setState(() {
        _errorMessage = strings.invalidRecoveryCodeError;
      });
      return;
    }

    setState(() {
      _submitting = true;
      _errorMessage = null;
    });

    try {
      await ref
          .read(authActionsProvider)
          .verifyPasswordResetCode(email: email, code: code);
      ref.read(passwordRecoveryProvider.notifier).enterRecovery();
      ref.read(showSignInScreenProvider.notifier).close();
      if (mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } on Object catch (error) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _errorMessage = _friendlyError(error);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = widget.strings;
    final tokens = context.tsigoColors;
    final evaluation = PasswordPolicy.evaluate(_passCtrl.text);
    final showMeter = widget.isSignUp && _passCtrl.text.isNotEmpty;

    final (
      Color barColor,
      double progress,
      String label,
    ) = switch (evaluation.strength) {
      PasswordStrength.weak => (
        const Color(0xFFFF5A6E),
        0.33,
        evaluation.isCommonPassword
            ? strings.passwordTooCommon
            : strings.passwordWeak,
      ),
      PasswordStrength.fair => (
        const Color(0xFFF5B800),
        0.66,
        strings.passwordFair,
      ),
      PasswordStrength.strong => (
        const Color(0xFF10D98E),
        1.0,
        strings.passwordStrong,
      ),
    };

    return AlertDialog(
      title: Text(
        _recoveryCodeMode
            ? strings.recoveryCodeTitle
            : widget.isSignUp
            ? strings.signUpEmail
            : strings.signInEmail,
      ),
      content: SizedBox(
        width: 390,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_errorMessage != null) ...[
                _InlineBanner(
                  message: _errorMessage!,
                  icon: Icons.error_outline_rounded,
                  color: const Color(0xFFFF5A6E),
                ),
                const SizedBox(height: 14),
              ],
              if (_infoMessage != null) ...[
                _InlineBanner(
                  message: _infoMessage!,
                  icon: Icons.check_circle_outline_rounded,
                  color: const Color(0xFF10D98E),
                ),
                const SizedBox(height: 14),
              ],
              if (_recoveryCodeMode) ...[
                TextField(
                  key: const Key('recovery-otp-field'),
                  controller: _codeCtrl,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  autofocus: true,
                  maxLength: 8,
                  onSubmitted: (_) => unawaited(_verifyRecoveryCode()),
                  onChanged: (_) => setState(() => _errorMessage = null),
                  decoration: InputDecoration(
                    labelText: strings.recoveryCodeLabel,
                    hintText: '123456',
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _submitting
                        ? null
                        : () => unawaited(_resetPassword()),
                    child: Text(
                      strings.resendCodeAction,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ),
              ] else ...[
                TextField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofocus: true,
                  onChanged: (_) {
                    if (_errorMessage != null || _infoMessage != null) {
                      setState(() {
                        _errorMessage = null;
                        _infoMessage = null;
                      });
                    }
                  },
                  decoration: InputDecoration(labelText: strings.emailLabel),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _passCtrl,
                  obscureText: _obscurePassword,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => unawaited(_submit()),
                  onChanged: (_) => setState(() => _errorMessage = null),
                  decoration: InputDecoration(
                    labelText: strings.passwordLabel,
                    suffixIcon: IconButton(
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: 20,
                        color: tokens.mutedText,
                      ),
                    ),
                  ),
                ),
                if (!widget.isSignUp) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: _submitting
                              ? null
                              : () => unawaited(
                                  ref
                                      .read(appSettingsProvider.notifier)
                                      .setKeepSignedIn(
                                        value: !ref
                                            .read(appSettingsProvider)
                                            .keepSignedIn,
                                      ),
                                ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Checkbox(
                                value: ref
                                    .watch(appSettingsProvider)
                                    .keepSignedIn,
                                onChanged: _submitting
                                    ? null
                                    : (checked) => unawaited(
                                        ref
                                            .read(appSettingsProvider.notifier)
                                            .setKeepSignedIn(
                                              value: checked ?? true,
                                            ),
                                      ),
                                visualDensity: VisualDensity.compact,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(5),
                                ),
                              ),
                              Flexible(
                                child: Text(
                                  strings.keepSignedInLabel,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: tokens.mutedText,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: _submitting
                            ? null
                            : () => unawaited(_resetPassword()),
                        child: Text(
                          strings.forgotPassword,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ],
                if (showMeter) ...[
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 5,
                      color: barColor,
                      backgroundColor: tokens.emptyTile,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: barColor,
                    ),
                  ),
                ],
                if (widget.isSignUp) ...[
                  const SizedBox(height: 6),
                  Text(
                    strings.passwordRequirements,
                    style: TextStyle(fontSize: 11.5, color: tokens.mutedText),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting
              ? null
              : () {
                  if (_recoveryCodeMode) {
                    setState(() {
                      _recoveryCodeMode = false;
                      _errorMessage = null;
                      _infoMessage = null;
                      _codeCtrl.clear();
                    });
                  } else {
                    Navigator.of(context).pop(EmailAuthOutcome.cancelled);
                  }
                },
          child: Text(
            _recoveryCodeMode ? strings.backToSignIn : strings.cancel,
          ),
        ),
        FilledButton(
          key: const Key('email-auth-submit-button'),
          onPressed: _submitting ? null : () => unawaited(_submit()),
          child: _submitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Text(
                  _recoveryCodeMode
                      ? strings.verifyCodeAction
                      : widget.isSignUp
                      ? strings.signUpEmail
                      : strings.signInEmail,
                ),
        ),
      ],
    );
  }
}

class _InlineBanner extends StatelessWidget {
  const _InlineBanner({
    required this.message,
    required this.icon,
    required this.color,
  });

  final String message;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
