/// Unit in which a habit's streak is measured.
enum StreakUnit {
  /// Consecutive scheduled days (used by daily and specific-days habits).
  days,

  /// Consecutive ISO weeks meeting the target (used by weekly-goal habits).
  weeks,
}

/// Immutable snapshot of computed statistics for a single habit.
final class HabitStats {
  const HabitStats({
    required this.currentStreak,
    required this.bestStreak,
    required this.streakUnit,
    required this.totalCompletions,
    required this.completionsThisWeek,
    required this.completionsThisMonth,
    required this.completionRate30Days,
    required this.isCompletedToday,
    required this.completionsByWeekday,
    this.bestWeekday,
  });

  final int currentStreak;
  final int bestStreak;
  final StreakUnit streakUnit;
  final int totalCompletions;

  /// Number of completions in the current ISO week (Mon..Sun).
  final int completionsThisWeek;

  /// Number of completions in the current calendar month.
  final int completionsThisMonth;

  /// Ratio between `0.0` and `1.0` over the last 30 calendar days.
  final double completionRate30Days;

  final bool isCompletedToday;

  /// Historical completion counts indexed by ISO weekday (`1` = Mon .. `7` = Sun).
  final Map<int, int> completionsByWeekday;

  /// ISO weekday (`1..7`) with the highest completion count, or `null` if none.
  final int? bestWeekday;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is HabitStats &&
            other.currentStreak == currentStreak &&
            other.bestStreak == bestStreak &&
            other.streakUnit == streakUnit &&
            other.totalCompletions == totalCompletions &&
            other.completionsThisWeek == completionsThisWeek &&
            other.completionsThisMonth == completionsThisMonth &&
            other.completionRate30Days == completionRate30Days &&
            other.isCompletedToday == isCompletedToday &&
            other.bestWeekday == bestWeekday &&
            _mapsEqual(other.completionsByWeekday, completionsByWeekday));
  }

  @override
  int get hashCode => Object.hash(
    currentStreak,
    bestStreak,
    streakUnit,
    totalCompletions,
    completionsThisWeek,
    completionsThisMonth,
    completionRate30Days,
    isCompletedToday,
    bestWeekday,
    Object.hashAll(
      completionsByWeekday.entries.map((e) => Object.hash(e.key, e.value)),
    ),
  );

  static bool _mapsEqual(Map<int, int> a, Map<int, int> b) {
    if (a.length != b.length) return false;
    for (final entry in a.entries) {
      if (b[entry.key] != entry.value) return false;
    }
    return true;
  }

  @override
  String toString() =>
      'HabitStats(current: $currentStreak $streakUnit, best: $bestStreak, '
      'total: $totalCompletions, month: $completionsThisMonth, '
      'rate30d: ${(completionRate30Days * 100).toStringAsFixed(1)}%)';
}
