/// Immutable value object representing a calendar date without time or timezone.
///
/// Habit tracking depends on local calendar days (e.g., `2026-12-16`), not
/// instants in time. Using raw [DateTime] arithmetic can introduce off-by-one
/// bugs across Daylight Saving Time (DST) transitions. Internally, this class
/// delegates calendar math to UTC midnight, which has no DST shifts.
final class CalendarDate implements Comparable<CalendarDate> {
  /// Creates a normalized [CalendarDate] from [year], [month] (1..12), and
  /// [day] (1..31). Out-of-range values roll over following [DateTime.utc].
  factory CalendarDate(int year, int month, int day) {
    final normalized = DateTime.utc(year, month, day);
    return CalendarDate._(normalized.year, normalized.month, normalized.day);
  }

  const CalendarDate._(this.year, this.month, this.day);

  /// Extracts the calendar date component from a [DateTime] (ignoring time).
  factory CalendarDate.fromDateTime(DateTime dateTime) {
    return CalendarDate(dateTime.year, dateTime.month, dateTime.day);
  }

  /// Returns today's date in the device's local timezone.
  factory CalendarDate.today() => CalendarDate.fromDateTime(DateTime.now());

  /// Parses an ISO-8601 date string in `YYYY-MM-DD` format.
  ///
  /// Throws a [FormatException] if [isoDate] is malformed or not a valid date.
  factory CalendarDate.parse(String isoDate) {
    final match = _isoPattern.firstMatch(isoDate);
    if (match == null) {
      throw FormatException('Invalid CalendarDate format: "$isoDate"');
    }

    final year = int.parse(match.group(1)!);
    final month = int.parse(match.group(2)!);
    final day = int.parse(match.group(3)!);
    final normalized = DateTime.utc(year, month, day);

    if (normalized.year != year ||
        normalized.month != month ||
        normalized.day != day) {
      throw FormatException('Non-existent calendar date: "$isoDate"');
    }

    return CalendarDate._(year, month, day);
  }

  static final RegExp _isoPattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

  final int year;
  final int month;
  final int day;

  /// ISO-8601 weekday: `1` (Monday) through `7` (Sunday).
  int get weekday => DateTime.utc(year, month, day).weekday;

  /// The Monday of the ISO week containing this date.
  CalendarDate get startOfWeek => subtractDays(weekday - DateTime.monday);

  /// The Sunday of the ISO week containing this date.
  CalendarDate get endOfWeek => addDays(DateTime.sunday - weekday);

  /// Returns a new [CalendarDate] shifted forward by [days] (may be negative).
  CalendarDate addDays(int days) {
    return CalendarDate(year, month, day + days);
  }

  /// Returns a new [CalendarDate] shifted backward by [days].
  CalendarDate subtractDays(int days) => addDays(-days);

  /// Signed number of calendar days from [other] to `this` (`this - other`).
  int daysSince(CalendarDate other) {
    final thisUtc = DateTime.utc(year, month, day);
    final otherUtc = DateTime.utc(other.year, other.month, other.day);
    return thisUtc.difference(otherUtc).inDays;
  }

  /// Returns `true` if this date is strictly before [other].
  bool isBefore(CalendarDate other) => compareTo(other) < 0;

  /// Returns `true` if this date is strictly after [other].
  bool isAfter(CalendarDate other) => compareTo(other) > 0;

  /// Converts to a local [DateTime] at midnight (`00:00:00`).
  DateTime toLocalDateTime() => DateTime(year, month, day);

  /// Formats this date as `YYYY-MM-DD` (safe for lexicographical SQL sorting).
  String toIsoString() {
    final y = year.toString().padLeft(4, '0');
    final m = month.toString().padLeft(2, '0');
    final d = day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  @override
  int compareTo(CalendarDate other) {
    if (year != other.year) return year.compareTo(other.year);
    if (month != other.month) return month.compareTo(other.month);
    return day.compareTo(other.day);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is CalendarDate &&
            other.year == year &&
            other.month == month &&
            other.day == day);
  }

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() => toIsoString();
}
