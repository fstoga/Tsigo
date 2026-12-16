import 'package:flutter_test/flutter_test.dart';
import 'package:tsigo/core/date/calendar_date.dart';

void main() {
  group('CalendarDate', () {
    test('normalizes out-of-range days and handles leap years', () {
      expect(CalendarDate(2024, 2, 29).toIsoString(), '2024-02-29');
      expect(CalendarDate(2024, 2, 30), CalendarDate(2024, 3, 1));
      expect(CalendarDate(2025, 2, 29), CalendarDate(2025, 3, 1));
    });

    test('parses valid ISO strings and rejects malformed or invalid dates', () {
      expect(CalendarDate.parse('2026-12-16'), CalendarDate(2026, 12, 16));
      expect(() => CalendarDate.parse('2026/12/16'), throwsFormatException);
      expect(() => CalendarDate.parse('2025-02-29'), throwsFormatException);
      expect(() => CalendarDate.parse('2026-13-01'), throwsFormatException);
    });

    test('computes ISO weekday, startOfWeek (Mon), and endOfWeek (Sun)', () {
      // 2026-12-16 is a Wednesday.
      final wednesday = CalendarDate(2026, 12, 16);
      expect(wednesday.weekday, DateTime.wednesday);
      expect(wednesday.startOfWeek, CalendarDate(2026, 12, 14));
      expect(wednesday.endOfWeek, CalendarDate(2026, 12, 20));
    });

    test('performs accurate day arithmetic across year boundaries', () {
      final dec31 = CalendarDate(2026, 12, 31);
      final jan1 = dec31.addDays(1);

      expect(jan1, CalendarDate(2027, 1, 1));
      expect(jan1.subtractDays(1), dec31);
      expect(jan1.daysSince(dec31), 1);
      expect(dec31.daysSince(jan1), -1);
    });

    test('supports value equality and natural chronological ordering', () {
      final a = CalendarDate(2026, 5, 10);
      final b = CalendarDate(2026, 5, 10);
      final c = CalendarDate(2026, 5, 11);

      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(a.isBefore(c), isTrue);
      expect(c.isAfter(a), isTrue);
    });
  });
}
