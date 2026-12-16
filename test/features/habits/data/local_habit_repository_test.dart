import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tsigo/core/date/calendar_date.dart';
import 'package:tsigo/features/habits/data/repositories/local_habit_repository.dart';
import 'package:tsigo/features/habits/domain/entities/habit.dart';
import 'package:tsigo/features/habits/domain/entities/habit_frequency.dart';

Habit _sampleHabit(String id, String name, {int sortOrder = 0}) {
  return Habit(
    id: id,
    name: name,
    iconKey: 'bolt',
    colorValue: 0xFF4ADE80,
    frequency: const DailyFrequency(),
    createdAt: CalendarDate(2026, 12, 1),
    sortOrder: sortOrder,
  );
}

void main() {
  late LocalHabitRepository repository;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    repository = LocalHabitRepository(prefs);
  });

  tearDown(() async {
    await repository.dispose();
  });

  group('LocalHabitRepository', () {
    test('saves, queries, and persists habits across repository instances', () async {
      final habit = _sampleHabit('h1', 'Code 1 hour');
      await repository.saveHabit(habit);

      expect(await repository.getHabitById('h1'), equals(habit));

      // Re-instantiate using the same SharedPreferences to verify persistence.
      final prefs = await SharedPreferences.getInstance();
      final reloaded = LocalHabitRepository(prefs);
      addTearDown(reloaded.dispose);

      expect(await reloaded.getHabitById('h1'), equals(habit));
    });

    test('toggles completions on and off and emits stream updates', () async {
      await repository.saveHabit(_sampleHabit('h1', 'Drink water'));
      final day = CalendarDate(2026, 12, 16);

      final added = await repository.toggleCompletion('h1', day);
      expect(added, isTrue);
      expect(await repository.watchCompletionsForHabit('h1').first, {day});

      final removed = await repository.toggleCompletion('h1', day);
      expect(removed, isFalse);
      expect(await repository.watchCompletionsForHabit('h1').first, isEmpty);
    });

    test('deletes a habit and cascades deletion to its completions', () async {
      await repository.saveHabit(_sampleHabit('h1', 'Stretch'));
      await repository.toggleCompletion('h1', CalendarDate(2026, 12, 16));

      await repository.deleteHabit('h1');

      expect(await repository.getHabitById('h1'), isNull);
      expect(await repository.watchCompletionsForHabit('h1').first, isEmpty);
    });

    test('archives habits and filters them from default watchHabits', () async {
      await repository.saveHabit(_sampleHabit('h1', 'Active'));
      await repository.saveHabit(_sampleHabit('h2', 'Old'));

      await repository.setArchived('h2', archived: true);

      final activeOnly = await repository.watchHabits().first;
      final withArchived = await repository
          .watchHabits(includeArchived: true)
          .first;

      expect(activeOnly.map((h) => h.id), ['h1']);
      expect(withArchived.map((h) => h.id), ['h1', 'h2']);
    });

    test('reorders habits cleanly', () async {
      await repository.saveHabit(_sampleHabit('h1', 'First', sortOrder: 0));
      await repository.saveHabit(_sampleHabit('h2', 'Second', sortOrder: 1));
      await repository.saveHabit(_sampleHabit('h3', 'Third', sortOrder: 2));

      await repository.reorderHabits(const ['h3', 'h1', 'h2']);

      final ordered = await repository.watchHabits().first;
      expect(ordered.map((h) => h.id), ['h3', 'h1', 'h2']);
    });
  });
}
