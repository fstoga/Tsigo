import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:tsigo/core/date/calendar_date.dart';
import 'package:tsigo/features/habits/data/services/habit_backup_serializer.dart';
import 'package:tsigo/features/habits/domain/entities/habit.dart';
import 'package:tsigo/features/habits/domain/entities/habit_completion.dart';
import 'package:tsigo/features/habits/domain/repositories/habit_repository.dart';

/// Offline/guest implementation of [HabitRepository] backed by
/// [SharedPreferences] (localStorage on Web, local disk on Windows/Android).
///
/// Uses the same versioned JSON schema as [HabitBackupSerializer], allowing
/// instant zero-config usage before signing into Supabase cloud sync.
final class LocalHabitRepository implements HabitRepository {
  LocalHabitRepository(this._prefs, {this.storageKey = defaultStorageKey}) {
    _loadFromPrefs();
  }

  static const String defaultStorageKey = 'tsigo_local_habits_v1';

  final String storageKey;
  final SharedPreferences _prefs;
  final Map<String, Habit> _habits = <String, Habit>{};
  final Map<String, Map<CalendarDate, HabitCompletion>> _completions =
      <String, Map<CalendarDate, HabitCompletion>>{};
  final StreamController<void> _changes = StreamController<void>.broadcast();

  void _loadFromPrefs() {
    final raw = _prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) return;

    try {
      final payload = HabitBackupSerializer.decode(raw);
      for (final habit in payload.habits) {
        _habits[habit.id] = habit;
      }
      for (final completion in payload.completions) {
        _completions.putIfAbsent(
          completion.habitId,
          () => <CalendarDate, HabitCompletion>{},
        )[completion.date] = completion;
      }
    } on FormatException {
      // If local storage was externally corrupted, start fresh rather than
      // crashing on launch.
      _habits.clear();
      _completions.clear();
    }
  }

  Future<void> _persistAndNotify() async {
    final allCompletions = _completions.values
        .expand((byDate) => byDate.values)
        .toList();

    final encoded = HabitBackupSerializer.encode(
      habits: _sortedHabits(includeArchived: true),
      completions: allCompletions,
    );
    await _prefs.setString(storageKey, encoded);

    if (!_changes.isClosed) {
      _changes.add(null);
    }
  }

  List<Habit> _sortedHabits({required bool includeArchived}) {
    final list = _habits.values
        .where((habit) => includeArchived || !habit.isArchived)
        .toList();

    list.sort((a, b) {
      final orderCompare = a.sortOrder.compareTo(b.sortOrder);
      if (orderCompare != 0) return orderCompare;
      return a.createdAt.compareTo(b.createdAt);
    });
    return List<Habit>.unmodifiable(list);
  }

  Map<String, Set<CalendarDate>> _snapshotAllCompletions() {
    return Map<String, Set<CalendarDate>>.unmodifiable({
      for (final entry in _completions.entries)
        entry.key: Set<CalendarDate>.unmodifiable(entry.value.keys),
    });
  }

  Set<CalendarDate> _snapshotCompletionsFor(String habitId) {
    final byDate = _completions[habitId];
    if (byDate == null) return const <CalendarDate>{};
    return Set<CalendarDate>.unmodifiable(byDate.keys);
  }

  @override
  Stream<List<Habit>> watchHabits({bool includeArchived = false}) async* {
    yield _sortedHabits(includeArchived: includeArchived);
    await for (final _ in _changes.stream) {
      yield _sortedHabits(includeArchived: includeArchived);
    }
  }

  @override
  Future<Habit?> getHabitById(String id) async => _habits[id];

  @override
  Future<void> saveHabit(Habit habit) async {
    _habits[habit.id] = habit;
    await _persistAndNotify();
  }

  @override
  Future<void> deleteHabit(String id) async {
    _habits.remove(id);
    _completions.remove(id); // Cascade delete completions.
    await _persistAndNotify();
  }

  @override
  Future<void> setArchived(String id, {required bool archived}) async {
    final existing = _habits[id];
    if (existing == null) return;
    _habits[id] = existing.copyWith(isArchived: archived);
    await _persistAndNotify();
  }

  @override
  Future<void> reorderHabits(List<String> orderedIds) async {
    for (var i = 0; i < orderedIds.length; i++) {
      final id = orderedIds[i];
      final habit = _habits[id];
      if (habit != null) {
        _habits[id] = habit.copyWith(sortOrder: i);
      }
    }
    await _persistAndNotify();
  }

  @override
  Stream<Map<String, Set<CalendarDate>>> watchAllCompletions() async* {
    yield _snapshotAllCompletions();
    await for (final _ in _changes.stream) {
      yield _snapshotAllCompletions();
    }
  }

  @override
  Stream<Set<CalendarDate>> watchCompletionsForHabit(String habitId) async* {
    yield _snapshotCompletionsFor(habitId);
    await for (final _ in _changes.stream) {
      yield _snapshotCompletionsFor(habitId);
    }
  }

  @override
  Future<bool> toggleCompletion(String habitId, CalendarDate date) async {
    final currentlyDone = _completions[habitId]?.containsKey(date) ?? false;
    await setCompletion(habitId, date, completed: !currentlyDone);
    return !currentlyDone;
  }

  @override
  Future<void> setCompletion(
    String habitId,
    CalendarDate date, {
    required bool completed,
  }) async {
    final byDate = _completions.putIfAbsent(
      habitId,
      () => <CalendarDate, HabitCompletion>{},
    );

    if (completed) {
      byDate[date] = HabitCompletion(
        habitId: habitId,
        date: date,
        completedAt: DateTime.now().toUtc(),
      );
    } else {
      byDate.remove(date);
    }

    await _persistAndNotify();
  }

  @override
  Future<void> mergeData({
    required List<Habit> habits,
    required List<HabitCompletion> completions,
  }) async {
    for (final habit in habits) {
      _habits[habit.id] = habit;
    }

    for (final completion in completions) {
      if (_habits.containsKey(completion.habitId)) {
        _completions.putIfAbsent(
          completion.habitId,
          () => <CalendarDate, HabitCompletion>{},
        )[completion.date] = completion;
      }
    }

    await _persistAndNotify();
  }

  @override
  Future<void> replaceAllData({
    required List<Habit> habits,
    required List<HabitCompletion> completions,
  }) async {
    _habits
      ..clear()
      ..addEntries(habits.map((h) => MapEntry<String, Habit>(h.id, h)));

    _completions.clear();
    for (final completion in completions) {
      if (_habits.containsKey(completion.habitId)) {
        _completions.putIfAbsent(
          completion.habitId,
          () => <CalendarDate, HabitCompletion>{},
        )[completion.date] = completion;
      }
    }

    await _persistAndNotify();
  }

  /// Releases the internal stream controller.
  Future<void> dispose() => _changes.close();
}
