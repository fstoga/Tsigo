import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tsigo/app/providers/settings_provider.dart';
import 'package:tsigo/app/theme.dart';
import 'package:tsigo/features/auth/presentation/providers/auth_provider.dart';
import 'package:tsigo/features/auth/presentation/screens/update_password_screen.dart';
import 'package:tsigo/features/habits/presentation/screens/habits_screen.dart';
import 'package:tsigo/features/onboarding/presentation/screens/onboarding_screen.dart';

/// Root widget of the Tsigo application.
class TsigoApp extends ConsumerWidget {
  const TsigoApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    final isPasswordRecovery = ref.watch(passwordRecoveryProvider);
    final isCloudAvailable = ref.watch(authActionsProvider).isCloudAvailable;
    final user = ref.watch(authUserProvider);
    final isGuestSession = ref.watch(guestModeProvider);

    final bool showHome;
    if (isCloudAvailable) {
      // When Supabase cloud is enabled:
      // - Signed-in users stay signed in and go straight to HabitsScreen.
      // - Logged-out visitors see Sign-In first unless they opt into guest mode.
      showHome = user != null || isGuestSession;
    } else {
      showHome = settings.onboardingCompleted;
    }

    return MaterialApp(
      title: 'Tsigo',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: settings.themeMode,
      home: isPasswordRecovery
          ? const UpdatePasswordScreen()
          : showHome
          ? const HabitsScreen()
          : const OnboardingScreen(),
    );
  }
}
