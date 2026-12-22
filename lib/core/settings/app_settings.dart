import 'package:material_ui/material_ui.dart';

/// Supported UI language preferences.
enum AppLanguage { system, es, en }

/// Immutable user preferences persisted locally across launches.
final class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.dark,
    this.language = AppLanguage.system,
    this.onboardingCompleted = false,
    this.keepSignedIn = true,
  });

  final ThemeMode themeMode;
  final AppLanguage language;
  final bool onboardingCompleted;
  final bool keepSignedIn;

  AppSettings copyWith({
    ThemeMode? themeMode,
    AppLanguage? language,
    bool? onboardingCompleted,
    bool? keepSignedIn,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      language: language ?? this.language,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      keepSignedIn: keepSignedIn ?? this.keepSignedIn,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is AppSettings &&
            other.themeMode == themeMode &&
            other.language == language &&
            other.onboardingCompleted == onboardingCompleted &&
            other.keepSignedIn == keepSignedIn);
  }

  @override
  int get hashCode =>
      Object.hash(themeMode, language, onboardingCompleted, keepSignedIn);
}
