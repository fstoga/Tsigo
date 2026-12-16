import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tsigo/app/providers/settings_provider.dart';
import 'package:tsigo/app/theme.dart';
import 'package:tsigo/core/l10n/app_strings.dart';
import 'package:tsigo/features/habits/presentation/providers/habit_providers.dart';
import 'package:tsigo/features/habits/presentation/screens/habit_detail_screen.dart';
import 'package:tsigo/features/habits/presentation/screens/habit_form_sheet.dart';
import 'package:tsigo/features/habits/presentation/widgets/habit_card.dart';
import 'package:tsigo/features/habits/presentation/widgets/tsigo_logo.dart';
import 'package:tsigo/features/settings/presentation/screens/settings_screen.dart';

/// Main screen displaying Tsigo's habit cards, daily progress summary, and
/// empty-state onboarding.
class HabitsScreen extends ConsumerWidget {
  const HabitsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(appStringsProvider);
    final today = ref.watch(todayProvider);
    final showArchived = ref.watch(showArchivedProvider);
    final summariesAsync = ref.watch(habitSummariesProvider);
    final tokens = context.tsigoColors;
    final actions = ref.read(habitActionsProvider);

    final activeItems =
        summariesAsync.asData?.value
            .where((item) => !item.habit.isArchived)
            .toList() ??
        const <HabitWithStats>[];
    final completedTodayCount = activeItems
        .where((item) => item.stats.isCompletedToday)
        .length;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            const TsigoLogo(),
            const SizedBox(width: 10),
            Text(strings.appName),
            if (activeItems.isNotEmpty) ...[
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: tokens.card,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: tokens.cardBorder),
                ),
                child: Text(
                  strings.completedTodaySummary(
                    completedTodayCount,
                    activeItems.length,
                  ),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: completedTodayCount == activeItems.length
                        ? Theme.of(context).colorScheme.primary
                        : tokens.mutedText,
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          IconButton(
            tooltip: showArchived ? strings.hideArchived : strings.showArchived,
            onPressed: () => ref.read(showArchivedProvider.notifier).toggle(),
            icon: Icon(
              showArchived
                  ? Icons.inventory_2_rounded
                  : Icons.inventory_2_outlined,
              color: showArchived
                  ? Theme.of(context).colorScheme.primary
                  : null,
            ),
          ),
          IconButton(
            key: const Key('open-settings-button'),
            tooltip: strings.settings,
            onPressed: () => unawaited(
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
              ),
            ),
            icon: const Icon(Icons.tune_rounded),
          ),
          const SizedBox(width: 4),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('new-habit-fab'),
        onPressed: () => unawaited(HabitFormDialog.show(context)),
        icon: const Icon(Icons.add_rounded),
        label: Text(strings.newHabit),
      ),
      body: summariesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('$error', textAlign: TextAlign.center),
          ),
        ),
        data: (items) {
          if (items.isEmpty) {
            return _EmptyHabitsState(
              strings: strings,
              onCreateHabit: () => unawaited(HabitFormDialog.show(context)),
              onLoadSamples: () => unawaited(
                actions.loadSampleHabits(isSpanish: strings.isSpanish),
              ),
            );
          }

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 980),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final useTwoColumns = constraints.maxWidth >= 760;

                  if (!useTwoColumns) {
                    return ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 14),
                      itemBuilder: (context, index) {
                        final item = items[index];
                        return HabitCard(
                          item: item,
                          today: today,
                          strings: strings,
                          onToggleToday: () => unawaited(
                            actions.toggleCompletion(item.habit.id, today),
                          ),
                          onOpenDetail: () =>
                              _openDetail(context, item.habit.id),
                        );
                      },
                    );
                  }

                  final cardWidth = (constraints.maxWidth - 48) / 2;
                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                    child: Wrap(
                      spacing: 16,
                      runSpacing: 16,
                      children: [
                        for (final item in items)
                          SizedBox(
                            width: cardWidth,
                            child: HabitCard(
                              item: item,
                              today: today,
                              strings: strings,
                              onToggleToday: () => unawaited(
                                actions.toggleCompletion(item.habit.id, today),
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
    );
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
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const TsigoLogo(size: 60),
              const SizedBox(height: 20),
              Text(
                strings.emptyTitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                strings.emptySubtitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.5,
                  color: tokens.mutedText,
                ),
              ),
              const SizedBox(height: 26),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  key: const Key('empty-create-habit-button'),
                  onPressed: onCreateHabit,
                  icon: const Icon(Icons.add_rounded),
                  label: Text(strings.createFirstHabit),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  key: const Key('load-sample-habits-button'),
                  onPressed: onLoadSamples,
                  icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                  label: Text(strings.loadSampleHabits),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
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
