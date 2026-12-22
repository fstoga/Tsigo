import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tsigo/core/date/calendar_date.dart';
import 'package:tsigo/features/habits/data/repositories/local_habit_repository.dart';
import 'package:tsigo/features/habits/data/repositories/offline_first_habit_repository.dart';
import 'package:tsigo/features/habits/domain/entities/habit.dart';
import 'package:tsigo/features/habits/domain/entities/habit_completion.dart';
import 'package:tsigo/features/habits/domain/entities/habit_frequency.dart';
import 'package:tsigo/features/habits/domain/repositories/habit_repository.dart';

/// Fake cloud repository whose network availability can be toggled in tests.
final class _FakeCloudRepository implements HabitRepository {
  bool isOnline = true;
  final Map<String, Habit> habits = <String, Habit>{};
  final Map<String, Set<CalendarDate>> completions =
      <String, Set<CalendarDate>>{};
  final StreamController<List<Habit>> _habitsCtrl =
      StreamController<List<Habit>>.broadcast();
  final StreamController<Map<String, Set<CalendarDate>>> _completionsCtrl =
      StreamController<Map<String, Set<CalendarDate>>>.broadcast();

  void _ensureOnline() {
    if (!isOnline) {
      throw Exception('Simulated offline: no Wi-Fi / mobile data');
    }
  }

  void pushRemoteSnapshot() {
    _habitsCtrl.add(habits.values.toList());
    _completionsCtrl.add({
      for (final e in completions.entries) e.key: Set<CalendarDate>.of(e.value),
    });
  }

  @override
  Stream<List<Habit>> watchHabits({bool includeArchived = false}) =>
      _habitsCtrl.stream;

  @override
  Stream<Map<String, Set<CalendarDate>>> watchAllCompletions() =>
      _completionsCtrl.stream;

  @override
  Stream<Set<CalendarDate>> watchCompletionsForHabit(String habitId) =>
      _completionsCtrl.stream.map((m) => m[habitId] ?? const <CalendarDate>{});

  @override
  Future<Habit?> getHabitById(String id) async {
    _ensureOnline();
    return habits[id];
  }

  @override
  Future<void> saveHabit(Habit habit) async {
    _ensureOnline();
    habits[habit.id] = habit;
  }

  @override
  Future<void> deleteHabit(String id) async {
    _ensureOnline();
    habits.remove(id);
    completions.remove(id);
  }

  @override
  Future<void> setArchived(String id, {required bool archived}) async {
    _ensureOnline();
    final existing = habits[id];
    if (existing != null) {
      habits[id] = existing.copyWith(isArchived: archived);
    }
  }

  @override
  Future<void> reorderHabits(List<String> orderedIds) async {
    _ensureOnline();
  }

  @override
  Future<bool> toggleCompletion(String habitId, CalendarDate date) async {
    _ensureOnline();
    final set = completions.putIfAbsent(habitId, () => <CalendarDate>{});
    final added = set.add(date);
    if (!added) set.remove(date);
    return added;
  }

  @override
  Future<void> setCompletion(
    String habitId,
    CalendarDate date, {
    required bool completed,
  }) async {
    _ensureOnline();
    final set = completions.putIfAbsent(habitId, () => <CalendarDate>{});
    if (completed) {
      set.add(date);
    } else {
      set.remove(date);
    }
  }

  @override
  Future<void> replaceAllData({
    required List<Habit> habits,
    required List<HabitCompletion> completions,
  }) async {
    _ensureOnline();
    this.habits
      ..clear()
      ..addEntries(habits.map((h) => MapEntry<String, Habit>(h.id, h)));
    this.completions.clear();
    for (final c in completions) {
      this.completions
          .putIfAbsent(c.habitId, () => <CalendarDate>{})
          .add(c.date);
    }
  }

  Future<void> dispose() async {
    await _habitsCtrl.close();
    await _completionsCtrl.close();
  }
}

Habit _habit(String id, String name) => Habit(
  id: id,
  name: name,
  iconKey: 'bolt',
  colorValue: 0xFF9AE619,
  frequency: const DailyFrequency(),
  createdAt: CalendarDate(2026, 12, 1),
);

void main() {
  test(
    'creates habits and marks completions offline, then syncs when online',
    () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      final cloud = _FakeCloudRepository()..isOnline = false;

      final repo = OfflineFirstHabitRepository(
        local: LocalHabitRepository(prefs, storageKey: 'cache_u1'),
        remote: cloud,
        prefs: prefs,
        queueKey: 'queue_u1',
      );
      addTearDown(() async {
        await repo.dispose();
        await cloud.dispose();
      });

      final habit = _habit('h1', 'Leer 20 min');
      final today = CalendarDate(2026, 12, 22);

      // 1. Offline writes succeed locally with zero errors.
      await repo.saveHabit(habit);
      await repo.setCompletion('h1', today, completed: true);

      expect(await repo.watchHabits().first, [habit]);
      expect(await repo.watchCompletionsForHabit('h1').first, {today});
      expect(repo.pendingCount, 2);
      expect(cloud.habits, isEmpty);

      // 2. Connectivity returns -> pending queue replays in FIFO order.
      cloud.isOnline = true;
      await repo.syncPending();

      expect(repo.pendingCount, 0);
      expect(cloud.habits['h1'], equals(habit));
      expect(cloud.completions['h1'], {today});
    },
  );

  test(
    'hydrates local cache from remote changes made on another device',
    () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      final cloud = _FakeCloudRepository()..isOnline = true;

      final repo = OfflineFirstHabitRepository(
        local: LocalHabitRepository(prefs, storageKey: 'cache_u2'),
        remote: cloud,
        prefs: prefs,
        queueKey: 'queue_u2',
      );
      addTearDown(() async {
        await repo.dispose();
        await cloud.dispose();
      });

      // Simulate habit created on iPhone arriving via Realtime.
      final remoteHabit = _habit('h-iphone', 'Creatina');
      final day = CalendarDate(2026, 12, 22);
      cloud.habits['h-iphone'] = remoteHabit;
      cloud.completions['h-iphone'] = {day};
      cloud.pushRemoteSnapshot();

      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(await repo.watchHabits().first, [remoteHabit]);
      expect(await repo.watchCompletionsForHabit('h-iphone').first, {day});
    },
  );
}
