import 'package:material_ui/material_ui.dart';
import 'package:tsigo/app/theme.dart';
import 'package:tsigo/core/l10n/app_strings.dart';
import 'package:tsigo/features/habits/domain/entities/habit.dart';
import 'package:tsigo/features/habits/presentation/constants/habit_visuals.dart';

/// Clean drag-and-drop dialog for manually ordering habits across both touch
/// (iPhone PWA) and pointer (desktop) devices.
class ReorderHabitsDialog extends StatefulWidget {
  const ReorderHabitsDialog({
    super.key,
    required this.habits,
    required this.strings,
  });

  final List<Habit> habits;
  final AppStrings strings;

  /// Opens the dialog and returns the updated list of habit IDs, or `null` if
  /// the user cancelled.
  static Future<List<String>?> show(
    BuildContext context, {
    required List<Habit> habits,
    required AppStrings strings,
  }) {
    return showDialog<List<String>>(
      context: context,
      builder: (_) => ReorderHabitsDialog(habits: habits, strings: strings),
    );
  }

  @override
  State<ReorderHabitsDialog> createState() => _ReorderHabitsDialogState();
}

class _ReorderHabitsDialogState extends State<ReorderHabitsDialog> {
  late final List<Habit> _ordered = List<Habit>.of(widget.habits);

  void _onReorderItem(int oldIndex, int newIndex) {
    setState(() {
      final moved = _ordered.removeAt(oldIndex);
      _ordered.insert(newIndex, moved);
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tsigoColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AlertDialog(
      title: Text(widget.strings.reorderHabitsTitle),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.strings.reorderHabitsHint,
              style: TextStyle(fontSize: 13, color: tokens.mutedText),
            ),
            const SizedBox(height: 12),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 340),
              child: ReorderableListView.builder(
                shrinkWrap: true,
                buildDefaultDragHandles: false,
                itemCount: _ordered.length,
                onReorderItem: _onReorderItem,
                itemBuilder: (context, index) {
                  final habit = _ordered[index];
                  final habitColor = Color(habit.colorValue);

                  return Container(
                    key: ValueKey<String>(habit.id),
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.subtlePill,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: tokens.cardBorder),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: habitColor.withValues(
                              alpha: isDark ? 0.18 : 0.14,
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            HabitVisuals.iconFor(habit.iconKey),
                            color: habitColor,
                            size: 16,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            habit.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        ReorderableDragStartListener(
                          index: index,
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: Icon(
                              Icons.drag_handle_rounded,
                              size: 20,
                              color: tokens.mutedText,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(widget.strings.cancel),
        ),
        FilledButton(
          key: const Key('save-reorder-button'),
          onPressed: () =>
              Navigator.of(context)
                  .pop(_ordered.map((h) => h.id).toList(growable: false)),
          child: Text(widget.strings.done),
        ),
      ],
    );
  }
}
