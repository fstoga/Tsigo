import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tsigo/app/app.dart';
import 'package:tsigo/app/providers/settings_provider.dart';
import 'package:tsigo/core/date/calendar_date.dart';
import 'package:tsigo/features/auth/presentation/providers/auth_provider.dart';
import 'package:tsigo/features/habits/data/repositories/offline_first_habit_repository.dart';
import 'package:tsigo/features/habits/presentation/providers/habit_providers.dart';

Future<Widget> _buildTestApp({bool onboardingDone = true}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{
    'tsigo_language': 'es',
    'tsigo_onboarding_done': onboardingDone,
  });
  final prefs = await SharedPreferences.getInstance();

  return ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      todayProvider.overrideWithValue(CalendarDate(2026, 12, 16)),
    ],
    child: const TsigoApp(),
  );
}

void main() {
  testWidgets('launches directly to home with quick 3-step guide', (
    tester,
  ) async {
    await tester.pumpWidget(await _buildTestApp(onboardingDone: false));
    await tester.pumpAndSettle();

    expect(find.text('Tsigo'), findsOneWidget);
    expect(find.byKey(const Key('load-sample-habits-button')), findsOneWidget);
    expect(find.text('Creá un hábito y elegí qué días toca'), findsOneWidget);
  });

  testWidgets(
    'shows empty state, loads sample habits, and toggles 5-day view',
    (tester) async {
      await tester.pumpWidget(await _buildTestApp());
      await tester.pumpAndSettle();

      expect(find.text('Tsigo'), findsOneWidget);
      expect(
        find.byKey(const Key('load-sample-habits-button')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('load-sample-habits-button')));
      await tester.pumpAndSettle();

      expect(find.text('3 HÁBITOS'), findsOneWidget);
      expect(find.text('Leer 20 minutos'), findsOneWidget);
      expect(find.text('Entrenar fuerza'), findsOneWidget);
      expect(find.text('Practicar inglés / código'), findsOneWidget);

      // Switch to habit-by-habit heatmap cards view.
      await tester.tap(find.byKey(const Key('view-mode-heatmap')));
      await tester.pumpAndSettle();
      expect(find.text('3 HÁBITOS'), findsNothing);
      expect(find.text('Leer 20 minutos'), findsOneWidget);

      // Tapping the Tsigo logo returns directly to the 5-day Quick Matrix Home.
      await tester.tap(find.byKey(const Key('tsigo-home-logo')));
      await tester.pumpAndSettle();
      expect(find.text('3 HÁBITOS'), findsOneWidget);
    },
  );

  testWidgets('creates a habit and toggles today completion', (tester) async {
    await tester.pumpWidget(await _buildTestApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('empty-create-habit-button')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('habit-name-field')),
      'Beber agua',
    );
    final saveButton = find.byKey(const Key('save-habit-button'));
    await tester.ensureVisible(saveButton);
    await tester.pumpAndSettle();
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    expect(find.text('Beber agua'), findsOneWidget);
    expect(find.text('0 de 1 hoy'), findsOneWidget);

    final toggleFinder = find.byWidgetPredicate(
      (widget) =>
          widget.key is ValueKey<String> &&
          (widget.key! as ValueKey<String>).value.startsWith('toggle-today-'),
    );
    await tester.tap(toggleFinder);
    await tester.pumpAndSettle();

    expect(find.textContaining('1 de 1 hoy'), findsOneWidget);
  });

  testWidgets('switches UI language live between Spanish and English', (
    tester,
  ) async {
    await tester.pumpWidget(await _buildTestApp());
    await tester.pumpAndSettle();

    expect(find.text('Crear mi primer hábito'), findsOneWidget);

    await tester.tap(find.byKey(const Key('open-settings-button')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('APPEARANCE'), findsOneWidget);
  });

  testWidgets('deletes a habit from detail screen and removes it immediately', (
    tester,
  ) async {
    await tester.pumpWidget(await _buildTestApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('load-sample-habits-button')));
    await tester.pumpAndSettle();

    expect(find.text('Leer 20 minutos'), findsOneWidget);

    await tester.tap(find.text('Leer 20 minutos'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('delete-habit-button')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('confirm-delete-habit-button')));
    await tester.pumpAndSettle();

    expect(find.text('Leer 20 minutos'), findsNothing);
    expect(find.text('Entrenar fuerza'), findsOneWidget);
  });

  testWidgets('opens reorder habits dialog and shows pending sync badge', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'tsigo_language': 'es',
      'tsigo_onboarding_done': true,
    });
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          todayProvider.overrideWithValue(CalendarDate(2026, 12, 16)),
          offlineSyncStatusProvider.overrideWith(
            (ref) => Stream<OfflineSyncStatus>.value(
              const OfflineSyncStatus(
                pendingCount: 2,
                isAwaitingInitialCloudSync: false,
              ),
            ),
          ),
        ],
        child: const TsigoApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Pending sync indicator appears subtly with count.
    final syncBadge = find.byKey(const Key('pending-sync-badge'));
    expect(syncBadge, findsOneWidget);
    expect(
      find.descendant(of: syncBadge, matching: find.text('2')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('load-sample-habits-button')));
    await tester.pumpAndSettle();

    // Open reorder dialog from Home matrix header.
    await tester.tap(find.byKey(const Key('reorder-habits-button')));
    await tester.pumpAndSettle();

    expect(find.text('Ordenar hábitos'), findsOneWidget);
    await tester.tap(find.byKey(const Key('save-reorder-button')));
    await tester.pumpAndSettle();

    expect(find.text('3 HÁBITOS'), findsOneWidget);

    // Quick-tip banner shows and can be dismissed.
    expect(find.byKey(const Key('quick-tip-banner')), findsOneWidget);
    await tester.tap(find.byKey(const Key('dismiss-quick-tip-button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('quick-tip-banner')), findsNothing);
  });

  testWidgets('blocks clicking unscheduled weekdays on specific-days habits', (
    tester,
  ) async {
    // 2026-12-17 is Thursday; Mon/Wed/Fri habit is NOT scheduled on Thursday.
    SharedPreferences.setMockInitialValues(<String, Object>{
      'tsigo_language': 'es',
      'tsigo_onboarding_done': true,
    });
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          todayProvider.overrideWithValue(CalendarDate(2026, 12, 17)),
        ],
        child: const TsigoApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('load-sample-habits-button')));
    await tester.pumpAndSettle();

    // Sample habit 2 ("Entrenar fuerza") is Mon/Wed/Fri, so Thursday is a rest day.
    expect(find.byTooltip('Día libre'), findsWidgets);

    // Toggling archived view shows ONLY archived habits (none initially).
    await tester.tap(find.byKey(const Key('toggle-archived-button')));
    await tester.pumpAndSettle();
    expect(find.text('No tenés hábitos archivados'), findsOneWidget);
    expect(find.text('Leer 20 minutos'), findsNothing);
  });

  testWidgets(
    'opens UpdatePasswordScreen immediately on password recovery launch',
    (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'tsigo_language': 'es',
        'tsigo_onboarding_done': true,
      });
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            initialPasswordRecoveryProvider.overrideWithValue(true),
          ],
          child: const TsigoApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Definí tu nueva contraseña'), findsOneWidget);
    },
  );
}
