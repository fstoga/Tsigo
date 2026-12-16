import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tsigo/app/app.dart';
import 'package:tsigo/app/providers/settings_provider.dart';
import 'package:tsigo/core/date/calendar_date.dart';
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
  testWidgets('completes 2-step onboarding (account -> integrations -> home)', (
    tester,
  ) async {
    await tester.pumpWidget(await _buildTestApp(onboardingDone: false));
    await tester.pumpAndSettle();

    expect(find.text('Bienvenido a Tsigo'), findsOneWidget);

    await tester.tap(find.byKey(const Key('onboarding-continue-local-button')));
    await tester.pumpAndSettle();

    expect(find.text('Conectá tus apps'), findsOneWidget);
    expect(find.text('Google Calendar'), findsOneWidget);
    expect(find.text('Notion'), findsOneWidget);
    expect(find.text('Slack'), findsOneWidget);

    await tester.tap(find.byKey(const Key('integration-notion')));
    await tester.pumpAndSettle();

    final finishButton = find.byKey(const Key('onboarding-finish-button'));
    await tester.ensureVisible(finishButton);
    await tester.pumpAndSettle();
    await tester.tap(finishButton);
    await tester.pumpAndSettle();

    expect(find.text('Tsigo'), findsOneWidget);
    expect(find.byKey(const Key('load-sample-habits-button')), findsOneWidget);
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

      expect(find.text('Leer 20 minutos'), findsOneWidget);
      expect(find.text('Entrenar fuerza'), findsOneWidget);
      expect(find.text('Practicar inglés / código'), findsOneWidget);

      await tester.tap(find.byKey(const Key('view-mode-matrix')));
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

    expect(find.text('1 de 1 hoy'), findsOneWidget);
    expect(find.text('1 día'), findsOneWidget);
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
}
