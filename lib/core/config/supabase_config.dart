import 'package:flutter/foundation.dart';

/// Compile-time configuration for Supabase, supplied via `--dart-define` or
/// `--dart-define-from-file=env.json`.
///
/// Secrets are never hardcoded in source control. When [isConfigured] is
/// `false`, Tsigo runs seamlessly in local/guest mode.
abstract final class SupabaseConfig {
  static const String url = String.fromEnvironment('SUPABASE_URL');
  static const String anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  /// Optional OAuth redirect URL for web Google Sign-In & password recovery.
  static const String redirectUrl = String.fromEnvironment(
    'SUPABASE_REDIRECT_URL',
  );

  /// Native mobile deep-link callback registered in AndroidManifest.xml.
  static const String mobileRedirectUrl =
      'io.github.fstoga.tsigo://login-callback';

  /// Resolves the appropriate redirect URI for the current runtime platform so
  /// the exact same `env.json` works seamlessly on both Web PWA and Android.
  static String? get effectiveRedirectUrl {
    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS)) {
      return mobileRedirectUrl;
    }
    return redirectUrl.isEmpty ? null : redirectUrl;
  }

  static bool get isConfigured => url.isNotEmpty && anonKey.isNotEmpty;
}
