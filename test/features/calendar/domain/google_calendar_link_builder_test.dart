import 'package:flutter_test/flutter_test.dart';
import 'package:tsigo/core/date/calendar_date.dart';
import 'package:tsigo/features/calendar/domain/calendar_schedule.dart';
import 'package:tsigo/features/calendar/domain/google_calendar_link_builder.dart';
import 'package:tsigo/features/habits/domain/entities/habit.dart';
import 'package:tsigo/features/habits/domain/entities/habit_frequency.dart';

Habit _habit(HabitFrequency frequency) {
  return Habit(
    id: 'habit-cal-1',
    name: 'Gym',
    description: 'Upper body session',
    iconKey: 'fitness',
    colorValue: 0xFF38BDF8,
    frequency: frequency,
    createdAt: CalendarDate(2026, 12, 1),
  );
}

void main() {
  group('GoogleCalendarLinkBuilder', () {
    test('builds RFC-5545 RRULE for Daily, SpecificDays, and WeeklyGoal', () {
      expect(
        GoogleCalendarLinkBuilder.buildRRule(const DailyFrequency()),
        'RRULE:FREQ=DAILY',
      );
      expect(
        GoogleCalendarLinkBuilder.buildRRule(
          SpecificDaysFrequency(const {
            DateTime.friday,
            DateTime.monday,
            DateTime.wednesday,
          }),
        ),
        'RRULE:FREQ=WEEKLY;BYDAY=MO,WE,FR',
      );
      expect(
        GoogleCalendarLinkBuilder.buildRRule(WeeklyGoalFrequency(2)),
        'RRULE:FREQ=WEEKLY;BYDAY=TU,TH',
      );
      expect(
        GoogleCalendarLinkBuilder.buildRRule(WeeklyGoalFrequency(7)),
        'RRULE:FREQ=DAILY',
      );
      expect(
        GoogleCalendarLinkBuilder.buildRRule(
          SpecificDaysFrequency(const {DateTime.monday, DateTime.wednesday}),
          untilDate: CalendarDate(2026, 12, 31),
        ),
        'RRULE:FREQ=WEEKLY;BYDAY=MO,WE;UNTIL=20261231T235959Z',
      );
    });

    test('builds official Google Calendar template URL without tokens', () {
      final uri = GoogleCalendarLinkBuilder.buildGoogleCalendarUrl(
        habit: _habit(
          SpecificDaysFrequency(const {DateTime.monday, DateTime.wednesday}),
        ),
        schedule: CalendarSchedule(
          startDate: CalendarDate(2026, 12, 16),
          startHour: 19,
          startMinute: 30,
          durationMinutes: 45,
        ),
      );

      expect(uri.scheme, 'https');
      expect(uri.host, 'calendar.google.com');
      expect(uri.path, '/calendar/render');
      expect(uri.queryParameters['action'], 'TEMPLATE');
      expect(uri.queryParameters['text'], 'Gym');
      expect(uri.queryParameters['dates'], '20261216T193000/20261216T201500');
      expect(uri.queryParameters['recur'], 'RRULE:FREQ=WEEKLY;BYDAY=MO,WE');
    });

    test('generates valid RFC-5545 .ics payload for Apple Calendar', () {
      final ics = GoogleCalendarLinkBuilder.buildIcsEvent(
        habit: _habit(const DailyFrequency()),
        schedule: CalendarSchedule(
          startDate: CalendarDate(2026, 12, 16),
          startHour: 8,
          startMinute: 0,
          durationMinutes: 30,
        ),
        timestampUtc: DateTime.utc(2026, 12, 16, 10, 0),
      );

      expect(ics, contains('BEGIN:VCALENDAR'));
      expect(ics, contains('DTSTART:20261216T080000'));
      expect(ics, contains('DTEND:20261216T083000'));
      expect(ics, contains('RRULE:FREQ=DAILY'));
      expect(ics, contains('SUMMARY:Gym'));
      expect(ics, contains('END:VCALENDAR'));
    });

    test('computes next scheduled date for SpecificDaysFrequency', () {
      // 2026-12-16 is Wednesday; next Monday/Friday is Friday Dec 18.
      final next = GoogleCalendarLinkBuilder.nextScheduledDate(
        SpecificDaysFrequency(const {DateTime.monday, DateTime.friday}),
        CalendarDate(2026, 12, 16),
      );
      expect(next, CalendarDate(2026, 12, 18));
    });
  });
}
