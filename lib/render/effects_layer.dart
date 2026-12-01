import 'dart:math' as math;
import 'dart:ui';

import '../core/palette.dart';

/// Pooled shockwave + spark particle renderer (zero per-frame allocations).
class EffectsLayer {
  EffectsLayer({this.enabled = true});

  bool enabled;
  final _rnd = math.Random();
  final List<_Spark> _sparks = List.generate(128, (_) => _Spark());
  double _waveAt = -1;
  Offset _wave = Offset.zero;
  final Paint _p = Paint()..blendMode = BlendMode.plus;
  final MaskFilter _waveBlur = const MaskFilter.blur(BlurStyle.normal, 12);

  /// Finale burst at winner lock: 1 shockwave + 70 sparks (§3.4).
  void burst(Offset at, double now) {
    if (!enabled) return;
    _waveAt = now;
    _wave = at;
    _spawnSparks(
      at: at,
      now: now,
      count: 70,
      speedMin: 0.15,
      speedRange: 0.45,
      lifeMin: 700,
      lifeRange: 700,
      fixedColor: null,
    );
  }

  /// Elimination collapse puff: 24 sparks in the circle's own colour (§3.4b).
  void puff(Offset at, Color color, double now) {
    if (!enabled) return;
    _spawnSparks(
      at: at,
      now: now,
      count: 24,
      speedMin: 0.08,
      speedRange: 0.20,
      lifeMin: 400,
      lifeRange: 400,
      fixedColor: color,
    );
  }

  void clear() {
    _waveAt = -1;
    for (final s in _sparks) {
      s.alive = false;
    }
  }

  void _spawnSparks({
    required Offset at,
    required double now,
    required int count,
    required double speedMin,
    required double speedRange,
    required double lifeMin,
    required double lifeRange,
    required Color? fixedColor,
  }) {
    var spawned = 0;
    for (final s in _sparks) {
      if (s.alive) continue;
      if (spawned++ == count) break;
      _initSpark(s, at, now, speedMin, speedRange, lifeMin, lifeRange, fixedColor);
    }
    // Recycle oldest slots if the pool was full.
    if (spawned < count) {
      for (final s in _sparks) {
        if (spawned++ >= count) break;
        _initSpark(s, at, now, speedMin, speedRange, lifeMin, lifeRange, fixedColor);
      }
    }
  }

  void _initSpark(
    _Spark s,
    Offset at,
    double now,
    double speedMin,
    double speedRange,
    double lifeMin,
    double lifeRange,
    Color? fixedColor,
  ) {
    final a = _rnd.nextDouble() * math.pi * 2.0;
    final v = speedMin + _rnd.nextDouble() * speedRange;
    final k = _rnd.nextDouble();
    s.x = at.dx;
    s.y = at.dy;
    s.vx = math.cos(a) * v;
    s.vy = math.sin(a) * v;
    s.born = now;
    s.life = lifeMin + _rnd.nextDouble() * lifeRange;
    s.alive = true;
    s.color =
        fixedColor ??
        (k < 0.5
            ? Palette.hot
            : (k < 0.75 ? const Color(0xFFFF9EC0) : const Color(0xFFFFFFFF)));
  }

  void paint(Canvas c, double now, double base, Size size) {
    if (!enabled) return;
    if (_waveAt >= 0) {
      final p = (now - _waveAt) / 900.0;
      if (p >= 1.0) {
        _waveAt = -1;
      } else if (p >= 0.0) {
        _p
          ..style = PaintingStyle.stroke
          ..color = Palette.shock.withValues(alpha: 1.0 - p)
          ..strokeWidth = 4.0 * (1.0 - p) + 1.0
          ..maskFilter = _waveBlur;
        c.drawCircle(
          _wave,
          base * 2.0 + p * 0.6 * math.max(size.width, size.height),
          _p,
        );
      }
    }
    _p
      ..style = PaintingStyle.fill
      ..maskFilter = null;
    for (final s in _sparks) {
      if (!s.alive) continue;
      final age = now - s.born;
      final t = age / s.life;
      if (t >= 1.0) {
        s.alive = false;
        continue;
      }
      if (t < 0.0) continue;
      _p.color = s.color.withValues(alpha: 1.0 - t);
      c.drawCircle(
        Offset(s.x + s.vx * age, s.y + s.vy * age),
        3.0 * (1.0 - t) + 0.5,
        _p,
      );
    }
  }
}

class _Spark {
  double x = 0;
  double y = 0;
  double vx = 0;
  double vy = 0;
  double born = 0;
  double life = 1;
  Color color = Palette.hot;
  bool alive = false;
}
