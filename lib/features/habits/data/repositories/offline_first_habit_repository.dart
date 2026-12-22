import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tsigo/core/date/calendar_date.dart';
import 'package:tsigo/features/habits/data/mappers/habit_mapper.dart';
import 'package:tsigo/features/habits/data/repositories/local_habit_repository.dart';
import 'package:tsigo/features/habits/domain/entities/habit.dart';
import 'package:tsigo/features/habits/domain/entities/habit_completion.dart';
import 'package:tsigo/features/habits/domain/repositories/habit_repository.dart';

/// Snapshot of the offline-first sync queue and initial cloud hydration state.
final class OfflineSyncStatus {
  const OfflineSyncStatus({
    required this.pendingCount,
    required this.isAwaitingInitialCloudSync,
    bool? showPendingBadge,
  }) : showPendingBadge = showPendingBadge ?? pendingCount > 0;

  final int pendingCount;
  final bool isAwaitingInitialCloudSync;

  /// Whether the UI should display the subtle pending-sync cloud indicator.
  ///
  /// Stays `false` during normal ~150ms online writes so the header doesn't
  /// flicker on every tap, and turns `true` as soon as a write hits an offline
  /// error or remains queued beyond the quick grace window.
  final bool showPendingBadge;
}

/// Offline-first wrapper combining a fast [LocalHabitRepository] cache with a
/// cloud [HabitRepository] (Supabase) and a persistent FIFO outbox queue.
///
/// Design guarantees:
/// - **Zero-latency reads & writes without internet:** creating habits and
///   toggling completions work identically with no Wi-Fi or mobile data.
/// - **Durable outbox queue with poison-pill protection:** transient network
///   failures pause the queue and retry automatically, while permanent database
///   errors (such as completing a habit deleted on another device) are dropped
///   so they never block subsequent operations.
/// - **No stale snap-back:** confirmed local writes update the remote mirror
///   and suppress stale Realtime echoes during a short cooldown window, so
///   rapidly toggling or unchecking a habit never reverts on screen.
final class OfflineFirstHabitRepository implements HabitRepository {
  OfflineFirstHabitRepository({
    required this.local,
    required this.remote,
    required this.prefs,
    required this.queueKey,
    bool Function(Object error)? isPermanentError,
    this.initialSyncTimeout = const Duration(seconds: 4),
    this.postSyncHydrationCooldown = const Duration(seconds: 2),
  }) : _isPermanentError = isPermanentError ?? defaultIsPermanentError {
    _loadQueue();
    final existingCache = prefs.getString(local.storageKey);
    _awaitingInitialCloudSync =
        (existingCache == null || existingCache.isEmpty) && _queue.isEmpty;
    _isDelayedOrOffline = _queue.isNotEmpty;
    _startBackgroundSync();
  }

  /// Classifies whether [error] is a permanent data/schema/permission error
  /// that will never succeed on retry (vs a transient offline/network error).
  static bool defaultIsPermanentError(Object error) {
    if (error is FormatException ||
        error is ArgumentError ||
        error is TypeError) {
      return true;
    }
    if (error is PostgrestException) {
      final code = error.code ?? '';
      // PostgreSQL SQLSTATE classes 22 (data exception), 23 (integrity
      // constraint such as 23503 FK violation on a deleted habit), and
      // 42 (syntax/access rule such as 42501 RLS violation) are permanent.
      if (code.startsWith('22') ||
          code.startsWith('23') ||
          code.startsWith('42') ||
          code.startsWith('PGRST')) {
        return true;
      }
    }
    return false;
  }

  final LocalHabitRepository local;
  final HabitRepository remote;
  final SharedPreferences prefs;
  final String queueKey;
  final bool Function(Object error) _isPermanentError;
  final Duration initialSyncTimeout;
  final Duration postSyncHydrationCooldown;

  final List<Map<String, Object?>> _queue = <Map<String, Object?>>[];
  final StreamController<OfflineSyncStatus> _statusController =
      StreamController<OfflineSyncStatus>.broadcast();

  Future<void>? _activeSync;
  bool _syncAgainRequested = false;
  bool _disposed = false;
  bool _awaitingInitialCloudSync = false;
  bool _isDelayedOrOffline = false;
  DateTime? _lastLocalSyncCompletedAt;

  List<Habit>? _latestRemoteHabits;
  Map<String, Set<CalendarDate>>? _latestRemoteCompletions;

  StreamSubscription<List<Habit>>? _habitsSub;
  StreamSubscription<Map<String, Set<CalendarDate>>>? _completionsSub;
  Timer? _retryTimer;
  Timer? _initialSyncTimer;
  Timer? _badgeDelayTimer;

  /// Number of local mutations waiting to be synced to the cloud.
  int get pendingCount => _queue.length;

  /// Current sync status snapshot.
  OfflineSyncStatus get currentSyncStatus => OfflineSyncStatus(
    pendingCount: _queue.length,
    isAwaitingInitialCloudSync: _awaitingInitialCloudSync,
    showPendingBadge: _queue.isNotEmpty && _isDelayedOrOffline,
  );

  /// Emits [OfflineSyncStatus] immediately and whenever queue or hydration
  /// state changes.
  Stream<OfflineSyncStatus> watchSyncStatus() async* {
    yield currentSyncStatus;
    yield* _statusController.stream;
  }

  void _emitStatus() {
    if (!_statusController.isClosed) {
      _statusController.add(currentSyncStatus);
    }
  }

  void _finishInitialCloudSync() {
    if (!_awaitingInitialCloudSync) return;
    _awaitingInitialCloudSync = false;
    _initialSyncTimer?.cancel();
    _emitStatus();
  }

  void _scheduleBadgeIfStillPending() {
    if (_isDelayedOrOffline || _badgeDelayTimer?.isActive == true) return;
    _badgeDelayTimer = Timer(const Duration(milliseconds: 1200), () {
      if (_disposed || _queue.isEmpty) return;
      _isDelayedOrOffline = true;
      _emitStatus();
    });
  }

  void _clearDelayedBadgeState() {
    _badgeDelayTimer?.cancel();
    _isDelayedOrOffline = false;
  }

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
    if (_awaitingInitialCloudSync) {
      _initialSyncTimer = Timer(initialSyncTimeout, _finishInitialCloudSync);
    }

    // 1. Flush any operations queued during a previous offline session.
    unawaited(syncPending());

    // 2. Listen to cloud streams (treat stream errors as offline fallback).
    _habitsSub = remote
        .watchHabits(includeArchived: true)
        .listen(
          (habits) {
            _latestRemoteHabits = habits;
            unawaited(_hydrateFromRemoteIfClean());
          },
          onError: (_) {
            _finishInitialCloudSync();
          },
        );

    _completionsSub = remote.watchAllCompletions().listen(
      (completions) {
        _latestRemoteCompletions = completions;
        unawaited(_hydrateFromRemoteIfClean());
      },
      onError: (_) {
        _finishInitialCloudSync();
      },
    );

    // 3. Periodic retry while offline operations remain queued.
    _retryTimer = Timer.periodic(const Duration(seconds: 20), (_) {
      if (_queue.isNotEmpty) {
        unawaited(syncPending());
      }
    });
  }

  bool get _isInPostSyncCooldown {
    final completedAt = _lastLocalSyncCompletedAt;
    if (completedAt == null || postSyncHydrationCooldown <= Duration.zero) {
      return false;
    }
    return DateTime.now().difference(completedAt) < postSyncHydrationCooldown;
  }

  Future<void> _hydrateFromRemoteIfClean() async {
    if (_disposed ||
        _queue.isNotEmpty ||
        _activeSync != null ||
        _isInPostSyncCooldown) {
      return;
    }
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
    _finishInitialCloudSync();
  }

  /// Keeps the cached remote mirror aligned with every confirmed local write so
  /// a later partial Realtime event (e.g. a habit rename when DELETE events
  /// aren't broadcast) can never resurrect an unchecked completion or deleted
  /// habit.
  void _applyConfirmedOpToRemoteMirror(Map<String, Object?> op) {
    final type = op['op'] as String?;
    switch (type) {
      case 'save_habit':
        final existing = _latestRemoteHabits;
        if (existing != null) {
          final habit = HabitMapper.habitFromMap(
            op['habit']! as Map<String, Object?>,
          );
          final next = existing.where((h) => h.id != habit.id).toList()
            ..add(habit);
          _latestRemoteHabits = next;
        }
      case 'delete_habit':
        final id = op['id']! as String;
        if (_latestRemoteHabits != null) {
          _latestRemoteHabits = _latestRemoteHabits!
              .where((h) => h.id != id)
              .toList();
        }
        if (_latestRemoteCompletions != null) {
          final next = Map<String, Set<CalendarDate>>.of(
            _latestRemoteCompletions!,
          )..remove(id);
          _latestRemoteCompletions = next;
        }
      case 'set_archived':
        final id = op['id']! as String;
        final archived = op['archived']! as bool;
        if (_latestRemoteHabits != null) {
          _latestRemoteHabits = _latestRemoteHabits!
              .map((h) => h.id == id ? h.copyWith(isArchived: archived) : h)
              .toList();
        }
      case 'reorder_habits':
        final ids = (op['ids']! as List<Object?>).cast<String>();
        if (_latestRemoteHabits != null) {
          final indexById = <String, int>{
            for (var i = 0; i < ids.length; i++) ids[i]: i,
          };
          _latestRemoteHabits = _latestRemoteHabits!
              .map(
                (h) => indexById.containsKey(h.id)
                    ? h.copyWith(sortOrder: indexById[h.id])
                    : h,
              )
              .toList();
        }
      case 'set_completion':
        final mirror = _latestRemoteCompletions;
        if (mirror != null) {
          final habitId = op['habit_id']! as String;
          final date = CalendarDate.parse(op['date']! as String);
          final completed = op['completed']! as bool;
          final nextMap = <String, Set<CalendarDate>>{
            for (final e in mirror.entries)
              e.key: Set<CalendarDate>.of(e.value),
          };
          final dates = nextMap.putIfAbsent(habitId, () => <CalendarDate>{});
          if (completed) {
            dates.add(date);
          } else {
            dates.remove(date);
          }
          _latestRemoteCompletions = nextMap;
        }
      case 'merge_data':
        final habits = (op['habits']! as List<Object?>)
            .cast<Map<String, Object?>>()
            .map(HabitMapper.habitFromMap)
            .toList();
        final completions = (op['completions']! as List<Object?>)
            .cast<Map<String, Object?>>()
            .map(HabitMapper.completionFromMap)
            .toList();
        if (_latestRemoteHabits != null) {
          final byId = <String, Habit>{
            for (final h in _latestRemoteHabits!) h.id: h,
            for (final h in habits) h.id: h,
          };
          _latestRemoteHabits = byId.values.toList();
        }
        if (_latestRemoteCompletions != null) {
          final nextMap = <String, Set<CalendarDate>>{
            for (final e in _latestRemoteCompletions!.entries)
              e.key: Set<CalendarDate>.of(e.value),
          };
          for (final c in completions) {
            nextMap.putIfAbsent(c.habitId, () => <CalendarDate>{}).add(c.date);
          }
          _latestRemoteCompletions = nextMap;
        }
      case 'replace_all':
        final habits = (op['habits']! as List<Object?>)
            .cast<Map<String, Object?>>()
            .map(HabitMapper.habitFromMap)
            .toList();
        final completions = (op['completions']! as List<Object?>)
            .cast<Map<String, Object?>>()
            .map(HabitMapper.completionFromMap)
            .toList();
        _latestRemoteHabits = habits;
        final nextMap = <String, Set<CalendarDate>>{};
        for (final c in completions) {
          nextMap.putIfAbsent(c.habitId, () => <CalendarDate>{}).add(c.date);
        }
        _latestRemoteCompletions = nextMap;
    }
  }

  /// Attempts to replay all queued operations to [remote] in FIFO order.
  ///
  /// - Transient/network errors stop the current pass and preserve the queue
  ///   for retry.
  /// - Permanent errors (such as a foreign-key violation for a habit deleted on
  ///   another device) discard only the failing item so later operations sync.
  /// - Concurrent calls coalesce cleanly and trigger a follow-up pass so a
  ///   manual retry never drops while an earlier offline pass is winding down.
  Future<void> syncPending() {
    if (_disposed || _queue.isEmpty) return Future<void>.value();
    if (_activeSync != null) {
      _syncAgainRequested = true;
      return _activeSync!;
    }

    final future = _runSyncLoop();
    _activeSync = future;
    return future;
  }

  Future<void> _runSyncLoop() async {
    try {
      do {
        _syncAgainRequested = false;
        while (_queue.isNotEmpty && !_disposed) {
          final op = _queue.first;
          try {
            await _executeRemoteOp(op);
            _applyConfirmedOpToRemoteMirror(op);
            _queue.removeAt(0);
            _lastLocalSyncCompletedAt = DateTime.now();
            if (_queue.isEmpty) {
              _clearDelayedBadgeState();
            }
            await _persistQueue();
            _emitStatus();
          } on Object catch (error) {
            if (_isPermanentError(error)) {
              _queue.removeAt(0);
              if (_queue.isEmpty) {
                _clearDelayedBadgeState();
              }
              await _persistQueue();
              _emitStatus();
              continue;
            }
            // Offline or transient network failure — show badge and retry later.
            _isDelayedOrOffline = true;
            _emitStatus();
            break;
          }
        }
      } while (_syncAgainRequested && _queue.isNotEmpty && !_disposed);
    } finally {
      _activeSync = null;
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
      case 'merge_data':
        final habits = (op['habits']! as List<Object?>)
            .cast<Map<String, Object?>>()
            .map(HabitMapper.habitFromMap)
            .toList();
        final completions = (op['completions']! as List<Object?>)
            .cast<Map<String, Object?>>()
            .map(HabitMapper.completionFromMap)
            .toList();
        await remote.mergeData(habits: habits, completions: completions);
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

  // ---- Writes: guard queue synchronously, apply locally (0ms), then flush ----

  void _queueOperationSynchronously(Map<String, Object?> op) {
    _queue.add(op);
    _finishInitialCloudSync();
    _scheduleBadgeIfStillPending();
    _emitStatus();
  }

  @override
  Future<void> saveHabit(Habit habit) async {
    _queueOperationSynchronously(<String, Object?>{
      'op': 'save_habit',
      'habit': HabitMapper.habitToMap(habit),
    });
    await local.saveHabit(habit);
    await _persistQueue();
    unawaited(syncPending());
  }

  @override
  Future<void> deleteHabit(String id) async {
    _queueOperationSynchronously(<String, Object?>{
      'op': 'delete_habit',
      'id': id,
    });
    await local.deleteHabit(id);
    await _persistQueue();
    unawaited(syncPending());
  }

  @override
  Future<void> setArchived(String id, {required bool archived}) async {
    _queueOperationSynchronously(<String, Object?>{
      'op': 'set_archived',
      'id': id,
      'archived': archived,
    });
    await local.setArchived(id, archived: archived);
    await _persistQueue();
    unawaited(syncPending());
  }

  @override
  Future<void> reorderHabits(List<String> orderedIds) async {
    _queueOperationSynchronously(<String, Object?>{
      'op': 'reorder_habits',
      'ids': orderedIds,
    });
    await local.reorderHabits(orderedIds);
    await _persistQueue();
    unawaited(syncPending());
  }

  @override
  Future<bool> toggleCompletion(String habitId, CalendarDate date) async {
    final nextCompleted = await local.toggleCompletion(habitId, date);
    _queueOperationSynchronously(<String, Object?>{
      'op': 'set_completion',
      'habit_id': habitId,
      'date': date.toIsoString(),
      'completed': nextCompleted,
    });
    await _persistQueue();
    unawaited(syncPending());
    return nextCompleted;
  }

  @override
  Future<void> setCompletion(
    String habitId,
    CalendarDate date, {
    required bool completed,
  }) async {
    _queueOperationSynchronously(<String, Object?>{
      'op': 'set_completion',
      'habit_id': habitId,
      'date': date.toIsoString(),
      'completed': completed,
    });
    await local.setCompletion(habitId, date, completed: completed);
    await _persistQueue();
    unawaited(syncPending());
  }

  @override
  Future<void> mergeData({
    required List<Habit> habits,
    required List<HabitCompletion> completions,
  }) async {
    _queueOperationSynchronously(<String, Object?>{
      'op': 'merge_data',
      'habits': habits.map(HabitMapper.habitToMap).toList(),
      'completions': completions.map(HabitMapper.completionToMap).toList(),
    });
    await local.mergeData(habits: habits, completions: completions);
    await _persistQueue();
    unawaited(syncPending());
  }

  @override
  Future<void> replaceAllData({
    required List<Habit> habits,
    required List<HabitCompletion> completions,
  }) async {
    // Replacing all data supersedes any earlier queued mutations.
    _queue
      ..clear()
      ..add(<String, Object?>{
        'op': 'replace_all',
        'habits': habits.map(HabitMapper.habitToMap).toList(),
        'completions': completions.map(HabitMapper.completionToMap).toList(),
      });
    _finishInitialCloudSync();
    _scheduleBadgeIfStillPending();
    _emitStatus();
    await local.replaceAllData(habits: habits, completions: completions);
    await _persistQueue();
    unawaited(syncPending());
  }

  Future<void> dispose() async {
    _disposed = true;
    _retryTimer?.cancel();
    _initialSyncTimer?.cancel();
    _badgeDelayTimer?.cancel();
    await _habitsSub?.cancel();
    await _completionsSub?.cancel();
    await _statusController.close();
    await local.dispose();
  }
}
