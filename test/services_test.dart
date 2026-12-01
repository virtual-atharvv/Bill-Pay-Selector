import 'dart:math' as math;

import 'package:billpay/engine/events.dart';
import 'package:billpay/engine/game_config.dart';
import 'package:billpay/engine/game_engine.dart';
import 'package:billpay/services/ads.dart';
import 'package:billpay/services/audio.dart';
import 'package:billpay/services/prefs.dart';
import 'package:billpay/services/sensory.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAudio implements AudioBackend {
  final List<(String, double, double)> plays = [];
  final List<(double, bool)> risers = [];
  int stopRiserCalls = 0;

  @override
  Future<void> init() async {}

  @override
  void playSfx(String name, {double volume = 1.0, double speed = 1.0}) {
    plays.add((name, volume, speed));
  }

  @override
  void updateRiser(double progress, bool active) {
    risers.add((progress, active));
  }

  @override
  void stopRiser() {
    stopRiserCalls++;
  }

  @override
  Future<void> dispose() async {}
}

class _FakeHaptics implements HapticBackend {
  final List<int> taps = [];
  final List<List<int>> patterns = [];

  @override
  Future<void> lightTap(int durationMs) async => taps.add(durationMs);

  @override
  Future<void> vibratePattern(List<int> pattern) async =>
      patterns.add(pattern);
}

void main() {
  group('Sensory mapping (§7)', () {
    test('maps every EngineEvent to expected sound and haptic', () {
      final audio = _FakeAudio();
      final haptics = _FakeHaptics();
      final sensory = Sensory(
        audio: audio,
        haptics: haptics,
        rng: math.Random(1),
      );

      sensory.handle(const FingerAdded(3));
      expect(audio.plays.last.$1, 'down');
      expect(audio.plays.last.$3, closeTo(1.18, 0.001));
      expect(haptics.taps.last, 15);

      sensory.handle(const HopStarted());
      expect(audio.plays.last.$1, 'whoosh');
      expect(haptics.taps.last, 30);

      // Odd hop -> no haptic; even hop -> 8ms haptic
      sensory.handle(const Hopped(1));
      expect(audio.plays.last.$1, 'tick');
      expect(haptics.taps.length, 2);

      sensory.handle(const Hopped(2));
      expect(audio.plays.last.$1, 'tick');
      expect(haptics.taps.last, 8);

      sensory.handle(const Locked(1));
      expect(audio.plays.last.$1, 'boom');
      expect(haptics.patterns.last, const [0, 60, 40, 60, 40, 300]);

      sensory.handle(const RoundCancelled());
      expect(audio.plays.last.$1, 'cancel');
      expect(haptics.taps.last, 80);

      sensory.handle(const Rejected());
      expect(haptics.taps.last, 20);

      sensory.handle(const Eliminated(1, 2));
      expect(audio.plays.last.$1, 'pop');
      expect(haptics.taps.last, 40);

      sensory.handle(const DuelHeartbeat());
      expect(audio.plays.last.$1, 'thump');
      expect(haptics.patterns.last, const [0, 20, 80, 20]);

      final playsBeforeBeat = audio.plays.length;
      final tapsBeforeBeat = haptics.taps.length;
      sensory.handle(const Beat(2));
      expect(audio.plays.length, playsBeforeBeat);
      expect(haptics.taps.length, tapsBeforeBeat);
    });

    test('respects sound and haptics toggles', () {
      final audio = _FakeAudio();
      final haptics = _FakeHaptics();
      final sensory = Sensory(
        audio: audio,
        haptics: haptics,
        soundEnabled: false,
        hapticsEnabled: false,
      );

      sensory.handle(const FingerAdded(1));
      sensory.handle(const Locked(1));
      expect(audio.plays, isEmpty);
      expect(haptics.taps, isEmpty);
      expect(haptics.patterns, isEmpty);
    });
  });

  group('PrefsService persistence & midnight rollover (§8)', () {
    test('persists toggles, mode, locale, and resets roundsToday at midnight', () async {
      SharedPreferences.setMockInitialValues({});
      var currentNow = DateTime(2026, 12, 1, 23, 55);
      final prefs = await PrefsService.load(now: () => currentNow);

      expect(prefs.sound, isTrue);
      expect(prefs.haptics, isTrue);
      expect(prefs.mode, GameMode.hopAndLock);
      expect(prefs.localeCode, 'hi');
      expect(prefs.roundsToday, 0);

      await prefs.setSound(false);
      await prefs.setHaptics(false);
      await prefs.setMode(GameMode.elimination);
      await prefs.setLocaleCode('en');
      await prefs.recordCompletedRound();
      await prefs.recordCompletedRound();
      expect(prefs.roundsToday, 2);
      expect(prefs.roundsSinceAd, 2);

      // Simulate restart on same day
      final reloaded = await PrefsService.load(now: () => currentNow);
      expect(reloaded.sound, isFalse);
      expect(reloaded.haptics, isFalse);
      expect(reloaded.mode, GameMode.elimination);
      expect(reloaded.localeCode, 'en');
      expect(reloaded.roundsToday, 2);

      // Advance past midnight -> roundsToday resets to 0
      currentNow = DateTime(2026, 12, 2, 0, 5);
      expect(reloaded.roundsToday, 0);
    });
  });

  group('AdsService interstitial frequency caps (§9)', () {
    test('allows interstitial only when idle, >=3 rounds, >=90s elapsed', () {
      expect(
        AdsService.isInterstitialEligible(
          phase: Phase.hop,
          roundsSinceAd: 5,
          lastInterstitialMs: 0,
          nowEpochMs: 200000,
        ),
        isFalse,
      );
      expect(
        AdsService.isInterstitialEligible(
          phase: Phase.idle,
          roundsSinceAd: 2,
          lastInterstitialMs: 0,
          nowEpochMs: 200000,
        ),
        isFalse,
      );
      expect(
        AdsService.isInterstitialEligible(
          phase: Phase.idle,
          roundsSinceAd: 3,
          lastInterstitialMs: 150000,
          nowEpochMs: 200000,
        ),
        isFalse,
      );
      expect(
        AdsService.isInterstitialEligible(
          phase: Phase.idle,
          roundsSinceAd: 3,
          lastInterstitialMs: 100000,
          nowEpochMs: 190000,
        ),
        isTrue,
      );
    });
  });
}
