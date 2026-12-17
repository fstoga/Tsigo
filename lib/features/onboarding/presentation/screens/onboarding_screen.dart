import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tsigo/app/providers/settings_provider.dart';
import 'package:tsigo/app/theme.dart';
import 'package:tsigo/core/l10n/app_strings.dart';
import 'package:tsigo/core/security/password_policy.dart';
import 'package:tsigo/core/settings/app_settings.dart';
import 'package:tsigo/features/auth/presentation/providers/auth_provider.dart';
import 'package:tsigo/features/habits/presentation/widgets/tsigo_logo.dart';

/// Fast, minimalist 2-step iOS onboarding flow:
/// 1. Sign in (Google OAuth PKCE / Email) or continue in local mode.
/// 2. Pick optional app integrations (Google Calendar, Apple Calendar, Notion, Slack).
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  int _step = 0;
  final Set<AppIntegration> _selected = <AppIntegration>{
    AppIntegration.googleCalendar,
  };

  void _goToIntegrations() => setState(() => _step = 1);

  Future<void> _finish({bool skipIntegrations = false}) async {
    await ref
        .read(appSettingsProvider.notifier)
        .completeOnboarding(
          selectedIntegrations: skipIntegrations
              ? const <AppIntegration>{}
              : _selected,
        );
  }

  Future<void> _showEmailModal(AppStrings strings, {required bool isSignUp}) {
    return showDialog<void>(
      context: context,
      builder: (context) => _OnboardingEmailDialog(
        strings: strings,
        isSignUp: isSignUp,
        onSuccess: _goToIntegrations,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final tokens = context.tsigoColors;
    final authActions = ref.watch(authActionsProvider);
    final user = ref.watch(authUserProvider).asData?.value;

    // Automatically advance to integrations step once signed in.
    if (user != null && _step == 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _step == 0) {
          setState(() => _step = 1);
        }
      });
    }

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: Column(
                children: [
                  // Top progress capsules + optional back button
                  Row(
                    children: [
                      if (_step == 1)
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => setState(() => _step = 0),
                          child: Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: tokens.subtlePill,
                              shape: BoxShape.circle,
                              border: Border.all(color: tokens.cardBorder),
                            ),
                            child: const Icon(
                              Icons.arrow_back_rounded,
                              size: 18,
                            ),
                          ),
                        )
                      else
                        const SizedBox(width: 34, height: 34),
                      const Spacer(),
                      _StepDots(currentStep: _step),
                      const Spacer(),
                      const SizedBox(width: 34),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: ScrollConfiguration(
                      behavior: ScrollConfiguration.of(context)
                          .copyWith(scrollbars: false),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          return SingleChildScrollView(
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                minHeight: constraints.maxHeight,
                              ),
                              child: Center(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                  child: AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 220),
                                    child: _step == 0
                                        ? _AccountStep(
                                            key: const ValueKey<int>(0),
                                            strings: strings,
                                            isCloudAvailable:
                                                authActions.isCloudAvailable,
                                            onGoogleSignIn: () => unawaited(
                                              authActions.signInWithGoogle(),
                                            ),
                                            onEmailSignIn: () => unawaited(
                                              _showEmailModal(
                                                strings,
                                                isSignUp: false,
                                              ),
                                            ),
                                            onEmailSignUp: () => unawaited(
                                              _showEmailModal(
                                                strings,
                                                isSignUp: true,
                                              ),
                                            ),
                                            onContinueLocal: _goToIntegrations,
                                          )
                                        : _IntegrationsStep(
                                            key: const ValueKey<int>(1),
                                            strings: strings,
                                            selected: _selected,
                                            onToggle: (integration) {
                                              setState(() {
                                                if (!_selected.add(
                                                  integration,
                                                )) {
                                                  _selected.remove(integration);
                                                }
                                              });
                                            },
                                            onFinish: () =>
                                                unawaited(_finish()),
                                            onSkip: () => unawaited(
                                              _finish(skipIntegrations: true),
                                            ),
                                          ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StepDots extends StatelessWidget {
  const _StepDots({required this.currentStep});

  final int currentStep;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tsigoColors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 2; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: currentStep == i ? 24 : 8,
            height: 6,
            decoration: BoxDecoration(
              color: currentStep == i ? tokens.accent : tokens.cardBorder,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
        ],
      ],
    );
  }
}

class _AccountStep extends StatelessWidget {
  const _AccountStep({
    super.key,
    required this.strings,
    required this.isCloudAvailable,
    required this.onGoogleSignIn,
    required this.onEmailSignIn,
    required this.onEmailSignUp,
    required this.onContinueLocal,
  });

  final AppStrings strings;
  final bool isCloudAvailable;
  final VoidCallback onGoogleSignIn;
  final VoidCallback onEmailSignIn;
  final VoidCallback onEmailSignUp;
  final VoidCallback onContinueLocal;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tsigoColors;

    return Column(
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
          strings.onboardingWelcomeSubtitle,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14.5,
            height: 1.45,
            color: tokens.mutedText,
          ),
        ),
        const SizedBox(height: 30),
        if (isCloudAvailable) ...[
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: const Key('onboarding-google-button'),
              onPressed: onGoogleSignIn,
              icon: const Icon(Icons.login_rounded, size: 19),
              label: Text(strings.signInWithGoogle),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onEmailSignIn,
                  child: Text(strings.signInEmail),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  onPressed: onEmailSignUp,
                  child: Text(strings.signUpEmail),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextButton(
            key: const Key('onboarding-continue-local-button'),
            onPressed: onContinueLocal,
            style: TextButton.styleFrom(foregroundColor: tokens.mutedText),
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
              onPressed: onContinueLocal,
              icon: const Icon(Icons.arrow_forward_rounded, size: 19),
              label: Text(strings.startLocalMode),
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: tokens.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: tokens.cardBorder),
            ),
            child: Row(
              children: [
                Icon(Icons.cloud_outlined, size: 18, color: tokens.mutedText),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    strings.cloudSetupHint,
                    style: TextStyle(fontSize: 12, color: tokens.mutedText),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _IntegrationsStep extends StatelessWidget {
  const _IntegrationsStep({
    super.key,
    required this.strings,
    required this.selected,
    required this.onToggle,
    required this.onFinish,
    required this.onSkip,
  });

  final AppStrings strings;
  final Set<AppIntegration> selected;
  final ValueChanged<AppIntegration> onToggle;
  final VoidCallback onFinish;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tsigoColors;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          strings.onboardingSyncTitle,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          strings.onboardingSyncSubtitle,
          style: TextStyle(
            fontSize: 13.5,
            height: 1.4,
            color: tokens.mutedText,
          ),
        ),
        const SizedBox(height: 20),
        _IntegrationTile(
          key: const Key('integration-google-calendar'),
          icon: Icons.calendar_month_rounded,
          color: const Color(0xFF1AC8FF),
          title: 'Google Calendar',
          subtitle: strings.googleCalendarDesc,
          badge: strings.badgeReady,
          isReady: true,
          selected: selected.contains(AppIntegration.googleCalendar),
          onTap: () => onToggle(AppIntegration.googleCalendar),
        ),
        const SizedBox(height: 10),
        _IntegrationTile(
          key: const Key('integration-apple-calendar'),
          icon: Icons.event_available_rounded,
          color: const Color(0xFFFF5A6E),
          title: 'Apple Calendar (.ics)',
          subtitle: strings.appleCalendarDesc,
          badge: strings.badgeReady,
          isReady: true,
          selected: selected.contains(AppIntegration.appleCalendar),
          onTap: () => onToggle(AppIntegration.appleCalendar),
        ),
        const SizedBox(height: 10),
        _IntegrationTile(
          key: const Key('integration-notion'),
          icon: Icons.description_outlined,
          color: const Color(0xFFF5B800),
          title: 'Notion',
          subtitle: strings.notionDesc,
          badge: strings.badgeSoon,
          isReady: false,
          selected: selected.contains(AppIntegration.notion),
          onTap: () => onToggle(AppIntegration.notion),
        ),
        const SizedBox(height: 10),
        _IntegrationTile(
          key: const Key('integration-slack'),
          icon: Icons.tag_rounded,
          color: const Color(0xFF9D7BFF),
          title: 'Slack',
          subtitle: strings.slackDesc,
          badge: strings.badgeSoon,
          isReady: false,
          selected: selected.contains(AppIntegration.slack),
          onTap: () => onToggle(AppIntegration.slack),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            key: const Key('onboarding-finish-button'),
            onPressed: onFinish,
            child: Text(strings.getStarted),
          ),
        ),
        const SizedBox(height: 6),
        Center(
          child: TextButton(
            onPressed: onSkip,
            style: TextButton.styleFrom(foregroundColor: tokens.mutedText),
            child: Text(strings.skipForNow),
          ),
        ),
      ],
    );
  }
}

class _IntegrationTile extends StatelessWidget {
  const _IntegrationTile({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.isReady,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final String badge;
  final bool isReady;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tsigoColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: selected
              ? Color.alphaBlend(
                  color.withValues(alpha: isDark ? 0.11 : 0.08),
                  tokens.card,
                )
              : tokens.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? color.withValues(alpha: 0.55) : tokens.cardBorder,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: color.withValues(alpha: isDark ? 0.18 : 0.14),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                      const SizedBox(width: 7),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: isReady
                              ? const Color(0xFF10D98E).withValues(alpha: 0.16)
                              : tokens.subtlePill,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          badge,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: isReady
                                ? const Color(0xFF10D98E)
                                : tokens.mutedText,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 12, color: tokens.mutedText),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: selected ? color : Colors.transparent,
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? color : tokens.cardBorder,
                  width: 1.6,
                ),
              ),
              child: selected
                  ? const Icon(
                      Icons.check_rounded,
                      size: 15,
                      color: Color(0xFF0A0A0C),
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _OnboardingEmailDialog extends ConsumerStatefulWidget {
  const _OnboardingEmailDialog({
    required this.strings,
    required this.isSignUp,
    required this.onSuccess,
  });

  final AppStrings strings;
  final bool isSignUp;
  final VoidCallback onSuccess;

  @override
  ConsumerState<_OnboardingEmailDialog> createState() =>
      _OnboardingEmailDialogState();
}

class _OnboardingEmailDialogState
    extends ConsumerState<_OnboardingEmailDialog> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final eval = PasswordPolicy.evaluate(_passCtrl.text);
    if (widget.isSignUp && !eval.isAcceptable) return;

    setState(() => _busy = true);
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
          Navigator.of(context).pop();
          if (!needsConfirmation) {
            widget.onSuccess();
          }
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
          Navigator.of(context).pop();
          widget.onSuccess();
        }
      }
    } on Exception catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('$error')));
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = widget.strings;
    final eval = PasswordPolicy.evaluate(_passCtrl.text);

    return AlertDialog(
      title: Text(widget.isSignUp ? strings.signUpEmail : strings.signInEmail),
      content: SizedBox(
        width: 360,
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
            if (widget.isSignUp) ...[
              const SizedBox(height: 8),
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
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: Text(strings.cancel),
        ),
        FilledButton(
          onPressed: _busy || (widget.isSignUp && !eval.isAcceptable)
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
