import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tsigo/app/providers/settings_provider.dart';
import 'package:tsigo/app/theme.dart';
import 'package:tsigo/core/audio/sound_effects.dart';
import 'package:tsigo/core/l10n/app_strings.dart';
import 'package:tsigo/core/settings/app_settings.dart';
import 'package:tsigo/core/widgets/ios_segmented_control.dart';
import 'package:tsigo/core/widgets/tsigo_backdrop.dart';
import 'package:tsigo/features/auth/presentation/providers/auth_provider.dart';
import 'package:tsigo/features/auth/presentation/screens/update_password_screen.dart';
import 'package:tsigo/features/auth/presentation/widgets/email_auth_dialog.dart';
import 'package:tsigo/features/habits/presentation/providers/habit_providers.dart';
import 'package:tsigo/features/habits/presentation/widgets/tsigo_logo.dart';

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
    final messenger = ScaffoldMessenger.of(context);
    final outcome = await EmailAuthDialog.show(
      context,
      strings: strings,
      isSignUp: isSignUp,
    );

    if (!context.mounted) return;
    switch (outcome) {
      case EmailAuthOutcome.signedIn:
        messenger.showSnackBar(
          SnackBar(content: Text(strings.signedInSuccess)),
        );
        Navigator.of(context).popUntil((route) => route.isFirst);
      case EmailAuthOutcome.needsEmailConfirmation:
        messenger.showSnackBar(
          SnackBar(content: Text(strings.confirmEmailNotice)),
        );
      case EmailAuthOutcome.cancelled:
        break;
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

  Future<void> _confirmDeleteAccount(
    BuildContext context,
    WidgetRef ref,
    AppStrings strings,
    String userId,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final authActions = ref.read(authActionsProvider);
    final prefs = ref.read(sharedPreferencesProvider);
    final settingsNotifier = ref.read(appSettingsProvider.notifier);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(strings.deleteAccountConfirmTitle),
        content: Text(strings.deleteAccountConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(strings.cancel),
          ),
          FilledButton(
            key: const Key('confirm-delete-account-button'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Colors.white,
            ),
            child: Text(strings.deleteAccount),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await authActions.deleteAccount();
      await prefs.remove('tsigo_cache_$userId');
      await prefs.remove('tsigo_queue_$userId');
      ref.read(showSignInScreenProvider.notifier).open();
      await settingsNotifier.openSignInOnboarding();
      messenger.showSnackBar(
        SnackBar(content: Text(strings.deleteAccountSuccess)),
      );
      if (context.mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } on Exception {
      messenger.showSnackBar(
        SnackBar(content: Text(strings.deleteAccountError)),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    final settingsNotifier = ref.read(appSettingsProvider.notifier);
    final strings = ref.watch(appStringsProvider);
    final tokens = context.tsigoColors;
    final authActions = ref.watch(authActionsProvider);
    final user = ref.watch(authUserProvider);

    return TsigoBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(strings.settings),
          actions: [
            Tooltip(
              message: strings.homeTooltip,
              child: InkWell(
                key: const Key('settings-home-logo'),
                onTap: () =>
                    Navigator.of(context).popUntil((route) => route.isFirst),
                borderRadius: BorderRadius.circular(10),
                child: const Padding(
                  padding: EdgeInsets.all(6),
                  child: TsigoLogo(size: 28),
                ),
              ),
            ),
            const SizedBox(width: 10),
          ],
        ),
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
                          style: TextStyle(
                            fontSize: 13,
                            color: tokens.mutedText,
                          ),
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
                                  icon: const Icon(
                                    Icons.login_rounded,
                                    size: 18,
                                  ),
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
                            OutlinedButton.icon(
                              onPressed: () => unawaited(() async {
                                await authActions.signOut();
                                ref
                                    .read(showSignInScreenProvider.notifier)
                                    .open();
                                await settingsNotifier.openSignInOnboarding();
                                if (context.mounted) {
                                  Navigator.of(context)
                                      .popUntil((route) => route.isFirst);
                                }
                              }()),
                              icon: const Icon(Icons.logout_rounded, size: 18),
                              label: Text(strings.signOut),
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
                        const SizedBox(height: 12),
                        Divider(height: 1, color: tokens.cardBorder),
                        SwitchListTile.adaptive(
                          key: const Key('sound-effects-switch'),
                          contentPadding: EdgeInsets.zero,
                          value: settings.soundEnabled,
                          onChanged: (value) {
                            if (value) {
                              SoundEffects.playCheck(enabled: true);
                            }
                            unawaited(
                              settingsNotifier.setSoundEnabled(value: value),
                            );
                          },
                          title: Text(
                            strings.soundEffectsLabel,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            strings.soundEffectsSubtitle,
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
                if (authActions.isCloudAvailable && user != null) ...[
                  const SizedBox(height: 20),
                  Card(
                    clipBehavior: Clip.antiAlias,
                    child: Theme(
                      data: Theme.of(context)
                          .copyWith(dividerColor: Colors.transparent),
                      child: ExpansionTile(
                        key: const Key('advanced-security-tile'),
                        leading: Icon(
                          Icons.shield_outlined,
                          color: tokens.mutedText,
                        ),
                        title: Text(
                          strings.advancedSecurity,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          strings.advancedSecuritySubtitle,
                          style: TextStyle(
                            fontSize: 12,
                            color: tokens.mutedText,
                          ),
                        ),
                        children: [
                          Divider(height: 1, color: tokens.cardBorder),
                          ListTile(
                            leading: const Icon(Icons.lock_reset_rounded),
                            title: Text(strings.changePassword),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: () => unawaited(
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const UpdatePasswordScreen(
                                    popOnComplete: true,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Divider(height: 1, color: tokens.cardBorder),
                          ListTile(
                            leading: const Icon(Icons.verified_user_outlined),
                            title: Text(strings.twoFactorTitle),
                            subtitle: Text(
                              strings.twoFactorOptionalSubtitle,
                              style: TextStyle(
                                fontSize: 12,
                                color: tokens.mutedText,
                              ),
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: () => unawaited(
                              _manageTwoFactor(context, ref, strings),
                            ),
                          ),
                          Divider(height: 1, color: tokens.cardBorder),
                          ListTile(
                            key: const Key('delete-account-tile'),
                            leading: Icon(
                              Icons.delete_forever_outlined,
                              color: Theme.of(context).colorScheme.error,
                            ),
                            title: Text(
                              strings.deleteAccount,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            trailing: Icon(
                              Icons.chevron_right_rounded,
                              color: Theme.of(context).colorScheme.error,
                            ),
                            onTap: () => unawaited(
                              _confirmDeleteAccount(
                                context,
                                ref,
                                strings,
                                user.id,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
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
