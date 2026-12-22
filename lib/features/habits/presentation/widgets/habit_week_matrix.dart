import 'package:material_ui/material_ui.dart';
import 'package:tsigo/app/theme.dart';
import 'package:tsigo/core/date/calendar_date.dart';
import 'package:tsigo/core/l10n/app_strings.dart';
import 'package:tsigo/features/habits/presentation/constants/habit_visuals.dart';
import 'package:tsigo/features/habits/presentation/providers/habit_providers.dart';

/// Ultra-fast 5-day routine matrix inspired by iOS habit checklists:
/// displays every habit alongside five tactile rounded squares so the user
/// can review and toggle recent days in seconds.
class HabitWeekMatrix extends StatelessWidget {
  const HabitWeekMatrix({
    super.key,
    required this.items,
    required this.today,
    required this.strings,
    required this.onToggleDate,
    required this.onOpenDetail,
    this.onReorder,
    this.scrollController,
  });

  final List<HabitWithStats> items;
  final CalendarDate today;
  final AppStrings strings;
  final void Function(String habitId, CalendarDate date) onToggleDate;
  final ValueChanged<String> onOpenDetail;
  final VoidCallback? onReorder;
  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tsigoColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final days = List<CalendarDate>.generate(
      5,
      (i) => today.subtractDays(4 - i),
      growable: false,
    );

    final isNarrow = MediaQuery.sizeOf(context).width < 420;
    final tileSize = isNarrow ? 28.0 : 32.0;
    final tileGap = isNarrow ? 4.5 : 6.0;

    return ListView(
      controller: scrollController,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 108),
      children: [
        Padding(
          // Match the card's 1px border + 14px row horizontal padding so each
          // weekday header aligns pixel-perfectly above its column of tiles.
          padding: const EdgeInsets.only(bottom: 10, left: 15, right: 15),
          child: Row(
            children: [
              Expanded(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        strings.habitsCountLabel(items.length),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                          color: tokens.mutedText,
                        ),
                      ),
                    ),
                    if (onReorder != null && items.length > 1) ...[
                      const SizedBox(width: 6),
                      Tooltip(
                        message: strings.reorderHabitsTitle,
                        child: InkWell(
                          key: const Key('reorder-habits-button'),
                          onTap: onReorder,
                          borderRadius: BorderRadius.circular(8),
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Icon(
                              Icons.swap_vert_rounded,
                              size: 16,
                              color: tokens.mutedText,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < days.length; i++) ...[
                    if (i > 0) SizedBox(width: tileGap),
                    SizedBox(
                      width: tileSize,
                      child: Column(
                        children: [
                          Text(
                            strings.shortWeekday(days[i].weekday),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: days[i] == today
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: days[i] == today
                                  ? Theme.of(context).colorScheme.onSurface
                                  : tokens.mutedText,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            '${days[i].day}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: days[i] == today
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                              color: days[i] == today
                                  ? Theme.of(context).colorScheme.onSurface
                                  : tokens.mutedText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            color: tokens.card,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: tokens.cardBorder),
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(22),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (var idx = 0; idx < items.length; idx++) ...[
                  if (idx > 0)
                    Divider(
                      height: 1,
                      indent: 16,
                      endIndent: 16,
                      color: tokens.cardBorder.withValues(alpha: 0.7),
                    ),
                  _MatrixRow(
                    item: items[idx],
                    days: days,
                    today: today,
                    isDark: isDark,
                    tileSize: tileSize,
                    tileGap: tileGap,
                    onToggle: (date) => onToggleDate(items[idx].habit.id, date),
                    onOpenDetail: () => onOpenDetail(items[idx].habit.id),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _MatrixRow extends StatelessWidget {
  const _MatrixRow({
    required this.item,
    required this.days,
    required this.today,
    required this.isDark,
    required this.tileSize,
    required this.tileGap,
    required this.onToggle,
    required this.onOpenDetail,
  });

  final HabitWithStats item;
  final List<CalendarDate> days;
  final CalendarDate today;
  final bool isDark;
  final double tileSize;
  final double tileGap;
  final ValueChanged<CalendarDate> onToggle;
  final VoidCallback onOpenDetail;

  @override
  Widget build(BuildContext context) {
    final habit = item.habit;
    final habitColor = Color(habit.colorValue);

    return InkWell(
      onTap: onOpenDetail,
      hoverColor: isDark
          ? Colors.white.withValues(alpha: 0.035)
          : Colors.black.withValues(alpha: 0.03),
      splashColor: habitColor.withValues(alpha: 0.08),
      highlightColor: Colors.transparent,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: habitColor.withValues(alpha: isDark ? 0.18 : 0.14),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(
                HabitVisuals.iconFor(habit.iconKey),
                color: habitColor,
                size: 17,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                habit.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.2,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < days.length; i++) ...[
                  if (i > 0) SizedBox(width: tileGap),
                  _MatrixCell(
                    key: days[i] == today
                        ? Key('toggle-today-${habit.id}')
                        : null,
                    isCompleted: item.completedDates.contains(days[i]),
                    isToday: days[i] == today,
                    habitColor: habitColor,
                    isDark: isDark,
                    size: tileSize,
                    onTap: () => onToggle(days[i]),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MatrixCell extends StatelessWidget {
  const _MatrixCell({
    super.key,
    required this.isCompleted,
    required this.isToday,
    required this.habitColor,
    required this.isDark,
    required this.size,
    required this.onTap,
  });

  final bool isCompleted;
  final bool isToday;
  final Color habitColor;
  final bool isDark;
  final double size;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          curve: Curves.easeOut,
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: isCompleted
                ? habitColor
                : habitColor.withValues(alpha: isDark ? 0.14 : 0.15),
            borderRadius: BorderRadius.circular(9),
            border: isToday && !isCompleted
                ? Border.all(
                    color: habitColor.withValues(alpha: 0.85),
                    width: 1.5,
                  )
                : null,
          ),
        ),
      ),
    );
  }
}
