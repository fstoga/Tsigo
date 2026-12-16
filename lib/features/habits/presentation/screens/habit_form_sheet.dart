import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tsigo/app/providers/settings_provider.dart';
import 'package:tsigo/app/theme.dart';
import 'package:tsigo/features/habits/domain/entities/habit.dart';
import 'package:tsigo/features/habits/domain/entities/habit_frequency.dart';
import 'package:tsigo/features/habits/presentation/constants/habit_visuals.dart';
import 'package:tsigo/features/habits/presentation/providers/habit_providers.dart';

enum _FrequencyKind { daily, specificDays, weeklyGoal }

/// Responsive modal dialog for creating a new [Habit] or editing an existing one.
class HabitFormDialog extends ConsumerStatefulWidget {
  const HabitFormDialog({super.key, this.existingHabit});

  final Habit? existingHabit;

  static Future<void> show(BuildContext context, {Habit? existingHabit}) {
    return showDialog<void>(
      context: context,
      builder: (context) => HabitFormDialog(existingHabit: existingHabit),
    );
  }

  @override
  ConsumerState<HabitFormDialog> createState() => _HabitFormDialogState();
}

class _HabitFormDialogState extends ConsumerState<HabitFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;

  late _FrequencyKind _frequencyKind;
  late Set<int> _selectedWeekdays;
  late int _timesPerWeek;
  late int _selectedColor;
  late String _selectedIcon;
  bool _saving = false;
  bool _showDaysError = false;

  @override
  void initState() {
    super.initState();
    final habit = widget.existingHabit;
    _nameController = TextEditingController(text: habit?.name ?? '');
    _descriptionController = TextEditingController(
      text: habit?.description ?? '',
    );
    _selectedColor = habit?.colorValue ?? HabitVisuals.palette.first;
    _selectedIcon = habit?.iconKey ?? 'bolt';

    switch (habit?.frequency) {
      case SpecificDaysFrequency(:final weekdays):
        _frequencyKind = _FrequencyKind.specificDays;
        _selectedWeekdays = Set<int>.of(weekdays);
        _timesPerWeek = 3;
      case WeeklyGoalFrequency(:final timesPerWeek):
        _frequencyKind = _FrequencyKind.weeklyGoal;
        _selectedWeekdays = <int>{
          DateTime.monday,
          DateTime.wednesday,
          DateTime.friday,
        };
        _timesPerWeek = timesPerWeek;
      case DailyFrequency() || null:
        _frequencyKind = _FrequencyKind.daily;
        _selectedWeekdays = <int>{
          DateTime.monday,
          DateTime.wednesday,
          DateTime.friday,
        };
        _timesPerWeek = 3;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final formValid = _formKey.currentState?.validate() ?? false;
    final daysValid =
        _frequencyKind != _FrequencyKind.specificDays ||
        _selectedWeekdays.isNotEmpty;

    setState(() => _showDaysError = !daysValid);
    if (!formValid || !daysValid) return;

    setState(() => _saving = true);

    final HabitFrequency frequency = switch (_frequencyKind) {
      _FrequencyKind.daily => const DailyFrequency(),
      _FrequencyKind.specificDays => SpecificDaysFrequency(_selectedWeekdays),
      _FrequencyKind.weeklyGoal => WeeklyGoalFrequency(_timesPerWeek),
    };

    final actions = ref.read(habitActionsProvider);
    final existing = widget.existingHabit;

    if (existing == null) {
      await actions.createHabit(
        name: _nameController.text,
        description: _descriptionController.text,
        iconKey: _selectedIcon,
        colorValue: _selectedColor,
        frequency: frequency,
      );
    } else {
      await actions.updateHabit(
        existing.copyWith(
          name: _nameController.text.trim(),
          description: _descriptionController.text.trim(),
          iconKey: _selectedIcon,
          colorValue: _selectedColor,
          frequency: frequency,
        ),
      );
    }

    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final tokens = context.tsigoColors;
    final accent = Color(_selectedColor);
    final isEditing = widget.existingHabit != null;

    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        HabitVisuals.iconFor(_selectedIcon),
                        color: accent,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        isEditing
                            ? strings.editHabitTitle
                            : strings.createHabitTitle,
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                TextFormField(
                  key: const Key('habit-name-field'),
                  controller: _nameController,
                  autofocus: !isEditing,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: strings.habitNameLabel,
                    hintText: strings.habitNameHint,
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return strings.habitNameRequired;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _descriptionController,
                  maxLines: 2,
                  minLines: 1,
                  decoration: InputDecoration(
                    labelText: strings.descriptionLabel,
                    hintText: strings.descriptionHint,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  strings.frequencyLabel,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: tokens.mutedText,
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<_FrequencyKind>(
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment<_FrequencyKind>(
                        value: _FrequencyKind.daily,
                        label: Text(strings.daily),
                      ),
                      ButtonSegment<_FrequencyKind>(
                        value: _FrequencyKind.specificDays,
                        label: Text(strings.specificDays),
                      ),
                      ButtonSegment<_FrequencyKind>(
                        value: _FrequencyKind.weeklyGoal,
                        label: Text(strings.weeklyGoal),
                      ),
                    ],
                    selected: <_FrequencyKind>{_frequencyKind},
                    onSelectionChanged: (selection) {
                      setState(() {
                        _frequencyKind = selection.first;
                        _showDaysError = false;
                      });
                    },
                  ),
                ),
                if (_frequencyKind == _FrequencyKind.specificDays) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (var day = 1; day <= 7; day++)
                        FilterChip(
                          label: Text(strings.shortWeekday(day)),
                          selected: _selectedWeekdays.contains(day),
                          selectedColor: accent.withValues(alpha: 0.22),
                          checkmarkColor: accent,
                          onSelected: (selected) {
                            setState(() {
                              if (selected) {
                                _selectedWeekdays.add(day);
                              } else {
                                _selectedWeekdays.remove(day);
                              }
                              _showDaysError = false;
                            });
                          },
                        ),
                    ],
                  ),
                  if (_showDaysError)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        strings.selectDaysError,
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                ],
                if (_frequencyKind == _FrequencyKind.weeklyGoal) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.emptyTile.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: tokens.cardBorder),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            strings.timesPerWeekLabel(_timesPerWeek),
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        IconButton(
                          onPressed: _timesPerWeek > 1
                              ? () => setState(() => _timesPerWeek--)
                              : null,
                          icon: const Icon(Icons.remove_circle_outline_rounded),
                        ),
                        IconButton(
                          onPressed: _timesPerWeek < 7
                              ? () => setState(() => _timesPerWeek++)
                              : null,
                          icon: const Icon(Icons.add_circle_outline_rounded),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                Text(
                  strings.colorLabel,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: tokens.mutedText,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final colorVal in HabitVisuals.palette)
                      GestureDetector(
                        onTap: () => setState(() => _selectedColor = colorVal),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: Color(colorVal),
                            shape: BoxShape.circle,
                            border: _selectedColor == colorVal
                                ? Border.all(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurface,
                                    width: 2.5,
                                  )
                                : null,
                          ),
                          child: _selectedColor == colorVal
                              ? const Icon(
                                  Icons.check_rounded,
                                  size: 18,
                                  color: Color(0xFF0B0E14),
                                )
                              : null,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                  strings.iconLabel,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: tokens.mutedText,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final iconKey in HabitVisuals.iconKeys)
                      InkWell(
                        onTap: () => setState(() => _selectedIcon = iconKey),
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: _selectedIcon == iconKey
                                ? accent.withValues(alpha: 0.2)
                                : tokens.emptyTile.withValues(alpha: 0.4),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: _selectedIcon == iconKey
                                  ? accent
                                  : tokens.cardBorder,
                            ),
                          ),
                          child: Icon(
                            HabitVisuals.iconFor(iconKey),
                            size: 20,
                            color: _selectedIcon == iconKey
                                ? accent
                                : tokens.mutedText,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: _saving
                          ? null
                          : () => Navigator.of(context).pop(),
                      child: Text(strings.cancel),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      key: const Key('save-habit-button'),
                      onPressed: _saving ? null : () => unawaited(_submit()),
                      style: FilledButton.styleFrom(
                        backgroundColor: accent,
                        foregroundColor: const Color(0xFF0B0E14),
                      ),
                      child: Text(strings.save),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
