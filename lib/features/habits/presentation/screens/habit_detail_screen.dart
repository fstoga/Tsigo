import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tsigo/app/providers/settings_provider.dart';
import 'package:tsigo/app/theme.dart';
import 'package:tsigo/core/date/calendar_date.dart';
import 'package:tsigo/core/l10n/app_strings.dart';
import 'package:tsigo/core/widgets/tsigo_backdrop.dart';
import 'package:tsigo/features/calendar/presentation/schedule_calendar_dialog.dart';
import 'package:tsigo/features/habits/domain/entities/habit.dart';
import 'package:tsigo/features/habits/domain/entities/habit_frequency.dart';
import 'package:tsigo/features/habits/domain/entities/habit_stats.dart';
import 'package:tsigo/features/habits/presentation/constants/habit_visuals.dart';
import 'package:tsigo/features/habits/presentation/providers/habit_providers.dart';
import 'package:tsigo/features/habits/presentation/screens/habit_form_sheet.dart';
import 'package:tsigo/features/habits/presentation/widgets/habit_heatmap.dart';

/// Detailed habit view displaying statistics, a full 52-week heatmap, and an
/// interactive monthly calendar to mark or correct past dates.
class HabitDetailScreen extends ConsumerStatefulWidget {
  const HabitDetailScreen({super.key, required this.habitId});

  final String habitId;

  @override
  ConsumerState<HabitDetailScreen> createState() => _HabitDetailScreenState();
}

class _HabitDetailScreenState extends ConsumerState<HabitDetailScreen> {
  late int _displayYear;
  late int _displayMonth;

  @override
  void initState() {
    super.initState();
    final today = ref.read(todayProvider);
    _displayYear = today.year;
    _displayMonth = today.month;
  }

  void _shiftMonth(int delta) {
    final next = DateTime.utc(_displayYear, _displayMonth + delta);
    setState(() {
      _displayYear = next.year;
      _displayMonth = next.month;
    });
  }

  Future<void> _confirmDelete(Habit habit, AppStrings strings) async {
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.deleteHabitTitle),
        content: Text(strings.deleteHabitConfirm(habit.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(strings.cancel),
          ),
          FilledButton(
            key: const Key('confirm-delete-habit-button'),
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Colors.white,
            ),
            child: Text(strings.delete),
          ),
        ],
      ),
    );

    if (confirmed ?? false) {
      final actions = ref.read(habitActionsProvider);
      final deleteFuture = actions.deleteHabit(habit.id);
      if (mounted) {
        Navigator.of(context).pop();
      }
      try {
        await deleteFuture;
      } on Object catch (error) {
        messenger.showSnackBar(SnackBar(content: Text('$error')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final today = ref.watch(todayProvider);
    final tokens = context.tsigoColors;
    final summariesAsync = ref.watch(habitSummariesProvider);

    final item = summariesAsync.asData?.value
        .where((e) => e.habit.id == widget.habitId)
        .firstOrNull;

    if (item == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final habit = item.habit;
    final stats = item.stats;
    final habitColor = Color(habit.colorValue);
    final actions = ref.read(habitActionsProvider);

    return TsigoBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: habitColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(
                  HabitVisuals.iconFor(habit.iconKey),
                  color: habitColor,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Tooltip(
                  message: habit.name,
                  child: Text(habit.name, overflow: TextOverflow.ellipsis),
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              key: const Key('schedule-calendar-button'),
              tooltip: strings.googleCalendarTitle,
              onPressed: () =>
                  unawaited(ScheduleCalendarDialog.show(context, habit: habit)),
              icon: const Icon(Icons.calendar_month_outlined),
            ),
            IconButton(
              tooltip: strings.edit,
              onPressed: () => unawaited(
                HabitFormDialog.show(context, existingHabit: habit),
              ),
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              tooltip: habit.isArchived ? strings.unarchive : strings.archive,
              onPressed: () => unawaited(
                actions.setArchived(habit.id, archived: !habit.isArchived),
              ),
              icon: Icon(
                habit.isArchived
                    ? Icons.unarchive_outlined
                    : Icons.archive_outlined,
              ),
            ),
            IconButton(
              key: const Key('delete-habit-button'),
              tooltip: strings.delete,
              onPressed: () => unawaited(_confirmDelete(habit, strings)),
              icon: Icon(
                Icons.delete_outline_rounded,
                color: Theme.of(context).colorScheme.error,
              ),
            ),
          ],
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        habit.name,
                        style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                          height: 1.2,
                        ),
                      ),
                      if (habit.description.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          habit.description,
                          style: TextStyle(
                            fontSize: 14,
                            color: tokens.mutedText,
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      _StreakMotivationBanner(
                        stats: stats,
                        habitColor: habitColor,
                        strings: strings,
                      ),
                    ],
                  ),
                ),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final crossCount = constraints.maxWidth > 540 ? 4 : 2;
                    return GridView.count(
                      crossAxisCount: crossCount,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: crossCount == 4 ? 1.55 : 2.1,
                      children: [
                        _StatCard(
                          label: strings.currentStreak,
                          value: strings.streakLabel(
                            stats.currentStreak,
                            stats.streakUnit,
                          ),
                          icon: Icons.local_fire_department_rounded,
                          accent: habitColor,
                        ),
                        _StatCard(
                          label: strings.bestStreak,
                          value: strings.streakLabel(
                            stats.bestStreak,
                            stats.streakUnit,
                          ),
                          icon: Icons.emoji_events_rounded,
                          accent: const Color(0xFFFBBF24),
                        ),
                        _StatCard(
                          label: strings.last30Days,
                          value:
                              '${(stats.completionRate30Days * 100).round()}%',
                          icon: Icons.show_chart_rounded,
                          accent: const Color(0xFF38BDF8),
                        ),
                        _StatCard(
                          label: strings.totalCompletions,
                          value: '${stats.totalCompletions}',
                          icon: Icons.check_circle_outline_rounded,
                          accent: const Color(0xFFA78BFA),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                strings.annualActivity,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Text(
                              strings.describeFrequency(habit.frequency),
                              style: TextStyle(
                                fontSize: 12,
                                color: tokens.mutedText,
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
                          weeks: 52,
                          showWeekdayLabels: true,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: _WeekdayConsistencySection(
                      completionsByWeekday: stats.completionsByWeekday,
                      completionsThisMonth: stats.completionsThisMonth,
                      bestWeekday: stats.bestWeekday,
                      habitColor: habitColor,
                      strings: strings,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: _InteractiveMonthCalendar(
                      year: _displayYear,
                      month: _displayMonth,
                      today: today,
                      frequency: habit.frequency,
                      completedDates: item.completedDates,
                      habitColor: habitColor,
                      strings: strings,
                      onPreviousMonth: () => _shiftMonth(-1),
                      onNextMonth: () => _shiftMonth(1),
                      onToggleDate: (date) =>
                          unawaited(actions.toggleCompletion(habit.id, date)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tsigoColors;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                Icon(icon, size: 16, color: accent),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: tokens.mutedText,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WeekdayConsistencySection extends StatelessWidget {
  const _WeekdayConsistencySection({
    required this.completionsByWeekday,
    required this.completionsThisMonth,
    required this.bestWeekday,
    required this.habitColor,
    required this.strings,
  });

  final Map<int, int> completionsByWeekday;
  final int completionsThisMonth;
  final int? bestWeekday;
  final Color habitColor;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tsigoColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    var maxCount = 0;
    for (final count in completionsByWeekday.values) {
      if (count > maxCount) maxCount = count;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                strings.weekdayConsistency,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Wrap(
              spacing: 8,
              children: [
                _DetailPill(
                  label: '${strings.thisMonth}: $completionsThisMonth',
                  color: tokens.mutedText,
                  isDark: isDark,
                ),
                if (bestWeekday != null)
                  _DetailPill(
                    label:
                        '${strings.bestWeekdayLabel}: ${strings.shortWeekday(bestWeekday!)}',
                    color: habitColor,
                    isDark: isDark,
                  ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 98,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (
                var day = DateTime.monday;
                day <= DateTime.sunday;
                day++
              ) ...[
                if (day > DateTime.monday) const SizedBox(width: 8),
                Expanded(
                  child: _WeekdayBar(
                    label: strings.shortWeekday(day),
                    count: completionsByWeekday[day] ?? 0,
                    maxCount: maxCount,
                    isBest: bestWeekday == day && maxCount > 0,
                    habitColor: habitColor,
                    isDark: isDark,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _DetailPill extends StatelessWidget {
  const _DetailPill({
    required this.label,
    required this.color,
    required this.isDark,
  });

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
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

class _WeekdayBar extends StatelessWidget {
  const _WeekdayBar({
    required this.label,
    required this.count,
    required this.maxCount,
    required this.isBest,
    required this.habitColor,
    required this.isDark,
  });

  final String label;
  final int count;
  final int maxCount;
  final bool isBest;
  final Color habitColor;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tsigoColors;
    final fraction = maxCount == 0 ? 0.0 : (count / maxCount);
    final barHeight = count == 0 ? 6.0 : (12.0 + fraction * 36.0);

    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text(
          '$count',
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: isBest ? FontWeight.w700 : FontWeight.w500,
            color: isBest ? habitColor : tokens.mutedText,
          ),
        ),
        const SizedBox(height: 4),
        AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          height: barHeight,
          width: double.infinity,
          decoration: BoxDecoration(
            color: count == 0
                ? (isDark
                      ? Colors.white.withValues(alpha: 0.07)
                      : tokens.emptyTile)
                : habitColor.withValues(alpha: isBest ? 1.0 : 0.55),
            borderRadius: BorderRadius.circular(6),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isBest ? FontWeight.w700 : FontWeight.w500,
            color: isBest
                ? Theme.of(context).colorScheme.onSurface
                : tokens.mutedText,
          ),
        ),
      ],
    );
  }
}

class _InteractiveMonthCalendar extends StatelessWidget {
  const _InteractiveMonthCalendar({
    required this.year,
    required this.month,
    required this.today,
    required this.frequency,
    required this.completedDates,
    required this.habitColor,
    required this.strings,
    required this.onPreviousMonth,
    required this.onNextMonth,
    required this.onToggleDate,
  });

  final int year;
  final int month;
  final CalendarDate today;
  final HabitFrequency frequency;
  final Set<CalendarDate> completedDates;
  final Color habitColor;
  final AppStrings strings;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;
  final ValueChanged<CalendarDate> onToggleDate;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tsigoColors;
    final firstOfMonth = CalendarDate(year, month, 1);
    final daysInMonth = DateTime.utc(year, month + 1, 0).day;
    final leadingBlanks = firstOfMonth.weekday - DateTime.monday;
    final isCurrentOrFutureMonth =
        year > today.year || (year == today.year && month >= today.month);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    strings.fullMonthYear(year, month),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    strings.editHistory,
                    style: TextStyle(fontSize: 12, color: tokens.mutedText),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: onPreviousMonth,
              icon: const Icon(Icons.chevron_left_rounded),
            ),
            IconButton(
              onPressed: isCurrentOrFutureMonth ? null : onNextMonth,
              icon: const Icon(Icons.chevron_right_rounded),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            for (var d = 1; d <= 7; d++)
              Expanded(
                child: Center(
                  child: Text(
                    strings.shortWeekday(d),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: tokens.mutedText,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            mainAxisSpacing: 6,
            crossAxisSpacing: 6,
            childAspectRatio: 1.25,
          ),
          itemCount: leadingBlanks + daysInMonth,
          itemBuilder: (context, index) {
            if (index < leadingBlanks) return const SizedBox.shrink();

            final day = index - leadingBlanks + 1;
            final date = CalendarDate(year, month, day);
            final isFuture = date.isAfter(today);
            final isToday = date == today;
            final isDone = completedDates.contains(date);
            final isScheduled = frequency.isScheduledOn(date);
            final isDisabled = isFuture || (!isScheduled && !isDone);

            return InkWell(
              onTap: isDisabled ? null : () => onToggleDate(date),
              borderRadius: BorderRadius.circular(10),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                decoration: BoxDecoration(
                  color: isDone
                      ? habitColor
                      : isDisabled
                      ? tokens.futureTile
                      : tokens.emptyTile,
                  borderRadius: BorderRadius.circular(10),
                  border: isToday && !isDisabled
                      ? Border.all(
                          color: isDone
                              ? Theme.of(context).colorScheme.onSurface
                              : habitColor,
                          width: 1.8,
                        )
                      : null,
                ),
                child: Center(
                  child: Text(
                    '$day',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: isDone || (isToday && !isDisabled)
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: isDone
                          ? (habitColor.computeLuminance() > 0.45
                                ? const Color(0xFF0B0E14)
                                : Colors.white)
                          : isDisabled
                          ? tokens.mutedText.withValues(alpha: 0.35)
                          : Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _StreakMotivationBanner extends StatelessWidget {
  const _StreakMotivationBanner({
    required this.stats,
    required this.habitColor,
    required this.strings,
  });

  final HabitStats stats;
  final Color habitColor;
  final AppStrings strings;

  int _nextMilestone(int current, StreakUnit unit) {
    final milestones = unit == StreakUnit.weeks
        ? const <int>[2, 4, 8, 12, 26, 52]
        : const <int>[3, 7, 14, 21, 30, 60, 100, 365];
    for (final target in milestones) {
      if (current < target) return target;
    }
    return ((current ~/ 100) + 1) * 100;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tsigoColors;
    final isPersonalRecord =
        stats.currentStreak >= 3 && stats.currentStreak == stats.bestStreak;
    final target = _nextMilestone(stats.currentStreak, stats.streakUnit);
    final remaining = target - stats.currentStreak;
    final accent = isPersonalRecord ? const Color(0xFFFBBF24) : habitColor;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: accent.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isPersonalRecord
                ? Icons.emoji_events_rounded
                : Icons.local_fire_department_rounded,
            size: 14,
            color: accent,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              isPersonalRecord
                  ? strings.newPersonalRecord
                  : strings.nextMilestoneHint(
                      remaining,
                      target,
                      stats.streakUnit,
                    ),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isPersonalRecord
                    ? const Color(0xFFFBBF24)
                    : tokens.mutedText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
