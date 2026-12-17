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

/// Manages persisted user preferences (theme, language, onboarding, and
/// selected external integrations).
final class SettingsNotifier extends Notifier<AppSettings> {
  static const String themeKey = 'tsigo_theme_mode';
  static const String languageKey = 'tsigo_language';
  static const String onboardingKey = 'tsigo_onboarding_done';
  static const String integrationsKey = 'tsigo_integrations';

  @override
  AppSettings build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final themeName = prefs.getString(themeKey);
    final languageName = prefs.getString(languageKey);
    final onboardingDone = prefs.getBool(onboardingKey) ?? false;
    final storedIntegrations = prefs.getStringList(integrationsKey);

    return AppSettings(
      themeMode: _parseThemeMode(themeName),
      language: _parseLanguage(languageName),
      onboardingCompleted: onboardingDone,
      enabledIntegrations: storedIntegrations == null
          ? const <AppIntegration>{AppIntegration.googleCalendar}
          : _parseIntegrations(storedIntegrations),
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

  Future<void> toggleIntegration(AppIntegration integration) async {
    final next = Set<AppIntegration>.of(state.enabledIntegrations);
    if (!next.add(integration)) {
      next.remove(integration);
    }
    state = state.copyWith(enabledIntegrations: Set.unmodifiable(next));
    await ref
        .read(sharedPreferencesProvider)
        .setStringList(integrationsKey, next.map((e) => e.name).toList());
  }

  Future<void> completeOnboarding({
    Set<AppIntegration>? selectedIntegrations,
  }) async {
    final nextIntegrations = selectedIntegrations ?? state.enabledIntegrations;
    state = state.copyWith(
      onboardingCompleted: true,
      enabledIntegrations: Set.unmodifiable(nextIntegrations),
    );
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setBool(onboardingKey, true);
    await prefs.setStringList(
      integrationsKey,
      nextIntegrations.map((e) => e.name).toList(),
    );
  }

  /// Re-opens the initial onboarding/sign-in screen (e.g., on sign-out or
  /// when a guest explicitly taps "Sign in").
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

  static Set<AppIntegration> _parseIntegrations(List<String> names) {
    final byName = <String, AppIntegration>{
      for (final item in AppIntegration.values) item.name: item,
    };
    return Set<AppIntegration>.unmodifiable({
      for (final name in names)
        if (byName[name] != null) byName[name]!,
    });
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
