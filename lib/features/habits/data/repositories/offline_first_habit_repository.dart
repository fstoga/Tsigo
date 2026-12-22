import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:tsigo/core/date/calendar_date.dart';
import 'package:tsigo/features/habits/data/mappers/habit_mapper.dart';
import 'package:tsigo/features/habits/data/repositories/local_habit_repository.dart';
import 'package:tsigo/features/habits/domain/entities/habit.dart';
import 'package:tsigo/features/habits/domain/entities/habit_completion.dart';
import 'package:tsigo/features/habits/domain/repositories/habit_repository.dart';

/// Offline-first Decorator combining a fast [LocalHabitRepository] cache with
/// a cloud [HabitRepository] (Supabase) and a persistent FIFO outbox queue.
///
/// Design guarantees:
/// - **Zero-latency reads & writes without internet:** creating habits and
///   toggling completions work identically with no Wi-Fi or mobile data.
/// - **Durable outbox queue:** pending cloud operations survive tab/app
///   restarts and replay in chronological order once connectivity returns.
/// - **Safe cloud hydration:** remote updates refresh the local cache only
///   when no unsynced local writes are queued, preventing stale overwrites.
final class OfflineFirstHabitRepository implements HabitRepository {
  OfflineFirstHabitRepository({
    required this.local,
    required this.remote,
    required this.prefs,
    required this.queueKey,
  }) {
    _loadQueue();
    _startBackgroundSync();
  }

  final LocalHabitRepository local;
  final HabitRepository remote;
  final SharedPreferences prefs;
  final String queueKey;

  final List<Map<String, Object?>> _queue = <Map<String, Object?>>[];
  bool _flushing = false;
  bool _disposed = false;

  List<Habit>? _latestRemoteHabits;
  Map<String, Set<CalendarDate>>? _latestRemoteCompletions;

  StreamSubscription<List<Habit>>? _habitsSub;
  StreamSubscription<Map<String, Set<CalendarDate>>>? _completionsSub;
  Timer? _retryTimer;

  /// Number of local mutations waiting to be synced to the cloud.
  int get pendingCount => _queue.length;

  void _loadQueue() {
    final raw = prefs.getString(queueKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List<Object?>) {
        for (final item in decoded) {
          if (item is Map<String, Object?>) {
            _queue.add(Map<String, Object?>.of(item));
          }
        }
      }
    } on FormatException {
      _queue.clear();
    }
  }

  Future<void> _persistQueue() async {
    await prefs.setString(queueKey, jsonEncode(_queue));
  }

  void _startBackgroundSync() {
    // 1. Flush any operations queued during a previous offline session.
    unawaited(syncPending());

    // 2. Listen to cloud streams (ignore offline/socket errors silently).
    _habitsSub = remote.watchHabits(includeArchived: true).listen((habits) {
      _latestRemoteHabits = habits;
      unawaited(_hydrateFromRemoteIfClean());
    }, onError: (_) {});

    _completionsSub = remote.watchAllCompletions().listen((completions) {
      _latestRemoteCompletions = completions;
      unawaited(_hydrateFromRemoteIfClean());
    }, onError: (_) {});

    // 3. Periodic retry while offline operations remain queued.
    _retryTimer = Timer.periodic(const Duration(seconds: 20), (_) {
      if (_queue.isNotEmpty) {
        unawaited(syncPending());
      }
    });
  }

  Future<void> _hydrateFromRemoteIfClean() async {
    if (_disposed || _queue.isNotEmpty || _flushing) return;
    final habits = _latestRemoteHabits;
    final completionsMap = _latestRemoteCompletions;
    if (habits == null || completionsMap == null) return;

    final nowUtc = DateTime.now().toUtc();
    final completions = <HabitCompletion>[
      for (final entry in completionsMap.entries)
        for (final date in entry.value)
          HabitCompletion(habitId: entry.key, date: date, completedAt: nowUtc),
    ];

    await local.replaceAllData(habits: habits, completions: completions);
  }

  Future<void> _enqueueAndFlush(Map<String, Object?> op) async {
    _queue.add(op);
    await _persistQueue();
    unawaited(syncPending());
  }

  /// Attempts to replay all queued operations to [remote] in FIFO order.
  ///
  /// Stops gracefully on the first network error so remaining operations stay
  /// safely persisted for the next retry.
  Future<void> syncPending() async {
    if (_disposed || _flushing || _queue.isEmpty) return;
    _flushing = true;

    try {
      while (_queue.isNotEmpty && !_disposed) {
        final op = _queue.first;
        await _executeRemoteOp(op);
        _queue.removeAt(0);
        await _persistQueue();
      }
    } on Object {
      // Offline or transient network failure — keep remaining queue intact.
    } finally {
      _flushing = false;
    }

    if (_queue.isEmpty && !_disposed) {
      await _hydrateFromRemoteIfClean();
    }
  }

  Future<void> _executeRemoteOp(Map<String, Object?> op) async {
    final type = op['op'] as String?;
    switch (type) {
      case 'save_habit':
        final habit = HabitMapper.habitFromMap(
          op['habit']! as Map<String, Object?>,
        );
        await remote.saveHabit(habit);
      case 'delete_habit':
        await remote.deleteHabit(op['id']! as String);
      case 'set_archived':
        await remote.setArchived(
          op['id']! as String,
          archived: op['archived']! as bool,
        );
      case 'reorder_habits':
        final ids = (op['ids']! as List<Object?>).cast<String>();
        await remote.reorderHabits(ids);
      case 'set_completion':
        await remote.setCompletion(
          op['habit_id']! as String,
          CalendarDate.parse(op['date']! as String),
          completed: op['completed']! as bool,
        );
      case 'replace_all':
        final habits = (op['habits']! as List<Object?>)
            .cast<Map<String, Object?>>()
            .map(HabitMapper.habitFromMap)
            .toList();
        final completions = (op['completions']! as List<Object?>)
            .cast<Map<String, Object?>>()
            .map(HabitMapper.completionFromMap)
            .toList();
        await remote.replaceAllData(habits: habits, completions: completions);
    }
  }

  // ---- Reads: always served from local cache instantaneously ----

  @override
  Stream<List<Habit>> watchHabits({bool includeArchived = false}) =>
      local.watchHabits(includeArchived: includeArchived);

  @override
  Future<Habit?> getHabitById(String id) => local.getHabitById(id);

  @override
  Stream<Map<String, Set<CalendarDate>>> watchAllCompletions() =>
      local.watchAllCompletions();

  @override
  Stream<Set<CalendarDate>> watchCompletionsForHabit(String habitId) =>
      local.watchCompletionsForHabit(habitId);

  // ---- Writes: apply locally first (0ms), then enqueue cloud sync ----

  @override
  Future<void> saveHabit(Habit habit) async {
    await local.saveHabit(habit);
    await _enqueueAndFlush(<String, Object?>{
      'op': 'save_habit',
      'habit': HabitMapper.habitToMap(habit),
    });
  }

  @override
  Future<void> deleteHabit(String id) async {
    await local.deleteHabit(id);
    await _enqueueAndFlush(<String, Object?>{'op': 'delete_habit', 'id': id});
  }

  @override
  Future<void> setArchived(String id, {required bool archived}) async {
    await local.setArchived(id, archived: archived);
    await _enqueueAndFlush(<String, Object?>{
      'op': 'set_archived',
      'id': id,
      'archived': archived,
    });
  }

  @override
  Future<void> reorderHabits(List<String> orderedIds) async {
    await local.reorderHabits(orderedIds);
    await _enqueueAndFlush(<String, Object?>{
      'op': 'reorder_habits',
      'ids': orderedIds,
    });
  }

  @override
  Future<bool> toggleCompletion(String habitId, CalendarDate date) async {
    final nextCompleted = await local.toggleCompletion(habitId, date);
    await _enqueueAndFlush(<String, Object?>{
      'op': 'set_completion',
      'habit_id': habitId,
      'date': date.toIsoString(),
      'completed': nextCompleted,
    });
    return nextCompleted;
  }

  @override
  Future<void> setCompletion(
    String habitId,
    CalendarDate date, {
    required bool completed,
  }) async {
    await local.setCompletion(habitId, date, completed: completed);
    await _enqueueAndFlush(<String, Object?>{
      'op': 'set_completion',
      'habit_id': habitId,
      'date': date.toIsoString(),
      'completed': completed,
    });
  }

  @override
  Future<void> replaceAllData({
    required List<Habit> habits,
    required List<HabitCompletion> completions,
  }) async {
    await local.replaceAllData(habits: habits, completions: completions);
    // Replacing all data supersedes any earlier queued mutations.
    _queue.clear();
    await _enqueueAndFlush(<String, Object?>{
      'op': 'replace_all',
      'habits': habits.map(HabitMapper.habitToMap).toList(),
      'completions': completions.map(HabitMapper.completionToMap).toList(),
    });
  }

  Future<void> dispose() async {
    _disposed = true;
    _retryTimer?.cancel();
    await _habitsSub?.cancel();
    await _completionsSub?.cancel();
    await local.dispose();
  }
}
