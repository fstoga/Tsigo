import 'package:material_ui/material_ui.dart';

/// Semantic surface tokens for Tsigo's iOS-inspired OLED dark & crisp light themes.
final class TsigoColors extends ThemeExtension<TsigoColors> {
  const TsigoColors({
    required this.canvas,
    required this.card,
    required this.cardElevated,
    required this.cardBorder,
    required this.emptyTile,
    required this.futureTile,
    required this.mutedText,
    required this.subtlePill,
    required this.accent,
  });

  final Color canvas;
  final Color card;
  final Color cardElevated;
  final Color cardBorder;
  final Color emptyTile;
  final Color futureTile;
  final Color mutedText;
  final Color subtlePill;
  final Color accent;

  static const TsigoColors dark = TsigoColors(
    canvas: Color(0xFF171A21), // Soft frosted graphite-slate
    card: Color(0xFF222631),
    cardElevated: Color(0xFF2B303D),
    cardBorder: Color(0xFF343A4A),
    emptyTile: Color(0xFF2D3240),
    futureTile: Color(0xFF1C2029),
    mutedText: Color(0xFF9CA3B2), // Crisp cool slate gray
    subtlePill: Color(0xFF262B36),
    accent: Color(0xFF8B5CF6), // Crisp iOS-style electric violet
  );

  static const TsigoColors light = TsigoColors(
    canvas: Color(0xFFF2F2F7), // Apple iOS systemGroupedBackground
    card: Color(0xFFFFFFFF),
    cardElevated: Color(0xFFF5F5F8),
    cardBorder: Color(0xFFE5E5EA),
    emptyTile: Color(0xFFE9E9EE),
    futureTile: Color(0xFFF4F4F7),
    mutedText: Color(0xFF6C6C70),
    subtlePill: Color(0xFFEAEAEF),
    accent: Color(0xFF7C3AED),
  );

  @override
  TsigoColors copyWith({
    Color? canvas,
    Color? card,
    Color? cardElevated,
    Color? cardBorder,
    Color? emptyTile,
    Color? futureTile,
    Color? mutedText,
    Color? subtlePill,
    Color? accent,
  }) {
    return TsigoColors(
      canvas: canvas ?? this.canvas,
      card: card ?? this.card,
      cardElevated: cardElevated ?? this.cardElevated,
      cardBorder: cardBorder ?? this.cardBorder,
      emptyTile: emptyTile ?? this.emptyTile,
      futureTile: futureTile ?? this.futureTile,
      mutedText: mutedText ?? this.mutedText,
      subtlePill: subtlePill ?? this.subtlePill,
      accent: accent ?? this.accent,
    );
  }

  @override
  TsigoColors lerp(ThemeExtension<TsigoColors>? other, double t) {
    if (other is! TsigoColors) return this;
    return TsigoColors(
      canvas: Color.lerp(canvas, other.canvas, t) ?? canvas,
      card: Color.lerp(card, other.card, t) ?? card,
      cardElevated:
          Color.lerp(cardElevated, other.cardElevated, t) ?? cardElevated,
      cardBorder: Color.lerp(cardBorder, other.cardBorder, t) ?? cardBorder,
      emptyTile: Color.lerp(emptyTile, other.emptyTile, t) ?? emptyTile,
      futureTile: Color.lerp(futureTile, other.futureTile, t) ?? futureTile,
      mutedText: Color.lerp(mutedText, other.mutedText, t) ?? mutedText,
      subtlePill: Color.lerp(subtlePill, other.subtlePill, t) ?? subtlePill,
      accent: Color.lerp(accent, other.accent, t) ?? accent,
    );
  }
}

/// Centralized iOS-inspired visual theme for Tsigo.
abstract final class AppTheme {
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
    final onSurface = isDark
        ? const Color(0xFFFFFFFF)
        : const Color(0xFF0A0A0C);

    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: tokens.accent,
      onPrimary: Colors.white,
      secondary: const Color(0xFF38BDF8),
      onSecondary: const Color(0xFF000000),
      error: const Color(0xFFFF453A), // Apple iOS systemRed
      onError: Colors.white,
      surface: tokens.card,
      onSurface: onSurface,
      outline: tokens.cardBorder,
      outlineVariant: tokens.cardBorder,
    );

    const fontFallback = <String>[
      '-apple-system',
      'SF Pro Display',
      'Inter',
      'Segoe UI',
      'Roboto',
    ];

    final baseTextTheme =
        (isDark
                ? Typography.material2021().white
                : Typography.material2021().black)
            .apply(
              fontFamily: 'Inter',
              fontFamilyFallback: fontFallback,
              bodyColor: onSurface,
              displayColor: onSurface,
            );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: 'Inter',
      fontFamilyFallback: fontFallback,
      textTheme: baseTextTheme,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: tokens.canvas,
      splashFactory: InkSparkle.splashFactory,
      extensions: <ThemeExtension<Object?>>[tokens],
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: 'Inter',
          fontFamilyFallback: fontFallback,
          color: onSurface,
          fontSize: 21,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
        ),
      ),
      cardTheme: CardThemeData(
        color: isDark ? Colors.white.withValues(alpha: 0.055) : tokens.card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(
            color: isDark
                ? Colors.white.withValues(alpha: 0.10)
                : tokens.cardBorder,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: isDark
              ? const Color(0xFFF8FAFC)
              : const Color(0xFF111318),
          foregroundColor: isDark
              ? const Color(0xFF0D1017)
              : const Color(0xFFFFFFFF),
          disabledBackgroundColor: isDark
              ? Colors.white.withValues(alpha: 0.14)
              : Colors.black.withValues(alpha: 0.12),
          disabledForegroundColor: isDark
              ? Colors.white.withValues(alpha: 0.4)
              : Colors.black.withValues(alpha: 0.35),
          elevation: 0,
          textStyle: const TextStyle(
            fontFamily: 'Inter',
            fontFamilyFallback: fontFallback,
            fontWeight: FontWeight.w700,
            fontSize: 14.5,
            letterSpacing: -0.25,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: onSurface,
          side: BorderSide(color: tokens.cardBorder),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
            letterSpacing: -0.1,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: tokens.cardElevated,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        hintStyle: TextStyle(color: tokens.mutedText, fontSize: 14),
        labelStyle: TextStyle(color: tokens.mutedText, fontSize: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: tokens.cardBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: tokens.cardBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: tokens.accent, width: 1.6),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: tokens.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: tokens.cardBorder),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark
            ? const Color(0xFF1F1F26)
            : const Color(0xFF111115),
        contentTextStyle: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}

extension TsigoThemeContext on BuildContext {
  TsigoColors get tsigoColors =>
      Theme.of(this).extension<TsigoColors>() ?? TsigoColors.dark;
}
