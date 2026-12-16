import 'package:material_ui/material_ui.dart';

/// Compact geometric heatmap mark representing Tsigo's brand identity.
class TsigoLogo extends StatelessWidget {
  const TsigoLogo({super.key, this.size = 28});

  final double size;

  @override
  Widget build(BuildContext context) {
    final cell = (size - 8) / 3;
    const colors = <Color>[
      Color(0xFF4ADE80),
      Color(0xFF22C55E),
      Color(0xFF38BDF8),
      Color(0xFF1E293B),
      Color(0xFFA78BFA),
      Color(0xFF4ADE80),
      Color(0xFF38BDF8),
      Color(0xFFFB7185),
      Color(0xFF4ADE80),
    ];

    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(2.5),
      decoration: BoxDecoration(
        color: const Color(0xFF141923),
        borderRadius: BorderRadius.circular(size * 0.25),
        border: Border.all(color: const Color(0xFF232B3A)),
      ),
      child: Wrap(
        spacing: 1.5,
        runSpacing: 1.5,
        children: [
          for (final color in colors)
            Container(
              width: cell,
              height: cell,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(1.8),
              ),
            ),
        ],
      ),
    );
  }
}
