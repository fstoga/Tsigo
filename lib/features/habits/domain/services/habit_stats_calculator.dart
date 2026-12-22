import 'package:tsigo/core/date/calendar_date.dart';
import 'package:tsigo/features/habits/domain/entities/habit.dart';
import 'package:tsigo/features/habits/domain/entities/habit_frequency.dart';
import 'package:tsigo/features/habits/domain/entities/habit_stats.dart';

/// Pure domain service that computes streaks and completion metrics for a habit.
///
/// Time is injected via [today] rather than calling `DateTime.now()` inside,
/// making every calculation deterministic and trivially unit-testable.
abstract final class HabitStatsCalculator {
  /// Computes a [HabitStats] snapshot for [habit] given its [completedDates]
  /// as of [today].
  static HabitStats calculate({
    required Habit habit,
    required Set<CalendarDate> completedDates,
    required CalendarDate today,
  }) {
    final currentWeekStart = today.startOfWeek;
    final completionsThisWeek = completedDates
        .where((date) => date.startOfWeek == currentWeekStart)
        .length;
    final completionsThisMonth = completedDates
        .where((date) => date.year == today.year && date.month == today.month)
        .length;

    final byWeekday = <int, int>{
      for (var day = DateTime.monday; day <= DateTime.sunday; day++) day: 0,
    };
    for (final date in completedDates) {
      byWeekday[date.weekday] = (byWeekday[date.weekday] ?? 0) + 1;
    }

    int? bestWeekday;
    var bestWeekdayCount = 0;
    for (var day = DateTime.monday; day <= DateTime.sunday; day++) {
      final count = byWeekday[day] ?? 0;
      if (count > bestWeekdayCount) {
        bestWeekdayCount = count;
        bestWeekday = day;
      }
    }

    final (currentStreak, bestStreak, streakUnit) = switch (habit.frequency) {
      DailyFrequency() => (
        _dailyCurrentStreak(completedDates, today),
        _dailyBestStreak(completedDates),
        StreakUnit.days,
      ),
      SpecificDaysFrequency(:final weekdays) => (
        _specificDaysCurrentStreak(completedDates, weekdays, today),
        _specificDaysBestStreak(completedDates, weekdays),
        StreakUnit.days,
      ),
      WeeklyGoalFrequency(:final timesPerWeek) => (
        _weeklyCurrentStreak(completedDates, timesPerWeek, today),
        _weeklyBestStreak(completedDates, timesPerWeek),
        StreakUnit.weeks,
      ),
    };

    return HabitStats(
      currentStreak: currentStreak,
      bestStreak: bestStreak,
      streakUnit: streakUnit,
      totalCompletions: completedDates.length,
      completionsThisWeek: completionsThisWeek,
      completionsThisMonth: completionsThisMonth,
      completionRate30Days: _completionRate30Days(
        habit: habit,
        completedDates: completedDates,
        today: today,
      ),
      isCompletedToday: completedDates.contains(today),
      completionsByWeekday: Map<int, int>.unmodifiable(byWeekday),
      bestWeekday: bestWeekday,
    );
  }

  static int _dailyCurrentStreak(
    Set<CalendarDate> completedDates,
    CalendarDate today,
  ) {
    if (completedDates.isEmpty) return 0;

    // Grace period: if today is not completed yet, the streak stays alive
    // as long as yesterday was completed.
    var cursor = completedDates.contains(today) ? today : today.subtractDays(1);

    var streak = 0;
    while (completedDates.contains(cursor)) {
      streak++;
      cursor = cursor.subtractDays(1);
    }
    return streak;
  }

  static int _dailyBestStreak(Set<CalendarDate> completedDates) {
    if (completedDates.isEmpty) return 0;

    final sorted = completedDates.toList()..sort();
    var best = 1;
    var run = 1;

    for (var i = 1; i < sorted.length; i++) {
      if (sorted[i].daysSince(sorted[i - 1]) == 1) {
        run++;
        if (run > best) best = run;
      } else {
        run = 1;
      }
    }
    return best;
  }

  static int _specificDaysCurrentStreak(
    Set<CalendarDate> completedDates,
    Set<int> weekdays,
    CalendarDate today,
  ) {
    // Only scheduled weekdays count toward the streak so bonus completions on
    // rest days cannot artificially inflate it (they still appear in the
    // heatmap and total completions).
    final scheduledPastOrToday =
        completedDates
            .where(
              (date) => !date.isAfter(today) && weekdays.contains(date.weekday),
            )
            .toList()
          ..sort((a, b) => b.compareTo(a));

    if (scheduledPastOrToday.isEmpty) return 0;

    // If any scheduled weekday strictly between the latest scheduled completion
    // and today was missed, the active streak is broken. Today itself still has
    // a grace period until the day ends.
    if (_hasMissedScheduledDayBetween(
      scheduledPastOrToday.first,
      today,
      weekdays,
    )) {
      return 0;
    }

    var streak = 1;
    for (var i = 1; i < scheduledPastOrToday.length; i++) {
      if (_hasMissedScheduledDayBetween(
        scheduledPastOrToday[i],
        scheduledPastOrToday[i - 1],
        weekdays,
      )) {
        break;
      }
      streak++;
    }
    return streak;
  }

  static int _specificDaysBestStreak(
    Set<CalendarDate> completedDates,
    Set<int> weekdays,
  ) {
    final sorted =
        completedDates.where((date) => weekdays.contains(date.weekday)).toList()
          ..sort();

    if (sorted.isEmpty) return 0;

    var best = 1;
    var run = 1;

    for (var i = 1; i < sorted.length; i++) {
      if (_hasMissedScheduledDayBetween(sorted[i - 1], sorted[i], weekdays)) {
        run = 1;
      } else {
        run++;
        if (run > best) best = run;
      }
    }
    return best;
  }

  /// Returns `true` if at least one weekday in [weekdays] falls strictly
  /// between [earlier] and [later] (`earlier < d < later`).
  ///
  /// Runs in O(1) time (checks at most 6 days because any gap >= 7 covers all
  /// seven weekdays).
  static bool _hasMissedScheduledDayBetween(
    CalendarDate earlier,
    CalendarDate later,
    Set<int> weekdays,
  ) {
    final gap = later.daysSince(earlier) - 1;
    if (gap <= 0) return false;
    if (gap >= 7) return true;

    for (var offset = 1; offset <= gap; offset++) {
      if (weekdays.contains(earlier.addDays(offset).weekday)) {
        return true;
      }
    }
    return false;
  }

  static Map<CalendarDate, int> _groupByWeek(Set<CalendarDate> completedDates) {
    final counts = <CalendarDate, int>{};
    for (final date in completedDates) {
      final weekStart = date.startOfWeek;
      counts[weekStart] = (counts[weekStart] ?? 0) + 1;
    }
    return counts;
  }

  static int _weeklyCurrentStreak(
    Set<CalendarDate> completedDates,
    int timesPerWeek,
    CalendarDate today,
  ) {
    if (completedDates.isEmpty) return 0;

    final countsByWeek = _groupByWeek(completedDates);
    final currentWeek = today.startOfWeek;

    bool isMet(CalendarDate weekStart) =>
        (countsByWeek[weekStart] ?? 0) >= timesPerWeek;

    // Grace period: if the current week hasn't reached the goal yet, check
    // from last week so the streak isn't prematurely lost on Monday morning.
    var cursor = isMet(currentWeek) ? currentWeek : currentWeek.subtractDays(7);

    var streak = 0;
    while (isMet(cursor)) {
      streak++;
      cursor = cursor.subtractDays(7);
    }
    return streak;
  }

  static int _weeklyBestStreak(
    Set<CalendarDate> completedDates,
    int timesPerWeek,
  ) {
    if (completedDates.isEmpty) return 0;

    final countsByWeek = _groupByWeek(completedDates);
    final metWeeks =
        countsByWeek.entries
            .where((entry) => entry.value >= timesPerWeek)
            .map((entry) => entry.key)
            .toList()
          ..sort();

    if (metWeeks.isEmpty) return 0;

    var best = 1;
    var run = 1;

    for (var i = 1; i < metWeeks.length; i++) {
      if (metWeeks[i].daysSince(metWeeks[i - 1]) == 7) {
        run++;
        if (run > best) best = run;
      } else {
        run = 1;
      }
    }
    return best;
  }

  static double _completionRate30Days({
    required Habit habit,
    required Set<CalendarDate> completedDates,
    required CalendarDate today,
  }) {
    // Always evaluate the literal last 30 calendar days (today - 29 .. today)
    // so backfilled completions or newly created habits show an honest 30-day
    // consistency rate instead of a misleading 100%.
    final windowStart = today.subtractDays(29);
    const windowDays = 30;

    final completedInWindow = completedDates
        .where((date) => !date.isBefore(windowStart) && !date.isAfter(today))
        .length;

    final double expected = switch (habit.frequency) {
      DailyFrequency() => windowDays.toDouble(),
      SpecificDaysFrequency(:final weekdays) => _countScheduledDays(
        windowStart,
        today,
        weekdays,
      ).toDouble(),
      WeeklyGoalFrequency(:final timesPerWeek) =>
        timesPerWeek * (windowDays / 7.0),
    };

    if (expected <= 0) return 0;
    return (completedInWindow / expected).clamp(0.0, 1.0);
  }

  static int _countScheduledDays(
    CalendarDate start,
    CalendarDate end,
    Set<int> weekdays,
  ) {
    var count = 0;
    var cursor = start;
    while (!cursor.isAfter(end)) {
      if (weekdays.contains(cursor.weekday)) count++;
      cursor = cursor.addDays(1);
    }
    return count;
  }
}
