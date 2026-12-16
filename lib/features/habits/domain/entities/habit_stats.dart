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
    required this.completionRate30Days,
    required this.isCompletedToday,
  });

  final int currentStreak;
  final int bestStreak;
  final StreakUnit streakUnit;
  final int totalCompletions;

  /// Number of completions in the current ISO week (Mon..Sun).
  final int completionsThisWeek;

  /// Ratio between `0.0` and `1.0` over the last 30 days (or since creation).
  final double completionRate30Days;

  final bool isCompletedToday;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is HabitStats &&
            other.currentStreak == currentStreak &&
            other.bestStreak == bestStreak &&
            other.streakUnit == streakUnit &&
            other.totalCompletions == totalCompletions &&
            other.completionsThisWeek == completionsThisWeek &&
            other.completionRate30Days == completionRate30Days &&
            other.isCompletedToday == isCompletedToday);
  }

  @override
  int get hashCode => Object.hash(
    currentStreak,
    bestStreak,
    streakUnit,
    totalCompletions,
    completionsThisWeek,
    completionRate30Days,
    isCompletedToday,
  );

  @override
  String toString() =>
      'HabitStats(current: $currentStreak $streakUnit, best: $bestStreak, '
      'total: $totalCompletions, rate30d: ${(completionRate30Days * 100).toStringAsFixed(1)}%)';
}
