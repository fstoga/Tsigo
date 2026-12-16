import 'package:flutter_test/flutter_test.dart';
import 'package:tsigo/core/date/calendar_date.dart';
import 'package:tsigo/features/habits/domain/entities/habit.dart';
import 'package:tsigo/features/habits/domain/entities/habit_frequency.dart';

void main() {
  group('HabitFrequency', () {
    test('DailyFrequency is scheduled every day', () {
      const freq = DailyFrequency();
      expect(freq.isScheduledOn(CalendarDate(2026, 12, 14)), isTrue);
      expect(freq.isScheduledOn(CalendarDate(2026, 12, 20)), isTrue);
    });

    test('SpecificDaysFrequency validates weekdays and matches correctly', () {
      final freq = SpecificDaysFrequency({DateTime.monday, DateTime.wednesday});

      // 2026-12-14 = Mon, 15 = Tue, 16 = Wed
      expect(freq.isScheduledOn(CalendarDate(2026, 12, 14)), isTrue);
      expect(freq.isScheduledOn(CalendarDate(2026, 12, 15)), isFalse);
      expect(freq.isScheduledOn(CalendarDate(2026, 12, 16)), isTrue);

      expect(() => SpecificDaysFrequency(const <int>{}), throwsArgumentError);
      expect(() => SpecificDaysFrequency(const {0}), throwsRangeError);
      expect(() => SpecificDaysFrequency(const {8}), throwsRangeError);
    });

    test('WeeklyGoalFrequency validates target range 1..7', () {
      final freq = WeeklyGoalFrequency(3);
      expect(freq.timesPerWeek, 3);
      expect(freq, equals(WeeklyGoalFrequency(3)));

      expect(() => WeeklyGoalFrequency(0), throwsRangeError);
      expect(() => WeeklyGoalFrequency(8), throwsRangeError);
    });
  });

  group('Habit', () {
    test('rejects blank id or blank name', () {
      expect(
        () => Habit(
          id: '   ',
          name: 'Read',
          iconKey: 'book',
          colorValue: 0xFF4ADE80,
          frequency: const DailyFrequency(),
          createdAt: CalendarDate(2026, 12, 1),
        ),
        throwsArgumentError,
      );

      expect(
        () => Habit(
          id: 'h1',
          name: '',
          iconKey: 'book',
          colorValue: 0xFF4ADE80,
          frequency: const DailyFrequency(),
          createdAt: CalendarDate(2026, 12, 1),
        ),
        throwsArgumentError,
      );
    });

    test('copyWith creates a modified copy preserving value equality', () {
      final habit = Habit(
        id: 'h1',
        name: 'Read',
        iconKey: 'book',
        colorValue: 0xFF4ADE80,
        frequency: const DailyFrequency(),
        createdAt: CalendarDate(2026, 12, 1),
      );

      final archived = habit.copyWith(isArchived: true);
      expect(archived.isArchived, isTrue);
      expect(archived.name, 'Read');
      expect(archived, isNot(equals(habit)));
    });
  });
}
