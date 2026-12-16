import 'package:material_ui/material_ui.dart';

/// Custom surface tokens complementing Material 3 [ColorScheme] for Tsigo's
/// GitHub/HabitKit-inspired dark and light themes.
final class TsigoColors extends ThemeExtension<TsigoColors> {
  const TsigoColors({
    required this.canvas,
    required this.card,
    required this.cardBorder,
    required this.emptyTile,
    required this.futureTile,
    required this.mutedText,
  });

  final Color canvas;
  final Color card;
  final Color cardBorder;
  final Color emptyTile;
  final Color futureTile;
  final Color mutedText;

  static const TsigoColors dark = TsigoColors(
    canvas: Color(0xFF0B0E14),
    card: Color(0xFF141923),
    cardBorder: Color(0xFF232B3A),
    emptyTile: Color(0xFF1E2634),
    futureTile: Color(0xFF131822),
    mutedText: Color(0xFF8B949E),
  );

  static const TsigoColors light = TsigoColors(
    canvas: Color(0xFFF6F8FA),
    card: Color(0xFFFFFFFF),
    cardBorder: Color(0xFFE2E8F0),
    emptyTile: Color(0xFFEBEDF0),
    futureTile: Color(0xFFF4F6F8),
    mutedText: Color(0xFF64748B),
  );

  @override
  TsigoColors copyWith({
    Color? canvas,
    Color? card,
    Color? cardBorder,
    Color? emptyTile,
    Color? futureTile,
    Color? mutedText,
  }) {
    return TsigoColors(
      canvas: canvas ?? this.canvas,
      card: card ?? this.card,
      cardBorder: cardBorder ?? this.cardBorder,
      emptyTile: emptyTile ?? this.emptyTile,
      futureTile: futureTile ?? this.futureTile,
      mutedText: mutedText ?? this.mutedText,
    );
  }

  @override
  TsigoColors lerp(ThemeExtension<TsigoColors>? other, double t) {
    if (other is! TsigoColors) return this;
    return TsigoColors(
      canvas: Color.lerp(canvas, other.canvas, t) ?? canvas,
      card: Color.lerp(card, other.card, t) ?? card,
      cardBorder: Color.lerp(cardBorder, other.cardBorder, t) ?? cardBorder,
      emptyTile: Color.lerp(emptyTile, other.emptyTile, t) ?? emptyTile,
      futureTile: Color.lerp(futureTile, other.futureTile, t) ?? futureTile,
      mutedText: Color.lerp(mutedText, other.mutedText, t) ?? mutedText,
    );
  }
}

/// Centralized visual theme for Tsigo (HabitKit/GitHub-inspired dark + light).
abstract final class AppTheme {
  static const Color _accent = Color(0xFF4ADE80);

  static final ThemeData dark = _buildTheme(
    brightness: Brightness.dark,
    tokens: TsigoColors.dark,
  );

  static final ThemeData light = _buildTheme(
    brightness: Brightness.light,
    tokens: TsigoColors.light,
  );

  static ThemeData _buildTheme({
    required Brightness brightness,
    required TsigoColors tokens,
  }) {
    final isDark = brightness == Brightness.dark;
    final baseScheme = ColorScheme.fromSeed(
      seedColor: _accent,
      brightness: brightness,
    );

    final colorScheme = baseScheme.copyWith(
      primary: isDark ? _accent : const Color(0xFF16A34A),
      onPrimary: isDark ? const Color(0xFF052E16) : Colors.white,
      surface: tokens.card,
      surfaceContainerLowest: tokens.canvas,
      outline: tokens.cardBorder,
      outlineVariant: tokens.cardBorder,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: tokens.canvas,
      extensions: <ThemeExtension<Object?>>[tokens],
      appBarTheme: AppBarTheme(
        backgroundColor: tokens.canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: colorScheme.onSurface,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
      ),
      cardTheme: CardThemeData(
        color: tokens.card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: tokens.cardBorder),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? const Color(0xFF0F131C) : const Color(0xFFF8FAFC),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: tokens.cardBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: tokens.cardBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: tokens.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: tokens.cardBorder),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark
            ? const Color(0xFF1F2937)
            : const Color(0xFF0F172A),
        contentTextStyle: const TextStyle(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}

extension TsigoThemeContext on BuildContext {
  TsigoColors get tsigoColors =>
      Theme.of(this).extension<TsigoColors>() ?? TsigoColors.dark;
}
