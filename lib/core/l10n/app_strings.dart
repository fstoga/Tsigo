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
  String get emptyTitle =>
      isSpanish ? 'Tus hábitos, en un vistazo' : 'Your habits, at a glance';
  String get emptySubtitle => isSpanish
      ? 'Simple, rápido y sin distracciones. Creá tu primer hábito para empezar.'
      : 'Simple, fast, and distraction-free. Create your first habit to begin.';
  String get showArchived => isSpanish ? 'Ver archivados' : 'Show archived';
  String get hideArchived => isSpanish ? 'Ocultar archivados' : 'Hide archived';
  String get archivedBadge => isSpanish ? 'Archivado' : 'Archived';
  String get settings => isSpanish ? 'Ajustes' : 'Settings';
  String get today => isSpanish ? 'Hoy' : 'Today';
  String get doneToday => isSpanish ? 'Hecho hoy' : 'Done today';
  String get markToday => isSpanish ? 'Marcar hoy' : 'Mark today';
  String completedTodaySummary(int done, int total) =>
      isSpanish ? '$done de $total hoy' : '$done of $total today';
  String completedTodayCompact(int done, int total) => '$done/$total';
  String get last5Days => isSpanish ? 'Últimos 5 días' : 'Last 5 days';
  String get homeViewTooltip => isSpanish ? 'Portada' : 'Home';
  String get gridViewTooltip =>
      isSpanish ? 'Hábito por hábito' : 'Habit heatmaps';
  String get quickViewTooltip =>
      isSpanish ? 'Vista rápida (5 días)' : 'Quick 5-day view';
  String get todayProgressTitle =>
      isSpanish ? 'Progreso de hoy' : 'Today’s progress';
  String get allDoneToday =>
      isSpanish ? '¡Todo listo por hoy!' : 'All done for today!';
  String get average30Days => isSpanish ? 'Promedio 30d' : '30d average';
  String get topActiveStreak => isSpanish ? 'Mayor racha' : 'Top streak';
  String get viewHeatmapsLink =>
      isSpanish ? 'Ver grillas hábito por hábito' : 'View habit heatmaps';
  String get thisMonth => isSpanish ? 'Este mes' : 'This month';
  String get bestWeekdayLabel => isSpanish ? 'Mejor día' : 'Best day';
  String get weekdayConsistency =>
      isSpanish ? 'Consistencia por día' : 'By day of week';
  String habitsCountLabel(int count) => isSpanish
      ? '$count ${count == 1 ? 'HÁBITO' : 'HÁBITOS'}'
      : '$count ${count == 1 ? 'HABIT' : 'HABITS'}';

  // Frequency labels
  String get daily => isSpanish ? 'Diario' : 'Daily';
  String get specificDays => isSpanish ? 'Por días' : 'Weekdays';
  String get weeklyGoal => isSpanish ? 'Semanal' : 'Weekly';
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
  String get soundEffectsLabel =>
      isSpanish ? 'Sonido táctil al marcar' : 'Tactile click sound';
  String get soundEffectsSubtitle => isSpanish
      ? 'Clic mecánico suave al completar o desmarcar un hábito'
      : 'Crisp mechanical click when checking or unchecking a habit';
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
  String get signInShort => isSpanish ? 'Iniciar sesión' : 'Sign in';
  String get keepSignedInLabel =>
      isSpanish ? 'Mantener la sesión iniciada' : 'Keep me signed in';
  String get homeTooltip => isSpanish ? 'Ir al inicio' : 'Go to home';
  String get syncingCloudData =>
      isSpanish ? 'Sincronizando tus hábitos...' : 'Syncing your habits...';
  String pendingSyncTooltip(int count) => isSpanish
      ? '$count cambio${count == 1 ? '' : 's'} pendiente${count == 1 ? '' : 's'} de sincronizar (tocar para reintentar)'
      : '$count pending change${count == 1 ? '' : 's'} to sync (tap to retry)';
  String get reorderHabitsTitle =>
      isSpanish ? 'Ordenar hábitos' : 'Reorder habits';
  String get reorderHabitsHint => isSpanish
      ? 'Arrastrá cada hábito para elegir el orden.'
      : 'Drag each habit to choose the order.';
  String get done => isSpanish ? 'Listo' : 'Done';
  String get advancedSecurity =>
      isSpanish ? 'Seguridad avanzada' : 'Advanced security';
  String get advancedSecuritySubtitle => isSpanish
      ? 'Contraseña, 2FA opcional y eliminación de cuenta'
      : 'Password, optional 2FA, and account deletion';
  String get deleteAccount => isSpanish ? 'Eliminar cuenta' : 'Delete account';
  String get deleteAccountConfirmTitle =>
      isSpanish ? '¿Eliminar tu cuenta?' : 'Delete your account?';
  String get deleteAccountConfirmBody => isSpanish
      ? 'Se borrarán permanentemente tu cuenta, todos tus hábitos y tu historial en la nube. Esta acción no se puede deshacer.'
      : 'This permanently deletes your account, all habits, and cloud history. This action cannot be undone.';
  String get deleteAccountSuccess => isSpanish
      ? 'Cuenta eliminada correctamente'
      : 'Account deleted successfully';
  String get deleteAccountError => isSpanish
      ? 'No se pudo eliminar la cuenta. Revisá tu conexión o intentá de nuevo.'
      : 'Could not delete your account. Check your connection and try again.';

  // Guest limit, quick onboarding guide, swipe actions & streak motivation
  String get guestLimitTitle => isSpanish
      ? 'Iniciá sesión para hábitos ilimitados'
      : 'Sign in for unlimited habits';
  String get guestLimitBody => isSpanish
      ? 'Sin cuenta podés crear hasta 2 hábitos. Iniciá sesión gratis con Google o email para sumar todos los que quieras y sincronizar entre tu celu y tu PC (tus 2 hábitos actuales se guardan automáticamente).'
      : 'You can create up to 2 habits as a guest. Sign in for free with Google or email to add unlimited habits and sync across devices (your 2 current habits are kept automatically).';
  String get notNow => isSpanish ? 'Ahora no' : 'Not now';
  String get restDayLabel => isSpanish ? 'Día libre' : 'Rest day';
  String get undo => isSpanish ? 'Deshacer' : 'Undo';
  String habitArchivedNotice(String name) =>
      isSpanish ? '"$name" archivado' : '"$name" archived';
  String habitUnarchivedNotice(String name) =>
      isSpanish ? '"$name" restaurado' : '"$name" restored';
  String get guideStep1 => isSpanish
      ? 'Creá un hábito y elegí qué días toca'
      : 'Create a habit and pick its schedule';
  String get guideStep2 => isSpanish
      ? 'Tocá el cuadrado del día cuando cumplas'
      : 'Tap a day square to mark it done';
  String get guideStep3 => isSpanish
      ? 'Tocá un hábito para ver rachas · Deslizá para archivar o borrar'
      : 'Tap a habit for streaks · Swipe to archive or delete';
  String get quickTipBanner => isSpanish
      ? 'Tocá un cuadrado para marcar · Tocá el hábito para ver rachas · Deslizá para archivar o borrar'
      : 'Tap a square to check · Tap a habit for stats · Swipe to archive or delete';
  String get perfectDayFull => isSpanish ? '¡Día completo!' : 'Perfect day!';
  String streakCompact(int count, StreakUnit unit) {
    final suffix = switch (unit) {
      StreakUnit.days => isSpanish ? 'd' : 'd',
      StreakUnit.weeks => isSpanish ? 'sem' : 'w',
    };
    return '$count$suffix';
  }

  String nextMilestoneHint(int remaining, int target, StreakUnit unit) {
    final unitWord = switch (unit) {
      StreakUnit.days =>
        isSpanish
            ? (remaining == 1 ? 'día' : 'días')
            : (remaining == 1 ? 'day' : 'days'),
      StreakUnit.weeks =>
        isSpanish
            ? (remaining == 1 ? 'semana' : 'semanas')
            : (remaining == 1 ? 'week' : 'weeks'),
    };
    final targetWord = switch (unit) {
      StreakUnit.days => isSpanish ? 'días' : 'days',
      StreakUnit.weeks => isSpanish ? 'semanas' : 'weeks',
    };
    return isSpanish
        ? 'Te faltan $remaining $unitWord para tu racha de $target $targetWord'
        : '$remaining more $unitWord to reach a $target-$targetWord streak';
  }

  String get newPersonalRecord => isSpanish
      ? '¡Estás en tu mejor racha personal!'
      : 'Personal best streak!';
  String get noArchivedTitle =>
      isSpanish ? 'No tenés hábitos archivados' : 'No archived habits';
  String get noArchivedSubtitle => isSpanish
      ? 'Deslizá un hábito hacia la izquierda y tocá Archivar para guardarlo acá sin perder su historial.'
      : 'Swipe a habit left and tap Archive to store it here without losing its history.';
  String get backToActiveHabits =>
      isSpanish ? 'Volver a mis hábitos' : 'Back to my habits';
  String get signInWithGoogle =>
      isSpanish ? 'Continuar con Google' : 'Continue with Google';
  String get signInEmail =>
      isSpanish ? 'Entrar con email' : 'Sign in with email';
  String get signUpEmail => isSpanish ? 'Crear cuenta' : 'Create account';
  String get signOut => isSpanish ? 'Cerrar sesión' : 'Sign out';
  String get emailLabel => 'Email';
  String get passwordLabel => isSpanish ? 'Contraseña' : 'Password';
  String get confirmEmailNotice => isSpanish
      ? '¡Cuenta creada! Revisá tu correo para confirmar tu cuenta y luego iniciá sesión.'
      : 'Account created! Check your inbox to confirm your email, then sign in.';
  String get signedInSuccess =>
      isSpanish ? 'Sesión iniciada correctamente' : 'Signed in successfully';
  String get forgotPassword =>
      isSpanish ? '¿Olvidaste tu contraseña?' : 'Forgot password?';
  String get passwordResetSent => isSpanish
      ? 'Te enviamos un enlace a tu correo para restablecer tu contraseña'
      : 'We sent a password reset link to your email';
  String get recoveryCodeTitle =>
      isSpanish ? 'Recuperar contraseña' : 'Reset password';
  String recoveryCodeSentTo(String email) => isSpanish
      ? 'Ingresá el código de 6 dígitos que enviamos a $email'
      : 'Enter the 6-digit code we sent to $email';
  String get recoveryCodeLabel =>
      isSpanish ? 'Código de 6 dígitos' : '6-digit code';
  String get verifyCodeAction => isSpanish ? 'Verificar código' : 'Verify code';
  String get resendCodeAction => isSpanish ? 'Reenviar código' : 'Resend code';
  String get invalidRecoveryCodeError => isSpanish
      ? 'El código es incorrecto o venció. Revisá el correo o pedí uno nuevo.'
      : 'Code is invalid or expired. Check your email or request a new one.';
  String get backToSignIn => isSpanish ? 'Volver' : 'Back';
  String get enterEmailFirst => isSpanish
      ? 'Ingresá tu email primero para recuperar la contraseña'
      : 'Enter your email first to reset your password';
  String get invalidCredentialsError => isSpanish
      ? 'Email o contraseña incorrectos'
      : 'Invalid email or password';
  String get emailNotConfirmedError => isSpanish
      ? 'Confirmá tu correo electrónico antes de iniciar sesión'
      : 'Please confirm your email address before signing in';
  String get userAlreadyExistsError => isSpanish
      ? 'Ya existe una cuenta registrada con ese email'
      : 'An account with this email already exists';
  String get rateLimitError => isSpanish
      ? 'Demasiados intentos. Esperá un momento y volvé a probar'
      : 'Too many attempts. Please wait a moment and try again';
  String get invalidEmailError => isSpanish
      ? 'Ingresá un correo electrónico válido'
      : 'Please enter a valid email address';
  String get updatePasswordTitle =>
      isSpanish ? 'Definí tu nueva contraseña' : 'Set your new password';
  String get updatePasswordSubtitle => isSpanish
      ? 'Elegí una contraseña segura para proteger tu cuenta de Tsigo.'
      : 'Choose a strong password to protect your Tsigo account.';
  String get newPasswordLabel =>
      isSpanish ? 'Nueva contraseña' : 'New password';
  String get confirmPasswordLabel =>
      isSpanish ? 'Confirmar contraseña' : 'Confirm password';
  String get passwordsDoNotMatch =>
      isSpanish ? 'Las contraseñas no coinciden' : 'Passwords do not match';
  String get saveNewPassword =>
      isSpanish ? 'Guardar nueva contraseña' : 'Save new password';
  String get passwordUpdatedSuccess => isSpanish
      ? 'Contraseña actualizada correctamente'
      : 'Password updated successfully';
  String get authLinkFailedTitle =>
      isSpanish ? 'No se pudo abrir el enlace' : 'Could not verify reset link';
  String get authLinkFailedBody => isSpanish
      ? 'El enlace venció o se abrió en el navegador interno del correo. Abrilo en el mismo navegador (Chrome o Safari) donde pediste el cambio, o solicitá un enlace nuevo desde Iniciar sesión.'
      : 'This link expired or opened inside your mail app\'s browser. Open it in the same browser (Chrome or Safari) where you requested the reset, or request a new link from Sign in.';
  String get changePassword =>
      isSpanish ? 'Cambiar contraseña' : 'Change password';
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
  String get googleCalendarTitle => isSpanish
      ? 'Programar en Google Calendar'
      : 'Schedule in Google Calendar';
  String get googleCalendarActiveSubtitle => isSpanish
      ? 'Abrí cualquier hábito para crear un bloque recurrente en Google Calendar o copiar un evento .ics (sin guardar tokens de Google).'
      : 'Open any habit to schedule a recurring block in Google Calendar or copy an .ics event (zero Google tokens stored).';
  String get startTimeLabel => isSpanish ? 'Hora de inicio' : 'Start time';
  String get durationLabel => isSpanish ? 'Duración' : 'Duration';
  String get openInGoogleCalendar =>
      isSpanish ? 'Abrir en Google Calendar' : 'Open in Google Calendar';
  String get copyIcs => isSpanish
      ? 'Descargar archivo .ics (app nativa)'
      : 'Download .ics file (native app)';
  String get icsDownloaded => isSpanish
      ? 'Archivo .ics descargado (abrilo para guardarlo en tu calendario)'
      : '.ics file downloaded (open it to save in your calendar)';
  String get calendarRepeatLabel => isSpanish ? 'Repetición' : 'Recurrence';
  String calendarRepeatYear(int year) =>
      isSpanish ? 'Todo $year' : 'All of $year';
  String get calendarRepeatForever =>
      isSpanish ? 'Sin fecha fin' : 'No end date';
  String get icsCopied => isSpanish
      ? 'Evento .ics copiado al portapapeles'
      : '.ics event copied to clipboard';
  String get calendarPrivacyNote => isSpanish
      ? 'Mínimo privilegio: abre tu calendario oficial sin pedir acceso a tu cuenta ni guardar tokens.'
      : 'Least privilege: opens your official calendar without requesting account access or storing tokens.';
  String get passwordWeak => isSpanish ? 'Contraseña débil' : 'Weak password';
  String get passwordFair =>
      isSpanish ? 'Contraseña aceptable' : 'Fair password';
  String get passwordStrong =>
      isSpanish ? 'Contraseña segura' : 'Strong password';
  String get passwordRequirements => isSpanish
      ? 'Usá al menos 10 caracteres con mayúsculas, minúsculas y un número o símbolo (o una frase de 16+ caracteres).'
      : 'Use at least 10 characters with upper/lowercase letters and a digit or symbol (or a 16+ char passphrase).';
  String get passwordTooCommon => isSpanish
      ? 'Esta contraseña es muy común; elegí otra.'
      : 'This password is too common; please choose another.';
  String get twoFactorTitle =>
      isSpanish ? 'Autenticación en dos pasos (2FA)' : 'Two-factor auth (2FA)';
  String get twoFactorOptionalSubtitle => isSpanish
      ? 'Opcional. Protegé tu cuenta con códigos de 6 dígitos (Apple Passwords o Google Authenticator).'
      : 'Optional. Protect your account with 6-digit codes (Apple Passwords or Google Authenticator).';
  String get twoFactorEnabled =>
      isSpanish ? '2FA activo en tu cuenta' : '2FA is enabled on your account';
  String get enable2fa => isSpanish ? 'Activar 2FA' : 'Enable 2FA';
  String get disable2fa => isSpanish ? 'Desactivar 2FA' : 'Disable 2FA';
  String get totpSecretLabel => isSpanish
      ? 'Agregá esta clave secreta en tu app autenticadora y luego ingresá el código de 6 dígitos:'
      : 'Add this secret key to your authenticator app, then enter the 6-digit code:';
  String get totpCodeLabel =>
      isSpanish ? 'Código de 6 dígitos' : '6-digit code';
  String get verifyAndEnable =>
      isSpanish ? 'Verificar y activar' : 'Verify & enable';
  String get twoFactorActivated =>
      isSpanish ? '2FA activado correctamente' : '2FA enabled successfully';
  String get twoFactorDisabled =>
      isSpanish ? '2FA desactivado' : '2FA disabled';

  // Onboarding (Sign-in + Integrations)
  String get onboardingWelcomeTitle =>
      isSpanish ? 'Bienvenido a Tsigo' : 'Welcome to Tsigo';
  String get onboardingWelcomeSubtitle => isSpanish
      ? 'Iniciá sesión para sincronizar tus hábitos entre tu iPhone y tu PC.'
      : 'Sign in to sync your habits across your iPhone and PC.';
  String get continueLocalMode => isSpanish
      ? 'Continuar sin cuenta (modo local)'
      : 'Continue without account (local)';
  String get startLocalMode =>
      isSpanish ? 'Empezar en modo local' : 'Start in local mode';
  String get cloudSetupHint => isSpanish
      ? 'La sincronización en la nube con Google/Email se activa al configurar Supabase.'
      : 'Cloud sync with Google/Email activates once Supabase is configured.';
  String get onboardingSyncTitle =>
      isSpanish ? 'Conectá tus apps' : 'Connect your apps';
  String get onboardingSyncSubtitle => isSpanish
      ? 'Elegí con qué herramientas querés sincronizar tus rutinas. Podés cambiarlo en Ajustes.'
      : 'Choose which tools to sync your routines with. You can change this anytime in Settings.';
  String get badgeReady => isSpanish ? 'Listo' : 'Ready';
  String get badgeSoon => isSpanish ? 'Próximamente' : 'Soon';
  String get googleCalendarDesc => isSpanish
      ? 'Bloques recurrentes en tu calendario (sin guardar tokens)'
      : 'Recurring calendar blocks (zero tokens stored)';
  String get appleCalendarDesc => isSpanish
      ? 'Eventos .ics compatibles con iPhone y Mac'
      : '.ics events compatible with iPhone & Mac';
  String get notionDesc => isSpanish
      ? 'Sincronizar tus hábitos con tu workspace de Notion'
      : 'Sync habits into your Notion workspace';
  String get slackDesc => isSpanish
      ? 'Recordatorios rápidos y resumen semanal en Slack'
      : 'Quick reminders and weekly digest in Slack';
  String get getStarted => isSpanish ? 'Empezar' : 'Get started';
  String get skipForNow => isSpanish ? 'Omitir por ahora' : 'Skip for now';
  String get connectedAppsSection =>
      isSpanish ? 'Integraciones' : 'Integrations';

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

  String fullWeekday(int isoWeekday) {
    const es = <String>[
      'Lunes',
      'Martes',
      'Miércoles',
      'Jueves',
      'Viernes',
      'Sábado',
      'Domingo',
    ];
    const en = <String>[
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    return (isSpanish ? es : en)[isoWeekday - 1];
  }

  String formatTodayHeading(int year, int month, int day, int isoWeekday) {
    final weekdayName = fullWeekday(isoWeekday);
    if (isSpanish) {
      const months = <String>[
        'enero',
        'febrero',
        'marzo',
        'abril',
        'mayo',
        'junio',
        'julio',
        'agosto',
        'septiembre',
        'octubre',
        'noviembre',
        'diciembre',
      ];
      return '$weekdayName, $day de ${months[month - 1]}';
    }
    return '$weekdayName, ${shortMonth(month)} $day';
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
