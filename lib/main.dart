import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tsigo/app/app.dart';
import 'package:tsigo/app/providers/settings_provider.dart';
import 'package:tsigo/core/auth/session_marker.dart';
import 'package:tsigo/core/config/supabase_config.dart';
import 'package:tsigo/features/auth/presentation/providers/auth_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();
  var isPasswordRecoveryLaunch = false;
  var hasAuthLinkError = false;

  if (SupabaseConfig.isConfigured) {
    // Capture callback parameters BEFORE Supabase.initialize() strips them from
    // the browser URL so password-recovery links never get missed.
    final initialUri = Uri.base;
    final hasRecoveryInUrl =
        initialUri.fragment.contains('type=recovery') ||
        initialUri.queryParameters['type'] == 'recovery';
    final hasCodeInUrl = initialUri.queryParameters.containsKey('code');
    final hasAccessTokenInUrl = initialUri.fragment.contains('access_token=');
    final hasErrorInUrl =
        initialUri.queryParameters.containsKey('error') ||
        initialUri.fragment.contains('error=');
    final pendingResetFlag =
        prefs.getBool(AuthActions.pendingPasswordResetKey) ?? false;

    // On Web PWA, use implicit flow so default Supabase email recovery links
    // work even when opened in a different browser (e.g., iPhone PWA -> Gmail
    // -> Chrome). Native Android/iOS continues using PKCE.
    await Supabase.initialize(
      url: SupabaseConfig.url,
      publishableKey: SupabaseConfig.anonKey,
      authOptions: const FlutterAuthClientOptions(
        authFlowType: kIsWeb ? AuthFlowType.implicit : AuthFlowType.pkce,
      ),
    );

    final client = Supabase.instance.client;
    final hasSignedInSession = client.auth.currentUser != null;

    if (hasRecoveryInUrl && hasSignedInSession) {
      isPasswordRecoveryLaunch = true;
    } else if (hasCodeInUrl && pendingResetFlag && hasSignedInSession) {
      isPasswordRecoveryLaunch = true;
    }

    if (isPasswordRecoveryLaunch) {
      SessionMarker.markActive();
    } else if (hasErrorInUrl ||
        ((hasRecoveryInUrl || hasCodeInUrl) && !hasSignedInSession)) {
      hasAuthLinkError = true;
    }

    // If the user previously unchecked "Keep me signed in" and this is a fresh
    // tab/launch (NOT an auth/recovery callback), sign out cleanly first.
    final keepSignedIn =
        prefs.getBool(SettingsNotifier.keepSignedInKey) ?? true;
    final isAuthCallback =
        hasCodeInUrl || hasRecoveryInUrl || hasAccessTokenInUrl;
    if (hasSignedInSession &&
        !isAuthCallback &&
        !isPasswordRecoveryLaunch &&
        !keepSignedIn &&
        !SessionMarker.hasActiveSession()) {
      await client.auth.signOut();
    }
  }

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        initialPasswordRecoveryProvider.overrideWithValue(
          isPasswordRecoveryLaunch,
        ),
        initialAuthLinkErrorProvider.overrideWithValue(hasAuthLinkError),
      ],
      child: const TsigoApp(),
    ),
  );
}
