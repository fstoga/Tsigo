import 'dart:async';
import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tsigo/app/providers/settings_provider.dart';
import 'package:tsigo/app/theme.dart';
import 'package:tsigo/core/l10n/app_strings.dart';
import 'package:tsigo/core/widgets/tsigo_backdrop.dart';
import 'package:tsigo/features/auth/presentation/providers/auth_provider.dart';
import 'package:tsigo/features/habits/data/repositories/offline_first_habit_repository.dart';
import 'package:tsigo/features/habits/presentation/providers/habit_providers.dart';
import 'package:tsigo/features/habits/presentation/screens/habit_detail_screen.dart';
import 'package:tsigo/features/habits/presentation/screens/habit_form_sheet.dart';
import 'package:tsigo/features/habits/presentation/widgets/habit_card.dart';
import 'package:tsigo/features/habits/presentation/widgets/habit_week_matrix.dart';
import 'package:tsigo/features/habits/presentation/widgets/reorder_habits_dialog.dart';
import 'package:tsigo/features/habits/presentation/widgets/tsigo_logo.dart';
import 'package:tsigo/features/settings/presentation/screens/settings_screen.dart';

enum _HomeViewMode { quickMatrix, heatmapCards }

/// Main screen with the minimalist 5-day Quick Matrix as default Home ("mark
/// and go") and a secondary habit-by-habit heatmap grid view.
class HabitsScreen extends ConsumerStatefulWidget {
  const HabitsScreen({super.key});

  @override
  ConsumerState<HabitsScreen> createState() => _HabitsScreenState();
}

class _HabitsScreenState extends ConsumerState<HabitsScreen> {
  _HomeViewMode _viewMode = _HomeViewMode.quickMatrix;
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _goHome() {
    if (_viewMode != _HomeViewMode.quickMatrix) {
      setState(() => _viewMode = _HomeViewMode.quickMatrix);
    }
    if (ref.read(showArchivedProvider)) {
      ref.read(showArchivedProvider.notifier).reset();
    }
    if (_scrollController.hasClients && _scrollController.offset > 0) {
      unawaited(
        _scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        ),
      );
    }
  }

  void _openDetail(BuildContext context, String habitId) {
    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => HabitDetailScreen(habitId: habitId),
        ),
      ),
    );
  }

  Future<void> _openReorderDialog(
    BuildContext context,
    List<HabitWithStats> items,
    AppStrings strings,
    HabitActions actions,
  ) async {
    final orderedIds = await ReorderHabitsDialog.show(
      context,
      habits: items.map((item) => item.habit).toList(growable: false),
      strings: strings,
    );
    if (orderedIds == null) return;
    await actions.reorderHabits(orderedIds);
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final today = ref.watch(todayProvider);
    final showArchived = ref.watch(showArchivedProvider);
    final summariesAsync = ref.watch(habitSummariesProvider);
    final syncStatus =
        ref.watch(offlineSyncStatusProvider).asData?.value ??
        const OfflineSyncStatus(
          pendingCount: 0,
          isAwaitingInitialCloudSync: false,
        );
    final tokens = context.tsigoColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final actions = ref.read(habitActionsProvider);
    final authActions = ref.watch(authActionsProvider);
    final user = ref.watch(authUserProvider);

    final allItems = summariesAsync.asData?.value ?? const <HabitWithStats>[];
    final hasItems = allItems.isNotEmpty;
    final activeItems = allItems
        .where((item) => !item.habit.isArchived)
        .toList();
    final completedTodayCount = activeItems
        .where((item) => item.stats.isCompletedToday)
        .length;

    final isCompactScreen = MediaQuery.sizeOf(context).width < 460;

    return TsigoBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          toolbarHeight: 64,
          titleSpacing: 16,
          title: Row(
            children: [
              Tooltip(
                message: strings.homeTooltip,
                child: InkWell(
                  key: const Key('tsigo-home-logo'),
                  onTap: _goHome,
                  borderRadius: BorderRadius.circular(10),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 4,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const TsigoLogo(size: 32),
                        const SizedBox(width: 10),
                        Text(strings.appName),
                      ],
                    ),
                  ),
                ),
              ),
              if (activeItems.isNotEmpty) ...[
                const SizedBox(width: 10),
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.subtlePill,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: tokens.cardBorder),
                    ),
                    child: Text(
                      isCompactScreen
                          ? strings.completedTodayCompact(
                              completedTodayCount,
                              activeItems.length,
                            )
                          : strings.completedTodaySummary(
                              completedTodayCount,
                              activeItems.length,
                            ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: completedTodayCount == activeItems.length
                            ? const Color(0xFF10D98E)
                            : tokens.mutedText,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          actions: [
            if (syncStatus.showPendingBadge && syncStatus.pendingCount > 0) ...[
              Tooltip(
                message: strings.pendingSyncTooltip(syncStatus.pendingCount),
                child: GestureDetector(
                  key: const Key('pending-sync-badge'),
                  behavior: HitTestBehavior.opaque,
                  onTap: () => unawaited(actions.syncPendingNow()),
                  child: Container(
                    height: 32,
                    padding: const EdgeInsets.symmetric(horizontal: 9),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF59E0B).withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: const Color(0xFFF59E0B).withValues(alpha: 0.4),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.cloud_upload_outlined,
                          size: 15,
                          color: Color(0xFFFBBF24),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${syncStatus.pendingCount}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFFBBF24),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ],
            if (authActions.isCloudAvailable && user == null) ...[
              if (isCompactScreen)
                _HeaderCircleButton(
                  tooltip: strings.signInShort,
                  icon: Icons.person_outline_rounded,
                  onTap: () {
                    ref.read(guestModeProvider.notifier).exitGuestMode();
                    unawaited(
                      ref
                          .read(appSettingsProvider.notifier)
                          .openSignInOnboarding(),
                    );
                  },
                )
              else
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    ref.read(guestModeProvider.notifier).exitGuestMode();
                    unawaited(
                      ref
                          .read(appSettingsProvider.notifier)
                          .openSignInOnboarding(),
                    );
                  },
                  child: Container(
                    height: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.14),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.person_outline_rounded, size: 16),
                        const SizedBox(width: 6),
                        Text(
                          strings.signInShort,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(width: 8),
            ],
            if (hasItems || showArchived) ...[
              _HeaderCircleButton(
                tooltip: showArchived
                    ? strings.hideArchived
                    : strings.showArchived,
                icon: showArchived
                    ? Icons.inventory_2_rounded
                    : Icons.inventory_2_outlined,
                isActive: showArchived,
                onTap: () => ref.read(showArchivedProvider.notifier).toggle(),
              ),
              const SizedBox(width: 8),
            ],
            _HeaderCircleButton(
              key: const Key('open-settings-button'),
              tooltip: strings.settings,
              icon: Icons.settings_outlined,
              onTap: () => unawaited(
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const SettingsScreen(),
                  ),
                ),
              ),
            ),
            if (hasItems) ...[
              const SizedBox(width: 8),
              _HeaderCircleButton(
                key: const Key('new-habit-fab'),
                tooltip: strings.newHabit,
                icon: Icons.add_rounded,
                filledColor: isDark
                    ? const Color(0xFFF8FAFC)
                    : const Color(0xFF111318),
                iconColor: isDark ? const Color(0xFF0D1017) : Colors.white,
                onTap: () => unawaited(HabitFormDialog.show(context)),
              ),
            ],
            const SizedBox(width: 14),
          ],
        ),
        body: Stack(
          children: [
            summariesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text('$error', textAlign: TextAlign.center),
                ),
              ),
              data: (items) {
                if (items.isEmpty) {
                  if (syncStatus.isAwaitingInitialCloudSync) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(strokeWidth: 2.5),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            strings.syncingCloudData,
                            style: TextStyle(
                              fontSize: 13.5,
                              color: tokens.mutedText,
                            ),
                          ),
                        ],
                      ),
                    );
                  }
                  return _EmptyHabitsState(
                    strings: strings,
                    onCreateHabit: () =>
                        unawaited(HabitFormDialog.show(context)),
                    onLoadSamples: () => unawaited(
                      actions.loadSampleHabits(isSpanish: strings.isSpanish),
                    ),
                  );
                }

                if (_viewMode == _HomeViewMode.quickMatrix) {
                  return Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 680),
                      child: HabitWeekMatrix(
                        items: items,
                        today: today,
                        strings: strings,
                        scrollController: _scrollController,
                        onReorder: items.length > 1
                            ? () => unawaited(
                                _openReorderDialog(
                                  context,
                                  items,
                                  strings,
                                  actions,
                                ),
                              )
                            : null,
                        onToggleDate: (id, date) =>
                            unawaited(actions.toggleCompletion(id, date)),
                        onOpenDetail: (id) => _openDetail(context, id),
                      ),
                    ),
                  );
                }

                return Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 960),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final useTwoColumns = constraints.maxWidth >= 760;

                        if (!useTwoColumns) {
                          return ListView.separated(
                            controller: _scrollController,
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 108),
                            itemCount: items.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final item = items[index];
                              return HabitCard(
                                item: item,
                                today: today,
                                strings: strings,
                                onToggleToday: () => unawaited(
                                  actions.toggleCompletion(
                                    item.habit.id,
                                    today,
                                  ),
                                ),
                                onOpenDetail: () =>
                                    _openDetail(context, item.habit.id),
                              );
                            },
                          );
                        }

                        final cardWidth = (constraints.maxWidth - 46) / 2;
                        return SingleChildScrollView(
                          controller: _scrollController,
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 108),
                          child: Wrap(
                            spacing: 14,
                            runSpacing: 14,
                            children: [
                              for (final item in items)
                                SizedBox(
                                  width: cardWidth,
                                  child: HabitCard(
                                    item: item,
                                    today: today,
                                    strings: strings,
                                    onToggleToday: () => unawaited(
                                      actions.toggleCompletion(
                                        item.habit.id,
                                        today,
                                      ),
                                    ),
                                    onOpenDetail: () =>
                                        _openDetail(context, item.habit.id),
                                  ),
                                ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                );
              },
            ),
            if (hasItems)
              Positioned(
                left: 0,
                right: 0,
                bottom: 22,
                child: Center(
                  child: _FloatingViewSwitcher(
                    mode: _viewMode,
                    strings: strings,
                    onChanged: (mode) => setState(() => _viewMode = mode),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _HeaderCircleButton extends StatelessWidget {
  const _HeaderCircleButton({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.onTap,
    this.isActive = false,
    this.filledColor,
    this.iconColor,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;
  final bool isActive;
  final Color? filledColor;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tsigoColors;
    final bg =
        filledColor ??
        (isActive ? tokens.accent.withValues(alpha: 0.2) : tokens.subtlePill);
    final fg =
        iconColor ??
        (isActive ? tokens.accent : Theme.of(context).colorScheme.onSurface);

    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: bg,
            shape: BoxShape.circle,
            border: filledColor == null
                ? Border.all(
                    color: isActive
                        ? tokens.accent.withValues(alpha: 0.5)
                        : tokens.cardBorder,
                  )
                : null,
          ),
          child: Icon(icon, size: 19, color: fg),
        ),
      ),
    );
  }
}

class _FloatingViewSwitcher extends StatelessWidget {
  const _FloatingViewSwitcher({
    required this.mode,
    required this.strings,
    required this.onChanged,
  });

  final _HomeViewMode mode;
  final AppStrings strings;
  final ValueChanged<_HomeViewMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tsigoColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: isDark
                ? Colors.white.withValues(alpha: 0.09)
                : Colors.white.withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.16)
                  : tokens.cardBorder,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.12),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _SwitcherPillItem(
                key: const Key('view-mode-matrix'),
                tooltip: strings.quickViewTooltip,
                icon: Icons.checklist_rounded,
                selected: mode == _HomeViewMode.quickMatrix,
                onTap: () => onChanged(_HomeViewMode.quickMatrix),
              ),
              const SizedBox(width: 4),
              _SwitcherPillItem(
                key: const Key('view-mode-heatmap'),
                tooltip: strings.gridViewTooltip,
                icon: Icons.grid_view_rounded,
                selected: mode == _HomeViewMode.heatmapCards,
                onTap: () => onChanged(_HomeViewMode.heatmapCards),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SwitcherPillItem extends StatelessWidget {
  const _SwitcherPillItem({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tsigoColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final onSurface = Theme.of(context).colorScheme.onSurface;

    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          width: 48,
          height: 36,
          decoration: BoxDecoration(
            color: selected
                ? (isDark ? const Color(0xFF2D2D36) : const Color(0xFFEAEAF0))
                : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Icon(
            icon,
            size: 19,
            color: selected ? onSurface : tokens.mutedText,
          ),
        ),
      ),
    );
  }
}

class _EmptyHabitsState extends StatelessWidget {
  const _EmptyHabitsState({
    required this.strings,
    required this.onCreateHabit,
    required this.onLoadSamples,
  });

  final AppStrings strings;
  final VoidCallback onCreateHabit;
  final VoidCallback onLoadSamples;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tsigoColors;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 330),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const TsigoLogo(size: 62),
              const SizedBox(height: 22),
              Text(
                strings.emptyTitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                strings.emptySubtitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.45,
                  color: tokens.mutedText,
                  letterSpacing: -0.1,
                ),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  key: const Key('empty-create-habit-button'),
                  onPressed: onCreateHabit,
                  icon: const Icon(Icons.add_rounded, size: 19),
                  label: Text(strings.createFirstHabit),
                ),
              ),
              const SizedBox(height: 10),
              TextButton(
                key: const Key('load-sample-habits-button'),
                onPressed: onLoadSamples,
                style: TextButton.styleFrom(
                  foregroundColor: tokens.mutedText,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                ),
                child: Text(
                  strings.loadSampleHabits,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
