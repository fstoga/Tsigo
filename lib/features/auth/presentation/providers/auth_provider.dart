import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tsigo/app/providers/settings_provider.dart';
import 'package:tsigo/core/auth/session_marker.dart';
import 'package:tsigo/core/config/supabase_config.dart';

/// Enrollment payload returned when starting TOTP 2FA setup.
final class TotpEnrollment {
  const TotpEnrollment({
    required this.factorId,
    required this.secret,
    required this.otpAuthUri,
  });

  final String factorId;
  final String secret;
  final String otpAuthUri;
}

/// Exposes the initialized [SupabaseClient] when [SupabaseConfig.isConfigured]
/// is true, or `null` when running in local/guest mode.
final supabaseClientProvider = Provider<SupabaseClient?>((ref) {
  if (!SupabaseConfig.isConfigured) return null;
  return Supabase.instance.client;
});

/// Synchronous auth user notifier backed by Supabase's persisted session.
///
/// Reading `client.auth.currentUser` immediately in [build] guarantees zero
/// login-screen flicker when reopening Tsigo with a persisted session on
/// iPhone PWA or desktop.
final class AuthUserNotifier extends Notifier<User?> {
  @override
  User? build() {
    final client = ref.watch(supabaseClientProvider);
    if (client == null) return null;

    final subscription = client.auth.onAuthStateChange.listen((data) {
      state = data.session?.user;
    });
    ref.onDispose(subscription.cancel);
    return client.auth.currentUser;
  }
}

final authUserProvider = NotifierProvider<AuthUserNotifier, User?>(
  AuthUserNotifier.new,
);

/// Controls whether the sign-in/welcome screen is currently displayed for a
/// logged-out visitor.
///
/// Defaults to `false` so new visitors land directly in Tsigo (guest mode with
/// up to 2 habits) and can sign in anytime from the header or when adding a 3rd
/// habit.
final class ShowSignInScreenNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void open() => state = true;
  void close() => state = false;
}

final showSignInScreenProvider =
    NotifierProvider<ShowSignInScreenNotifier, bool>(
      ShowSignInScreenNotifier.new,
    );

/// Set in `main()` when Tsigo launches from a password-recovery callback URL
/// (catching cases where `Supabase.initialize()` fires `passwordRecovery`
/// before `runApp()` mounts Riverpod listeners).
final initialPasswordRecoveryProvider = Provider<bool>((ref) => false);

/// Set in `main()` when an email auth/recovery link expired or failed PKCE
/// verification (e.g. opened in Gmail's in-app browser instead of Safari/Chrome).
final initialAuthLinkErrorProvider = Provider<bool>((ref) => false);

/// Tracks whether the user just arrived via a Supabase password-recovery
/// email link (`AuthChangeEvent.passwordRecovery`).
final class PasswordRecoveryNotifier extends Notifier<bool> {
  @override
  bool build() {
    final initial = ref.watch(initialPasswordRecoveryProvider);
    final client = ref.watch(supabaseClientProvider);
    if (client == null) return initial;

    final subscription = client.auth.onAuthStateChange.listen((data) {
      if (data.event == AuthChangeEvent.passwordRecovery) {
        state = true;
      } else if (data.event == AuthChangeEvent.signedOut) {
        state = false;
      }
    });
    ref.onDispose(subscription.cancel);
    return initial;
  }

  void enterRecovery() => state = true;
  void clear() => state = false;
}

final passwordRecoveryProvider =
    NotifierProvider<PasswordRecoveryNotifier, bool>(
      PasswordRecoveryNotifier.new,
    );

/// Encapsulates Supabase authentication and optional TOTP 2FA operations.
final class AuthActions {
  const AuthActions(this._client, this._prefs);

  static const String pendingPasswordResetKey = 'tsigo_pending_password_reset';

  final SupabaseClient? _client;
  final SharedPreferences _prefs;

  bool get isCloudAvailable => _client != null;

  Future<void> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final client = _requireClient();
    await _prefs.setBool(pendingPasswordResetKey, false);
    SessionMarker.markActive();
    await client.auth.signInWithPassword(email: email, password: password);
  }

  /// Creates an account with [email] and [password].
  ///
  /// Returns `true` if Supabase requires email confirmation before a session
  /// is created (`response.session == null`), or `false` if the user is
  /// immediately signed in.
  Future<bool> signUpWithEmail({
    required String email,
    required String password,
  }) async {
    final client = _requireClient();
    await _prefs.setBool(pendingPasswordResetKey, false);
    SessionMarker.markActive();
    final response = await client.auth.signUp(
      email: email,
      password: password,
      emailRedirectTo: SupabaseConfig.effectiveRedirectUrl,
    );
    return response.session == null;
  }

  /// Sends a password recovery link to [email].
  Future<void> sendPasswordReset(String email) async {
    final client = _requireClient();
    // Remember that the user initiated a password reset so returning via PKCE
    // `?code=...` always opens UpdatePasswordScreen even if Supabase fires the
    // recovery event during `Supabase.initialize()` before widgets mount.
    await _prefs.setBool(pendingPasswordResetKey, true);
    await client.auth.resetPasswordForEmail(
      email,
      redirectTo: SupabaseConfig.effectiveRedirectUrl,
    );
  }

  /// Verifies a 6-digit recovery OTP code emailed by Supabase and establishes
  /// a password-recovery session directly inside the current app/PWA without
  /// relying on cross-browser PKCE links.
  Future<void> verifyPasswordResetCode({
    required String email,
    required String code,
  }) async {
    final client = _requireClient();
    SessionMarker.markActive();
    await client.auth.verifyOTP(
      type: OtpType.recovery,
      email: email.trim(),
      token: code.trim(),
    );
  }

  /// Updates the currently signed-in (or recovering) user's password.
  Future<void> updatePassword(String newPassword) async {
    final client = _requireClient();
    await client.auth.updateUser(UserAttributes(password: newPassword));
    await _prefs.setBool(pendingPasswordResetKey, false);
  }

  Future<void> signInWithGoogle() async {
    final client = _requireClient();
    await _prefs.setBool(pendingPasswordResetKey, false);
    SessionMarker.markActive();
    await client.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: SupabaseConfig.effectiveRedirectUrl,
    );
  }

  Future<void> signOut() async {
    SessionMarker.clear();
    final client = _client;
    if (client == null) return;
    await client.auth.signOut();
  }

  /// Permanently deletes the signed-in user's account and cascaded cloud data
  /// via the `public.delete_own_account` SECURITY DEFINER RPC.
  Future<void> deleteAccount() async {
    final client = _requireClient();
    await client.rpc<void>('delete_own_account');
    SessionMarker.clear();
    await client.auth.signOut();
  }

  /// Returns all verified TOTP factors currently enrolled for the signed-in user.
  Future<List<Factor>> listVerifiedTotpFactors() async {
    final client = _requireClient();
    final response = await client.auth.mfa.listFactors();
    return response.totp
        .where((factor) => factor.status == FactorStatus.verified)
        .toList(growable: false);
  }

  /// Starts TOTP 2FA enrollment for authenticator apps (Apple Passwords,
  /// Google Authenticator, 1Password, etc.).
  Future<TotpEnrollment> enrollTotp() async {
    final client = _requireClient();
    final response = await client.auth.mfa.enroll(
      factorType: FactorType.totp,
      issuer: 'Tsigo',
    );
    final totp = response.totp;
    if (totp == null) {
      throw StateError('Supabase did not return TOTP enrollment details.');
    }
    return TotpEnrollment(
      factorId: response.id,
      secret: totp.secret,
      otpAuthUri: totp.uri,
    );
  }

  /// Completes TOTP 2FA enrollment by verifying a 6-digit code from the user's
  /// authenticator app.
  Future<void> verifyTotpEnrollment({
    required String factorId,
    required String code,
  }) async {
    final client = _requireClient();
    await client.auth.mfa.challengeAndVerify(
      factorId: factorId,
      code: code.trim(),
    );
  }

  /// Removes a TOTP factor so the user can disable 2FA if desired.
  Future<void> unenrollFactor(String factorId) async {
    final client = _requireClient();
    await client.auth.mfa.unenroll(factorId);
  }

  SupabaseClient _requireClient() {
    final client = _client;
    if (client == null) {
      throw StateError('Supabase is not configured.');
    }
    return client;
  }
}

final authActionsProvider = Provider<AuthActions>((ref) {
  return AuthActions(
    ref.watch(supabaseClientProvider),
    ref.watch(sharedPreferencesProvider),
  );
});
