import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tsigo/app/providers/settings_provider.dart';
import 'package:tsigo/core/date/calendar_date.dart';
import 'package:tsigo/features/auth/presentation/providers/auth_provider.dart';
import 'package:tsigo/features/habits/data/repositories/local_habit_repository.dart';
import 'package:tsigo/features/habits/data/repositories/supabase_habit_repository.dart';
import 'package:tsigo/features/habits/data/services/habit_backup_serializer.dart';
import 'package:tsigo/features/habits/domain/entities/habit.dart';
import 'package:tsigo/features/habits/domain/entities/habit_completion.dart';
import 'package:tsigo/features/habits/domain/entities/habit_frequency.dart';
import 'package:tsigo/features/habits/domain/entities/habit_stats.dart';
import 'package:tsigo/features/habits/domain/repositories/habit_repository.dart';
import 'package:tsigo/features/habits/domain/services/habit_stats_calculator.dart';
import 'package:uuid/uuid.dart';

/// View-model combining a [Habit], its completed dates, and computed [HabitStats].
final class HabitWithStats {
  const HabitWithStats({
    required this.habit,
    required this.completedDates,
    required this.stats,
  });

  final Habit habit;
  final Set<CalendarDate> completedDates;
  final HabitStats stats;
}

/// Provides today's local [CalendarDate]. Overridable in tests.
final todayProvider = Provider<CalendarDate>((ref) => CalendarDate.today());

final class ShowArchivedNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() => state = !state;
}

final showArchivedProvider = NotifierProvider<ShowArchivedNotifier, bool>(
  ShowArchivedNotifier.new,
);

/// Strategy-pattern provider: returns [SupabaseHabitRepository] when a cloud
/// user is signed in, or [LocalHabitRepository] in offline/guest mode.
final habitRepositoryProvider = Provider<HabitRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  final user = ref.watch(authUserProvider).asData?.value;

  if (client != null && user != null) {
    return SupabaseHabitRepository(client: client, userId: user.id);
  }

  final prefs = ref.watch(sharedPreferencesProvider);
  final localRepo = LocalHabitRepository(prefs);
  ref.onDispose(() {
    unawaited(localRepo.dispose());
  });
  return localRepo;
});

final habitsStreamProvider = StreamProvider<List<Habit>>((ref) {
  final repo = ref.watch(habitRepositoryProvider);
  final includeArchived = ref.watch(showArchivedProvider);
  return repo.watchHabits(includeArchived: includeArchived);
});

final allCompletionsStreamProvider =
    StreamProvider<Map<String, Set<CalendarDate>>>((ref) {
      final repo = ref.watch(habitRepositoryProvider);
      return repo.watchAllCompletions();
    });

/// Combines active/visible habits, completions, and [HabitStatsCalculator]
/// into a single reactive list for the UI.
final habitSummariesProvider = Provider<AsyncValue<List<HabitWithStats>>>((
  ref,
) {
  final habitsAsync = ref.watch(habitsStreamProvider);
  final completionsAsync = ref.watch(allCompletionsStreamProvider);
  final today = ref.watch(todayProvider);

  return habitsAsync.when(
    loading: () => const AsyncValue<List<HabitWithStats>>.loading(),
    error: AsyncValue<List<HabitWithStats>>.error,
    data: (habits) {
      return completionsAsync.when(
        loading: () => const AsyncValue<List<HabitWithStats>>.loading(),
        error: AsyncValue<List<HabitWithStats>>.error,
        data: (completionsByHabit) {
          final items = habits
              .map((habit) {
                final dates =
                    completionsByHabit[habit.id] ?? const <CalendarDate>{};
                final stats = HabitStatsCalculator.calculate(
                  habit: habit,
                  completedDates: dates,
                  today: today,
                );
                return HabitWithStats(
                  habit: habit,
                  completedDates: dates,
                  stats: stats,
                );
              })
              .toList(growable: false);

          return AsyncValue<List<HabitWithStats>>.data(items);
        },
      );
    },
  );
});

/// Imperative actions controller used by presentation screens.
final class HabitActions {
  const HabitActions(this._ref);

  static const Uuid _uuid = Uuid();
  final Ref _ref;

  HabitRepository get _repo => _ref.read(habitRepositoryProvider);

  Future<Habit> createHabit({
    required String name,
    required String iconKey,
    required int colorValue,
    required HabitFrequency frequency,
    String description = '',
  }) async {
    final current = _ref.read(habitsStreamProvider).asData?.value ?? const [];
    final habit = Habit(
      id: _uuid.v4(),
      name: name.trim(),
      description: description.trim(),
      iconKey: iconKey,
      colorValue: colorValue,
      frequency: frequency,
      createdAt: _ref.read(todayProvider),
      sortOrder: current.length,
    );
    await _repo.saveHabit(habit);
    return habit;
  }

  Future<void> updateHabit(Habit habit) => _repo.saveHabit(habit);

  Future<void> deleteHabit(String id) => _repo.deleteHabit(id);

  Future<void> setArchived(String id, {required bool archived}) =>
      _repo.setArchived(id, archived: archived);

  Future<bool> toggleCompletion(String habitId, CalendarDate date) =>
      _repo.toggleCompletion(habitId, date);

  /// Seeds three realistic sample habits with ~60 days of history so first-time
  /// visitors (e.g., from LinkedIn/GitHub) can explore Tsigo immediately.
  Future<void> loadSampleHabits({required bool isSpanish}) async {
    final today = _ref.read(todayProvider);
    final created = today.subtractDays(75);

    final readId = _uuid.v4();
    final gymId = _uuid.v4();
    final codeId = _uuid.v4();

    final habits = <Habit>[
      Habit(
        id: readId,
        name: isSpanish ? 'Leer 20 minutos' : 'Read 20 minutes',
        description: isSpanish
            ? 'Antes de dormir, sin pantallas'
            : 'Before bed, screen-free',
        iconKey: 'book',
        colorValue: 0xFF4ADE80,
        frequency: const DailyFrequency(),
        createdAt: created,
        sortOrder: 0,
      ),
      Habit(
        id: gymId,
        name: isSpanish ? 'Entrenar fuerza' : 'Strength training',
        description: isSpanish
            ? 'Lunes, Miércoles y Viernes'
            : 'Mon, Wed & Fri',
        iconKey: 'fitness',
        colorValue: 0xFF38BDF8,
        frequency: SpecificDaysFrequency(const <int>{
          DateTime.monday,
          DateTime.wednesday,
          DateTime.friday,
        }),
        createdAt: created,
        sortOrder: 1,
      ),
      Habit(
        id: codeId,
        name: isSpanish ? 'Practicar inglés / código' : 'Deep work session',
        description: isSpanish
            ? 'Meta flexible de 4 veces/semana'
            : '4x per week goal',
        iconKey: 'code',
        colorValue: 0xFFA78BFA,
        frequency: WeeklyGoalFrequency(4),
        createdAt: created,
        sortOrder: 2,
      ),
    ];

    final completions = <HabitCompletion>[];
    final nowUtc = DateTime.now().toUtc();

    for (var offset = 70; offset >= 0; offset--) {
      final date = today.subtractDays(offset);

      // Daily reading: strong consistency with a few realistic gaps + active streak.
      final readHit = offset <= 6 || (offset % 7 != 2 && offset % 11 != 0);
      if (readHit) {
        completions.add(
          HabitCompletion(habitId: readId, date: date, completedAt: nowUtc),
        );
      }

      // Gym on Mon/Wed/Fri: hits ~85% of scheduled days.
      final isGymDay =
          date.weekday == DateTime.monday ||
          date.weekday == DateTime.wednesday ||
          date.weekday == DateTime.friday;
      if (isGymDay && (offset <= 12 || offset % 13 != 0)) {
        completions.add(
          HabitCompletion(habitId: gymId, date: date, completedAt: nowUtc),
        );
      }

      // Weekly goal 4x/week: Mon/Tue/Thu/Sat pattern.
      final isCodeDay =
          date.weekday == DateTime.monday ||
          date.weekday == DateTime.tuesday ||
          date.weekday == DateTime.thursday ||
          date.weekday == DateTime.saturday;
      if (isCodeDay && (offset <= 18 || offset % 9 != 0)) {
        completions.add(
          HabitCompletion(habitId: codeId, date: date, completedAt: nowUtc),
        );
      }
    }

    await _repo.replaceAllData(habits: habits, completions: completions);
  }

  /// Exports all habits (including archived) and completions to JSON.
  Future<String> exportBackupJson() async {
    final habits = await _repo.watchHabits(includeArchived: true).first;
    final map = await _repo.watchAllCompletions().first;
    final nowUtc = DateTime.now().toUtc();
    final completions = <HabitCompletion>[
      for (final entry in map.entries)
        for (final date in entry.value)
          HabitCompletion(habitId: entry.key, date: date, completedAt: nowUtc),
    ];
    return HabitBackupSerializer.encode(
      habits: habits,
      completions: completions,
    );
  }

  /// Validates and restores a Tsigo JSON backup, replacing existing data.
  Future<void> importBackupJson(String rawJson) async {
    final payload = HabitBackupSerializer.decode(rawJson);
    await _repo.replaceAllData(
      habits: payload.habits,
      completions: payload.completions,
    );
  }
}

final habitActionsProvider = Provider<HabitActions>(HabitActions.new);
