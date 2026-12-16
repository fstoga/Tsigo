import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tsigo/app/providers/settings_provider.dart';
import 'package:tsigo/app/theme.dart';
import 'package:tsigo/core/widgets/ios_segmented_control.dart';
import 'package:tsigo/features/habits/domain/entities/habit.dart';
import 'package:tsigo/features/habits/domain/entities/habit_frequency.dart';
import 'package:tsigo/features/habits/presentation/constants/habit_visuals.dart';
import 'package:tsigo/features/habits/presentation/providers/habit_providers.dart';

enum _FrequencyKind { daily, specificDays, weeklyGoal }

/// Symmetric, iOS-inspired modal dialog for creating or editing a [Habit].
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

  static Color _contrastOn(Color color) {
    return color.computeLuminance() > 0.45
        ? const Color(0xFF0A0A0C)
        : Colors.white;
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final tokens = context.tsigoColors;
    final accent = Color(_selectedColor);
    final onAccent = _contrastOn(accent);
    final isEditing = widget.existingHabit != null;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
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
                          color: accent.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          HabitVisuals.iconFor(_selectedIcon),
                          color: accent,
                          size: 21,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          isEditing
                              ? strings.editHabitTitle
                              : strings.createHabitTitle,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                          ),
                        ),
                      ),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: tokens.cardElevated,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: tokens.mutedText,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  TextFormField(
                    key: const Key('habit-name-field'),
                    controller: _nameController,
                    autofocus: !isEditing,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: strings.habitNameLabel,
                      hintText: strings.habitNameHint,
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: accent, width: 1.6),
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return strings.habitNameRequired;
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _descriptionController,
                    maxLines: 2,
                    minLines: 1,
                    decoration: InputDecoration(
                      labelText: strings.descriptionLabel,
                      hintText: strings.descriptionHint,
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: accent, width: 1.6),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  _FieldLabel(text: strings.frequencyLabel),
                  const SizedBox(height: 8),
                  IosSegmentedControl<_FrequencyKind>(
                    segments: [
                      IosSegment<_FrequencyKind>(
                        value: _FrequencyKind.daily,
                        label: strings.daily,
                      ),
                      IosSegment<_FrequencyKind>(
                        value: _FrequencyKind.specificDays,
                        label: strings.specificDays,
                      ),
                      IosSegment<_FrequencyKind>(
                        value: _FrequencyKind.weeklyGoal,
                        label: strings.weeklyGoal,
                      ),
                    ],
                    selected: _frequencyKind,
                    onChanged: (next) {
                      setState(() {
                        _frequencyKind = next;
                        _showDaysError = false;
                      });
                    },
                  ),
                  if (_frequencyKind == _FrequencyKind.specificDays) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        for (var day = 1; day <= 7; day++) ...[
                          if (day > 1) const SizedBox(width: 6),
                          Expanded(
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () {
                                setState(() {
                                  if (_selectedWeekdays.contains(day)) {
                                    _selectedWeekdays.remove(day);
                                  } else {
                                    _selectedWeekdays.add(day);
                                  }
                                  _showDaysError = false;
                                });
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 140),
                                height: 38,
                                decoration: BoxDecoration(
                                  color: _selectedWeekdays.contains(day)
                                      ? accent
                                      : tokens.cardElevated,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: _selectedWeekdays.contains(day)
                                        ? accent
                                        : tokens.cardBorder,
                                  ),
                                ),
                                child: Center(
                                  child: Text(
                                    strings.singleLetterWeekday(day),
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: _selectedWeekdays.contains(day)
                                          ? onAccent
                                          : tokens.mutedText,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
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
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.cardElevated,
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(color: tokens.cardBorder),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              strings.timesPerWeekLabel(_timesPerWeek),
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: _timesPerWeek > 1
                                ? () => setState(() => _timesPerWeek--)
                                : null,
                            icon: const Icon(
                              Icons.remove_circle_outline_rounded,
                            ),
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
                  const SizedBox(height: 18),
                  _FieldLabel(text: strings.colorLabel),
                  const SizedBox(height: 10),
                  // Symmetric 2 x 5 color grid.
                  GridView.count(
                    crossAxisCount: 5,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 1.75,
                    children: [
                      for (final colorVal in HabitVisuals.palette)
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () =>
                              setState(() => _selectedColor = colorVal),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 140),
                            decoration: BoxDecoration(
                              color: Color(colorVal),
                              borderRadius: BorderRadius.circular(11),
                              border: _selectedColor == colorVal
                                  ? Border.all(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface,
                                      width: 2.2,
                                    )
                                  : null,
                            ),
                            child: _selectedColor == colorVal
                                ? Icon(
                                    Icons.check_rounded,
                                    size: 18,
                                    color: _contrastOn(Color(colorVal)),
                                  )
                                : null,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _FieldLabel(text: strings.iconLabel),
                  const SizedBox(height: 10),
                  // Symmetric 2 x 8 (or 4 x 4 on compact screens) icon grid.
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final cols = constraints.maxWidth >= 340 ? 8 : 4;
                      return GridView.count(
                        crossAxisCount: cols,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 8,
                        crossAxisSpacing: 8,
                        children: [
                          for (final iconKey in HabitVisuals.iconKeys)
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () =>
                                  setState(() => _selectedIcon = iconKey),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 140),
                                decoration: BoxDecoration(
                                  color: _selectedIcon == iconKey
                                      ? accent.withValues(alpha: 0.2)
                                      : tokens.cardElevated,
                                  borderRadius: BorderRadius.circular(11),
                                  border: Border.all(
                                    color: _selectedIcon == iconKey
                                        ? accent
                                        : tokens.cardBorder,
                                    width: _selectedIcon == iconKey ? 1.5 : 1,
                                  ),
                                ),
                                child: Icon(
                                  HabitVisuals.iconFor(iconKey),
                                  size: 19,
                                  color: _selectedIcon == iconKey
                                      ? accent
                                      : tokens.mutedText,
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _saving
                              ? null
                              : () => Navigator.of(context).pop(),
                          child: Text(strings.cancel),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton(
                          key: const Key('save-habit-button'),
                          onPressed: _saving
                              ? null
                              : () => unawaited(_submit()),
                          style: FilledButton.styleFrom(
                            backgroundColor: accent,
                            foregroundColor: onAccent,
                          ),
                          child: Text(strings.save),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.7,
        color: context.tsigoColors.mutedText,
      ),
    );
  }
}
