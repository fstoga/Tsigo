import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:tsigo/app/theme.dart';
import 'package:tsigo/core/date/calendar_date.dart';
import 'package:tsigo/core/l10n/app_strings.dart';
import 'package:tsigo/core/widgets/tactile_check_burst.dart';
import 'package:tsigo/features/habits/domain/entities/habit.dart';
import 'package:tsigo/features/habits/presentation/constants/habit_visuals.dart';
import 'package:tsigo/features/habits/presentation/providers/habit_providers.dart';

/// Ultra-fast 5-day routine matrix inspired by iOS habit checklists:
/// displays every habit alongside five tactile rounded squares, streak flame
/// indicators, tap-to-expand long names, and WhatsApp/iOS-style swipe actions
/// for archiving and deleting.
class HabitWeekMatrix extends StatelessWidget {
  const HabitWeekMatrix({
    super.key,
    required this.items,
    required this.today,
    required this.strings,
    required this.onToggleDate,
    required this.onOpenDetail,
    required this.onToggleArchive,
    required this.onConfirmDelete,
    this.onReorder,
    this.scrollController,
    this.showQuickTip = false,
    this.onDismissQuickTip,
  });

  final List<HabitWithStats> items;
  final CalendarDate today;
  final AppStrings strings;
  final void Function(String habitId, CalendarDate date) onToggleDate;
  final ValueChanged<String> onOpenDetail;
  final ValueChanged<Habit> onToggleArchive;
  final Future<void> Function(Habit habit) onConfirmDelete;
  final VoidCallback? onReorder;
  final ScrollController? scrollController;
  final bool showQuickTip;
  final VoidCallback? onDismissQuickTip;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tsigoColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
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
      padding: EdgeInsets.fromLTRB(16, 4, 16, 108 + bottomInset),
      children: [
        if (showQuickTip) ...[
          Container(
            key: const Key('quick-tip-banner'),
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.fromLTRB(12, 9, 8, 9),
            decoration: BoxDecoration(
              color: tokens.subtlePill,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: tokens.cardBorder),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.tips_and_updates_outlined,
                  size: 16,
                  color: tokens.accent,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    strings.quickTipBanner,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.35,
                      color: tokens.mutedText,
                    ),
                  ),
                ),
                if (onDismissQuickTip != null)
                  GestureDetector(
                    key: const Key('dismiss-quick-tip-button'),
                    behavior: HitTestBehavior.opaque,
                    onTap: onDismissQuickTip,
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(
                        Icons.close_rounded,
                        size: 16,
                        color: tokens.mutedText,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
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
                      child: Container(
                        padding: days[i] == today
                            ? const EdgeInsets.symmetric(vertical: 3)
                            : EdgeInsets.zero,
                        decoration: days[i] == today
                            ? BoxDecoration(
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.1)
                                    : Colors.black.withValues(alpha: 0.06),
                                borderRadius: BorderRadius.circular(8),
                              )
                            : null,
                        child: Column(
                          children: [
                            Text(
                              days[i] == today
                                  ? strings.today.toUpperCase()
                                  : strings.shortWeekday(days[i].weekday),
                              style: TextStyle(
                                fontSize: days[i] == today ? 9 : 10,
                                fontWeight: days[i] == today
                                    ? FontWeight.w800
                                    : FontWeight.w500,
                                letterSpacing: days[i] == today ? 0.3 : 0,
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
                  _SwipeableMatrixRow(
                    item: items[idx],
                    days: days,
                    today: today,
                    strings: strings,
                    isDark: isDark,
                    tileSize: tileSize,
                    tileGap: tileGap,
                    onToggle: (date) => onToggleDate(items[idx].habit.id, date),
                    onOpenDetail: () => onOpenDetail(items[idx].habit.id),
                    onToggleArchive: () => onToggleArchive(items[idx].habit),
                    onConfirmDelete: () => onConfirmDelete(items[idx].habit),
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

class _SwipeableMatrixRow extends StatefulWidget {
  const _SwipeableMatrixRow({
    required this.item,
    required this.days,
    required this.today,
    required this.strings,
    required this.isDark,
    required this.tileSize,
    required this.tileGap,
    required this.onToggle,
    required this.onOpenDetail,
    required this.onToggleArchive,
    required this.onConfirmDelete,
  });

  final HabitWithStats item;
  final List<CalendarDate> days;
  final CalendarDate today;
  final AppStrings strings;
  final bool isDark;
  final double tileSize;
  final double tileGap;
  final ValueChanged<CalendarDate> onToggle;
  final VoidCallback onOpenDetail;
  final VoidCallback onToggleArchive;
  final Future<void> Function() onConfirmDelete;

  @override
  State<_SwipeableMatrixRow> createState() => _SwipeableMatrixRowState();
}

class _SwipeableMatrixRowState extends State<_SwipeableMatrixRow>
    with SingleTickerProviderStateMixin {
  static const double _actionTrayWidth = 140;

  late final AnimationController _slideController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 200),
  );
  bool _nameExpanded = false;

  @override
  void dispose() {
    _slideController.dispose();
    super.dispose();
  }

  bool get _isActionsOpen => _slideController.value > 0.05;

  void _closeActions() {
    if (_slideController.value > 0) {
      unawaited(_slideController.animateTo(0, curve: Curves.easeOutCubic));
    }
  }

  void _openActions() {
    unawaited(_slideController.animateTo(1, curve: Curves.easeOutCubic));
  }

  void _handleDragUpdate(DragUpdateDetails details) {
    final delta = details.primaryDelta ?? 0;
    // Swiping left (negative delta) reveals the iOS/WhatsApp action tray on
    // the right without ever colliding with iOS Safari's left-edge back swipe.
    final next = (_slideController.value - (delta / _actionTrayWidth)).clamp(
      0.0,
      1.0,
    );
    _slideController.value = next;
  }

  void _handleDragEnd(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    if (velocity < -260) {
      _openActions();
    } else if (velocity > 260) {
      _closeActions();
    } else if (_slideController.value >= 0.42) {
      _openActions();
    } else {
      _closeActions();
    }
  }

  Color _flameColorFor(int streak) {
    if (streak >= 30) return const Color(0xFFFB7185);
    if (streak >= 7) return const Color(0xFFFBBF24);
    return const Color(0xFFFB923C);
  }

  @override
  Widget build(BuildContext context) {
    final habit = widget.item.habit;
    final stats = widget.item.stats;
    final habitColor = Color(habit.colorValue);
    final tokens = context.tsigoColors;
    final textDirection = Directionality.of(context);
    final textScaler = MediaQuery.textScalerOf(context);

    return GestureDetector(
      key: ValueKey<String>('swipe-${habit.id}'),
      behavior: HitTestBehavior.translucent,
      onHorizontalDragUpdate: _handleDragUpdate,
      onHorizontalDragEnd: _handleDragEnd,
      child: Stack(
        children: [
          Positioned.fill(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                _SwipeActionTile(
                  key: Key('swipe-archive-${habit.id}'),
                  width: _actionTrayWidth / 2,
                  color: habit.isArchived
                      ? const Color(0xFF059669) // Emerald green for Restore
                      : const Color(0xFF475569), // Slate blue-gray for Archive
                  icon: habit.isArchived
                      ? Icons.unarchive_outlined
                      : Icons.archive_outlined,
                  label: habit.isArchived
                      ? widget.strings.unarchive
                      : widget.strings.archive,
                  onTap: () {
                    _closeActions();
                    widget.onToggleArchive();
                  },
                ),
                _SwipeActionTile(
                  key: Key('swipe-delete-${habit.id}'),
                  width: _actionTrayWidth / 2,
                  color: const Color(0xFFDC2626),
                  icon: Icons.delete_outline_rounded,
                  label: widget.strings.delete,
                  onTap: () {
                    _closeActions();
                    unawaited(widget.onConfirmDelete());
                  },
                ),
              ],
            ),
          ),
          AnimatedBuilder(
            animation: _slideController,
            builder: (context, child) {
              return Transform.translate(
                offset: Offset(-_slideController.value * _actionTrayWidth, 0),
                child: child,
              );
            },
            child: Material(
              color: tokens.card,
              child: InkWell(
                onTap: () {
                  if (_isActionsOpen) {
                    _closeActions();
                  } else {
                    widget.onOpenDetail();
                  }
                },
                hoverColor: widget.isDark
                    ? Colors.white.withValues(alpha: 0.035)
                    : Colors.black.withValues(alpha: 0.03),
                splashColor: habitColor.withValues(alpha: 0.08),
                highlightColor: Colors.transparent,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  child: Row(
                    crossAxisAlignment: _nameExpanded
                        ? CrossAxisAlignment.start
                        : CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: habitColor.withValues(
                            alpha: widget.isDark ? 0.18 : 0.14,
                          ),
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
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            const nameStyle = TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.2,
                            );
                            final painter = TextPainter(
                              text: TextSpan(
                                text: habit.name,
                                style: nameStyle,
                              ),
                              maxLines: 1,
                              textDirection: textDirection,
                              textScaler: textScaler,
                            )..layout(maxWidth: constraints.maxWidth);
                            final isTruncated = painter.didExceedMaxLines;

                            return GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () {
                                if (_isActionsOpen) {
                                  _closeActions();
                                  return;
                                }
                                if (isTruncated || _nameExpanded) {
                                  setState(
                                    () => _nameExpanded = !_nameExpanded,
                                  );
                                } else {
                                  widget.onOpenDetail();
                                }
                              },
                              child: AnimatedSize(
                                duration: const Duration(milliseconds: 160),
                                curve: Curves.easeOut,
                                alignment: Alignment.topLeft,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      habit.name,
                                      maxLines: _nameExpanded ? null : 1,
                                      overflow: _nameExpanded
                                          ? TextOverflow.visible
                                          : TextOverflow.ellipsis,
                                      style: nameStyle,
                                    ),
                                    if (habit.isArchived ||
                                        stats.currentStreak > 0) ...[
                                      const SizedBox(height: 2),
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          if (habit.isArchived) ...[
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 5,
                                                    vertical: 1,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: tokens.subtlePill,
                                                borderRadius:
                                                    BorderRadius.circular(5),
                                              ),
                                              child: Text(
                                                widget.strings.archivedBadge,
                                                style: TextStyle(
                                                  fontSize: 9.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: tokens.mutedText,
                                                ),
                                              ),
                                            ),
                                            if (stats.currentStreak > 0)
                                              const SizedBox(width: 6),
                                          ],
                                          if (stats.currentStreak > 0) ...[
                                            Icon(
                                              Icons
                                                  .local_fire_department_rounded,
                                              size: 12.5,
                                              color: _flameColorFor(
                                                stats.currentStreak,
                                              ),
                                            ),
                                            const SizedBox(width: 2),
                                            Text(
                                              widget.strings.streakCompact(
                                                stats.currentStreak,
                                                stats.streakUnit,
                                              ),
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                color: _flameColorFor(
                                                  stats.currentStreak,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var i = 0; i < widget.days.length; i++) ...[
                            if (i > 0) SizedBox(width: widget.tileGap),
                            Builder(
                              builder: (context) {
                                final date = widget.days[i];
                                final isCompleted = widget.item.completedDates
                                    .contains(date);
                                final isScheduled = habit.frequency
                                    .isScheduledOn(date);
                                final isDisabled = !isScheduled && !isCompleted;

                                return _MatrixCell(
                                  key: date == widget.today
                                      ? Key('toggle-today-${habit.id}')
                                      : null,
                                  isCompleted: isCompleted,
                                  isToday: date == widget.today,
                                  isDisabled: isDisabled,
                                  disabledTooltip: widget.strings.restDayLabel,
                                  habitColor: habitColor,
                                  disabledColor: tokens.futureTile,
                                  mutedDotColor: tokens.mutedText.withValues(
                                    alpha: 0.3,
                                  ),
                                  isDark: widget.isDark,
                                  size: widget.tileSize,
                                  onTap: isDisabled
                                      ? null
                                      : () {
                                          if (_isActionsOpen) {
                                            _closeActions();
                                          } else {
                                            widget.onToggle(date);
                                          }
                                        },
                                );
                              },
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SwipeActionTile extends StatelessWidget {
  const _SwipeActionTile({
    super.key,
    required this.width,
    required this.color,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final double width;
  final Color color;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: width,
        color: color,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: Colors.white),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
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
    required this.isDisabled,
    required this.disabledTooltip,
    required this.habitColor,
    required this.disabledColor,
    required this.mutedDotColor,
    required this.isDark,
    required this.size,
    required this.onTap,
  });

  final bool isCompleted;
  final bool isToday;
  final bool isDisabled;
  final String disabledTooltip;
  final Color habitColor;
  final Color disabledColor;
  final Color mutedDotColor;
  final bool isDark;
  final double size;
  final VoidCallback? onTap;

  static Color _contrastOn(Color color) {
    return color.computeLuminance() > 0.45
        ? const Color(0xFF0A0A0C)
        : Colors.white;
  }

  @override
  Widget build(BuildContext context) {
    final box = AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      curve: Curves.easeOut,
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: isDisabled
            ? disabledColor
            : isCompleted
            ? habitColor
            : isToday
            ? habitColor.withValues(alpha: isDark ? 0.2 : 0.16)
            : habitColor.withValues(alpha: isDark ? 0.11 : 0.12),
        borderRadius: BorderRadius.circular(9),
        border: isDisabled || isCompleted
            ? null
            : Border.all(
                color: isToday
                    ? habitColor.withValues(alpha: 0.9)
                    : habitColor.withValues(alpha: isDark ? 0.34 : 0.38),
                width: isToday ? 1.8 : 1.1,
              ),
      ),
      child: Center(
        child: isDisabled
            ? Container(
                width: 5,
                height: 2,
                decoration: BoxDecoration(
                  color: mutedDotColor,
                  borderRadius: BorderRadius.circular(99),
                ),
              )
            : isCompleted
            ? Icon(
                Icons.check_rounded,
                size: size * 0.56,
                color: _contrastOn(habitColor),
              )
            : isToday
            ? Icon(
                Icons.check_rounded,
                size: size * 0.5,
                color: habitColor.withValues(alpha: isDark ? 0.5 : 0.6),
              )
            : null,
      ),
    );

    if (isDisabled) {
      return Tooltip(message: disabledTooltip, child: box);
    }

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: TactileCheckBurst(
          isCompleted: isCompleted,
          burstColor: habitColor,
          child: box,
        ),
      ),
    );
  }
}
