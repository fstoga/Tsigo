import 'package:material_ui/material_ui.dart';

/// Centralized visual theme for Tsigo (light and dark modes).
abstract final class AppTheme {
  static const Color _seed = Color(0xFF4ADE80);

  static final ThemeData light = ThemeData(
    colorScheme: ColorScheme.fromSeed(seedColor: _seed),
  );

  static final ThemeData dark = ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: _seed,
      brightness: Brightness.dark,
    ),
  );
}
