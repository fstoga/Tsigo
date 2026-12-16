import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tsigo/app/providers/settings_provider.dart';
import 'package:tsigo/app/theme.dart';
import 'package:tsigo/core/l10n/app_strings.dart';
import 'package:tsigo/core/settings/app_settings.dart';
import 'package:tsigo/features/auth/presentation/providers/auth_provider.dart';
import 'package:tsigo/features/habits/presentation/providers/habit_providers.dart';

/// Settings screen covering theme, language, Supabase cloud sync, and JSON
/// backup export/import.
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
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    final messenger = ScaffoldMessenger.of(context);

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(isSignUp ? strings.signUpEmail : strings.signInEmail),
        content: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(labelText: strings.emailLabel),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: passCtrl,
                obscureText: true,
                decoration: InputDecoration(labelText: strings.passwordLabel),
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
                final auth = ref.read(authActionsProvider);
                if (isSignUp) {
                  await auth.signUpWithEmail(
                    email: emailCtrl.text.trim(),
                    password: passCtrl.text,
                  );
                } else {
                  await auth.signInWithEmail(
                    email: emailCtrl.text.trim(),
                    password: passCtrl.text,
                  );
                }
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop();
                }
              } on Exception catch (error) {
                messenger.showSnackBar(SnackBar(content: Text('$error')));
              }
            },
            child: Text(isSignUp ? strings.signUpEmail : strings.signInEmail),
          ),
        ],
      ),
    );

    emailCtrl.dispose();
    passCtrl.dispose();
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
                          OutlinedButton.icon(
                            onPressed: () => unawaited(authActions.signOut()),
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
                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<ThemeMode>(
                          showSelectedIcon: false,
                          segments: [
                            ButtonSegment<ThemeMode>(
                              value: ThemeMode.dark,
                              icon: const Icon(
                                Icons.dark_mode_outlined,
                                size: 16,
                              ),
                              label: Text(strings.themeDark),
                            ),
                            ButtonSegment<ThemeMode>(
                              value: ThemeMode.light,
                              icon: const Icon(
                                Icons.light_mode_outlined,
                                size: 16,
                              ),
                              label: Text(strings.themeLight),
                            ),
                            ButtonSegment<ThemeMode>(
                              value: ThemeMode.system,
                              icon: const Icon(
                                Icons.brightness_auto_outlined,
                                size: 16,
                              ),
                              label: Text(strings.themeSystem),
                            ),
                          ],
                          selected: <ThemeMode>{settings.themeMode},
                          onSelectionChanged: (sel) => unawaited(
                            settingsNotifier.setThemeMode(sel.first),
                          ),
                        ),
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
                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<AppLanguage>(
                          showSelectedIcon: false,
                          segments: [
                            ButtonSegment<AppLanguage>(
                              value: AppLanguage.system,
                              label: Text(strings.languageSystem),
                            ),
                            const ButtonSegment<AppLanguage>(
                              value: AppLanguage.es,
                              label: Text('Español'),
                            ),
                            const ButtonSegment<AppLanguage>(
                              value: AppLanguage.en,
                              label: Text('English'),
                            ),
                          ],
                          selected: <AppLanguage>{settings.language},
                          onSelectionChanged: (sel) => unawaited(
                            settingsNotifier.setLanguage(sel.first),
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
              const SizedBox(height: 20),
              Card(
                child: ListTile(
                  leading: Icon(
                    Icons.calendar_month_rounded,
                    color: tokens.mutedText,
                  ),
                  title: Text(strings.googleCalendarSoon),
                  subtitle: Text(
                    strings.googleCalendarSoonSubtitle,
                    style: TextStyle(fontSize: 12, color: tokens.mutedText),
                  ),
                ),
              ),
            ],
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
