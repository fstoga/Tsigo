import 'package:flutter_test/flutter_test.dart';
import 'package:tsigo/core/date/calendar_date.dart';
import 'package:tsigo/features/habits/data/mappers/habit_mapper.dart';
import 'package:tsigo/features/habits/domain/entities/habit.dart';
import 'package:tsigo/features/habits/domain/entities/habit_completion.dart';
import 'package:tsigo/features/habits/domain/entities/habit_frequency.dart';

void main() {
  group('HabitMapper', () {
    test('round-trips a DailyFrequency habit', () {
      final habit = Habit(
        id: '11111111-1111-4111-8111-111111111111',
        name: 'Read 20 minutes',
        description: 'Before bed',
        iconKey: 'book',
        colorValue: 0xFF4ADE80,
        frequency: const DailyFrequency(),
        createdAt: CalendarDate(2026, 12, 1),
        sortOrder: 2,
      );

      final map = HabitMapper.habitToMap(habit, userId: 'user-1');
      expect(map['user_id'], 'user-1');
      expect(map['frequency_type'], 'daily');
      expect(map['frequency_weekdays'], isNull);
      expect(map['frequency_times_per_week'], isNull);

      final restored = HabitMapper.habitFromMap(map);
      expect(restored, equals(habit));
    });

    test('round-trips a SpecificDaysFrequency habit', () {
      final habit = Habit(
        id: '22222222-2222-4222-8222-222222222222',
        name: 'Gym',
        iconKey: 'fitness',
        colorValue: 0xFF60A5FA,
        frequency: SpecificDaysFrequency({
          DateTime.monday,
          DateTime.wednesday,
          DateTime.friday,
        }),
        createdAt: CalendarDate(2026, 12, 5),
      );

      final map = HabitMapper.habitToMap(habit);
      expect(map['frequency_type'], 'specific_days');
      expect(map['frequency_weekdays'], [1, 3, 5]);

      expect(HabitMapper.habitFromMap(map), equals(habit));
    });

    test('round-trips a WeeklyGoalFrequency habit', () {
      final habit = Habit(
        id: '33333333-3333-4333-8333-333333333333',
        name: 'Run 5k',
        iconKey: 'run',
        colorValue: 0xFFF87171,
        frequency: WeeklyGoalFrequency(3),
        createdAt: CalendarDate(2026, 12, 10),
        isArchived: true,
      );

      final map = HabitMapper.habitToMap(habit);
      expect(map['frequency_type'], 'weekly_goal');
      expect(map['frequency_times_per_week'], 3);

      expect(HabitMapper.habitFromMap(map), equals(habit));
    });

    test('rejects unknown frequency types and invalid payloads', () {
      final badMap = <String, Object?>{
        'id': 'h1',
        'name': 'Test',
        'icon_key': 'bolt',
        'color_value': 0xFF4ADE80,
        'frequency_type': 'monthly',
        'created_at': '2026-12-01',
      };

      expect(() => HabitMapper.habitFromMap(badMap), throwsFormatException);
    });

    test('round-trips a HabitCompletion preserving UTC timestamp', () {
      final completion = HabitCompletion(
        habitId: 'h1',
        date: CalendarDate(2026, 12, 16),
        completedAt: DateTime.utc(2026, 12, 16, 18, 30),
      );

      final map = HabitMapper.completionToMap(completion, userId: 'u1');
      expect(map['date'], '2026-12-16');
      expect(HabitMapper.completionFromMap(map), equals(completion));
    });
  });
}
