import 'dart:convert';

import 'package:tsigo/features/habits/data/mappers/habit_mapper.dart';
import 'package:tsigo/features/habits/domain/entities/habit.dart';
import 'package:tsigo/features/habits/domain/entities/habit_completion.dart';

/// Parsed representation of a portable Tsigo JSON backup.
final class HabitBackupPayload {
  const HabitBackupPayload({
    required this.schemaVersion,
    required this.exportedAt,
    required this.habits,
    required this.completions,
  });

  final int schemaVersion;
  final DateTime exportedAt;
  final List<Habit> habits;
  final List<HabitCompletion> completions;
}

/// Encodes and decodes versioned JSON backups for full data portability.
abstract final class HabitBackupSerializer {
  static const int currentSchemaVersion = 1;

  /// Serializes [habits] and [completions] into a human-readable JSON string.
  static String encode({
    required List<Habit> habits,
    required List<HabitCompletion> completions,
    DateTime? exportedAt,
  }) {
    final payload = <String, Object?>{
      'schemaVersion': currentSchemaVersion,
      'app': 'Tsigo',
      'exportedAt': (exportedAt ?? DateTime.now()).toUtc().toIso8601String(),
      'habits': habits.map(HabitMapper.habitToMap).toList(),
      'completions': completions.map(HabitMapper.completionToMap).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Parses and validates a Tsigo JSON backup string.
  ///
  /// Throws a [FormatException] if the JSON is malformed, uses an unsupported
  /// schema version, or contains completions referencing unknown habits.
  static HabitBackupPayload decode(String rawJson) {
    final Object? decoded;
    try {
      decoded = jsonDecode(rawJson);
    } on FormatException catch (error) {
      throw FormatException('Invalid JSON backup: ${error.message}');
    }

    if (decoded is! Map<String, Object?>) {
      throw const FormatException('Backup root must be a JSON object.');
    }

    final version = decoded['schemaVersion'];
    if (version is! int || version != currentSchemaVersion) {
      throw FormatException('Unsupported backup schemaVersion: $version');
    }

    final exportedAtRaw = decoded['exportedAt'];
    if (exportedAtRaw is! String) {
      throw const FormatException('Missing exportedAt timestamp.');
    }
    final exportedAt = DateTime.parse(exportedAtRaw).toUtc();

    final rawHabits = decoded['habits'];
    final rawCompletions = decoded['completions'];
    if (rawHabits is! List<Object?> || rawCompletions is! List<Object?>) {
      throw const FormatException(
        'Backup must contain "habits" and "completions" lists.',
      );
    }

    final habits = rawHabits.map((entry) {
      if (entry is! Map<String, Object?>) {
        throw const FormatException('Each habit entry must be a JSON object.');
      }
      return HabitMapper.habitFromMap(entry);
    }).toList();

    final habitIds = habits.map((h) => h.id).toSet();

    final completions = rawCompletions.map((entry) {
      if (entry is! Map<String, Object?>) {
        throw const FormatException(
          'Each completion entry must be a JSON object.',
        );
      }
      final completion = HabitMapper.completionFromMap(entry);
      if (!habitIds.contains(completion.habitId)) {
        throw FormatException(
          'Completion references unknown habitId "${completion.habitId}".',
        );
      }
      return completion;
    }).toList();

    return HabitBackupPayload(
      schemaVersion: version,
      exportedAt: exportedAt,
      habits: habits,
      completions: completions,
    );
  }
}
