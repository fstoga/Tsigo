import 'package:tsigo/core/date/calendar_date.dart';
import 'package:tsigo/features/habits/domain/entities/habit_frequency.dart';

/// Core domain entity representing a user-defined binary habit.
///
/// Notice that visual attributes (`iconKey` and `colorValue`) are stored as
/// framework-agnostic primitives so the domain layer stays 100% pure Dart.
final class Habit {
  /// Creates an immutable [Habit] entity.
  ///
  /// Throws an [ArgumentError] if [id] or [name] is blank.
  Habit({
    required this.id,
    required this.name,
    required this.iconKey,
    required this.colorValue,
    required this.frequency,
    required this.createdAt,
    this.description = '',
    this.isArchived = false,
    this.sortOrder = 0,
  }) {
    if (id.trim().isEmpty) {
      throw ArgumentError.value(id, 'id', 'Habit id cannot be blank.');
    }
    if (name.trim().isEmpty) {
      throw ArgumentError.value(name, 'name', 'Habit name cannot be blank.');
    }
  }

  final String id;
  final String name;
  final String description;

  /// Semantic identifier mapped to a Flutter icon in the presentation layer
  /// (e.g., `'fitness'`, `'book'`, `'water'`).
  final String iconKey;

  /// 32-bit ARGB color integer (e.g., `0xFF4ADE80`).
  final int colorValue;

  final HabitFrequency frequency;
  final CalendarDate createdAt;
  final bool isArchived;
  final int sortOrder;

  /// Returns a copy of this habit with the given fields replaced.
  Habit copyWith({
    String? id,
    String? name,
    String? description,
    String? iconKey,
    int? colorValue,
    HabitFrequency? frequency,
    CalendarDate? createdAt,
    bool? isArchived,
    int? sortOrder,
  }) {
    return Habit(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      iconKey: iconKey ?? this.iconKey,
      colorValue: colorValue ?? this.colorValue,
      frequency: frequency ?? this.frequency,
      createdAt: createdAt ?? this.createdAt,
      isArchived: isArchived ?? this.isArchived,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is Habit &&
            other.id == id &&
            other.name == name &&
            other.description == description &&
            other.iconKey == iconKey &&
            other.colorValue == colorValue &&
            other.frequency == frequency &&
            other.createdAt == createdAt &&
            other.isArchived == isArchived &&
            other.sortOrder == sortOrder);
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    description,
    iconKey,
    colorValue,
    frequency,
    createdAt,
    isArchived,
    sortOrder,
  );

  @override
  String toString() =>
      'Habit(id: $id, name: $name, frequency: $frequency, archived: $isArchived)';
}
