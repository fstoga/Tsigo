import 'package:material_ui/material_ui.dart';

/// High-saturation OLED-optimized color palette inspired by iOS dark widgets
/// and a symmetric 16-icon registry for habits.
abstract final class HabitVisuals {
  static const List<int> palette = <int>[
    0xFF9AE619, // Luminous Lime
    0xFF1AC8FF, // Electric Cyan
    0xFFF5B800, // Deep Gold
    0xFF9D7BFF, // Vivid Violet
    0xFFFF5A6E, // Vibrant Coral
    0xFF10D98E, // Vivid Mint
    0xFFF459A8, // Neon Rose
    0xFFFF8433, // Rich Orange
    0xFF4F8BFF, // iOS Blue
    0xFF1ED4C8, // Aqua Teal
  ];

  static const Map<String, IconData> icons = <String, IconData>{
    'bolt': Icons.bolt_rounded,
    'run': Icons.directions_run_rounded,
    'water': Icons.water_drop_rounded,
    'fitness': Icons.fitness_center_rounded,
    'book': Icons.menu_book_rounded,
    'spa': Icons.self_improvement_rounded,
    'code': Icons.code_rounded,
    'pencil': Icons.edit_rounded,
    'music': Icons.music_note_rounded,
    'language': Icons.translate_rounded,
    'sleep': Icons.bedtime_rounded,
    'heart': Icons.favorite_rounded,
    'leaf': Icons.eco_rounded,
    'sun': Icons.wb_sunny_rounded,
    'target': Icons.track_changes_rounded,
    'coffee': Icons.local_cafe_rounded,
  };

  static List<String> get iconKeys => icons.keys.toList(growable: false);

  static IconData iconFor(String key) => icons[key] ?? Icons.bolt_rounded;
}
