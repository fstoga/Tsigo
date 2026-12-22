import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tsigo/app/app.dart';
import 'package:tsigo/app/providers/settings_provider.dart';
import 'package:tsigo/core/auth/session_marker.dart';
import 'package:tsigo/core/config/supabase_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();

  if (SupabaseConfig.isConfigured) {
    await Supabase.initialize(
      url: SupabaseConfig.url,
      publishableKey: SupabaseConfig.anonKey,
      authOptions: const FlutterAuthClientOptions(
        authFlowType: AuthFlowType.pkce,
      ),
    );

    // If the user previously unchecked "Keep me signed in" and this is a new
    // browser tab / fresh app launch, sign out cleanly before rendering UI.
    final keepSignedIn =
        prefs.getBool(SettingsNotifier.keepSignedInKey) ?? true;
    final client = Supabase.instance.client;
    if (client.auth.currentUser != null &&
        !keepSignedIn &&
        !SessionMarker.hasActiveSession()) {
      await client.auth.signOut();
    }
  }

  runApp(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const TsigoApp(),
    ),
  );
}
