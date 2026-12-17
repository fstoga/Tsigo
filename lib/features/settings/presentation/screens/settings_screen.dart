import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tsigo/app/providers/settings_provider.dart';
import 'package:tsigo/app/theme.dart';
import 'package:tsigo/core/l10n/app_strings.dart';
import 'package:tsigo/core/security/password_policy.dart';
import 'package:tsigo/core/settings/app_settings.dart';
import 'package:tsigo/core/widgets/ios_segmented_control.dart';
import 'package:tsigo/features/auth/presentation/providers/auth_provider.dart';
import 'package:tsigo/features/habits/presentation/providers/habit_providers.dart';

/// Settings screen covering theme, language, Supabase cloud sync, optional
/// TOTP 2FA, and JSON backup export/import.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _showExportDialog(
    BuildContext context,
    WidgetRef ref,
    AppStrings strings,
  ) async {
    final json = await ref.read(habitActionsProvider).exportBackupJson();
    if (!context.mounted) return;

    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.exportJson),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(
            child: SelectableText(
              json,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(strings.cancel),
          ),
          FilledButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: json));
              if (!context.mounted) return;
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context)
                  .showSnackBar(SnackBar(content: Text(strings.copied)));
            },
            icon: const Icon(Icons.copy_rounded, size: 18),
            label: Text(strings.copyToClipboard),
          ),
        ],
      ),
    );
  }

  Future<void> _showImportDialog(
    BuildContext context,
    WidgetRef ref,
    AppStrings strings,
  ) async {
    final controller = TextEditingController();
    final messenger = ScaffoldMessenger.of(context);

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(strings.importJson),
        content: SizedBox(
          width: 480,
          child: TextField(
            controller: controller,
            maxLines: 8,
            decoration: InputDecoration(hintText: strings.pasteBackupHint),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: () async {
              try {
                await ref
                    .read(habitActionsProvider)
                    .importBackupJson(controller.text);
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop();
                }
                messenger.showSnackBar(
                  SnackBar(content: Text(strings.importSuccess)),
                );
              } on FormatException {
                messenger.showSnackBar(
                  SnackBar(content: Text(strings.importError)),
                );
              }
            },
            child: Text(strings.importAction),
          ),
        ],
      ),
    );
    controller.dispose();
  }

  Future<void> _showEmailAuthDialog(
    BuildContext context,
    WidgetRef ref,
    AppStrings strings, {
    required bool isSignUp,
  }) async {
    final authenticated = await showDialog<bool>(
      context: context,
      builder: (dialogContext) =>
          _EmailAuthDialog(strings: strings, isSignUp: isSignUp),
    );

    if ((authenticated ?? false) && context.mounted) {
      // Return straight to the home screen so the user immediately sees
      // their freshly synced cloud habits instead of staying in Settings.
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  Future<void> _manageTwoFactor(
    BuildContext context,
    WidgetRef ref,
    AppStrings strings,
  ) async {
    final auth = ref.read(authActionsProvider);
    final messenger = ScaffoldMessenger.of(context);

    try {
      final factors = await auth.listVerifiedTotpFactors();
      if (!context.mounted) return;

      if (factors.isNotEmpty) {
        final disable = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(strings.twoFactorTitle),
            content: Text(strings.twoFactorEnabled),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(strings.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                style: FilledButton.styleFrom(
                  backgroundColor: Theme.of(dialogContext).colorScheme.error,
                  foregroundColor: Colors.white,
                ),
                child: Text(strings.disable2fa),
              ),
            ],
          ),
        );
        if (disable ?? false) {
          for (final factor in factors) {
            await auth.unenrollFactor(factor.id);
          }
          messenger.showSnackBar(
            SnackBar(content: Text(strings.twoFactorDisabled)),
          );
        }
        return;
      }

      final enrollment = await auth.enrollTotp();
      if (!context.mounted) return;

      final codeCtrl = TextEditingController();
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(strings.enable2fa),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  strings.totpSecretLabel,
                  style: const TextStyle(fontSize: 13),
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: dialogContext.tsigoColors.emptyTile,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: SelectableText(
                    enrollment.secret,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: codeCtrl,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  decoration: InputDecoration(labelText: strings.totpCodeLabel),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(strings.cancel),
            ),
            FilledButton(
              onPressed: () async {
                try {
                  await auth.verifyTotpEnrollment(
                    factorId: enrollment.factorId,
                    code: codeCtrl.text,
                  );
                  if (dialogContext.mounted) {
                    Navigator.of(dialogContext).pop();
                  }
                  messenger.showSnackBar(
                    SnackBar(content: Text(strings.twoFactorActivated)),
                  );
                } on Exception catch (error) {
                  messenger.showSnackBar(SnackBar(content: Text('$error')));
                }
              },
              child: Text(strings.verifyAndEnable),
            ),
          ],
        ),
      );
      codeCtrl.dispose();
    } on Exception catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('$error')));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    final settingsNotifier = ref.read(appSettingsProvider.notifier);
    final strings = ref.watch(appStringsProvider);
    final tokens = context.tsigoColors;
    final authActions = ref.watch(authActionsProvider);
    final user = ref.watch(authUserProvider).asData?.value;

    return Scaffold(
      appBar: AppBar(title: Text(strings.settings)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              _SectionTitle(title: strings.cloudSync),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            user != null
                                ? Icons.cloud_done_rounded
                                : Icons.cloud_outlined,
                            color: user != null
                                ? Theme.of(context).colorScheme.primary
                                : tokens.mutedText,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              user != null
                                  ? strings.signedInAs(user.email ?? user.id)
                                  : authActions.isCloudAvailable
                                  ? strings.cloudSync
                                  : strings.localGuestMode,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        user != null
                            ? strings.cloudReadySubtitle
                            : authActions.isCloudAvailable
                            ? strings.cloudReadySubtitle
                            : strings.localGuestSubtitle,
                        style: TextStyle(fontSize: 13, color: tokens.mutedText),
                      ),
                      if (authActions.isCloudAvailable) ...[
                        const SizedBox(height: 14),
                        if (user == null)
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              FilledButton.icon(
                                onPressed: () =>
                                    unawaited(authActions.signInWithGoogle()),
                                icon: const Icon(Icons.login_rounded, size: 18),
                                label: Text(strings.signInWithGoogle),
                              ),
                              OutlinedButton(
                                onPressed: () => unawaited(
                                  _showEmailAuthDialog(
                                    context,
                                    ref,
                                    strings,
                                    isSignUp: false,
                                  ),
                                ),
                                child: Text(strings.signInEmail),
                              ),
                              TextButton(
                                onPressed: () => unawaited(
                                  _showEmailAuthDialog(
                                    context,
                                    ref,
                                    strings,
                                    isSignUp: true,
                                  ),
                                ),
                                child: Text(strings.signUpEmail),
                              ),
                            ],
                          )
                        else
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              OutlinedButton.icon(
                                onPressed: () => unawaited(
                                  _manageTwoFactor(context, ref, strings),
                                ),
                                icon: const Icon(
                                  Icons.verified_user_outlined,
                                  size: 18,
                                ),
                                label: Text(strings.twoFactorTitle),
                              ),
                              OutlinedButton.icon(
                                onPressed: () =>
                                    unawaited(authActions.signOut()),
                                icon: const Icon(
                                  Icons.logout_rounded,
                                  size: 18,
                                ),
                                label: Text(strings.signOut),
                              ),
                            ],
                          ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              _SectionTitle(title: strings.appearance),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      IosSegmentedControl<ThemeMode>(
                        segments: [
                          IosSegment<ThemeMode>(
                            value: ThemeMode.dark,
                            icon: Icons.dark_mode_outlined,
                            label: strings.themeDark,
                          ),
                          IosSegment<ThemeMode>(
                            value: ThemeMode.light,
                            icon: Icons.light_mode_outlined,
                            label: strings.themeLight,
                          ),
                          IosSegment<ThemeMode>(
                            value: ThemeMode.system,
                            icon: Icons.brightness_auto_outlined,
                            label: strings.themeSystem,
                          ),
                        ],
                        selected: settings.themeMode,
                        onChanged: (mode) =>
                            unawaited(settingsNotifier.setThemeMode(mode)),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        strings.languageLabel,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: tokens.mutedText,
                        ),
                      ),
                      const SizedBox(height: 8),
                      IosSegmentedControl<AppLanguage>(
                        segments: [
                          IosSegment<AppLanguage>(
                            value: AppLanguage.system,
                            label: strings.languageSystem,
                          ),
                          const IosSegment<AppLanguage>(
                            value: AppLanguage.es,
                            label: 'Español',
                          ),
                          const IosSegment<AppLanguage>(
                            value: AppLanguage.en,
                            label: 'English',
                          ),
                        ],
                        selected: settings.language,
                        onChanged: (lang) =>
                            unawaited(settingsNotifier.setLanguage(lang)),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              _SectionTitle(title: strings.dataAndBackup),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.download_rounded),
                      title: Text(strings.exportJson),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () =>
                          unawaited(_showExportDialog(context, ref, strings)),
                    ),
                    Divider(height: 1, color: tokens.cardBorder),
                    ListTile(
                      leading: const Icon(Icons.upload_rounded),
                      title: Text(strings.importJson),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () =>
                          unawaited(_showImportDialog(context, ref, strings)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              _SectionTitle(title: strings.connectedAppsSection),
              Card(
                child: Column(
                  children: [
                    SwitchListTile(
                      secondary: const Icon(
                        Icons.calendar_month_rounded,
                        color: Color(0xFF1AC8FF),
                      ),
                      title: const Text('Google Calendar'),
                      subtitle: Text(
                        strings.googleCalendarDesc,
                        style: TextStyle(fontSize: 12, color: tokens.mutedText),
                      ),
                      value: settings.enabledIntegrations.contains(
                        AppIntegration.googleCalendar,
                      ),
                      onChanged: (_) => unawaited(
                        settingsNotifier.toggleIntegration(
                          AppIntegration.googleCalendar,
                        ),
                      ),
                    ),
                    Divider(height: 1, color: tokens.cardBorder),
                    SwitchListTile(
                      secondary: const Icon(
                        Icons.event_available_rounded,
                        color: Color(0xFFFF5A6E),
                      ),
                      title: const Text('Apple Calendar (.ics)'),
                      subtitle: Text(
                        strings.appleCalendarDesc,
                        style: TextStyle(fontSize: 12, color: tokens.mutedText),
                      ),
                      value: settings.enabledIntegrations.contains(
                        AppIntegration.appleCalendar,
                      ),
                      onChanged: (_) => unawaited(
                        settingsNotifier.toggleIntegration(
                          AppIntegration.appleCalendar,
                        ),
                      ),
                    ),
                    Divider(height: 1, color: tokens.cardBorder),
                    SwitchListTile(
                      secondary: const Icon(
                        Icons.description_outlined,
                        color: Color(0xFFF5B800),
                      ),
                      title: Text('Notion (${strings.badgeSoon})'),
                      subtitle: Text(
                        strings.notionDesc,
                        style: TextStyle(fontSize: 12, color: tokens.mutedText),
                      ),
                      value: settings.enabledIntegrations.contains(
                        AppIntegration.notion,
                      ),
                      onChanged: (_) => unawaited(
                        settingsNotifier.toggleIntegration(
                          AppIntegration.notion,
                        ),
                      ),
                    ),
                    Divider(height: 1, color: tokens.cardBorder),
                    SwitchListTile(
                      secondary: const Icon(
                        Icons.tag_rounded,
                        color: Color(0xFF9D7BFF),
                      ),
                      title: Text('Slack (${strings.badgeSoon})'),
                      subtitle: Text(
                        strings.slackDesc,
                        style: TextStyle(fontSize: 12, color: tokens.mutedText),
                      ),
                      value: settings.enabledIntegrations.contains(
                        AppIntegration.slack,
                      ),
                      onChanged: (_) => unawaited(
                        settingsNotifier.toggleIntegration(
                          AppIntegration.slack,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmailAuthDialog extends ConsumerStatefulWidget {
  const _EmailAuthDialog({required this.strings, required this.isSignUp});

  final AppStrings strings;
  final bool isSignUp;

  @override
  ConsumerState<_EmailAuthDialog> createState() => _EmailAuthDialogState();
}

class _EmailAuthDialogState extends ConsumerState<_EmailAuthDialog> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final evaluation = PasswordPolicy.evaluate(_passCtrl.text);
    if (widget.isSignUp && !evaluation.isAcceptable) return;

    setState(() => _submitting = true);
    final messenger = ScaffoldMessenger.of(context);
    final strings = widget.strings;
    try {
      final auth = ref.read(authActionsProvider);
      if (widget.isSignUp) {
        final needsConfirmation = await auth.signUpWithEmail(
          email: _emailCtrl.text.trim(),
          password: _passCtrl.text,
        );
        if (mounted) {
          Navigator.of(context).pop(!needsConfirmation);
        }
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              needsConfirmation
                  ? strings.confirmEmailNotice
                  : strings.signedInSuccess,
            ),
          ),
        );
      } else {
        await auth.signInWithEmail(
          email: _emailCtrl.text.trim(),
          password: _passCtrl.text,
        );
        if (mounted) {
          Navigator.of(context).pop(true);
        }
        messenger.showSnackBar(
          SnackBar(content: Text(strings.signedInSuccess)),
        );
      }
    } on Exception catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('$error')));
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _resetPassword() async {
    final email = _emailCtrl.text.trim();
    final messenger = ScaffoldMessenger.of(context);
    final strings = widget.strings;
    if (email.isEmpty) {
      messenger.showSnackBar(SnackBar(content: Text(strings.enterEmailFirst)));
      return;
    }
    try {
      await ref.read(authActionsProvider).sendPasswordReset(email);
      messenger.showSnackBar(
        SnackBar(content: Text(strings.passwordResetSent)),
      );
    } on Exception catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('$error')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = widget.strings;
    final evaluation = PasswordPolicy.evaluate(_passCtrl.text);
    final showMeter = widget.isSignUp && _passCtrl.text.isNotEmpty;

    final (
      Color barColor,
      double progress,
      String label,
    ) = switch (evaluation.strength) {
      PasswordStrength.weak => (
        const Color(0xFFFB7185),
        0.33,
        evaluation.isCommonPassword
            ? strings.passwordTooCommon
            : strings.passwordWeak,
      ),
      PasswordStrength.fair => (
        const Color(0xFFFBBF24),
        0.66,
        strings.passwordFair,
      ),
      PasswordStrength.strong => (
        const Color(0xFF4ADE80),
        1.0,
        strings.passwordStrong,
      ),
    };

    return AlertDialog(
      title: Text(widget.isSignUp ? strings.signUpEmail : strings.signInEmail),
      content: SizedBox(
        width: 390,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(labelText: strings.emailLabel),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _passCtrl,
              obscureText: true,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(labelText: strings.passwordLabel),
            ),
            if (showMeter) ...[
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 5,
                  color: barColor,
                  backgroundColor: context.tsigoColors.emptyTile,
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
            if (!widget.isSignUp) ...[
              const SizedBox(height: 4),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _submitting
                      ? null
                      : () => unawaited(_resetPassword()),
                  child: Text(
                    strings.forgotPassword,
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ),
            ],
            if (widget.isSignUp) ...[
              const SizedBox(height: 6),
              Text(
                strings.passwordRequirements,
                style: TextStyle(
                  fontSize: 11,
                  color: context.tsigoColors.mutedText,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(),
          child: Text(strings.cancel),
        ),
        FilledButton(
          onPressed:
              _submitting || (widget.isSignUp && !evaluation.isAcceptable)
              ? null
              : () => unawaited(_submit()),
          child: Text(
            widget.isSignUp ? strings.signUpEmail : strings.signInEmail,
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.9,
          color: context.tsigoColors.mutedText,
        ),
      ),
    );
  }
}
