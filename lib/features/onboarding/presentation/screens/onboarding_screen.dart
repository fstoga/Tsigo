import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tsigo/app/providers/settings_provider.dart';
import 'package:tsigo/app/theme.dart';
import 'package:tsigo/core/l10n/app_strings.dart';
import 'package:tsigo/core/widgets/tsigo_backdrop.dart';
import 'package:tsigo/features/auth/presentation/providers/auth_provider.dart';
import 'package:tsigo/features/auth/presentation/widgets/email_auth_dialog.dart';
import 'package:tsigo/features/habits/presentation/widgets/tsigo_logo.dart';

/// Minimalist single-step welcome & sign-in screen.
///
/// Users enter Tsigo immediately after signing in (Google OAuth PKCE or Email)
/// or tapping "Continue without account" — zero unnecessary intermediate steps.
class OnboardingScreen extends ConsumerWidget {
  const OnboardingScreen({super.key});

  Future<void> _enterAsGuest(WidgetRef ref) async {
    ref.read(guestModeProvider.notifier).enterGuestMode();
    await ref.read(appSettingsProvider.notifier).completeOnboarding();
  }

  Future<void> _enterSignedIn(WidgetRef ref) async {
    ref.read(guestModeProvider.notifier).exitGuestMode();
    await ref.read(appSettingsProvider.notifier).completeOnboarding();
  }

  Future<void> _showEmailModal(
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
        await _enterSignedIn(ref);
      case EmailAuthOutcome.needsEmailConfirmation:
        messenger.showSnackBar(
          SnackBar(content: Text(strings.confirmEmailNotice)),
        );
      case EmailAuthOutcome.cancelled:
        break;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(appStringsProvider);
    final tokens = context.tsigoColors;
    final authActions = ref.watch(authActionsProvider);
    final user = ref.watch(authUserProvider);
    final signedInEmail = user?.email ?? user?.id;

    // Automatically enter the app when returning from Google OAuth sign-in.
    ref.listen<User?>(authUserProvider, (previous, next) {
      if (previous == null && next != null) {
        unawaited(_enterSignedIn(ref));
      }
    });

    return TsigoBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 24,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const TsigoLogo(size: 68),
                    const SizedBox(height: 22),
                    Text(
                      strings.onboardingWelcomeTitle,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.6,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      signedInEmail != null
                          ? strings.signedInAs(signedInEmail)
                          : strings.onboardingWelcomeSubtitle,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14.5,
                        height: 1.45,
                        color: tokens.mutedText,
                      ),
                    ),
                    const SizedBox(height: 30),
                    if (signedInEmail != null) ...[
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          key: const Key('onboarding-enter-button'),
                          onPressed: () => unawaited(_enterSignedIn(ref)),
                          icon: const Icon(
                            Icons.arrow_forward_rounded,
                            size: 19,
                          ),
                          label: Text(strings.getStarted),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextButton.icon(
                        onPressed: () => unawaited(authActions.signOut()),
                        style: TextButton.styleFrom(
                          foregroundColor: tokens.mutedText,
                        ),
                        icon: const Icon(Icons.logout_rounded, size: 17),
                        label: Text(strings.signOut),
                      ),
                    ] else if (authActions.isCloudAvailable) ...[
                      InkWell(
                        key: const Key('keep-signed-in-checkbox'),
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => unawaited(
                          ref
                              .read(appSettingsProvider.notifier)
                              .setKeepSignedIn(
                                value: !ref
                                    .read(appSettingsProvider)
                                    .keepSignedIn,
                              ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 4,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Checkbox(
                                value: ref
                                    .watch(appSettingsProvider)
                                    .keepSignedIn,
                                onChanged: (checked) => unawaited(
                                  ref
                                      .read(appSettingsProvider.notifier)
                                      .setKeepSignedIn(value: checked ?? true),
                                ),
                                visualDensity: VisualDensity.compact,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(5),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                strings.keepSignedInLabel,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w500,
                                  color: tokens.mutedText,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          key: const Key('onboarding-google-button'),
                          onPressed: () =>
                              unawaited(authActions.signInWithGoogle()),
                          icon: const Icon(Icons.login_rounded, size: 19),
                          label: Text(strings.signInWithGoogle),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => unawaited(
                                _showEmailModal(
                                  context,
                                  ref,
                                  strings,
                                  isSignUp: false,
                                ),
                              ),
                              child: Text(strings.signInEmail),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => unawaited(
                                _showEmailModal(
                                  context,
                                  ref,
                                  strings,
                                  isSignUp: true,
                                ),
                              ),
                              child: Text(strings.signUpEmail),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextButton(
                        key: const Key('onboarding-continue-local-button'),
                        onPressed: () => unawaited(_enterAsGuest(ref)),
                        style: TextButton.styleFrom(
                          foregroundColor: tokens.mutedText,
                        ),
                        child: Text(
                          strings.continueLocalMode,
                          style: const TextStyle(fontSize: 13.5),
                        ),
                      ),
                    ] else ...[
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          key: const Key('onboarding-continue-local-button'),
                          onPressed: () => unawaited(_enterAsGuest(ref)),
                          icon: const Icon(
                            Icons.arrow_forward_rounded,
                            size: 19,
                          ),
                          label: Text(strings.startLocalMode),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: tokens.card,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: tokens.cardBorder),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.cloud_outlined,
                              size: 18,
                              color: tokens.mutedText,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                strings.cloudSetupHint,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: tokens.mutedText,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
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
