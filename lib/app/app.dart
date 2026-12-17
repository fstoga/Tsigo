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

    return MaterialApp(
      title: 'Tsigo',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: settings.themeMode,
      home: isPasswordRecovery
          ? const UpdatePasswordScreen()
          : settings.onboardingCompleted
          ? const HabitsScreen()
          : const OnboardingScreen(),
    );
  }
}
