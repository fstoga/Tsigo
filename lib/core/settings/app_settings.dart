import 'package:material_ui/material_ui.dart';

/// Supported UI language preferences.
enum AppLanguage { system, es, en }

/// Immutable user preferences persisted locally across launches.
final class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.dark,
    this.language = AppLanguage.system,
    this.onboardingCompleted = false,
  });

  final ThemeMode themeMode;
  final AppLanguage language;
  final bool onboardingCompleted;

  AppSettings copyWith({
    ThemeMode? themeMode,
    AppLanguage? language,
    bool? onboardingCompleted,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      language: language ?? this.language,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is AppSettings &&
            other.themeMode == themeMode &&
            other.language == language &&
            other.onboardingCompleted == onboardingCompleted);
  }

  @override
  int get hashCode => Object.hash(themeMode, language, onboardingCompleted);
}
