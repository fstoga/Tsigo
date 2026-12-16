import 'package:material_ui/material_ui.dart';

/// Supported UI language preferences.
enum AppLanguage { system, es, en }

/// Supported external app integrations surfaced during onboarding & settings.
enum AppIntegration { googleCalendar, appleCalendar, notion, slack }

/// Immutable user preferences persisted locally across launches.
final class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.dark,
    this.language = AppLanguage.system,
    this.onboardingCompleted = false,
    this.enabledIntegrations = const <AppIntegration>{
      AppIntegration.googleCalendar,
    },
  });

  final ThemeMode themeMode;
  final AppLanguage language;
  final bool onboardingCompleted;
  final Set<AppIntegration> enabledIntegrations;

  AppSettings copyWith({
    ThemeMode? themeMode,
    AppLanguage? language,
    bool? onboardingCompleted,
    Set<AppIntegration>? enabledIntegrations,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      language: language ?? this.language,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      enabledIntegrations: enabledIntegrations ?? this.enabledIntegrations,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is AppSettings &&
            other.themeMode == themeMode &&
            other.language == language &&
            other.onboardingCompleted == onboardingCompleted &&
            other.enabledIntegrations.length == enabledIntegrations.length &&
            other.enabledIntegrations.containsAll(enabledIntegrations));
  }

  @override
  int get hashCode => Object.hash(
    themeMode,
    language,
    onboardingCompleted,
    Object.hashAllUnordered(enabledIntegrations),
  );
}
