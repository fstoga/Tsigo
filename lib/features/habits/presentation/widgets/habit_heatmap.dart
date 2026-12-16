import 'package:material_ui/material_ui.dart';
import 'package:tsigo/app/theme.dart';
import 'package:tsigo/core/date/calendar_date.dart';
import 'package:tsigo/core/l10n/app_strings.dart';
import 'package:tsigo/features/habits/domain/entities/habit_frequency.dart';

/// GitHub/HabitKit-inspired activity heatmap organized in ISO week columns
/// (Monday at top, Sunday at bottom).
class HabitHeatmap extends StatelessWidget {
  const HabitHeatmap({
    super.key,
    required this.completedDates,
    required this.habitColor,
    required this.frequency,
    required this.today,
    required this.strings,
    this.weeks = 18,
    this.showLabels = false,
    this.onDateTap,
  });

  final Set<CalendarDate> completedDates;
  final Color habitColor;
  final HabitFrequency frequency;
  final CalendarDate today;
  final AppStrings strings;
  final int weeks;
  final bool showLabels;
  final ValueChanged<CalendarDate>? onDateTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tsigoColors;
    final currentWeekStart = today.startOfWeek;
    final firstWeekStart = currentWeekStart.subtractDays((weeks - 1) * 7);
    final weekStarts = List<CalendarDate>.generate(
      weeks,
      (index) => firstWeekStart.addDays(index * 7),
      growable: false,
    );

    const spacing = 3.5;

    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth - (showLabels ? 24 : 0)
            : 320.0;

        final double tileSize = showLabels
            ? 13.0
            : ((availableWidth - (weeks - 1) * spacing) / weeks).clamp(
                10.0,
                16.0,
              );

        final gridContent = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showLabels) ...[
              _MonthLabelsRow(
                weekStarts: weekStarts,
                tileSize: tileSize,
                spacing: spacing,
                strings: strings,
                color: tokens.mutedText,
              ),
              const SizedBox(height: 6),
            ],
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var w = 0; w < weekStarts.length; w++) ...[
                  if (w > 0) const SizedBox(width: spacing),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var dayOffset = 0; dayOffset < 7; dayOffset++) ...[
                        if (dayOffset > 0) const SizedBox(height: spacing),
                        _HeatmapTile(
                          date: weekStarts[w].addDays(dayOffset),
                          today: today,
                          isCompleted: completedDates.contains(
                            weekStarts[w].addDays(dayOffset),
                          ),
                          isScheduled: frequency.isScheduledOn(
                            weekStarts[w].addDays(dayOffset),
                          ),
                          habitColor: habitColor,
                          tokens: tokens,
                          size: tileSize,
                          onTap: onDateTap,
                        ),
                      ],
                    ],
                  ),
                ],
              ],
            ),
          ],
        );

        final scrollable = SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          reverse: true,
          physics: const BouncingScrollPhysics(),
          child: gridContent,
        );

        if (!showLabels) {
          return scrollable;
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var day = 1; day <= 7; day++) ...[
                    if (day > 1) const SizedBox(height: spacing),
                    SizedBox(
                      height: tileSize,
                      width: 14,
                      child: Center(
                        child: Text(
                          day.isOdd ? strings.singleLetterWeekday(day) : '',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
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

class _MonthLabelsRow extends StatelessWidget {
  const _MonthLabelsRow({
    required this.weekStarts,
    required this.tileSize,
    required this.spacing,
    required this.strings,
    required this.color,
  });

  final List<CalendarDate> weekStarts;
  final double tileSize;
  final double spacing;
  final AppStrings strings;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final columnStep = tileSize + spacing;
    final totalWidth = weekStarts.length * columnStep - spacing;

    final labels = <Widget>[];
    int? lastMonth;

    for (var i = 0; i < weekStarts.length; i++) {
      final month = weekStarts[i].month;
      if (month != lastMonth) {
        labels.add(
          Positioned(
            left: i * columnStep,
            child: Text(
              strings.shortMonth(month),
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ),
        );
        lastMonth = month;
      }
    }

    return SizedBox(
      width: totalWidth,
      height: 14,
      child: Stack(clipBehavior: Clip.none, children: labels),
    );
  }
}

class _HeatmapTile extends StatelessWidget {
  const _HeatmapTile({
    required this.date,
    required this.today,
    required this.isCompleted,
    required this.isScheduled,
    required this.habitColor,
    required this.tokens,
    required this.size,
    required this.onTap,
  });

  final CalendarDate date;
  final CalendarDate today;
  final bool isCompleted;
  final bool isScheduled;
  final Color habitColor;
  final TsigoColors tokens;
  final double size;
  final ValueChanged<CalendarDate>? onTap;

  @override
  Widget build(BuildContext context) {
    final isFuture = date.isAfter(today);
    final isToday = date == today;

    final Color fillColor;
    if (isFuture) {
      fillColor = tokens.futureTile;
    } else if (isCompleted) {
      fillColor = habitColor;
    } else if (!isScheduled) {
      fillColor = tokens.emptyTile.withValues(alpha: 0.45);
    } else {
      fillColor = tokens.emptyTile;
    }

    final tile = Tooltip(
      message: date.toIsoString(),
      waitDuration: const Duration(milliseconds: 500),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: fillColor,
          borderRadius: BorderRadius.circular(size * 0.28),
          border: isToday
              ? Border.all(
                  color: isCompleted
                      ? Theme.of(context).colorScheme.onSurface
                      : habitColor.withValues(alpha: 0.85),
                  width: 1.4,
                )
              : null,
        ),
      ),
    );

    if (onTap == null || isFuture) return tile;

    return GestureDetector(onTap: () => onTap!(date), child: tile);
  }
}
