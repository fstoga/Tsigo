import 'package:material_ui/material_ui.dart';
import 'package:tsigo/app/theme.dart';
import 'package:tsigo/core/date/calendar_date.dart';
import 'package:tsigo/core/l10n/app_strings.dart';
import 'package:tsigo/features/habits/domain/entities/habit_frequency.dart';
import 'package:tsigo/features/habits/domain/entities/habit_stats.dart';
import 'package:tsigo/features/habits/presentation/constants/habit_visuals.dart';
import 'package:tsigo/features/habits/presentation/providers/habit_providers.dart';

/// Minimalist Home cover screen displaying today's overall progress summary
/// and a clean, compact habit checklist for effortless daily check-ins.
class HabitHomeOverview extends StatelessWidget {
  const HabitHomeOverview({
    super.key,
    required this.items,
    required this.today,
    required this.strings,
    required this.scrollController,
    required this.onToggleToday,
    required this.onOpenDetail,
    required this.onOpenHeatmaps,
  });

  final List<HabitWithStats> items;
  final CalendarDate today;
  final AppStrings strings;
  final ScrollController scrollController;
  final ValueChanged<String> onToggleToday;
  final ValueChanged<String> onOpenDetail;
  final VoidCallback onOpenHeatmaps;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tsigoColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeItems = items.where((e) => !e.habit.isArchived).toList();
    final total = activeItems.length;
    final done = activeItems.where((e) => e.stats.isCompletedToday).length;
    final ratio = total == 0 ? 0.0 : done / total;
    final allDone = total > 0 && done == total;

    final avgRate30 = total == 0
        ? 0.0
        : activeItems
                  .map((e) => e.stats.completionRate30Days)
                  .reduce((a, b) => a + b) /
              total;

    var topStreak = 0;
    for (final item in activeItems) {
      if (item.stats.streakUnit == StreakUnit.days &&
          item.stats.currentStreak > topStreak) {
        topStreak = item.stats.currentStreak;
      }
    }

    final progressColor = allDone
        ? const Color(0xFF10D98E)
        : (isDark ? const Color(0xFFF8FAFC) : const Color(0xFF111318));

    return ListView(
      controller: scrollController,
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 108),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Text(
            strings.formatTodayHeading(
              today.year,
              today.month,
              today.day,
              today.weekday,
            ),
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        allDone
                            ? strings.allDoneToday
                            : strings.todayProgressTitle,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: allDone
                              ? const Color(0xFF10D98E)
                              : tokens.mutedText,
                        ),
                      ),
                    ),
                    Text(
                      '$done / $total',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(end: ratio),
                    duration: const Duration(milliseconds: 240),
                    curve: Curves.easeOut,
                    builder: (context, value, _) {
                      return LinearProgressIndicator(
                        value: value,
                        minHeight: 7,
                        color: progressColor,
                        backgroundColor: isDark
                            ? Colors.white.withValues(alpha: 0.08)
                            : tokens.emptyTile,
                      );
                    },
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    _MiniOverviewMetric(
                      icon: Icons.show_chart_rounded,
                      label: strings.average30Days,
                      value: '${(avgRate30 * 100).round()}%',
                    ),
                    const SizedBox(width: 20),
                    _MiniOverviewMetric(
                      icon: Icons.local_fire_department_rounded,
                      label: strings.topActiveStreak,
                      value: strings.streakLabel(topStreak, StreakUnit.days),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    indent: 16,
                    endIndent: 16,
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.07)
                        : tokens.cardBorder,
                  ),
                _HomeHabitRow(
                  item: items[i],
                  strings: strings,
                  isDark: isDark,
                  onToggleToday: () => onToggleToday(items[i].habit.id),
                  onOpenDetail: () => onOpenDetail(items[i].habit.id),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: TextButton.icon(
            key: const Key('home-open-heatmaps-button'),
            onPressed: onOpenHeatmaps,
            style: TextButton.styleFrom(foregroundColor: tokens.mutedText),
            icon: const Icon(Icons.grid_view_rounded, size: 16),
            label: Text(
              strings.viewHeatmapsLink,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    );
  }
}

class _MiniOverviewMetric extends StatelessWidget {
  const _MiniOverviewMetric({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tsigoColors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: tokens.mutedText),
        const SizedBox(width: 5),
        Text(
          '$label: ',
          style: TextStyle(fontSize: 12, color: tokens.mutedText),
        ),
        Text(
          value,
          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}

class _HomeHabitRow extends StatelessWidget {
  const _HomeHabitRow({
    required this.item,
    required this.strings,
    required this.isDark,
    required this.onToggleToday,
    required this.onOpenDetail,
  });

  final HabitWithStats item;
  final AppStrings strings;
  final bool isDark;
  final VoidCallback onToggleToday;
  final VoidCallback onOpenDetail;

  @override
  Widget build(BuildContext context) {
    final habit = item.habit;
    final stats = item.stats;
    final tokens = context.tsigoColors;
    final habitColor = Color(habit.colorValue);
    final isDone = stats.isCompletedToday;

    final secondaryMeta = switch (habit.frequency) {
      WeeklyGoalFrequency(:final timesPerWeek) => strings.weeklyProgress(
        stats.completionsThisWeek,
        timesPerWeek,
      ),
      _ => strings.describeFrequency(habit.frequency),
    };

    return InkWell(
      onTap: onOpenDetail,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: habitColor.withValues(alpha: isDark ? 0.18 : 0.14),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(
                HabitVisuals.iconFor(habit.iconKey),
                color: habitColor,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    habit.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          secondaryMeta,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: tokens.mutedText,
                          ),
                        ),
                      ),
                      if (stats.currentStreak > 0) ...[
                        Text(
                          '  ·  ',
                          style: TextStyle(
                            fontSize: 12,
                            color: tokens.mutedText,
                          ),
                        ),
                        Icon(
                          Icons.local_fire_department_rounded,
                          size: 13,
                          color: habitColor,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          strings.streakLabel(
                            stats.currentStreak,
                            stats.streakUnit,
                          ),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: habitColor,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Tooltip(
              message: isDone ? strings.doneToday : strings.markToday,
              child: GestureDetector(
                key: Key('toggle-today-${habit.id}'),
                behavior: HitTestBehavior.opaque,
                onTap: onToggleToday,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  curve: Curves.easeOut,
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: isDone
                        ? habitColor
                        : habitColor.withValues(alpha: isDark ? 0.14 : 0.14),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(
                    Icons.check_rounded,
                    size: 19,
                    color: isDone
                        ? (habitColor.computeLuminance() > 0.45
                              ? const Color(0xFF0A0A0C)
                              : Colors.white)
                        : habitColor.withValues(alpha: 0.72),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
