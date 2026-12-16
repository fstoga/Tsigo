import 'package:tsigo/core/date/calendar_date.dart';

/// Immutable value object describing a recurring calendar block for a habit.
final class CalendarSchedule {
  CalendarSchedule({
    required this.startDate,
    required this.startHour,
    required this.startMinute,
    this.durationMinutes = 30,
  }) {
    if (startHour < 0 || startHour > 23) {
      throw RangeError.range(startHour, 0, 23, 'startHour');
    }
    if (startMinute < 0 || startMinute > 59) {
      throw RangeError.range(startMinute, 0, 59, 'startMinute');
    }
    if (durationMinutes < 5 || durationMinutes > 480) {
      throw RangeError.range(durationMinutes, 5, 480, 'durationMinutes');
    }
  }

  final CalendarDate startDate;
  final int startHour;
  final int startMinute;
  final int durationMinutes;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is CalendarSchedule &&
            other.startDate == startDate &&
            other.startHour == startHour &&
            other.startMinute == startMinute &&
            other.durationMinutes == durationMinutes);
  }

  @override
  int get hashCode =>
      Object.hash(startDate, startHour, startMinute, durationMinutes);
}
