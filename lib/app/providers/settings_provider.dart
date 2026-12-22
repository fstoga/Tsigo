import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tsigo/core/l10n/app_strings.dart';
import 'package:tsigo/core/settings/app_settings.dart';

/// Must be overridden in `main()` (and tests) with an initialized
/// [SharedPreferences] instance.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError(
    'sharedPreferencesProvider must be overridden before use.',
  ),
);

/// Manages persisted user preferences (theme, language, keep-signed-in, and
/// onboarding state).
final class SettingsNotifier extends Notifier<AppSettings> {
  static const String themeKey = 'tsigo_theme_mode';
  static const String languageKey = 'tsigo_language';
  static const String onboardingKey = 'tsigo_onboarding_done';
  static const String keepSignedInKey = 'tsigo_keep_signed_in';
  static const String soundEnabledKey = 'tsigo_sound_enabled';

  @override
  AppSettings build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final themeName = prefs.getString(themeKey);
    final languageName = prefs.getString(languageKey);
    final onboardingDone = prefs.getBool(onboardingKey) ?? false;
    final keepSignedIn = prefs.getBool(keepSignedInKey) ?? true;
    final soundEnabled = prefs.getBool(soundEnabledKey) ?? true;

    return AppSettings(
      themeMode: _parseThemeMode(themeName),
      language: _parseLanguage(languageName),
      onboardingCompleted: onboardingDone,
      keepSignedIn: keepSignedIn,
      soundEnabled: soundEnabled,
    );
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    await ref.read(sharedPreferencesProvider).setString(themeKey, mode.name);
  }

  Future<void> setLanguage(AppLanguage language) async {
    state = state.copyWith(language: language);
    await ref
        .read(sharedPreferencesProvider)
        .setString(languageKey, language.name);
  }

  Future<void> setKeepSignedIn({required bool value}) async {
    state = state.copyWith(keepSignedIn: value);
    await ref.read(sharedPreferencesProvider).setBool(keepSignedInKey, value);
  }

  Future<void> setSoundEnabled({required bool value}) async {
    state = state.copyWith(soundEnabled: value);
    await ref.read(sharedPreferencesProvider).setBool(soundEnabledKey, value);
  }

  Future<void> completeOnboarding() async {
    state = state.copyWith(onboardingCompleted: true);
    await ref.read(sharedPreferencesProvider).setBool(onboardingKey, true);
  }

  /// Re-opens the initial welcome/sign-in screen (e.g., on sign-out or when a
  /// guest explicitly taps "Sign in").
  Future<void> openSignInOnboarding() async {
    state = state.copyWith(onboardingCompleted: false);
    await ref.read(sharedPreferencesProvider).setBool(onboardingKey, false);
  }

  static ThemeMode _parseThemeMode(String? value) {
    return switch (value) {
      'light' => ThemeMode.light,
      'system' => ThemeMode.system,
      _ => ThemeMode.dark,
    };
  }

  static AppLanguage _parseLanguage(String? value) {
    return switch (value) {
      'es' => AppLanguage.es,
      'en' => AppLanguage.en,
      _ => AppLanguage.system,
    };
  }
}

final appSettingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(
  SettingsNotifier.new,
);

/// Provides localized strings reactive to [appSettingsProvider].
final appStringsProvider = Provider<AppStrings>((ref) {
  final settings = ref.watch(appSettingsProvider);
  final platformLocale = WidgetsBinding.instance.platformDispatcher.locale;
  return AppStrings.resolve(settings.language, platformLocale);
});
