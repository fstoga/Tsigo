import 'package:material_ui/material_ui.dart';
import 'package:tsigo/app/theme.dart';
import 'package:tsigo/core/date/calendar_date.dart';
import 'package:tsigo/core/l10n/app_strings.dart';
import 'package:tsigo/features/habits/domain/entities/habit_frequency.dart';
import 'package:tsigo/features/habits/presentation/constants/habit_visuals.dart';
import 'package:tsigo/features/habits/presentation/providers/habit_providers.dart';
import 'package:tsigo/features/habits/presentation/widgets/habit_heatmap.dart';

/// Main habit card featuring icon badge, streak pill, one-tap today toggle,
/// and a 4-month (18-week) contribution heatmap.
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
    final habitColor = Color(habit.colorValue);
    final isDone = stats.isCompletedToday;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpenDetail,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: habitColor.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: habitColor.withValues(alpha: 0.28),
                      ),
                    ),
                    child: Icon(
                      HabitVisuals.iconFor(habit.iconKey),
                      color: habitColor,
                      size: 22,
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
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.2,
                                ),
                              ),
                            ),
                            if (habit.isArchived) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: tokens.emptyTile,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  strings.archivedBadge,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: tokens.mutedText,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 3),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              strings.describeFrequency(habit.frequency),
                              style: TextStyle(
                                fontSize: 12,
                                color: tokens.mutedText,
                              ),
                            ),
                            if (stats.currentStreak > 0)
                              _MetaPill(
                                icon: Icons.local_fire_department_rounded,
                                label: strings.streakLabel(
                                  stats.currentStreak,
                                  stats.streakUnit,
                                ),
                                color: habitColor,
                              ),
                            if (habit.frequency case WeeklyGoalFrequency(
                              :final timesPerWeek,
                            ))
                              _MetaPill(
                                icon: Icons.flag_rounded,
                                label: strings.weeklyProgress(
                                  stats.completionsThisWeek,
                                  timesPerWeek,
                                ),
                                color: tokens.mutedText,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Tooltip(
                    message: isDone ? strings.doneToday : strings.markToday,
                    child: InkWell(
                      key: Key('toggle-today-${habit.id}'),
                      onTap: onToggleToday,
                      borderRadius: BorderRadius.circular(13),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        curve: Curves.easeOut,
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: isDone
                              ? habitColor
                              : habitColor.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(
                            color: isDone
                                ? habitColor
                                : habitColor.withValues(alpha: 0.35),
                            width: 1.5,
                          ),
                        ),
                        child: Icon(
                          Icons.check_rounded,
                          size: 22,
                          color: isDone
                              ? _contrastOn(habitColor)
                              : habitColor.withValues(alpha: 0.7),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              HabitHeatmap(
                completedDates: item.completedDates,
                habitColor: habitColor,
                frequency: habit.frequency,
                today: today,
                strings: strings,
              ),
            ],
          ),
        ),
      ),
    );
  }

  static Color _contrastOn(Color color) {
    return color.computeLuminance() > 0.45
        ? const Color(0xFF0B0E14)
        : Colors.white;
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 2),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }
}
