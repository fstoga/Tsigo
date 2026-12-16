import 'package:tsigo/core/date/calendar_date.dart';
import 'package:tsigo/features/habits/domain/entities/habit.dart';
import 'package:tsigo/features/habits/domain/entities/habit_completion.dart';
import 'package:tsigo/features/habits/domain/entities/habit_frequency.dart';

/// Translates between pure domain entities and persistence maps (used by
/// PostgreSQL/Supabase, local storage, and JSON backups).
abstract final class HabitMapper {
  static const String _typeDaily = 'daily';
  static const String _typeSpecificDays = 'specific_days';
  static const String _typeWeeklyGoal = 'weekly_goal';

  /// Serializes a [Habit] into a flat map matching the `public.habits` schema.
  ///
  /// When [userId] is provided (cloud sync), it is included as `user_id`.
  static Map<String, Object?> habitToMap(Habit habit, {String? userId}) {
    final (type, weekdays, timesPerWeek) = switch (habit.frequency) {
      DailyFrequency() => (_typeDaily, null, null),
      SpecificDaysFrequency(:final weekdays) => (
        _typeSpecificDays,
        (weekdays.toList()..sort()),
        null,
      ),
      WeeklyGoalFrequency(:final timesPerWeek) => (
        _typeWeeklyGoal,
        null,
        timesPerWeek,
      ),
    };

    return <String, Object?>{
      'id': habit.id,
      'user_id': ?userId,
      'name': habit.name,
      'description': habit.description,
      'icon_key': habit.iconKey,
      'color_value': habit.colorValue,
      'frequency_type': type,
      'frequency_weekdays': weekdays,
      'frequency_times_per_week': timesPerWeek,
      'created_at': habit.createdAt.toIsoString(),
      'is_archived': habit.isArchived,
      'sort_order': habit.sortOrder,
    };
  }

  /// Deserializes a [Habit] from a persistence map.
  ///
  /// Throws a [FormatException] if required fields are missing or invalid.
  static Habit habitFromMap(Map<String, Object?> map) {
    final id = _requireString(map, 'id');
    final name = _requireString(map, 'name');
    final description = (map['description'] as String?) ?? '';
    final iconKey = _requireString(map, 'icon_key');
    final colorValue = _requireInt(map, 'color_value');
    final createdAt = CalendarDate.parse(_requireString(map, 'created_at'));
    final isArchived = (map['is_archived'] as bool?) ?? false;
    final sortOrder = (map['sort_order'] as num?)?.toInt() ?? 0;

    final frequency = _frequencyFromMap(map);

    return Habit(
      id: id,
      name: name,
      description: description,
      iconKey: iconKey,
      colorValue: colorValue,
      frequency: frequency,
      createdAt: createdAt,
      isArchived: isArchived,
      sortOrder: sortOrder,
    );
  }

  /// Serializes a [HabitCompletion] into a map matching `public.habit_completions`.
  static Map<String, Object?> completionToMap(
    HabitCompletion completion, {
    String? userId,
  }) {
    return <String, Object?>{
      'habit_id': completion.habitId,
      'user_id': ?userId,
      'date': completion.date.toIsoString(),
      'completed_at': completion.completedAt.toUtc().toIso8601String(),
    };
  }

  /// Deserializes a [HabitCompletion] from a persistence map.
  static HabitCompletion completionFromMap(Map<String, Object?> map) {
    final habitId = _requireString(map, 'habit_id');
    final date = CalendarDate.parse(_requireString(map, 'date'));
    final completedAtRaw = _requireString(map, 'completed_at');

    return HabitCompletion(
      habitId: habitId,
      date: date,
      completedAt: DateTime.parse(completedAtRaw).toUtc(),
    );
  }

  static HabitFrequency _frequencyFromMap(Map<String, Object?> map) {
    final type = _requireString(map, 'frequency_type');

    switch (type) {
      case _typeDaily:
        return const DailyFrequency();
      case _typeSpecificDays:
        final rawDays = map['frequency_weekdays'];
        if (rawDays is! List<Object?> || rawDays.isEmpty) {
          throw const FormatException(
            'SpecificDaysFrequency requires a non-empty frequency_weekdays list.',
          );
        }
        final weekdays = rawDays.map((item) {
          if (item is! num) {
            throw FormatException('Invalid weekday value: $item');
          }
          return item.toInt();
        });
        try {
          return SpecificDaysFrequency(weekdays);
        } on Error catch (error) {
          throw FormatException('Invalid frequency_weekdays: $error');
        }
      case _typeWeeklyGoal:
        final times = _requireInt(map, 'frequency_times_per_week');
        try {
          return WeeklyGoalFrequency(times);
        } on RangeError catch (error) {
          throw FormatException('Invalid frequency_times_per_week: $error');
        }
      default:
        throw FormatException('Unknown frequency_type: "$type"');
    }
  }

  static String _requireString(Map<String, Object?> map, String key) {
    final value = map[key];
    if (value is! String) {
      throw FormatException('Missing or invalid string field "$key".');
    }
    return value;
  }

  static int _requireInt(Map<String, Object?> map, String key) {
    final value = map[key];
    if (value is! num) {
      throw FormatException('Missing or invalid integer field "$key".');
    }
    return value.toInt();
  }
}
