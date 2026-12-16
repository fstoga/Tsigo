import 'package:tsigo/core/date/calendar_date.dart';

/// Domain entity representing a single binary completion of a [Habit] on a
/// specific [CalendarDate].
final class HabitCompletion {
  const HabitCompletion({
    required this.habitId,
    required this.date,
    required this.completedAt,
  });

  final String habitId;
  final CalendarDate date;

  /// Exact UTC/local timestamp when the user marked this completion.
  final DateTime completedAt;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is HabitCompletion &&
            other.habitId == habitId &&
            other.date == date &&
            other.completedAt == completedAt);
  }

  @override
  int get hashCode => Object.hash(habitId, date, completedAt);

  @override
  String toString() => 'HabitCompletion(habitId: $habitId, date: $date)';
}
