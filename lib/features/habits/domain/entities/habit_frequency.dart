import 'package:tsigo/core/date/calendar_date.dart';

/// Sealed hierarchy defining how often a habit is scheduled.
///
/// Using a Dart 3 `sealed class` guarantees compile-time exhaustiveness in
/// every `switch` expression across domain, data, and presentation layers.
sealed class HabitFrequency {
  const HabitFrequency();

  /// Whether [date] is a scheduled day for this frequency.
  bool isScheduledOn(CalendarDate date);
}

/// A habit expected to be completed every single day.
final class DailyFrequency extends HabitFrequency {
  const DailyFrequency();

  @override
  bool isScheduledOn(CalendarDate date) => true;

  @override
  bool operator ==(Object other) => other is DailyFrequency;

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() => 'DailyFrequency()';
}

/// A habit scheduled on specific ISO weekdays (`1` = Monday .. `7` = Sunday).
///
/// Unscheduled days never break the streak.
final class SpecificDaysFrequency extends HabitFrequency {
  /// Creates a [SpecificDaysFrequency] with a non-empty set of valid ISO
  /// weekdays (`1..7`).
  factory SpecificDaysFrequency(Iterable<int> weekdays) {
    final normalized = Set<int>.unmodifiable(weekdays);
    if (normalized.isEmpty) {
      throw ArgumentError.value(
        weekdays,
        'weekdays',
        'At least one weekday must be selected.',
      );
    }
    for (final day in normalized) {
      if (day < DateTime.monday || day > DateTime.sunday) {
        throw RangeError.range(day, DateTime.monday, DateTime.sunday, 'day');
      }
    }
    return SpecificDaysFrequency._(normalized);
  }

  const SpecificDaysFrequency._(this.weekdays);

  /// Unmodifiable set of ISO weekdays (`1` = Monday .. `7` = Sunday).
  final Set<int> weekdays;

  @override
  bool isScheduledOn(CalendarDate date) => weekdays.contains(date.weekday);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! SpecificDaysFrequency) return false;
    if (other.weekdays.length != weekdays.length) return false;
    return other.weekdays.containsAll(weekdays);
  }

  @override
  int get hashCode => Object.hashAllUnordered(weekdays);

  @override
  String toString() {
    final sorted = weekdays.toList()..sort();
    return 'SpecificDaysFrequency($sorted)';
  }
}

/// A flexible habit with a target number of completions per ISO week (Mon..Sun).
final class WeeklyGoalFrequency extends HabitFrequency {
  /// Creates a [WeeklyGoalFrequency] requiring [timesPerWeek] completions
  /// (between `1` and `7`) each ISO week.
  factory WeeklyGoalFrequency(int timesPerWeek) {
    if (timesPerWeek < 1 || timesPerWeek > 7) {
      throw RangeError.range(timesPerWeek, 1, 7, 'timesPerWeek');
    }
    return WeeklyGoalFrequency._(timesPerWeek);
  }

  const WeeklyGoalFrequency._(this.timesPerWeek);

  /// Target number of completions per week (`1..7`).
  final int timesPerWeek;

  /// Weekly-goal habits can be completed on any day of the week.
  @override
  bool isScheduledOn(CalendarDate date) => true;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is WeeklyGoalFrequency && other.timesPerWeek == timesPerWeek);
  }

  @override
  int get hashCode => Object.hash(runtimeType, timesPerWeek);

  @override
  String toString() => 'WeeklyGoalFrequency($timesPerWeek)';
}
