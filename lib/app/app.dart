import 'package:material_ui/material_ui.dart';
import 'package:tsigo/app/theme.dart';
import 'package:tsigo/features/habits/presentation/screens/habits_screen.dart';

/// Root widget of the Tsigo application.
class TsigoApp extends StatelessWidget {
  const TsigoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tsigo',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      home: const HabitsScreen(),
    );
  }
}
