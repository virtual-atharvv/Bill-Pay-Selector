import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:vibration/vibration.dart';

import '../engine/events.dart';
import 'audio.dart';

/// Haptics abstraction so unit tests can verify pattern & duration calls.
abstract interface class HapticBackend {
  Future<void> lightTap(int durationMs);
  Future<void> vibratePattern(List<int> pattern);
}

/// Device vibration implementation using `vibration` with `HapticFeedback` fallback.
class PlatformHapticBackend implements HapticBackend {
  bool? _hasVibrator;
  bool? _hasCustom;

  Future<void> _probe() async {
    if (_hasVibrator != null) return;
    try {
      _hasVibrator = await Vibration.hasVibrator();
      _hasCustom = await Vibration.hasCustomVibrationsSupport();
    } catch (_) {
      _hasVibrator = false;
      _hasCustom = false;
    }
  }

  @override
  Future<void> lightTap(int durationMs) async {
    await _probe();
    if (_hasVibrator == true) {
      try {
        await Vibration.vibrate(duration: durationMs);
        return;
      } catch (_) {}
    }
    try {
      await HapticFeedback.lightImpact();
    } catch (_) {}
  }

  @override
  Future<void> vibratePattern(List<int> pattern) async {
    await _probe();
    if (_hasVibrator == true && _hasCustom == true) {
      try {
        await Vibration.vibrate(pattern: pattern);
        return;
      } catch (_) {}
    } else if (_hasVibrator == true) {
      try {
        await Vibration.vibrate(duration: 120);
        return;
      } catch (_) {}
    }
    try {
      await HapticFeedback.heavyImpact();
    } catch (_) {}
  }
}

/// Coordinates audio and haptic feedback for [EngineEvent]s (§7).
class Sensory {
  Sensory({
    required this.audio,
    required this.haptics,
    this.soundEnabled = true,
    this.hapticsEnabled = true,
    math.Random? rng,
  }) : _rng = rng ?? math.Random();

  static const List<double> _pentatonicRates = <double>[
    1.0,
    1.12246, // 9/8
    1.25992, // 5/4
    1.49831, // 3/2
    1.68179, // 5/3
  ];

  final AudioBackend audio;
  final HapticBackend haptics;
  final math.Random _rng;
  bool soundEnabled;
  bool hapticsEnabled;

  void setSoundEnabled(bool enabled) {
    soundEnabled = enabled;
    if (!enabled) {
      audio.stopRiser();
    }
  }

  void setHapticsEnabled(bool enabled) {
    hapticsEnabled = enabled;
  }

  void updateHoldProgress(double progress, {required bool active}) {
    if (!soundEnabled || !active) {
      audio.stopRiser();
      return;
    }
    audio.updateRiser(progress, true);
  }

  /// Single switch over the sealed [EngineEvent] hierarchy (§7).
  void handle(EngineEvent event) {
    switch (event) {
      case FingerAdded(:final count):
        if (soundEnabled) {
          audio.playSfx('down', volume: 0.75, speed: 1.0 + 0.06 * count);
        }
        if (hapticsEnabled) {
          haptics.lightTap(15);
        }
      case HopStarted():
        audio.stopRiser();
        if (soundEnabled) {
          audio.playSfx('whoosh', volume: 0.7);
        }
        if (hapticsEnabled) {
          haptics.lightTap(30);
        }
      case Hopped(:final step):
        if (soundEnabled) {
          final rate = _pentatonicRates[_rng.nextInt(_pentatonicRates.length)];
          audio.playSfx('tick', volume: 0.65, speed: rate);
        }
        if (hapticsEnabled && step.isEven) {
          haptics.lightTap(8);
        }
      case Locked():
        audio.stopRiser();
        if (soundEnabled) {
          audio.playSfx('boom', volume: 0.9);
        }
        if (hapticsEnabled) {
          haptics.vibratePattern(const [0, 60, 40, 60, 40, 300]);
        }
      case RoundCancelled():
        audio.stopRiser();
        if (soundEnabled) {
          audio.playSfx('cancel', volume: 0.6);
        }
        if (hapticsEnabled) {
          haptics.lightTap(80);
        }
      case RoundReset():
        audio.stopRiser();
      case Rejected():
        if (hapticsEnabled) {
          haptics.lightTap(20);
        }
      case ElimStarted():
        audio.stopRiser();
        if (soundEnabled) {
          audio.playSfx('whoosh', volume: 0.7);
        }
      case Eliminated():
        if (soundEnabled) {
          audio.playSfx('pop', volume: 0.8);
        }
        if (hapticsEnabled) {
          haptics.lightTap(40);
        }
      case DuelHeartbeat():
        if (soundEnabled) {
          audio.playSfx('thump', volume: 0.85);
        }
        if (hapticsEnabled) {
          haptics.vibratePattern(const [0, 20, 80, 20]);
        }
      case Beat():
        break;
    }
  }
}
