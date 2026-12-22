import 'package:shared_preferences/shared_preferences.dart';
import 'package:tsigo/features/habits/data/repositories/local_habit_repository.dart';
import 'package:tsigo/features/habits/data/services/habit_backup_serializer.dart';
import 'package:tsigo/features/habits/domain/repositories/habit_repository.dart';

/// Migrates habits created in local guest mode into a signed-in user's
/// repository without overwriting any existing cloud habits.
abstract final class GuestDataMigrator {
  /// Reads guest data from [guestStorageKey] (defaults to
  /// [LocalHabitRepository.defaultStorageKey]). If at least one habit exists,
  /// merges it into [target] and clears the guest key so it is migrated once.
  ///
  /// Returns the number of migrated habits.
  static Future<int> migrateIfPresent({
    required SharedPreferences prefs,
    required HabitRepository target,
    String guestStorageKey = LocalHabitRepository.defaultStorageKey,
  }) async {
    final raw = prefs.getString(guestStorageKey);
    if (raw == null || raw.isEmpty) return 0;

    try {
      final payload = HabitBackupSerializer.decode(raw);
      if (payload.habits.isEmpty) {
        await prefs.remove(guestStorageKey);
        return 0;
      }

      await target.mergeData(
        habits: payload.habits,
        completions: payload.completions,
      );
      await prefs.remove(guestStorageKey);
      return payload.habits.length;
    } on FormatException {
      return 0;
    }
  }
}
