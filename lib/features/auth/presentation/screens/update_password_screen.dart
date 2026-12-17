import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tsigo/app/providers/settings_provider.dart';
import 'package:tsigo/app/theme.dart';
import 'package:tsigo/core/security/password_policy.dart';
import 'package:tsigo/core/widgets/tsigo_backdrop.dart';
import 'package:tsigo/features/auth/presentation/providers/auth_provider.dart';
import 'package:tsigo/features/habits/presentation/widgets/tsigo_logo.dart';

/// Screen displayed when the user opens a Supabase password recovery link or
/// explicitly updates their password from Settings.
class UpdatePasswordScreen extends ConsumerStatefulWidget {
  const UpdatePasswordScreen({super.key, this.popOnComplete = false});

  final bool popOnComplete;

  @override
  ConsumerState<UpdatePasswordScreen> createState() =>
      _UpdatePasswordScreenState();
}

class _UpdatePasswordScreenState extends ConsumerState<UpdatePasswordScreen> {
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _obscure = true;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final strings = ref.read(appStringsProvider);
    final password = _passCtrl.text;
    final confirm = _confirmCtrl.text;
    final eval = PasswordPolicy.evaluate(password);

    if (!eval.isAcceptable) {
      setState(() {
        _error = eval.isCommonPassword
            ? strings.passwordTooCommon
            : strings.passwordRequirements;
      });
      return;
    }

    if (password != confirm) {
      setState(() => _error = strings.passwordsDoNotMatch);
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(authActionsProvider).updatePassword(password);
      ref.read(passwordRecoveryProvider.notifier).clear();
      await ref.read(appSettingsProvider.notifier).completeOnboarding();

      messenger.showSnackBar(
        SnackBar(content: Text(strings.passwordUpdatedSuccess)),
      );
      if (mounted && widget.popOnComplete) {
        Navigator.of(context).pop();
      }
    } on Object catch (error) {
      final msg = error is AuthException ? error.message : '$error';
      if (mounted) {
        setState(() {
          _saving = false;
          _error = msg;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final tokens = context.tsigoColors;
    final eval = PasswordPolicy.evaluate(_passCtrl.text);
    final showMeter = _passCtrl.text.isNotEmpty;

    final (
      Color barColor,
      double progress,
      String label,
    ) = switch (eval.strength) {
      PasswordStrength.weak => (
        const Color(0xFFFF5A6E),
        0.33,
        eval.isCommonPassword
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

    return TsigoBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: widget.popOnComplete
            ? AppBar(title: Text(strings.changePassword))
            : null,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!widget.popOnComplete) ...[
                      const Center(child: TsigoLogo(size: 56)),
                      const SizedBox(height: 20),
                    ],
                    Text(
                      strings.updatePasswordTitle,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      strings.updatePasswordSubtitle,
                      style: TextStyle(fontSize: 13.5, color: tokens.mutedText),
                    ),
                    const SizedBox(height: 20),
                    if (_error != null) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFF5A6E)
                              .withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: const Color(0xFFFF5A6E)
                                .withValues(alpha: 0.45),
                          ),
                        ),
                        child: Text(
                          _error!,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFFFF5A6E),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
                    TextField(
                      controller: _passCtrl,
                      obscureText: _obscure,
                      onChanged: (_) => setState(() => _error = null),
                      decoration: InputDecoration(
                        labelText: strings.newPasswordLabel,
                        suffixIcon: IconButton(
                          onPressed: () => setState(() => _obscure = !_obscure),
                          icon: Icon(
                            _obscure
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            size: 20,
                            color: tokens.mutedText,
                          ),
                        ),
                      ),
                    ),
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
                    const SizedBox(height: 12),
                    TextField(
                      controller: _confirmCtrl,
                      obscureText: _obscure,
                      onChanged: (_) => setState(() => _error = null),
                      onSubmitted: (_) => unawaited(_submit()),
                      decoration: InputDecoration(
                        labelText: strings.confirmPasswordLabel,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      strings.passwordRequirements,
                      style: TextStyle(fontSize: 11.5, color: tokens.mutedText),
                    ),
                    const SizedBox(height: 22),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _saving ? null : () => unawaited(_submit()),
                        child: _saving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(strings.saveNewPassword),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
