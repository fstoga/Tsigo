import 'dart:async';
import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tsigo/app/providers/settings_provider.dart';
import 'package:tsigo/app/theme.dart';
import 'package:tsigo/core/l10n/app_strings.dart';
import 'package:tsigo/core/widgets/tsigo_backdrop.dart';
import 'package:tsigo/features/auth/presentation/providers/auth_provider.dart';
import 'package:tsigo/features/auth/presentation/widgets/email_auth_dialog.dart';
import 'package:tsigo/features/habits/data/repositories/offline_first_habit_repository.dart';
import 'package:tsigo/features/habits/domain/entities/habit.dart';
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
  static const String _quickTipDismissedKey = 'tsigo_quick_tip_dismissed';

  _HomeViewMode _viewMode = _HomeViewMode.quickMatrix;
  final ScrollController _scrollController = ScrollController();
  bool _quickTipDismissed = false;

  @override
  void initState() {
    super.initState();
    _quickTipDismissed =
        ref.read(sharedPreferencesProvider).getBool(_quickTipDismissedKey) ??
        false;
    if (ref.read(initialAuthLinkErrorProvider)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final strings = ref.read(appStringsProvider);
        unawaited(
          showDialog<void>(
            context: context,
            builder: (dialogContext) => AlertDialog(
              title: Text(strings.authLinkFailedTitle),
              content: Text(strings.authLinkFailedBody),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: Text(strings.cancel),
                ),
                FilledButton(
                  onPressed: () {
                    Navigator.of(dialogContext).pop();
                    ref.read(showSignInScreenProvider.notifier).open();
                  },
                  child: Text(strings.signInShort),
                ),
              ],
            ),
          ),
        );
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _dismissQuickTip() async {
    setState(() => _quickTipDismissed = true);
    await ref
        .read(sharedPreferencesProvider)
        .setBool(_quickTipDismissedKey, true);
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

  Future<void> _handleCreateHabit(
    BuildContext context, {
    required int totalHabitCount,
    required AppStrings strings,
    required AuthActions authActions,
    required bool isSignedIn,
  }) async {
    if (authActions.isCloudAvailable &&
        !isSignedIn &&
        totalHabitCount >= HabitActions.maxGuestHabits) {
      await _showGuestLimitDialog(context, strings, authActions);
      return;
    }
    await HabitFormDialog.show(context);
  }

  Future<void> _showGuestLimitDialog(
    BuildContext context,
    AppStrings strings,
    AuthActions authActions,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        key: const Key('guest-limit-dialog'),
        title: Text(strings.guestLimitTitle),
        content: Text(strings.guestLimitBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(strings.notNow),
          ),
          OutlinedButton(
            onPressed: () async {
              Navigator.of(dialogContext).pop();
              final outcome = await EmailAuthDialog.show(
                context,
                strings: strings,
                isSignUp: true,
              );
              if (!context.mounted) return;
              if (outcome == EmailAuthOutcome.signedIn) {
                messenger.showSnackBar(
                  SnackBar(content: Text(strings.signedInSuccess)),
                );
              } else if (outcome == EmailAuthOutcome.needsEmailConfirmation) {
                messenger.showSnackBar(
                  SnackBar(content: Text(strings.confirmEmailNotice)),
                );
              }
            },
            child: Text(strings.signUpEmail),
          ),
          FilledButton.icon(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              unawaited(authActions.signInWithGoogle());
            },
            icon: const Icon(Icons.login_rounded, size: 17),
            label: Text(strings.signInWithGoogle),
          ),
        ],
      ),
    );
  }

  void _handleSwipeArchive(
    BuildContext context,
    Habit habit,
    AppStrings strings,
    HabitActions actions,
  ) {
    final nextArchived = !habit.isArchived;
    unawaited(actions.setArchived(habit.id, archived: nextArchived));

    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            nextArchived
                ? strings.habitArchivedNotice(habit.name)
                : strings.habitUnarchivedNotice(habit.name),
          ),
          action: SnackBarAction(
            label: strings.undo,
            onPressed: () {
              unawaited(actions.setArchived(habit.id, archived: !nextArchived));
            },
          ),
        ),
      );
  }

  Future<void> _handleSwipeDelete(
    BuildContext context,
    Habit habit,
    AppStrings strings,
    HabitActions actions,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(strings.deleteHabitTitle),
        content: Text(strings.deleteHabitConfirm(habit.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(strings.cancel),
          ),
          FilledButton(
            key: const Key('confirm-delete-habit-button'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Colors.white,
            ),
            child: Text(strings.delete),
          ),
        ],
      ),
    );

    if (confirmed ?? false) {
      try {
        await actions.deleteHabit(habit.id);
      } on Object catch (error) {
        messenger.showSnackBar(SnackBar(content: Text('$error')));
      }
    }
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
    final activeItems = allItems
        .where((item) => !item.habit.isArchived)
        .toList();
    final visibleItems = showArchived
        ? allItems.where((item) => item.habit.isArchived).toList()
        : activeItems;
    final hasItems = visibleItems.isNotEmpty;
    final hasAnyStoredHabits = allItems.isNotEmpty;
    final scheduledTodayItems = activeItems
        .where((item) => item.habit.frequency.isScheduledOn(today))
        .toList();
    final progressTarget = scheduledTodayItems.isNotEmpty
        ? scheduledTodayItems
        : activeItems;
    final completedTodayCount = progressTarget
        .where((item) => item.stats.isCompletedToday)
        .length;
    final isPerfectDay =
        progressTarget.isNotEmpty &&
        completedTodayCount == progressTarget.length;

    final mediaPadding = MediaQuery.paddingOf(context);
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
              if (progressTarget.isNotEmpty) ...[
                const SizedBox(width: 10),
                Flexible(
                  child: _TodayProgressPill(
                    isPerfectDay: isPerfectDay,
                    label: isCompactScreen
                        ? strings.completedTodayCompact(
                            completedTodayCount,
                            progressTarget.length,
                          )
                        : isPerfectDay
                        ? '${strings.completedTodaySummary(completedTodayCount, progressTarget.length)} · ${strings.perfectDayFull}'
                        : strings.completedTodaySummary(
                            completedTodayCount,
                            progressTarget.length,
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
            if (hasAnyStoredHabits || showArchived) ...[
              _HeaderCircleButton(
                key: const Key('toggle-archived-button'),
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
            if (hasAnyStoredHabits && !showArchived) ...[
              const SizedBox(width: 8),
              _HeaderCircleButton(
                key: const Key('new-habit-fab'),
                tooltip: strings.newHabit,
                icon: Icons.add_rounded,
                filledColor: isDark
                    ? const Color(0xFFF8FAFC)
                    : const Color(0xFF111318),
                iconColor: isDark ? const Color(0xFF0D1017) : Colors.white,
                onTap: () => unawaited(
                  _handleCreateHabit(
                    context,
                    totalHabitCount: activeItems.length,
                    strings: strings,
                    authActions: authActions,
                    isSignedIn: user != null,
                  ),
                ),
              ),
            ],
            if (authActions.isCloudAvailable && user == null) ...[
              const SizedBox(width: 8),
              if (isCompactScreen)
                _HeaderCircleButton(
                  key: const Key('header-sign-in-button'),
                  tooltip: strings.signInShort,
                  icon: Icons.person_outline_rounded,
                  onTap: () {
                    ref.read(showSignInScreenProvider.notifier).open();
                  },
                )
              else
                GestureDetector(
                  key: const Key('header-sign-in-button'),
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    ref.read(showSignInScreenProvider.notifier).open();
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
                final displayed = showArchived
                    ? items.where((item) => item.habit.isArchived).toList()
                    : items.where((item) => !item.habit.isArchived).toList();

                if (displayed.isEmpty) {
                  if (showArchived) {
                    return _EmptyArchivedState(
                      strings: strings,
                      onBackToActive: () =>
                          ref.read(showArchivedProvider.notifier).reset(),
                    );
                  }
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
                    onCreateHabit: () => unawaited(
                      _handleCreateHabit(
                        context,
                        totalHabitCount: 0,
                        strings: strings,
                        authActions: authActions,
                        isSignedIn: user != null,
                      ),
                    ),
                    onLoadSamples: () => unawaited(
                      actions.loadSampleHabits(
                        isSpanish: strings.isSpanish,
                        maxCount: (authActions.isCloudAvailable && user == null)
                            ? HabitActions.maxGuestHabits
                            : 3,
                      ),
                    ),
                  );
                }

                if (_viewMode == _HomeViewMode.quickMatrix) {
                  return Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 680),
                      child: HabitWeekMatrix(
                        items: displayed,
                        today: today,
                        strings: strings,
                        scrollController: _scrollController,
                        showQuickTip: !_quickTipDismissed && !showArchived,
                        onDismissQuickTip: () => unawaited(_dismissQuickTip()),
                        onReorder: displayed.length > 1 && !showArchived
                            ? () => unawaited(
                                _openReorderDialog(
                                  context,
                                  displayed,
                                  strings,
                                  actions,
                                ),
                              )
                            : null,
                        onToggleDate: (id, date) =>
                            unawaited(actions.toggleCompletion(id, date)),
                        onOpenDetail: (id) => _openDetail(context, id),
                        onToggleArchive: (habit) => _handleSwipeArchive(
                          context,
                          habit,
                          strings,
                          actions,
                        ),
                        onConfirmDelete: (habit) => _handleSwipeDelete(
                          context,
                          habit,
                          strings,
                          actions,
                        ),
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
                        final listBottomPad = 108 + mediaPadding.bottom;

                        if (!useTwoColumns) {
                          return ListView.separated(
                            controller: _scrollController,
                            padding: EdgeInsets.fromLTRB(
                              16,
                              4,
                              16,
                              listBottomPad,
                            ),
                            itemCount: displayed.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final item = displayed[index];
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
                          padding: EdgeInsets.fromLTRB(
                            16,
                            4,
                            16,
                            listBottomPad,
                          ),
                          child: Wrap(
                            spacing: 14,
                            runSpacing: 14,
                            children: [
                              for (final item in displayed)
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
                bottom: mediaPadding.bottom + 20,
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

class _TodayProgressPill extends StatefulWidget {
  const _TodayProgressPill({required this.isPerfectDay, required this.label});

  final bool isPerfectDay;
  final String label;

  @override
  State<_TodayProgressPill> createState() => _TodayProgressPillState();
}

class _TodayProgressPillState extends State<_TodayProgressPill>
    with SingleTickerProviderStateMixin {
  late final AnimationController _popController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
  );

  @override
  void didUpdateWidget(covariant _TodayProgressPill oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isPerfectDay && widget.isPerfectDay) {
      unawaited(_popController.forward(from: 0));
    }
  }

  @override
  void dispose() {
    _popController.dispose();
    super.dispose();
  }

  double _scaleFor(double t) {
    if (t <= 0 || t >= 1) return 1.0;
    if (t < 0.45) {
      return 1.0 + 0.16 * Curves.easeOut.transform(t / 0.45);
    }
    return 1.16 - 0.16 * Curves.easeInOut.transform((t - 0.45) / 0.55);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tsigoColors;
    const emerald = Color(0xFF10D98E);

    return AnimatedBuilder(
      animation: _popController,
      builder: (context, child) {
        final t = _popController.value;
        final glow = t > 0 && t < 1 ? (1.0 - t) * 0.45 : 0.0;
        return Transform.scale(
          scale: _scaleFor(t),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: widget.isPerfectDay
                  ? emerald.withValues(alpha: 0.16)
                  : tokens.subtlePill,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: widget.isPerfectDay
                    ? emerald.withValues(alpha: 0.45)
                    : tokens.cardBorder,
              ),
              boxShadow: glow > 0
                  ? [
                      BoxShadow(
                        color: emerald.withValues(alpha: glow),
                        blurRadius: 14,
                        spreadRadius: 1,
                      ),
                    ]
                  : null,
            ),
            child: child,
          ),
        );
      },
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.isPerfectDay) ...[
            const Icon(
              Icons.local_fire_department_rounded,
              size: 13,
              color: emerald,
            ),
            const SizedBox(width: 3),
          ],
          Flexible(
            child: Text(
              widget.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: widget.isPerfectDay ? emerald : tokens.mutedText,
              ),
            ),
          ),
        ],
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
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          24,
          10,
          24,
          16 + MediaQuery.paddingOf(context).bottom,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 350),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const TsigoLogo(size: 52),
              const SizedBox(height: 14),
              Text(
                strings.emptyTitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                strings.emptySubtitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.4,
                  color: tokens.mutedText,
                  letterSpacing: -0.1,
                ),
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: tokens.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: tokens.cardBorder),
                ),
                child: Column(
                  children: [
                    _QuickGuideStep(
                      number: '1',
                      text: strings.guideStep1,
                      accent: const Color(0xFFA3E635),
                    ),
                    const SizedBox(height: 7),
                    _QuickGuideStep(
                      number: '2',
                      text: strings.guideStep2,
                      accent: const Color(0xFF38BDF8),
                    ),
                    const SizedBox(height: 7),
                    _QuickGuideStep(
                      number: '3',
                      text: strings.guideStep3,
                      accent: const Color(0xFFA78BFA),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  key: const Key('empty-create-habit-button'),
                  onPressed: onCreateHabit,
                  icon: const Icon(Icons.add_rounded, size: 19),
                  label: Text(strings.createFirstHabit),
                ),
              ),
              const SizedBox(height: 6),
              TextButton(
                key: const Key('load-sample-habits-button'),
                onPressed: onLoadSamples,
                style: TextButton.styleFrom(
                  foregroundColor: tokens.mutedText,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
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

class _EmptyArchivedState extends StatelessWidget {
  const _EmptyArchivedState({
    required this.strings,
    required this.onBackToActive,
  });

  final AppStrings strings;
  final VoidCallback onBackToActive;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tsigoColors;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: tokens.subtlePill,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: tokens.cardBorder),
                ),
                child: Icon(
                  Icons.inventory_2_outlined,
                  size: 26,
                  color: tokens.mutedText,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                strings.noArchivedTitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                strings.noArchivedSubtitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.4,
                  color: tokens.mutedText,
                ),
              ),
              const SizedBox(height: 18),
              OutlinedButton(
                onPressed: onBackToActive,
                child: Text(strings.backToActiveHabits),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickGuideStep extends StatelessWidget {
  const _QuickGuideStep({
    required this.number,
    required this.text,
    required this.accent,
  });

  final String number;
  final String text;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(7),
          ),
          alignment: Alignment.center,
          child: Text(
            number,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: accent,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12.5,
                height: 1.35,
                color: Theme.of(context).colorScheme.onSurface
                    .withValues(alpha: 0.85),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
