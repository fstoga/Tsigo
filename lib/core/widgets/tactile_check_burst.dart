import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Wraps a habit completion checkbox with an iOS-style tactile spring bounce
/// and a subtle radial sparkle burst in [burstColor] whenever [isCompleted]
/// transitions from `false` to `true`.
class TactileCheckBurst extends StatefulWidget {
  const TactileCheckBurst({
    super.key,
    required this.isCompleted,
    required this.burstColor,
    required this.child,
  });

  final bool isCompleted;
  final Color burstColor;
  final Widget child;

  @override
  State<TactileCheckBurst> createState() => _TactileCheckBurstState();
}

class _TactileCheckBurstState extends State<TactileCheckBurst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 340),
  );

  @override
  void didUpdateWidget(covariant TactileCheckBurst oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isCompleted && widget.isCompleted) {
      unawaited(_controller.forward(from: 0));
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double _scaleFor(double t) {
    if (t <= 0 || t >= 1) return 1.0;
    if (t < 0.25) {
      // Quick tactile press-in: 1.0 -> 0.82
      return 1.0 - (0.18 * (t / 0.25));
    }
    if (t < 0.62) {
      // Elastic spring overshoot: 0.82 -> 1.15
      final p = (t - 0.25) / 0.37;
      return 0.82 + (0.33 * Curves.easeOut.transform(p));
    }
    // Settle cleanly back to 1.0
    final p = (t - 0.62) / 0.38;
    return 1.15 - (0.15 * Curves.easeInOut.transform(p));
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = _controller.value;
        return CustomPaint(
          foregroundPainter: t > 0 && t < 1
              ? _SparkleBurstPainter(progress: t, color: widget.burstColor)
              : null,
          child: Transform.scale(scale: _scaleFor(t), child: child),
        );
      },
      child: widget.child,
    );
  }
}

class _SparkleBurstPainter extends CustomPainter {
  const _SparkleBurstPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  static const int _particleCount = 7;

  @override
  void paint(Canvas canvas, Size size) {
    final eased = Curves.easeOutCubic.transform(progress);
    final opacity = (1.0 - progress).clamp(0.0, 1.0);
    if (opacity <= 0.01) return;

    final center = Offset(size.width / 2, size.height / 2);
    final maxTravel = size.shortestSide * 0.92;
    final dotRadius = (2.8 * (1.0 - progress * 0.55)).clamp(0.8, 3.0);

    final paint = Paint()
      ..color = color.withValues(alpha: opacity * 0.9)
      ..style = PaintingStyle.fill;

    for (var i = 0; i < _particleCount; i++) {
      // Slight angular offset per particle so it feels organic, not robotic.
      final angle = (math.pi * 2 * i / _particleCount) - (math.pi / 6);
      final distance =
          (size.shortestSide * 0.36) +
          eased * (maxTravel * (i.isEven ? 0.82 : 0.64));
      final offset = Offset(
        center.dx + math.cos(angle) * distance,
        center.dy + math.sin(angle) * distance,
      );
      canvas.drawCircle(offset, dotRadius, paint);
    }
  }

  @override
  bool shouldRepaint(_SparkleBurstPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}
