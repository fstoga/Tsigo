import 'dart:ui';

import 'package:tsigo/core/settings/app_settings.dart';
import 'package:tsigo/features/habits/domain/entities/habit_frequency.dart';
import 'package:tsigo/features/habits/domain/entities/habit_stats.dart';

/// Strongly-typed bilingual strings (Spanish & English) for Tsigo.
///
/// Switching language updates the entire widget tree reactively via Riverpod
/// without requiring an app restart.
final class AppStrings {
  const AppStrings._({required this.isSpanish});

  factory AppStrings.resolve(AppLanguage preference, Locale platformLocale) {
    final isSpanish = switch (preference) {
      AppLanguage.es => true,
      AppLanguage.en => false,
      AppLanguage.system => platformLocale.languageCode.toLowerCase() == 'es',
    };
    return AppStrings._(isSpanish: isSpanish);
  }

  final bool isSpanish;

  String get appName => 'Tsigo';
  String get tagline => isSpanish
      ? 'Construí constancia, día a día'
      : 'Build consistency, day by day';

  // Home screen
  String get newHabit => isSpanish ? 'Nuevo hábito' : 'New habit';
  String get createFirstHabit =>
      isSpanish ? 'Crear mi primer hábito' : 'Create my first habit';
  String get loadSampleHabits =>
      isSpanish ? 'Cargar hábitos de ejemplo' : 'Load sample habits';
  String get emptyTitle => isSpanish
      ? 'Empezá a construir tus hábitos'
      : 'Start building your habits';
  String get emptySubtitle => isSpanish
      ? 'Creá un hábito personalizado o cargá ejemplos para explorar las grillas y rachas al instante.'
      : 'Create a custom habit or load sample data to explore heatmaps and streaks right away.';
  String get showArchived => isSpanish ? 'Ver archivados' : 'Show archived';
  String get hideArchived => isSpanish ? 'Ocultar archivados' : 'Hide archived';
  String get archivedBadge => isSpanish ? 'Archivado' : 'Archived';
  String get settings => isSpanish ? 'Ajustes' : 'Settings';
  String get today => isSpanish ? 'Hoy' : 'Today';
  String get doneToday => isSpanish ? 'Hecho hoy' : 'Done today';
  String get markToday => isSpanish ? 'Marcar hoy' : 'Mark today';
  String completedTodaySummary(int done, int total) =>
      isSpanish ? '$done de $total hoy' : '$done of $total today';

  // Frequency labels
  String get daily => isSpanish ? 'Diario' : 'Daily';
  String get specificDays => isSpanish ? 'Días específicos' : 'Specific days';
  String get weeklyGoal => isSpanish ? 'Meta semanal' : 'Weekly goal';
  String timesPerWeekLabel(int count) =>
      isSpanish ? '$count veces / semana' : '$count times / week';
  String weeklyProgress(int done, int target) =>
      isSpanish ? '$done/$target esta semana' : '$done/$target this week';

  String describeFrequency(HabitFrequency frequency) {
    return switch (frequency) {
      DailyFrequency() => daily,
      SpecificDaysFrequency(:final weekdays) =>
        (weekdays.toList()..sort()).map(shortWeekday).join(' · '),
      WeeklyGoalFrequency(:final timesPerWeek) => timesPerWeekLabel(
        timesPerWeek,
      ),
    };
  }

  // Stats labels
  String streakLabel(int count, StreakUnit unit) {
    if (unit == StreakUnit.weeks) {
      if (isSpanish) return count == 1 ? '1 semana' : '$count semanas';
      return count == 1 ? '1 week' : '$count weeks';
    }
    if (isSpanish) return count == 1 ? '1 día' : '$count días';
    return count == 1 ? '1 day' : '$count days';
  }

  String get currentStreak => isSpanish ? 'Racha actual' : 'Current streak';
  String get bestStreak => isSpanish ? 'Mejor racha' : 'Best streak';
  String get last30Days => isSpanish ? 'Últimos 30 días' : 'Last 30 days';
  String get totalCompletions => isSpanish ? 'Completados' : 'Completions';
  String get annualActivity => isSpanish
      ? 'Actividad del año (52 semanas)'
      : 'Yearly activity (52 weeks)';
  String get editHistory =>
      isSpanish ? 'Calendario (tocar para editar)' : 'Calendar (tap to edit)';
  String get less => isSpanish ? 'Menos' : 'Less';
  String get more => isSpanish ? 'Más' : 'More';

  // Habit form
  String get createHabitTitle => isSpanish ? 'Crear hábito' : 'Create habit';
  String get editHabitTitle => isSpanish ? 'Editar hábito' : 'Edit habit';
  String get habitNameLabel => isSpanish ? 'Nombre del hábito' : 'Habit name';
  String get habitNameHint => isSpanish
      ? 'Ej. Leer 20 minutos, Ir al gym'
      : 'e.g. Read 20 minutes, Go to gym';
  String get habitNameRequired => isSpanish
      ? 'Ingresá un nombre para el hábito'
      : 'Please enter a habit name';
  String get descriptionLabel =>
      isSpanish ? 'Descripción (opcional)' : 'Description (optional)';
  String get descriptionHint =>
      isSpanish ? 'Por qué es importante para vos' : 'Why this matters to you';
  String get frequencyLabel => isSpanish ? 'Frecuencia' : 'Frequency';
  String get selectDaysError =>
      isSpanish ? 'Elegí al menos un día' : 'Select at least one day';
  String get colorLabel => isSpanish ? 'Color' : 'Color';
  String get iconLabel => isSpanish ? 'Ícono' : 'Icon';
  String get save => isSpanish ? 'Guardar' : 'Save';
  String get cancel => isSpanish ? 'Cancelar' : 'Cancel';
  String get delete => isSpanish ? 'Eliminar' : 'Delete';
  String get edit => isSpanish ? 'Editar' : 'Edit';
  String get archive => isSpanish ? 'Archivar' : 'Archive';
  String get unarchive => isSpanish ? 'Restaurar' : 'Unarchive';
  String get deleteHabitTitle =>
      isSpanish ? '¿Eliminar hábito?' : 'Delete habit?';
  String deleteHabitConfirm(String name) => isSpanish
      ? 'Se eliminará "$name" y todo su historial permanentemente.'
      : '"$name" and all of its history will be permanently deleted.';

  // Settings & Auth & Backup
  String get appearance => isSpanish ? 'Apariencia' : 'Appearance';
  String get themeSystem => isSpanish ? 'Sistema' : 'System';
  String get themeDark => isSpanish ? 'Oscuro' : 'Dark';
  String get themeLight => isSpanish ? 'Claro' : 'Light';
  String get languageLabel => isSpanish ? 'Idioma' : 'Language';
  String get languageSystem => isSpanish ? 'Automático' : 'Automatic';
  String get cloudSync =>
      isSpanish ? 'Sincronización en la nube' : 'Cloud sync';
  String get localGuestMode =>
      isSpanish ? 'Modo local (invitado)' : 'Local mode (guest)';
  String get localGuestSubtitle => isSpanish
      ? 'Tus datos se guardan en este dispositivo. Configurá Supabase (SUPABASE_URL y SUPABASE_ANON_KEY) para sincronizar entre iPhone y PC.'
      : 'Your data is stored on this device. Configure Supabase (SUPABASE_URL and SUPABASE_ANON_KEY) to sync across iPhone and PC.';
  String get cloudReadySubtitle => isSpanish
      ? 'Iniciá sesión para sincronizar tus hábitos en tiempo real entre tu iPhone (PWA) y tu PC.'
      : 'Sign in to sync your habits in real time between your iPhone (PWA) and PC.';
  String signedInAs(String email) =>
      isSpanish ? 'Conectado como $email' : 'Signed in as $email';
  String get signInWithGoogle =>
      isSpanish ? 'Continuar con Google' : 'Continue with Google';
  String get signInEmail =>
      isSpanish ? 'Entrar con email' : 'Sign in with email';
  String get signUpEmail => isSpanish ? 'Crear cuenta' : 'Create account';
  String get signOut => isSpanish ? 'Cerrar sesión' : 'Sign out';
  String get emailLabel => 'Email';
  String get passwordLabel => isSpanish ? 'Contraseña' : 'Password';
  String get dataAndBackup => isSpanish ? 'Datos y respaldo' : 'Data & backup';
  String get exportJson =>
      isSpanish ? 'Exportar backup JSON' : 'Export JSON backup';
  String get importJson =>
      isSpanish ? 'Importar backup JSON' : 'Import JSON backup';
  String get copyToClipboard => isSpanish ? 'Copiar JSON' : 'Copy JSON';
  String get copied =>
      isSpanish ? 'Copiado al portapapeles' : 'Copied to clipboard';
  String get pasteBackupHint => isSpanish
      ? 'Pegá aquí el contenido de tu backup JSON...'
      : 'Paste your JSON backup here...';
  String get importAction => isSpanish ? 'Restaurar backup' : 'Restore backup';
  String get importSuccess => isSpanish
      ? 'Backup restaurado correctamente'
      : 'Backup restored successfully';
  String get importError => isSpanish
      ? 'El JSON no es válido o tiene un formato incompatible'
      : 'Invalid or incompatible JSON backup';
  String get googleCalendarSoon => isSpanish
      ? 'Google Calendar (próxima fase)'
      : 'Google Calendar (coming next phase)';
  String get googleCalendarSoonSubtitle => isSpanish
      ? 'Podrás programar bloques recurrentes de tus hábitos directo en tu calendario.'
      : 'Schedule recurring habit blocks directly into your Google Calendar.';

  // Weekday & Month names (ISO: 1 = Monday .. 7 = Sunday)
  String shortWeekday(int isoWeekday) {
    const es = <String>['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
    const en = <String>['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return (isSpanish ? es : en)[isoWeekday - 1];
  }

  String singleLetterWeekday(int isoWeekday) {
    const es = <String>['L', 'M', 'X', 'J', 'V', 'S', 'D'];
    const en = <String>['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return (isSpanish ? es : en)[isoWeekday - 1];
  }

  String shortMonth(int month) {
    const es = <String>[
      'Ene',
      'Feb',
      'Mar',
      'Abr',
      'May',
      'Jun',
      'Jul',
      'Ago',
      'Sep',
      'Oct',
      'Nov',
      'Dic',
    ];
    const en = <String>[
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return (isSpanish ? es : en)[month - 1];
  }

  String fullMonthYear(int year, int month) {
    const es = <String>[
      'Enero',
      'Febrero',
      'Marzo',
      'Abril',
      'Mayo',
      'Junio',
      'Julio',
      'Agosto',
      'Septiembre',
      'Octubre',
      'Noviembre',
      'Diciembre',
    ];
    const en = <String>[
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return '${(isSpanish ? es : en)[month - 1]} $year';
  }
}
