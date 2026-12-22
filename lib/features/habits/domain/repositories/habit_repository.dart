import 'package:tsigo/core/date/calendar_date.dart';
import 'package:tsigo/features/habits/domain/entities/habit.dart';
import 'package:tsigo/features/habits/domain/entities/habit_completion.dart';

/// Persistence contract for habits and their daily completions.
///
/// Defined in the domain layer following the Dependency Inversion Principle:
/// the presentation and domain layers depend on this abstraction, while the
/// data layer (SQLite/Drift today, or a cloud sync adapter tomorrow) provides
/// the concrete implementation.
abstract interface class HabitRepository {
  /// Emits the ordered list of habits whenever storage changes.
  Stream<List<Habit>> watchHabits({bool includeArchived = false});

  /// Fetches a single habit by its [id], or `null` if not found.
  Future<Habit?> getHabitById(String id);

  /// Creates a new habit or updates an existing one with the same [Habit.id].
  Future<void> saveHabit(Habit habit);

  /// Permanently removes a habit and all of its completions.
  Future<void> deleteHabit(String id);

  /// Archives or unarchives a habit without deleting its history.
  Future<void> setArchived(String id, {required bool archived});

  /// Persists a new manual display order for the given habit IDs.
  Future<void> reorderHabits(List<String> orderedIds);

  /// Emits all completions grouped by `habitId -> Set<CalendarDate>`.
  Stream<Map<String, Set<CalendarDate>>> watchAllCompletions();

  /// Emits the set of completed dates for a single habit.
  Stream<Set<CalendarDate>> watchCompletionsForHabit(String habitId);

  /// Toggles completion for [habitId] on [date].
  ///
  /// Returns `true` if the habit is now marked completed on [date], or `false`
  /// if the completion was removed.
  Future<bool> toggleCompletion(String habitId, CalendarDate date);

  /// Idempotently sets whether [habitId] is [completed] on [date].
  ///
  /// Prefer this over [toggleCompletion] for optimistic UI updates because
  /// rapid consecutive taps cannot invert each other over the network.
  Future<void> setCompletion(
    String habitId,
    CalendarDate date, {
    required bool completed,
  });

  /// Inserts or updates [habits] and [completions] without deleting existing
  /// user data (used for sample habits and guest-to-account migration).
  Future<void> mergeData({
    required List<Habit> habits,
    required List<HabitCompletion> completions,
  });

  /// Replaces all stored habits and completions atomically (used for backup
  /// restore).
  Future<void> replaceAllData({
    required List<Habit> habits,
    required List<HabitCompletion> completions,
  });
}
