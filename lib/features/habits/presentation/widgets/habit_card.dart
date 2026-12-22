import 'package:material_ui/material_ui.dart';
import 'package:tsigo/app/theme.dart';
import 'package:tsigo/core/date/calendar_date.dart';
import 'package:tsigo/core/l10n/app_strings.dart';
import 'package:tsigo/core/widgets/tactile_check_burst.dart';
import 'package:tsigo/features/habits/domain/entities/habit_frequency.dart';
import 'package:tsigo/features/habits/presentation/constants/habit_visuals.dart';
import 'package:tsigo/features/habits/presentation/providers/habit_providers.dart';
import 'package:tsigo/features/habits/presentation/widgets/habit_heatmap.dart';

/// iOS-inspired habit card with subtle ambient color tint, crisp typography,
/// one-tap today squircle button, and a dense color-tinted heatmap.
class HabitCard extends StatelessWidget {
  const HabitCard({
    super.key,
    required this.item,
    required this.today,
    required this.strings,
    required this.onToggleToday,
    required this.onOpenDetail,
  });

  final HabitWithStats item;
  final CalendarDate today;
  final AppStrings strings;
  final VoidCallback onToggleToday;
  final VoidCallback onOpenDetail;

  @override
  Widget build(BuildContext context) {
    final habit = item.habit;
    final stats = item.stats;
    final tokens = context.tsigoColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final habitColor = Color(habit.colorValue);
    final isDone = stats.isCompletedToday;
    final isScheduledToday = habit.frequency.isScheduledOn(today);
    final isTodayDisabled = !isScheduledToday && !isDone;
    final subtitle = habit.description.isNotEmpty
        ? habit.description
        : strings.describeFrequency(habit.frequency);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: isDark
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[
                  Color.alphaBlend(
                    habitColor.withValues(alpha: 0.12),
                    Colors.white.withValues(alpha: 0.065),
                  ),
                  Color.alphaBlend(
                    habitColor.withValues(alpha: 0.04),
                    Colors.white.withValues(alpha: 0.035),
                  ),
                ],
              )
            : null,
        color: isDark ? null : tokens.card,
        border: Border.all(
          color: isDark
              ? Color.alphaBlend(
                  habitColor.withValues(alpha: 0.18),
                  Colors.white.withValues(alpha: 0.10),
                )
              : tokens.cardBorder,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(22),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onOpenDetail,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(15, 14, 15, 13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: habitColor.withValues(
                          alpha: isDark ? 0.18 : 0.14,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        HabitVisuals.iconFor(habit.iconKey),
                        color: habitColor,
                        size: 21,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  habit.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                              ),
                              if (habit.isArchived) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: tokens.subtlePill,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    strings.archivedBadge,
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      color: tokens.mutedText,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: tokens.mutedText,
                              letterSpacing: -0.1,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Tooltip(
                      message: isTodayDisabled
                          ? strings.restDayLabel
                          : isDone
                          ? strings.doneToday
                          : strings.markToday,
                      child: GestureDetector(
                        key: Key('toggle-today-${habit.id}'),
                        behavior: HitTestBehavior.opaque,
                        onTap: isTodayDisabled ? null : onToggleToday,
                        child: TactileCheckBurst(
                          isCompleted: isDone,
                          burstColor: habitColor,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 170),
                            curve: Curves.easeOut,
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: isTodayDisabled
                                  ? tokens.futureTile
                                  : isDone
                                  ? habitColor
                                  : habitColor.withValues(
                                      alpha: isDark ? 0.16 : 0.14,
                                    ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              isTodayDisabled
                                  ? Icons.remove_rounded
                                  : Icons.check_rounded,
                              size: 20,
                              color: isTodayDisabled
                                  ? tokens.mutedText.withValues(alpha: 0.45)
                                  : isDone
                                  ? _contrastOn(habitColor)
                                  : habitColor.withValues(alpha: 0.75),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                HabitHeatmap(
                  completedDates: item.completedDates,
                  habitColor: habitColor,
                  frequency: habit.frequency,
                  today: today,
                  strings: strings,
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _BottomPill(
                      icon: Icons.local_fire_department_rounded,
                      label: strings.streakLabel(
                        stats.currentStreak,
                        stats.streakUnit,
                      ),
                      color: stats.currentStreak > 0
                          ? habitColor
                          : tokens.mutedText,
                      isDark: isDark,
                    ),
                    if (habit.frequency case WeeklyGoalFrequency(
                      :final timesPerWeek,
                    ))
                      _BottomPill(
                        icon: Icons.flag_rounded,
                        label: strings.weeklyProgress(
                          stats.completionsThisWeek,
                          timesPerWeek,
                        ),
                        color: tokens.mutedText,
                        isDark: isDark,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static Color _contrastOn(Color color) {
    return color.computeLuminance() > 0.45
        ? const Color(0xFF0A0A0C)
        : Colors.white;
  }
}

class _BottomPill extends StatelessWidget {
  const _BottomPill({
    required this.icon,
    required this.label,
    required this.color,
    required this.isDark,
  });

  final IconData icon;
  final String label;
  final Color color;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.14 : 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: color,
              letterSpacing: -0.1,
            ),
          ),
        ],
      ),
    );
  }
}
