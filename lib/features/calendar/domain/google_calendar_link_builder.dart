import 'package:tsigo/core/date/calendar_date.dart';
import 'package:tsigo/features/calendar/domain/calendar_schedule.dart';
import 'package:tsigo/features/habits/domain/entities/habit.dart';
import 'package:tsigo/features/habits/domain/entities/habit_frequency.dart';

/// Builds least-privilege Google Calendar template URLs and RFC-5545 `.ics`
/// events from a [Habit] and [CalendarSchedule].
///
/// Because events are handed off via official calendar links / iCalendar files,
/// Tsigo never requests or stores Google Calendar OAuth tokens, eliminating
/// token-theft risk for user Google accounts.
abstract final class GoogleCalendarLinkBuilder {
  static const Map<int, String> _isoToRfcDay = <int, String>{
    DateTime.monday: 'MO',
    DateTime.tuesday: 'TU',
    DateTime.wednesday: 'WE',
    DateTime.thursday: 'TH',
    DateTime.friday: 'FR',
    DateTime.saturday: 'SA',
    DateTime.sunday: 'SU',
  };

  /// Maps a [HabitFrequency] to an RFC-5545 recurrence rule (`RRULE:...`).
  ///
  /// When [untilDate] is provided (e.g. Dec 31 of the current year), appends
  /// `;UNTIL=YYYYMMDDT235959Z` so the calendar repeats across every scheduled
  /// day of that period.
  static String buildRRule(
    HabitFrequency frequency, {
    CalendarDate? untilDate,
  }) {
    final base = switch (frequency) {
      DailyFrequency() => 'RRULE:FREQ=DAILY',
      SpecificDaysFrequency(:final weekdays) => _weeklyByDay(weekdays),
      WeeklyGoalFrequency(:final timesPerWeek) =>
        timesPerWeek == 7
            ? 'RRULE:FREQ=DAILY'
            : _weeklyByDay(_suggestedWeekdaysForGoal(timesPerWeek)),
    };
    if (untilDate == null) return base;
    final until = DateTime.utc(
      untilDate.year,
      untilDate.month,
      untilDate.day,
      23,
      59,
      59,
    );
    return '$base;UNTIL=${_formatFloatingDateTime(until)}Z';
  }

  /// Generates an official Google Calendar event creation URL with title,
  /// description, local floating time range, and recurrence rule prefilled.
  static Uri buildGoogleCalendarUrl({
    required Habit habit,
    required CalendarSchedule schedule,
    CalendarDate? untilDate,
  }) {
    final start = DateTime.utc(
      schedule.startDate.year,
      schedule.startDate.month,
      schedule.startDate.day,
      schedule.startHour,
      schedule.startMinute,
    );
    final end = start.add(Duration(minutes: schedule.durationMinutes));

    final details = habit.description.trim().isEmpty
        ? 'Tracked with Tsigo'
        : '${habit.description.trim()}\n\nTracked with Tsigo';

    return Uri.https(
      'calendar.google.com',
      '/calendar/render',
      <String, String>{
        'action': 'TEMPLATE',
        'text': habit.name,
        'details': details,
        'dates':
            '${_formatFloatingDateTime(start)}/${_formatFloatingDateTime(end)}',
        'recur': buildRRule(habit.frequency, untilDate: untilDate),
      },
    );
  }

  /// Generates a standards-compliant RFC-5545 `.ics` event compatible with
  /// Apple Calendar (iPhone/macOS), Google Calendar, and Outlook.
  static String buildIcsEvent({
    required Habit habit,
    required CalendarSchedule schedule,
    DateTime? timestampUtc,
    CalendarDate? untilDate,
  }) {
    final start = DateTime.utc(
      schedule.startDate.year,
      schedule.startDate.month,
      schedule.startDate.day,
      schedule.startHour,
      schedule.startMinute,
    );
    final end = start.add(Duration(minutes: schedule.durationMinutes));
    final stamp = (timestampUtc ?? DateTime.now()).toUtc();
    final description = habit.description.trim().isEmpty
        ? 'Tracked with Tsigo'
        : '${habit.description.trim()} (Tracked with Tsigo)';

    final buffer = StringBuffer()
      ..writeln('BEGIN:VCALENDAR')
      ..writeln('VERSION:2.0')
      ..writeln('PRODID:-//Tsigo//Habit Tracker//EN')
      ..writeln('BEGIN:VEVENT')
      ..writeln('UID:${habit.id}@tsigo.app')
      ..writeln('DTSTAMP:${_formatFloatingDateTime(stamp)}Z')
      ..writeln('DTSTART:${_formatFloatingDateTime(start)}')
      ..writeln('DTEND:${_formatFloatingDateTime(end)}')
      ..writeln(buildRRule(habit.frequency, untilDate: untilDate))
      ..writeln('SUMMARY:${_escapeIcs(habit.name)}')
      ..writeln('DESCRIPTION:${_escapeIcs(description)}')
      ..writeln('END:VEVENT')
      ..writeln('END:VCALENDAR');

    return buffer.toString();
  }

  /// Returns the earliest calendar date on or after [from] that matches the
  /// habit's scheduled weekdays (helpful so the first event lands on a valid
  /// day).
  static CalendarDate nextScheduledDate(
    HabitFrequency frequency,
    CalendarDate from,
  ) {
    final Set<int>? targetDays = switch (frequency) {
      DailyFrequency() => null,
      SpecificDaysFrequency(:final weekdays) => weekdays,
      WeeklyGoalFrequency(:final timesPerWeek) =>
        timesPerWeek == 7 ? null : _suggestedWeekdaysForGoal(timesPerWeek),
    };

    if (targetDays == null) return from;

    for (var offset = 0; offset < 7; offset++) {
      final candidate = from.addDays(offset);
      if (targetDays.contains(candidate.weekday)) return candidate;
    }
    return from;
  }

  static String _weeklyByDay(Iterable<int> weekdays) {
    final sorted = weekdays.toList()..sort();
    final codes = sorted.map((d) => _isoToRfcDay[d]!).join(',');
    return 'RRULE:FREQ=WEEKLY;BYDAY=$codes';
  }

  static Set<int> _suggestedWeekdaysForGoal(int timesPerWeek) {
    return switch (timesPerWeek) {
      1 => const <int>{DateTime.monday},
      2 => const <int>{DateTime.tuesday, DateTime.thursday},
      3 => const <int>{DateTime.monday, DateTime.wednesday, DateTime.friday},
      4 => const <int>{
        DateTime.monday,
        DateTime.tuesday,
        DateTime.thursday,
        DateTime.saturday,
      },
      5 => const <int>{
        DateTime.monday,
        DateTime.tuesday,
        DateTime.wednesday,
        DateTime.thursday,
        DateTime.friday,
      },
      6 => const <int>{
        DateTime.monday,
        DateTime.tuesday,
        DateTime.wednesday,
        DateTime.thursday,
        DateTime.friday,
        DateTime.saturday,
      },
      _ => const <int>{
        DateTime.monday,
        DateTime.tuesday,
        DateTime.wednesday,
        DateTime.thursday,
        DateTime.friday,
        DateTime.saturday,
        DateTime.sunday,
      },
    };
  }

  static String _formatFloatingDateTime(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    final ss = dt.second.toString().padLeft(2, '0');
    return '$y$m${d}T$hh$mm$ss';
  }

  static String _escapeIcs(String value) {
    return value
        .replaceAll(r'\', r'\\')
        .replaceAll(';', r'\;')
        .replaceAll(',', r'\,')
        .replaceAll('\n', r'\n');
  }
}
