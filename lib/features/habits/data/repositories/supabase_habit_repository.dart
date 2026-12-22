import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tsigo/core/date/calendar_date.dart';
import 'package:tsigo/features/habits/data/mappers/habit_mapper.dart';
import 'package:tsigo/features/habits/domain/entities/habit.dart';
import 'package:tsigo/features/habits/domain/entities/habit_completion.dart';
import 'package:tsigo/features/habits/domain/repositories/habit_repository.dart';

/// Cloud implementation of [HabitRepository] backed by Supabase PostgreSQL and
/// Supabase Realtime.
///
/// Row Level Security (RLS) policies on PostgreSQL ensure each authenticated
/// user can only read and modify their own rows, enabling real-time sync across
/// iPhone (PWA), Web, Windows, and Android.
final class SupabaseHabitRepository implements HabitRepository {
  const SupabaseHabitRepository({required this.client, required this.userId});

  static const String _habitsTable = 'habits';
  static const String _completionsTable = 'habit_completions';

  final SupabaseClient client;
  final String userId;

  @override
  Stream<List<Habit>> watchHabits({bool includeArchived = false}) {
    return client
        .from(_habitsTable)
        .stream(primaryKey: const <String>['id'])
        .eq('user_id', userId)
        .order('sort_order', ascending: true)
        .map((rows) {
          final habits = rows
              .map(HabitMapper.habitFromMap)
              .where((habit) => includeArchived || !habit.isArchived)
              .toList();

          habits.sort((a, b) {
            final orderCompare = a.sortOrder.compareTo(b.sortOrder);
            if (orderCompare != 0) return orderCompare;
            return a.createdAt.compareTo(b.createdAt);
          });
          return List<Habit>.unmodifiable(habits);
        });
  }

  @override
  Future<Habit?> getHabitById(String id) async {
    final row = await client
        .from(_habitsTable)
        .select()
        .eq('id', id)
        .eq('user_id', userId)
        .maybeSingle();

    if (row == null) return null;
    return HabitMapper.habitFromMap(row);
  }

  @override
  Future<void> saveHabit(Habit habit) async {
    await client
        .from(_habitsTable)
        .upsert(HabitMapper.habitToMap(habit, userId: userId));
  }

  @override
  Future<void> deleteHabit(String id) async {
    // PostgreSQL ON DELETE CASCADE removes associated completions atomically.
    await client.from(_habitsTable).delete().eq('id', id).eq('user_id', userId);
  }

  @override
  Future<void> setArchived(String id, {required bool archived}) async {
    await client
        .from(_habitsTable)
        .update(<String, Object?>{'is_archived': archived})
        .eq('id', id)
        .eq('user_id', userId);
  }

  @override
  Future<void> reorderHabits(List<String> orderedIds) async {
    await Future.wait(<Future<void>>[
      for (var i = 0; i < orderedIds.length; i++)
        client
            .from(_habitsTable)
            .update(<String, Object?>{'sort_order': i})
            .eq('id', orderedIds[i])
            .eq('user_id', userId),
    ]);
  }

  @override
  Stream<Map<String, Set<CalendarDate>>> watchAllCompletions() {
    return client
        .from(_completionsTable)
        .stream(primaryKey: const <String>['habit_id', 'date'])
        .eq('user_id', userId)
        .map((rows) {
          final grouped = <String, Set<CalendarDate>>{};
          for (final row in rows) {
            final completion = HabitMapper.completionFromMap(row);
            grouped
                .putIfAbsent(completion.habitId, () => <CalendarDate>{})
                .add(completion.date);
          }
          return Map<String, Set<CalendarDate>>.unmodifiable({
            for (final entry in grouped.entries)
              entry.key: Set<CalendarDate>.unmodifiable(entry.value),
          });
        });
  }

  @override
  Stream<Set<CalendarDate>> watchCompletionsForHabit(String habitId) {
    return client
        .from(_completionsTable)
        .stream(primaryKey: const <String>['habit_id', 'date'])
        .eq('habit_id', habitId)
        .map((rows) {
          final dates = rows
              .map((row) => HabitMapper.completionFromMap(row).date)
              .toSet();
          return Set<CalendarDate>.unmodifiable(dates);
        });
  }

  @override
  Future<bool> toggleCompletion(String habitId, CalendarDate date) async {
    final isoDate = date.toIsoString();
    final existing = await client
        .from(_completionsTable)
        .select('habit_id')
        .eq('habit_id', habitId)
        .eq('user_id', userId)
        .eq('date', isoDate)
        .maybeSingle();

    final nextCompleted = existing == null;
    await setCompletion(habitId, date, completed: nextCompleted);
    return nextCompleted;
  }

  @override
  Future<void> setCompletion(
    String habitId,
    CalendarDate date, {
    required bool completed,
  }) async {
    final isoDate = date.toIsoString();
    if (!completed) {
      await client
          .from(_completionsTable)
          .delete()
          .eq('habit_id', habitId)
          .eq('user_id', userId)
          .eq('date', isoDate);
      return;
    }

    final completion = HabitCompletion(
      habitId: habitId,
      date: date,
      completedAt: DateTime.now().toUtc(),
    );
    await client
        .from(_completionsTable)
        .upsert(
          HabitMapper.completionToMap(completion, userId: userId),
          onConflict: 'habit_id,date',
        );
  }

  @override
  Future<void> mergeData({
    required List<Habit> habits,
    required List<HabitCompletion> completions,
  }) async {
    if (habits.isNotEmpty) {
      await client
          .from(_habitsTable)
          .upsert(
            habits
                .map((h) => HabitMapper.habitToMap(h, userId: userId))
                .toList(),
          );
    }

    if (completions.isNotEmpty) {
      await client
          .from(_completionsTable)
          .upsert(
            completions
                .map((c) => HabitMapper.completionToMap(c, userId: userId))
                .toList(),
            onConflict: 'habit_id,date',
          );
    }
  }

  @override
  Future<void> replaceAllData({
    required List<Habit> habits,
    required List<HabitCompletion> completions,
  }) async {
    await client.from(_habitsTable).delete().eq('user_id', userId);

    if (habits.isNotEmpty) {
      await client
          .from(_habitsTable)
          .insert(
            habits
                .map((h) => HabitMapper.habitToMap(h, userId: userId))
                .toList(),
          );
    }

    if (completions.isNotEmpty) {
      await client
          .from(_completionsTable)
          .insert(
            completions
                .map((c) => HabitMapper.completionToMap(c, userId: userId))
                .toList(),
          );
    }
  }
}
