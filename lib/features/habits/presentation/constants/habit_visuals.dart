import 'package:material_ui/material_ui.dart';

/// Presentation-layer palette and icon registry for habits.
///
/// The domain layer stores only `int colorValue` and `String iconKey`; this
/// file maps those primitives into Flutter visuals.
abstract final class HabitVisuals {
  static const List<int> palette = <int>[
    0xFF4ADE80, // Emerald
    0xFF38BDF8, // Sky
    0xFFA78BFA, // Violet
    0xFFFB7185, // Coral
    0xFFFBBF24, // Amber
    0xFF2DD4BF, // Teal
    0xFF818CF8, // Indigo
    0xFFFB923C, // Orange
    0xFFF472B6, // Pink
    0xFFA3E635, // Lime
  ];

  static const Map<String, IconData> icons = <String, IconData>{
    'bolt': Icons.bolt_rounded,
    'fitness': Icons.fitness_center_rounded,
    'book': Icons.menu_book_rounded,
    'water': Icons.water_drop_rounded,
    'code': Icons.code_rounded,
    'spa': Icons.self_improvement_rounded,
    'run': Icons.directions_run_rounded,
    'music': Icons.music_note_rounded,
    'language': Icons.translate_rounded,
    'sleep': Icons.bedtime_rounded,
    'heart': Icons.favorite_rounded,
    'leaf': Icons.eco_rounded,
    'pencil': Icons.edit_rounded,
    'sun': Icons.wb_sunny_rounded,
    'target': Icons.track_changes_rounded,
    'coffee': Icons.local_cafe_rounded,
  };

  static List<String> get iconKeys => icons.keys.toList(growable: false);

  static IconData iconFor(String key) => icons[key] ?? Icons.bolt_rounded;
}
