import 'package:material_ui/material_ui.dart';
import 'package:tsigo/app/theme.dart';
import 'package:tsigo/core/date/calendar_date.dart';
import 'package:tsigo/core/l10n/app_strings.dart';
import 'package:tsigo/features/habits/domain/entities/habit_frequency.dart';

/// Ultra-fast, GPU-painted GitHub/HabitKit-style contribution heatmap.
///
/// Renders the entire grid (up to 52 weeks x 7 days = 364 tiles) inside a
/// single [CustomPainter] for 60/120 FPS performance across iPhone PWA,
/// desktop, and web, with streak-momentum color gradation (deeper tones for
/// isolated completions -> full luminous glow as streaks build).
class HabitHeatmap extends StatelessWidget {
  const HabitHeatmap({
    super.key,
    required this.completedDates,
    required this.habitColor,
    required this.frequency,
    required this.today,
    required this.strings,
    this.weeks = 26,
    this.showMonthLabels = true,
    this.showWeekdayLabels = false,
  });

  final Set<CalendarDate> completedDates;
  final Color habitColor;
  final HabitFrequency frequency;
  final CalendarDate today;
  final AppStrings strings;
  final int weeks;
  final bool showMonthLabels;
  final bool showWeekdayLabels;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tokens = context.tsigoColors;
    final currentWeekStart = today.startOfWeek;
    final firstWeekStart = currentWeekStart.subtractDays((weeks - 1) * 7);

    const spacing = 2.6;
    const labelTopHeight = 16.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth - (showWeekdayLabels ? 18 : 0)
            : 320.0;

        final double tileSize = showWeekdayLabels
            ? 11.2
            : ((availableWidth - (weeks - 1) * spacing) / weeks).clamp(
                8.2,
                11.8,
              );

        final step = tileSize + spacing;
        final gridWidth = weeks * step - spacing;
        final gridHeight = 7 * step - spacing;
        final totalHeight =
            gridHeight + (showMonthLabels ? labelTopHeight : 0.0);

        final canvasWidget = RepaintBoundary(
          child: SizedBox(
            width: gridWidth,
            height: totalHeight,
            child: CustomPaint(
              painter: _HeatmapPainter(
                firstWeekStart: firstWeekStart,
                weeks: weeks,
                today: today,
                completedDates: completedDates,
                habitColor: habitColor,
                frequency: frequency,
                isDark: isDark,
                labelColor: tokens.mutedText.withValues(alpha: 0.72),
                strings: strings,
                tileSize: tileSize,
                spacing: spacing,
                topOffset: showMonthLabels ? labelTopHeight : 0.0,
              ),
            ),
          ),
        );

        final scrollable = ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            reverse: true,
            physics: const BouncingScrollPhysics(),
            child: canvasWidget,
          ),
        );

        if (!showWeekdayLabels) {
          return scrollable;
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Padding(
              padding: const EdgeInsets.only(right: 5),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var day = 1; day <= 7; day++) ...[
                    if (day > 1) const SizedBox(height: spacing),
                    SizedBox(
                      height: tileSize,
                      width: 13,
                      child: Center(
                        child: Text(
                          day.isOdd ? strings.singleLetterWeekday(day) : '',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w600,
                            color: tokens.mutedText,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Expanded(child: scrollable),
          ],
        );
      },
    );
  }
}

class _HeatmapPainter extends CustomPainter {
  _HeatmapPainter({
    required this.firstWeekStart,
    required this.weeks,
    required this.today,
    required this.completedDates,
    required this.habitColor,
    required this.frequency,
    required this.isDark,
    required this.labelColor,
    required this.strings,
    required this.tileSize,
    required this.spacing,
    required this.topOffset,
  });

  final CalendarDate firstWeekStart;
  final int weeks;
  final CalendarDate today;
  final Set<CalendarDate> completedDates;
  final Color habitColor;
  final HabitFrequency frequency;
  final bool isDark;
  final Color labelColor;
  final AppStrings strings;
  final double tileSize;
  final double spacing;
  final double topOffset;

  @override
  void paint(Canvas canvas, Size size) {
    final step = tileSize + spacing;
    final radius = Radius.circular(tileSize * 0.28);

    // Precompute streak-momentum intensity per completed date inside the grid
    // so consecutive completions create a crisp, natural color gradation.
    final intensityByDate = _computeGradationLevels();

    // Base paints reused across all tiles (zero per-cell widget overhead).
    final futurePaint = Paint()
      ..color = habitColor.withValues(alpha: isDark ? 0.04 : 0.05);
    final unscheduledEmptyPaint = Paint()
      ..color = habitColor.withValues(alpha: isDark ? 0.065 : 0.08);
    final scheduledEmptyPaint = Paint()
      ..color = habitColor.withValues(alpha: isDark ? 0.125 : 0.15);

    // 4-step luminous gradation from deeper tone (level 1) to vivid glow (level 4).
    final completedPaints = <Paint>[
      Paint()..color = _shadedColor(0.56),
      Paint()..color = _shadedColor(0.72),
      Paint()..color = _shadedColor(0.88),
      Paint()..color = habitColor,
    ];

    final todayRingPaint = Paint()
      ..color = habitColor.withValues(alpha: 0.92)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.25;

    // 1. Month labels (never clipped on left or overlapping).
    if (topOffset > 0) {
      int? lastMonth;
      double lastRight = -100;

      for (var w = 0; w < weeks; w++) {
        final weekStart = firstWeekStart.addDays(w * 7);
        final month = weekStart.month;
        if (month == lastMonth) continue;

        final x = w * step;
        // Skip column 0 if it's a partial leftover week from the previous year
        // and the next month starts immediately (prevents clipped "ic" label).
        if (w == 0 && weekStart.day > 14) {
          lastMonth = month;
          continue;
        }
        if (x < lastRight + 8) continue;

        final painter = TextPainter(
          text: TextSpan(
            text: strings.shortMonth(month),
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.1,
              color: labelColor,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();

        if (x + painter.width <= size.width + 2) {
          painter.paint(canvas, Offset(x, 0));
          lastRight = x + painter.width;
          lastMonth = month;
        }
      }
    }

    // 2. Draw all tiles in a single pass.
    for (var w = 0; w < weeks; w++) {
      final weekStart = firstWeekStart.addDays(w * 7);
      final left = w * step;

      for (var d = 0; d < 7; d++) {
        final date = weekStart.addDays(d);
        final top = topOffset + d * step;
        final rect = Rect.fromLTWH(left, top, tileSize, tileSize);
        final rrect = RRect.fromRectAndRadius(rect, radius);

        final isFuture = date.isAfter(today);
        final isToday = date == today;
        final level = intensityByDate[date];

        if (isFuture) {
          canvas.drawRRect(rrect, futurePaint);
        } else if (level != null) {
          canvas.drawRRect(rrect, completedPaints[level]);
        } else {
          final paint = frequency.isScheduledOn(date)
              ? scheduledEmptyPaint
              : unscheduledEmptyPaint;
          canvas.drawRRect(rrect, paint);
        }

        if (isToday && level == null) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(rect.deflate(0.6), radius),
            todayRingPaint,
          );
        }
      }
    }
  }

  /// Blends [habitColor] smoothly toward dark/light base for crisp color steps.
  Color _shadedColor(double factor) {
    final base = isDark ? const Color(0xFF0A0A0D) : const Color(0xFFFFFFFF);
    return Color.lerp(base, habitColor, factor) ?? habitColor;
  }

  /// Assigns a gradation index (`0..3`) to each completed date based on its
  /// local streak density (how many completions occurred in the 7-day window
  /// ending on that date). Dense consistent weeks glow brightest!
  Map<CalendarDate, int> _computeGradationLevels() {
    if (completedDates.isEmpty) return const <CalendarDate, int>{};

    final totalDays = weeks * 7;
    final levels = <CalendarDate, int>{};

    for (var offset = 0; offset < totalDays; offset++) {
      final date = firstWeekStart.addDays(offset);
      if (!completedDates.contains(date)) continue;

      var nearby = 0;
      for (var back = 0; back < 7; back++) {
        if (completedDates.contains(date.subtractDays(back))) {
          nearby++;
        }
      }

      final int level;
      if (nearby >= 5) {
        level = 3; // Full luminous glow
      } else if (nearby >= 3) {
        level = 2; // Bright
      } else if (nearby >= 2) {
        level = 1; // Medium
      } else {
        level = 0; // Deep accent (isolated day)
      }
      levels[date] = level;
    }

    return levels;
  }

  @override
  bool shouldRepaint(_HeatmapPainter oldDelegate) {
    return oldDelegate.completedDates != completedDates ||
        oldDelegate.habitColor != habitColor ||
        oldDelegate.today != today ||
        oldDelegate.weeks != weeks ||
        oldDelegate.isDark != isDark ||
        oldDelegate.frequency != frequency;
  }
}
