import 'package:material_ui/material_ui.dart';

/// Pixel-perfect geometric 3x3 heatmap logo rendered via [CustomPainter].
///
/// Rendering directly on the canvas guarantees razor-sharp alignment and zero
/// overflow across every screen density (iPhone Retina, Desktop, Web).
class TsigoLogo extends StatelessWidget {
  const TsigoLogo({super.key, this.size = 32});

  final double size;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _TsigoLogoPainter(isDark: isDark)),
    );
  }
}

class _TsigoLogoPainter extends CustomPainter {
  const _TsigoLogoPainter({required this.isDark});

  final bool isDark;

  // Crisp iOS-vibrant 3x3 matrix inspired by habit heatmaps.
  static const List<List<Color>> _darkGrid = <List<Color>>[
    <Color>[Color(0xFFA3E635), Color(0xFF84CC16), Color(0xFF4D7C0F)],
    <Color>[Color(0xFF38BDF8), Color(0xFF0EA5E9), Color(0xFF38BDF8)],
    <Color>[Color(0xFFA78BFA), Color(0xFF8B5CF6), Color(0xFFFB7185)],
  ];

  static const List<List<Color>> _lightGrid = <List<Color>>[
    <Color>[Color(0xFF65A30D), Color(0xFF84CC16), Color(0xFFBEF264)],
    <Color>[Color(0xFF0284C7), Color(0xFF38BDF8), Color(0xFF0284C7)],
    <Color>[Color(0xFF7C3AED), Color(0xFFA78BFA), Color(0xFFF43F5E)],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide;
    final outerRadius = Radius.circular(side * 0.26);
    final outerRect = Rect.fromLTWH(0, 0, side, side);

    final bgPaint = Paint()
      ..color = isDark ? const Color(0xFF16161A) : const Color(0xFFFFFFFF)
      ..style = PaintingStyle.fill;
    canvas.drawRRect(RRect.fromRectAndRadius(outerRect, outerRadius), bgPaint);

    final borderPaint = Paint()
      ..color = isDark
          ? Colors.white.withValues(alpha: 0.12)
          : Colors.black.withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawRRect(
      RRect.fromRectAndRadius(outerRect.deflate(0.5), outerRadius),
      borderPaint,
    );

    final pad = side * 0.18;
    final gap = side * 0.075;
    final cell = (side - pad * 2 - gap * 2) / 3;
    final cellRadius = Radius.circular(cell * 0.28);
    final grid = isDark ? _darkGrid : _lightGrid;

    for (var row = 0; row < 3; row++) {
      for (var col = 0; col < 3; col++) {
        final left = pad + col * (cell + gap);
        final top = pad + row * (cell + gap);
        final rect = Rect.fromLTWH(left, top, cell, cell);
        final paint = Paint()
          ..color = grid[row][col]
          ..style = PaintingStyle.fill;
        canvas.drawRRect(RRect.fromRectAndRadius(rect, cellRadius), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_TsigoLogoPainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}
