import 'package:flutter_test/flutter_test.dart';
import 'package:tsigo/core/date/calendar_date.dart';
import 'package:tsigo/features/habits/domain/entities/habit.dart';
import 'package:tsigo/features/habits/domain/entities/habit_frequency.dart';
import 'package:tsigo/features/habits/domain/entities/habit_stats.dart';
import 'package:tsigo/features/habits/domain/services/habit_stats_calculator.dart';

Habit _makeHabit({
  required HabitFrequency frequency,
  required CalendarDate createdAt,
}) {
  return Habit(
    id: 'habit-1',
    name: 'Test Habit',
    iconKey: 'bolt',
    colorValue: 0xFF4ADE80,
    frequency: frequency,
    createdAt: createdAt,
  );
}

void main() {
  group('HabitStatsCalculator - DailyFrequency', () {
    final today = CalendarDate(2026, 12, 16); // Wednesday

    test('returns zeroes when there are no completions', () {
      final habit = _makeHabit(
        frequency: const DailyFrequency(),
        createdAt: CalendarDate(2026, 12, 1),
      );

      final stats = HabitStatsCalculator.calculate(
        habit: habit,
        completedDates: const {},
        today: today,
      );

      expect(stats.currentStreak, 0);
      expect(stats.bestStreak, 0);
      expect(stats.streakUnit, StreakUnit.days);
      expect(stats.totalCompletions, 0);
      expect(stats.completionRate30Days, 0.0);
      expect(stats.isCompletedToday, isFalse);
    });

    test('counts streak including today when today is completed', () {
      final habit = _makeHabit(
        frequency: const DailyFrequency(),
        createdAt: CalendarDate(2026, 12, 1),
      );

      final stats = HabitStatsCalculator.calculate(
        habit: habit,
        completedDates: {
          CalendarDate(2026, 12, 14),
          CalendarDate(2026, 12, 15),
          CalendarDate(2026, 12, 16),
        },
        today: today,
      );

      expect(stats.currentStreak, 3);
      expect(stats.bestStreak, 3);
      expect(stats.isCompletedToday, isTrue);
      expect(stats.completionsThisWeek, 3);
      expect(stats.completionsThisMonth, 3);
      expect(stats.completionsByWeekday[DateTime.monday], 1);
      expect(stats.completionsByWeekday[DateTime.tuesday], 1);
      expect(stats.completionsByWeekday[DateTime.wednesday], 1);
      expect(stats.bestWeekday, DateTime.monday);
    });

    test('preserves active streak during today grace period', () {
      final habit = _makeHabit(
        frequency: const DailyFrequency(),
        createdAt: CalendarDate(2026, 12, 1),
      );

      final stats = HabitStatsCalculator.calculate(
        habit: habit,
        completedDates: {
          CalendarDate(2026, 12, 14),
          CalendarDate(2026, 12, 15),
        },
        today: today,
      );

      expect(stats.currentStreak, 2);
      expect(stats.isCompletedToday, isFalse);
    });

    test(
      'resets current streak after missing yesterday, keeps best streak',
      () {
        final habit = _makeHabit(
          frequency: const DailyFrequency(),
          createdAt: CalendarDate(2026, 12, 1),
        );

        final stats = HabitStatsCalculator.calculate(
          habit: habit,
          completedDates: {
            CalendarDate(2026, 12, 1),
            CalendarDate(2026, 12, 2),
            CalendarDate(2026, 12, 3),
            CalendarDate(2026, 12, 4),
            CalendarDate(2026, 12, 14), // missed Dec 15
          },
          today: today,
        );

        expect(stats.currentStreak, 0);
        expect(stats.bestStreak, 4);
        expect(stats.totalCompletions, 5);
      },
    );

    test('calculates 30-day completion rate across full 30-day window', () {
      // Completed 6 out of the last 30 calendar days -> 20% (even if created recently).
      final habit = _makeHabit(
        frequency: const DailyFrequency(),
        createdAt: CalendarDate(2026, 12, 16),
      );

      final stats = HabitStatsCalculator.calculate(
        habit: habit,
        completedDates: {
          CalendarDate(2026, 12, 11),
          CalendarDate(2026, 12, 12),
          CalendarDate(2026, 12, 13),
          CalendarDate(2026, 12, 14),
          CalendarDate(2026, 12, 15),
          CalendarDate(2026, 12, 16),
        },
        today: today,
      );

      expect(stats.completionRate30Days, closeTo(6 / 30, 0.001));
    });
  });

  group('HabitStatsCalculator - SpecificDaysFrequency', () {
    // Mon / Wed / Fri
    final mwf = SpecificDaysFrequency({
      DateTime.monday,
      DateTime.wednesday,
      DateTime.friday,
    });

    test('does not break streak on unscheduled days', () {
      // Dec 14 (Mon), Dec 16 (Wed), Dec 18 (Fri) completed.
      // Today is Sat Dec 19 (unscheduled) -> streak is 3.
      final habit = _makeHabit(
        frequency: mwf,
        createdAt: CalendarDate(2026, 12, 1),
      );

      final stats = HabitStatsCalculator.calculate(
        habit: habit,
        completedDates: {
          CalendarDate(2026, 12, 14),
          CalendarDate(2026, 12, 16),
          CalendarDate(2026, 12, 18),
        },
        today: CalendarDate(2026, 12, 19),
      );

      expect(stats.currentStreak, 3);
      expect(stats.bestStreak, 3);
      expect(stats.streakUnit, StreakUnit.days);
    });

    test('keeps streak alive on a scheduled day before it ends', () {
      // Dec 14 (Mon) & Dec 16 (Wed) completed. Today is Fri Dec 18 (not done yet).
      final habit = _makeHabit(
        frequency: mwf,
        createdAt: CalendarDate(2026, 12, 1),
      );

      final stats = HabitStatsCalculator.calculate(
        habit: habit,
        completedDates: {
          CalendarDate(2026, 12, 14),
          CalendarDate(2026, 12, 16),
        },
        today: CalendarDate(2026, 12, 18),
      );

      expect(stats.currentStreak, 2);
    });

    test('breaks streak once a scheduled day is missed', () {
      // Dec 14 (Mon) & Dec 16 (Wed) completed. Missed Fri Dec 18. Today is Sat Dec 19.
      final habit = _makeHabit(
        frequency: mwf,
        createdAt: CalendarDate(2026, 12, 1),
      );

      final stats = HabitStatsCalculator.calculate(
        habit: habit,
        completedDates: {
          CalendarDate(2026, 12, 14),
          CalendarDate(2026, 12, 16),
        },
        today: CalendarDate(2026, 12, 19),
      );

      expect(stats.currentStreak, 0);
      expect(stats.bestStreak, 2);
    });

    test('does not inflate streak on unscheduled bonus completions', () {
      // Dec 14 (Mon), Dec 15 (Tue - bonus off-day), Dec 16 (Wed).
      // Streak reflects only the 2 scheduled days, while totalCompletions keeps
      // all 3 completions so the bonus day still shows in stats & heatmap.
      final habit = _makeHabit(
        frequency: mwf,
        createdAt: CalendarDate(2026, 12, 1),
      );

      final stats = HabitStatsCalculator.calculate(
        habit: habit,
        completedDates: {
          CalendarDate(2026, 12, 14),
          CalendarDate(2026, 12, 15),
          CalendarDate(2026, 12, 16),
        },
        today: CalendarDate(2026, 12, 16),
      );

      expect(stats.currentStreak, 2);
      expect(stats.bestStreak, 2);
      expect(stats.totalCompletions, 3);
    });
  });

  group('HabitStatsCalculator - WeeklyGoalFrequency', () {
    test('counts consecutive met weeks and preserves current week grace', () {
      // Goal: 2 times per week.
      // Week 1 (Nov 30 - Dec 6): 2 completions (MET)
      // Week 2 (Dec 7 - Dec 13): 3 completions (MET)
      // Current week (Dec 14 - Dec 20): 1 completion so far (NOT YET MET)
      final habit = _makeHabit(
        frequency: WeeklyGoalFrequency(2),
        createdAt: CalendarDate(2026, 11, 30),
      );

      final stats = HabitStatsCalculator.calculate(
        habit: habit,
        completedDates: {
          CalendarDate(2026, 11, 30),
          CalendarDate(2026, 12, 3),
          CalendarDate(2026, 12, 7),
          CalendarDate(2026, 12, 9),
          CalendarDate(2026, 12, 11),
          CalendarDate(2026, 12, 15),
        },
        today: CalendarDate(2026, 12, 16),
      );

      expect(stats.streakUnit, StreakUnit.weeks);
      expect(stats.currentStreak, 2);
      expect(stats.bestStreak, 2);
      expect(stats.completionsThisWeek, 1);
    });

    test('includes current week in streak as soon as weekly target is met', () {
      final habit = _makeHabit(
        frequency: WeeklyGoalFrequency(2),
        createdAt: CalendarDate(2026, 11, 30),
      );

      final stats = HabitStatsCalculator.calculate(
        habit: habit,
        completedDates: {
          CalendarDate(2026, 12, 7),
          CalendarDate(2026, 12, 10),
          CalendarDate(2026, 12, 14),
          CalendarDate(2026, 12, 16),
        },
        today: CalendarDate(2026, 12, 16),
      );

      expect(stats.currentStreak, 2);
      expect(stats.bestStreak, 2);
      expect(stats.completionsThisWeek, 2);
    });

    test('resets weekly streak if previous week missed the target', () {
      // Week 1 (Nov 23 - Nov 29): 2 (MET)
      // Week 2 (Nov 30 - Dec 6): 2 (MET)
      // Week 3 (Dec 7 - Dec 13): 1 (MISSED!)
      // Week 4 (Dec 14 - Dec 20): 0
      final habit = _makeHabit(
        frequency: WeeklyGoalFrequency(2),
        createdAt: CalendarDate(2026, 11, 23),
      );

      final stats = HabitStatsCalculator.calculate(
        habit: habit,
        completedDates: {
          CalendarDate(2026, 11, 24),
          CalendarDate(2026, 11, 26),
          CalendarDate(2026, 12, 1),
          CalendarDate(2026, 12, 4),
          CalendarDate(2026, 12, 8),
        },
        today: CalendarDate(2026, 12, 16),
      );

      expect(stats.currentStreak, 0);
      expect(stats.bestStreak, 2);
    });
  });
}
