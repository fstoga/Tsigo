import 'dart:async';

import 'package:flutter/services.dart';
import 'package:web/web.dart' as web;

/// Zero-asset Web Audio API synthesizer producing a crisp tactile mechanical
/// click on habit check/uncheck (works instantaneously on iPhone Safari PWA,
/// Android Chrome, and Desktop without downloading audio files).
abstract final class SoundEffects {
  static web.AudioContext? _ctx;

  static web.AudioContext? _ensureContext() {
    try {
      final ctx = _ctx ??= web.AudioContext();
      if (ctx.state == 'suspended') {
        ctx.resume();
      }
      return ctx;
    } on Object {
      return null;
    }
  }

  /// Crisp mechanical switch click (1100 Hz -> 260 Hz triangle sweep in 32 ms).
  static void playCheck({required bool enabled}) {
    unawaited(HapticFeedback.lightImpact());
    if (!enabled) return;
    final ctx = _ensureContext();
    if (ctx == null) return;

    try {
      final now = ctx.currentTime;
      final osc = ctx.createOscillator();
      final gain = ctx.createGain();
      osc.type = 'triangle';
      osc.frequency.setValueAtTime(1100, now);
      osc.frequency.exponentialRampToValueAtTime(260, now + 0.032);
      gain.gain.setValueAtTime(0.22, now);
      gain.gain.exponentialRampToValueAtTime(0.001, now + 0.038);
      osc.connect(gain);
      gain.connect(ctx.destination);
      osc.start(now);
      osc.stop(now + 0.045);
    } on Object {
      // Ignore audio errors when browser policy blocks autoplay.
    }
  }

  /// Softer muted tick when unchecking a habit.
  static void playUncheck({required bool enabled}) {
    unawaited(HapticFeedback.selectionClick());
    if (!enabled) return;
    final ctx = _ensureContext();
    if (ctx == null) return;

    try {
      final now = ctx.currentTime;
      final osc = ctx.createOscillator();
      final gain = ctx.createGain();
      osc.type = 'triangle';
      osc.frequency.setValueAtTime(520, now);
      osc.frequency.exponentialRampToValueAtTime(180, now + 0.045);
      gain.gain.setValueAtTime(0.10, now);
      gain.gain.exponentialRampToValueAtTime(0.001, now + 0.055);
      osc.connect(gain);
      gain.connect(ctx.destination);
      osc.start(now);
      osc.stop(now + 0.065);
    } on Object {
      // Ignore audio errors when browser policy blocks autoplay.
    }
  }
}
