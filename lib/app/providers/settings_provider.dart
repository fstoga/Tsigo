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

/// Manages persisted user preferences (theme mode and UI language).
final class SettingsNotifier extends Notifier<AppSettings> {
  static const String _themeKey = 'tsigo_theme_mode';
  static const String _languageKey = 'tsigo_language';

  @override
  AppSettings build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final themeName = prefs.getString(_themeKey);
    final languageName = prefs.getString(_languageKey);

    return AppSettings(
      themeMode: _parseThemeMode(themeName),
      language: _parseLanguage(languageName),
    );
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    await ref.read(sharedPreferencesProvider).setString(_themeKey, mode.name);
  }

  Future<void> setLanguage(AppLanguage language) async {
    state = state.copyWith(language: language);
    await ref
        .read(sharedPreferencesProvider)
        .setString(_languageKey, language.name);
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
