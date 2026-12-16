/// Compile-time configuration for Supabase, supplied via `--dart-define` or
/// `--dart-define-from-file=env.json`.
///
/// Secrets are never hardcoded in source control. When [isConfigured] is
/// `false`, Tsigo runs seamlessly in local/guest mode.
abstract final class SupabaseConfig {
  static const String url = String.fromEnvironment('SUPABASE_URL');
  static const String anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  /// Optional OAuth redirect URL for web/mobile Google Sign-In.
  static const String redirectUrl = String.fromEnvironment(
    'SUPABASE_REDIRECT_URL',
  );

  static bool get isConfigured => url.isNotEmpty && anonKey.isNotEmpty;
}
