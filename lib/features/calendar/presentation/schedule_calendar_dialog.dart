import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tsigo/app/providers/settings_provider.dart';
import 'package:tsigo/app/theme.dart';
import 'package:tsigo/core/date/calendar_date.dart';
import 'package:tsigo/features/calendar/data/ics_downloader.dart';
import 'package:tsigo/features/calendar/domain/calendar_schedule.dart';
import 'package:tsigo/features/calendar/domain/google_calendar_link_builder.dart';
import 'package:tsigo/features/habits/domain/entities/habit.dart';
import 'package:tsigo/features/habits/presentation/providers/habit_providers.dart';
import 'package:url_launcher/url_launcher.dart';

/// Modal allowing the user to schedule a recurring habit block in Google
/// Calendar (via least-privilege official URL) or copy an RFC-5545 `.ics` event
/// for Apple Calendar / Outlook.
class ScheduleCalendarDialog extends ConsumerStatefulWidget {
  const ScheduleCalendarDialog({super.key, required this.habit});

  final Habit habit;

  static Future<void> show(BuildContext context, {required Habit habit}) {
    return showDialog<void>(
      context: context,
      builder: (context) => ScheduleCalendarDialog(habit: habit),
    );
  }

  @override
  ConsumerState<ScheduleCalendarDialog> createState() =>
      _ScheduleCalendarDialogState();
}

class _ScheduleCalendarDialogState
    extends ConsumerState<ScheduleCalendarDialog> {
  static const List<int> _durationOptions = <int>[15, 30, 45, 60, 90];

  TimeOfDay _startTime = const TimeOfDay(hour: 19, minute: 0);
  int _durationMinutes = 30;
  bool _currentYearOnly = true;

  CalendarDate? _resolveUntilDate() {
    if (!_currentYearOnly) return null;
    final today = ref.read(todayProvider);
    return CalendarDate(today.year, 12, 31);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _startTime,
    );
    if (picked != null && mounted) {
      setState(() => _startTime = picked);
    }
  }

  CalendarSchedule _buildSchedule() {
    final today = ref.read(todayProvider);
    final startDate = GoogleCalendarLinkBuilder.nextScheduledDate(
      widget.habit.frequency,
      today,
    );
    return CalendarSchedule(
      startDate: startDate,
      startHour: _startTime.hour,
      startMinute: _startTime.minute,
      durationMinutes: _durationMinutes,
    );
  }

  Future<void> _openGoogleCalendar() async {
    final uri = GoogleCalendarLinkBuilder.buildGoogleCalendarUrl(
      habit: widget.habit,
      schedule: _buildSchedule(),
      untilDate: _resolveUntilDate(),
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _downloadOrCopyIcs() async {
    final strings = ref.read(appStringsProvider);
    final ics = GoogleCalendarLinkBuilder.buildIcsEvent(
      habit: widget.habit,
      schedule: _buildSchedule(),
      untilDate: _resolveUntilDate(),
    );
    final safeSlug = widget.habit.name
        .toLowerCase()
        .replaceAll(RegExp('[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-|-$'), '');
    final filename = '${safeSlug.isEmpty ? 'tsigo-habit' : safeSlug}.ics';
    final downloaded = IcsDownloader.download(
      filename: filename,
      icsContent: ics,
    );
    if (!downloaded) {
      await Clipboard.setData(ClipboardData(text: ics));
    }
    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(downloaded ? strings.icsDownloaded : strings.icsCopied),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final tokens = context.tsigoColors;
    final accent = Color(widget.habit.colorValue);
    final today = ref.watch(todayProvider);
    final rrule = GoogleCalendarLinkBuilder.buildRRule(
      widget.habit.frequency,
      untilDate: _currentYearOnly ? CalendarDate(today.year, 12, 31) : null,
    );
    final formattedTime =
        '${_startTime.hour.toString().padLeft(2, '0')}:'
        '${_startTime.minute.toString().padLeft(2, '0')}';

    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.calendar_month_rounded, color: accent),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      strings.googleCalendarTitle,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: tokens.emptyTile.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: tokens.cardBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.habit.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      strings.describeFrequency(widget.habit.frequency),
                      style: TextStyle(fontSize: 12, color: tokens.mutedText),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      rrule,
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 11,
                        color: accent,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      strings.startTimeLabel,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: tokens.mutedText,
                      ),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => unawaited(_pickTime()),
                    icon: const Icon(Icons.schedule_rounded, size: 18),
                    label: Text(formattedTime),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                strings.durationLabel,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: tokens.mutedText,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final minutes in _durationOptions)
                    ChoiceChip(
                      label: Text('${minutes}m'),
                      selected: _durationMinutes == minutes,
                      selectedColor: accent.withValues(alpha: 0.22),
                      backgroundColor: tokens.cardElevated,
                      checkmarkColor: accent,
                      side: BorderSide(
                        color: _durationMinutes == minutes
                            ? accent
                            : tokens.cardBorder,
                      ),
                      labelStyle: TextStyle(
                        fontWeight: _durationMinutes == minutes
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: _durationMinutes == minutes
                            ? accent
                            : Theme.of(context).colorScheme.onSurface,
                      ),
                      onSelected: (_) =>
                          setState(() => _durationMinutes = minutes),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                strings.calendarRepeatLabel,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: tokens.mutedText,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: Text(strings.calendarRepeatYear(today.year)),
                    selected: _currentYearOnly,
                    selectedColor: accent.withValues(alpha: 0.22),
                    backgroundColor: tokens.cardElevated,
                    checkmarkColor: accent,
                    side: BorderSide(
                      color: _currentYearOnly ? accent : tokens.cardBorder,
                    ),
                    onSelected: (_) => setState(() => _currentYearOnly = true),
                  ),
                  ChoiceChip(
                    label: Text(strings.calendarRepeatForever),
                    selected: !_currentYearOnly,
                    selectedColor: accent.withValues(alpha: 0.22),
                    backgroundColor: tokens.cardElevated,
                    checkmarkColor: accent,
                    side: BorderSide(
                      color: !_currentYearOnly ? accent : tokens.cardBorder,
                    ),
                    onSelected: (_) => setState(() => _currentYearOnly = false),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.verified_user_outlined,
                    size: 16,
                    color: tokens.mutedText,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      strings.calendarPrivacyNote,
                      style: TextStyle(fontSize: 12, color: tokens.mutedText),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  key: const Key('open-gcal-button'),
                  onPressed: () => unawaited(_openGoogleCalendar()),
                  style: FilledButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor: const Color(0xFF0B0E14),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                  icon: const Icon(Icons.open_in_new_rounded, size: 18),
                  label: Text(strings.openInGoogleCalendar),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  key: const Key('copy-ics-button'),
                  onPressed: () => unawaited(_downloadOrCopyIcs()),
                  icon: const Icon(Icons.download_rounded, size: 17),
                  label: Text(strings.copyIcs),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
