import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tsigo/app/providers/settings_provider.dart';
import 'package:tsigo/core/audio/sound_effects.dart';
import 'package:tsigo/core/date/calendar_date.dart';
import 'package:tsigo/features/auth/presentation/providers/auth_provider.dart';
import 'package:tsigo/features/habits/data/repositories/local_habit_repository.dart';
import 'package:tsigo/features/habits/data/repositories/offline_first_habit_repository.dart';
import 'package:tsigo/features/habits/data/repositories/supabase_habit_repository.dart';
import 'package:tsigo/features/habits/data/services/guest_data_migrator.dart';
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
  void reset() => state = false;
}

final showArchivedProvider = NotifierProvider<ShowArchivedNotifier, bool>(
  ShowArchivedNotifier.new,
);

/// Strategy-pattern provider: returns [OfflineFirstHabitRepository] (local
/// cache + durable sync queue + Supabase Realtime) when a cloud user is signed
/// in, or [LocalHabitRepository] in guest mode.
final habitRepositoryProvider = Provider<HabitRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  final user = ref.watch(authUserProvider);
  final prefs = ref.watch(sharedPreferencesProvider);

  if (client != null && user != null) {
    final offlineFirst = OfflineFirstHabitRepository(
      local: LocalHabitRepository(prefs, storageKey: 'tsigo_cache_${user.id}'),
      remote: SupabaseHabitRepository(client: client, userId: user.id),
      prefs: prefs,
      queueKey: 'tsigo_queue_${user.id}',
    );
    // Preserve any habits created in guest mode before creating/signing into an
    // account by merging them non-destructively into the user's cloud repo.
    unawaited(
      GuestDataMigrator.migrateIfPresent(prefs: prefs, target: offlineFirst),
    );
    ref.onDispose(() {
      unawaited(offlineFirst.dispose());
    });
    return offlineFirst;
  }

  final localRepo = LocalHabitRepository(prefs);
  ref.onDispose(() {
    unawaited(localRepo.dispose());
  });
  return localRepo;
});

/// Emits live offline-first sync queue status (pending mutations and whether
/// a brand-new device is awaiting its first cloud hydration snapshot).
final offlineSyncStatusProvider = StreamProvider<OfflineSyncStatus>((ref) {
  final repo = ref.watch(habitRepositoryProvider);
  if (repo is OfflineFirstHabitRepository) {
    return repo.watchSyncStatus();
  }
  return Stream<OfflineSyncStatus>.value(
    const OfflineSyncStatus(pendingCount: 0, isAwaitingInitialCloudSync: false),
  );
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

typedef CompletionKey = (String habitId, CalendarDate date);

/// Holds instant optimistic completion states while a write is in flight to
/// Supabase, giving 0ms tap responsiveness with automatic rollback on error.
final class OptimisticCompletionsNotifier
    extends Notifier<Map<CompletionKey, bool>> {
  @override
  Map<CompletionKey, bool> build() {
    // Clear optimistic overlays if the backing repository switches (e.g., sign in/out).
    ref.watch(habitRepositoryProvider);

    // Automatically prune optimistic entries once the real stream confirms
    // the same state (zero timers, zero flicker).
    ref.listen<AsyncValue<Map<String, Set<CalendarDate>>>>(
      allCompletionsStreamProvider,
      (_, next) {
        final confirmed = next.asData?.value;
        if (confirmed == null || state.isEmpty) return;

        final remaining = <CompletionKey, bool>{};
        for (final entry in state.entries) {
          final (habitId, date) = entry.key;
          final streamValue = confirmed[habitId]?.contains(date) ?? false;
          if (streamValue != entry.value) {
            remaining[entry.key] = entry.value;
          }
        }
        if (remaining.length != state.length) {
          state = Map<CompletionKey, bool>.unmodifiable(remaining);
        }
      },
    );

    return const <CompletionKey, bool>{};
  }

  void setOptimistic(String habitId, CalendarDate date, {required bool value}) {
    state = <CompletionKey, bool>{...state, (habitId, date): value};
  }

  void clearKey(String habitId, CalendarDate date, {bool? expectedValue}) {
    final key = (habitId, date);
    if (!state.containsKey(key)) return;
    if (expectedValue != null && state[key] != expectedValue) return;
    final next = Map<CompletionKey, bool>.of(state)..remove(key);
    state = Map<CompletionKey, bool>.unmodifiable(next);
  }
}

final optimisticCompletionsProvider =
    NotifierProvider<OptimisticCompletionsNotifier, Map<CompletionKey, bool>>(
      OptimisticCompletionsNotifier.new,
    );

/// Holds habit IDs optimistically hidden while a deletion request settles.
///
/// Prevents deleted habits from lingering in Supabase Realtime streams when
/// PostgreSQL filtered DELETE events don't include `user_id`.
final class OptimisticDeletedHabitsNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    ref.watch(habitRepositoryProvider);
    ref.listen<AsyncValue<List<Habit>>>(habitsStreamProvider, (_, next) {
      final list = next.asData?.value;
      if (list == null || state.isEmpty) return;
      final existingIds = list.map((h) => h.id).toSet();
      final remaining = state.where(existingIds.contains).toSet();
      if (remaining.length != state.length) {
        state = Set<String>.unmodifiable(remaining);
      }
    });
    return const <String>{};
  }

  void markDeleted(String id) {
    state = Set<String>.unmodifiable(<String>{...state, id});
  }

  void restore(String id) {
    if (!state.contains(id)) return;
    final next = Set<String>.of(state)..remove(id);
    state = Set<String>.unmodifiable(next);
  }
}

final optimisticDeletedHabitsProvider =
    NotifierProvider<OptimisticDeletedHabitsNotifier, Set<String>>(
      OptimisticDeletedHabitsNotifier.new,
    );

/// Combines active/visible habits, completions (merged with 0ms optimistic
/// overrides), and [HabitStatsCalculator] into a single reactive list.
final habitSummariesProvider = Provider<AsyncValue<List<HabitWithStats>>>((
  ref,
) {
  final habitsAsync = ref.watch(habitsStreamProvider);
  final completionsAsync = ref.watch(allCompletionsStreamProvider);
  final optimistic = ref.watch(optimisticCompletionsProvider);
  final deletedIds = ref.watch(optimisticDeletedHabitsProvider);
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
              .where((habit) => !deletedIds.contains(habit.id))
              .map((habit) {
                final baseDates =
                    completionsByHabit[habit.id] ?? const <CalendarDate>{};
                final dates = _applyOptimistic(habit.id, baseDates, optimistic);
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

Set<CalendarDate> _applyOptimistic(
  String habitId,
  Set<CalendarDate> baseDates,
  Map<CompletionKey, bool> optimistic,
) {
  if (optimistic.isEmpty) return baseDates;

  Set<CalendarDate>? mutable;
  for (final entry in optimistic.entries) {
    if (entry.key.$1 != habitId) continue;
    mutable ??= Set<CalendarDate>.of(baseDates);
    if (entry.value) {
      mutable.add(entry.key.$2);
    } else {
      mutable.remove(entry.key.$2);
    }
  }
  return mutable == null ? baseDates : Set<CalendarDate>.unmodifiable(mutable);
}

/// Imperative actions controller used by presentation screens.
final class HabitActions {
  const HabitActions(this._ref);

  /// Maximum number of habits allowed before prompting a guest to sign in.
  static const int maxGuestHabits = 2;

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
    _ref.invalidate(habitsStreamProvider);
    return habit;
  }

  Future<void> updateHabit(Habit habit) async {
    await _repo.saveHabit(habit);
    _ref.invalidate(habitsStreamProvider);
  }

  Future<void> deleteHabit(String id) async {
    final deletedNotifier = _ref.read(optimisticDeletedHabitsProvider.notifier);
    deletedNotifier.markDeleted(id);
    try {
      await _repo.deleteHabit(id);
      _ref.invalidate(habitsStreamProvider);
      _ref.invalidate(allCompletionsStreamProvider);
    } on Object {
      deletedNotifier.restore(id);
      rethrow;
    }
  }

  Future<void> setArchived(String id, {required bool archived}) async {
    await _repo.setArchived(id, archived: archived);
    _ref.invalidate(habitsStreamProvider);
  }

  Future<void> reorderHabits(List<String> orderedIds) async {
    await _repo.reorderHabits(orderedIds);
    _ref.invalidate(habitsStreamProvider);
  }

  Future<void> syncPendingNow() async {
    final repo = _repo;
    if (repo is OfflineFirstHabitRepository) {
      await repo.syncPending();
    }
  }

  Future<bool> toggleCompletion(String habitId, CalendarDate date) async {
    final baseDates =
        _ref.read(allCompletionsStreamProvider).asData?.value[habitId] ??
        const <CalendarDate>{};
    final optimisticMap = _ref.read(optimisticCompletionsProvider);
    final currentlyDone =
        optimisticMap[(habitId, date)] ?? baseDates.contains(date);
    final nextDone = !currentlyDone;

    final optimisticNotifier = _ref.read(
      optimisticCompletionsProvider.notifier,
    );
    // Play tactile mechanical click synchronously inside the user gesture so
    // Safari iOS unlocks Web Audio on the very first tap.
    final soundEnabled = _ref.read(appSettingsProvider).soundEnabled;
    if (nextDone) {
      SoundEffects.playCheck(enabled: soundEnabled);
    } else {
      SoundEffects.playUncheck(enabled: soundEnabled);
    }
    // 1. Update UI immediately (0ms).
    optimisticNotifier.setOptimistic(habitId, date, value: nextDone);

    try {
      // 2. Persist idempotently in a single round-trip. Once the backing
      // stream emits the matching state, OptimisticCompletionsNotifier prunes
      // the overlay automatically.
      await _repo.setCompletion(habitId, date, completed: nextDone);
      return nextDone;
    } on Object {
      // 3. Roll back immediately if the network write failed.
      optimisticNotifier.clearKey(habitId, date, expectedValue: nextDone);
      rethrow;
    }
  }

  /// Seeds realistic sample habits with ~60 days of history so first-time
  /// visitors can explore Tsigo immediately.
  ///
  /// Respects [maxCount] (e.g. [maxGuestHabits] = 2 in guest mode) and uses
  /// [HabitRepository.mergeData] so real cloud habits are never overwritten.
  Future<void> loadSampleHabits({
    required bool isSpanish,
    int maxCount = 3,
  }) async {
    final today = _ref.read(todayProvider);
    final created = today.subtractDays(75);
    final existingCount =
        _ref.read(habitsStreamProvider).asData?.value.length ?? 0;

    final readId = _uuid.v4();
    final gymId = _uuid.v4();
    final codeId = _uuid.v4();

    final allHabits = <Habit>[
      Habit(
        id: readId,
        name: isSpanish ? 'Leer 20 minutos' : 'Read 20 minutes',
        description: isSpanish
            ? 'Antes de dormir, sin pantallas'
            : 'Before bed, screen-free',
        iconKey: 'book',
        colorValue: 0xFFA3E635,
        frequency: const DailyFrequency(),
        createdAt: created,
        sortOrder: existingCount,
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
        sortOrder: existingCount + 1,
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
        sortOrder: existingCount + 2,
      ),
    ];

    final habits = allHabits.take(maxCount).toList(growable: false);
    final includedIds = habits.map((h) => h.id).toSet();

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

    final filteredCompletions = completions
        .where((c) => includedIds.contains(c.habitId))
        .toList(growable: false);

    await _repo.mergeData(habits: habits, completions: filteredCompletions);
    _ref.invalidate(habitsStreamProvider);
    _ref.invalidate(allCompletionsStreamProvider);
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
