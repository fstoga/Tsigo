import 'dart:async';

import 'package:flutter/services.dart';

/// Native/test fallback using subtle system click + haptic feedback.
abstract final class SoundEffects {
  static void playCheck({required bool enabled}) {
    unawaited(HapticFeedback.lightImpact());
    if (!enabled) return;
    unawaited(SystemSound.play(SystemSoundType.click));
  }

  static void playUncheck({required bool enabled}) {
    unawaited(HapticFeedback.selectionClick());
    if (!enabled) return;
    unawaited(SystemSound.play(SystemSoundType.click));
  }
}
