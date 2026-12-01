import 'package:flutter/foundation.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

/// Sound playback abstraction so tests can verify event->sound mapping.
abstract interface class AudioBackend {
  Future<void> init();
  void playSfx(String name, {double volume = 1.0, double speed = 1.0});
  void updateRiser(double progress, bool active);
  void stopRiser();
  Future<void> dispose();
}

/// Low-latency SoLoud implementation loading WAV assets into memory (§7).
class SoLoudAudioBackend implements AudioBackend {
  static const Map<String, String> _assets = {
    'down': 'assets/sfx/down.wav',
    'tick': 'assets/sfx/tick.wav',
    'boom': 'assets/sfx/boom.wav',
    'cancel': 'assets/sfx/cancel.wav',
    'pop': 'assets/sfx/pop.wav',
    'thump': 'assets/sfx/thump.wav',
    'riser': 'assets/sfx/riser.wav',
    'whoosh': 'assets/sfx/whoosh.wav',
  };

  final Map<String, AudioSource> _sources = {};
  SoundHandle? _riserHandle;
  bool _ready = false;
  bool _disposed = false;

  @override
  Future<void> init() async {
    if (_ready || _disposed) return;
    try {
      final soloud = SoLoud.instance;
      if (!soloud.isInitialized) {
        await soloud.init(lowLatency: true);
      }
      for (final entry in _assets.entries) {
        _sources[entry.key] = await soloud.loadAsset(
          entry.value,
          mode: LoadMode.memory,
        );
      }
      _ready = true;
    } catch (e, st) {
      debugPrint('Audio init skipped: $e\n$st');
    }
  }

  @override
  void playSfx(String name, {double volume = 1.0, double speed = 1.0}) {
    if (!_ready || _disposed) return;
    final src = _sources[name];
    if (src == null) return;
    try {
      SoLoud.instance.play(src, volume: volume, scale: speed);
    } catch (e) {
      debugPrint('Audio play error ($name): $e');
    }
  }

  @override
  void updateRiser(double progress, bool active) {
    if (!_ready || _disposed) return;
    if (!active || progress <= 0.0) {
      stopRiser();
      return;
    }
    final src = _sources['riser'];
    if (src == null) return;
    final vol = (0.08 + 0.35 * progress).clamp(0.0, 1.0).toDouble();
    final spd = (0.85 + 0.65 * progress).clamp(0.5, 2.0).toDouble();
    try {
      if (_riserHandle == null) {
        _riserHandle = SoLoud.instance.play(
          src,
          volume: vol,
          scale: spd,
          looping: true,
        );
      } else {
        SoLoud.instance.setVolume(_riserHandle!, vol);
        SoLoud.instance.setRelativePlaySpeed(_riserHandle!, spd);
      }
    } catch (e) {
      debugPrint('Audio riser error: $e');
      _riserHandle = null;
    }
  }

  @override
  void stopRiser() {
    final h = _riserHandle;
    if (h == null) return;
    _riserHandle = null;
    try {
      if (SoLoud.instance.isInitialized) {
        SoLoud.instance.stop(h);
      }
    } catch (_) {}
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    stopRiser();
    try {
      if (SoLoud.instance.isInitialized) {
        await SoLoud.instance.disposeAllSources();
      }
    } catch (_) {}
    _sources.clear();
    _ready = false;
  }
}
