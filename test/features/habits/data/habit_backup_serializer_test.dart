import 'package:flutter_test/flutter_test.dart';
import 'package:tsigo/core/date/calendar_date.dart';
import 'package:tsigo/features/habits/data/services/habit_backup_serializer.dart';
import 'package:tsigo/features/habits/domain/entities/habit.dart';
import 'package:tsigo/features/habits/domain/entities/habit_completion.dart';
import 'package:tsigo/features/habits/domain/entities/habit_frequency.dart';

void main() {
  group('HabitBackupSerializer', () {
    test('encodes and decodes a full backup payload cleanly', () {
      final habits = <Habit>[
        Habit(
          id: 'h1',
          name: 'Meditate',
          iconKey: 'spa',
          colorValue: 0xFF34D399,
          frequency: const DailyFrequency(),
          createdAt: CalendarDate(2026, 12, 1),
        ),
        Habit(
          id: 'h2',
          name: 'Study English',
          iconKey: 'book',
          colorValue: 0xFF60A5FA,
          frequency: WeeklyGoalFrequency(4),
          createdAt: CalendarDate(2026, 12, 2),
        ),
      ];

      final completions = <HabitCompletion>[
        HabitCompletion(
          habitId: 'h1',
          date: CalendarDate(2026, 12, 15),
          completedAt: DateTime.utc(2026, 12, 15, 20),
        ),
      ];

      final exportedAt = DateTime.utc(2026, 12, 16, 12);
      final json = HabitBackupSerializer.encode(
        habits: habits,
        completions: completions,
        exportedAt: exportedAt,
      );

      final decoded = HabitBackupSerializer.decode(json);
      expect(decoded.schemaVersion, HabitBackupSerializer.currentSchemaVersion);
      expect(decoded.exportedAt, exportedAt);
      expect(decoded.habits, equals(habits));
      expect(decoded.completions, equals(completions));
    });

    test('rejects unsupported schema versions', () {
      const invalidJson =
          '{"schemaVersion": 99, "exportedAt": "2026-12-16T00:00:00Z", "habits": [], "completions": []}';
      expect(
        () => HabitBackupSerializer.decode(invalidJson),
        throwsFormatException,
      );
    });

    test('rejects completions referencing non-existent habits', () {
      const orphanJson = '''
      {
        "schemaVersion": 1,
        "exportedAt": "2026-12-16T00:00:00Z",
        "habits": [],
        "completions": [
          {"habit_id": "missing", "date": "2026-12-16", "completed_at": "2026-12-16T10:00:00Z"}
        ]
      }
      ''';
      expect(
        () => HabitBackupSerializer.decode(orphanJson),
        throwsFormatException,
      );
    });
  });
}
