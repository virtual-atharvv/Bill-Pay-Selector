import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../core/easing.dart';
import '../core/palette.dart';
import '../core/tokens.dart';
import '../engine/finger.dart';
import '../engine/game_engine.dart';
import 'effects_layer.dart';

/// CustomPainter rendering concentric segmented neon rings and choreography
/// without per-frame object allocations (except the hot/winner halo shader).
class ArenaPainter extends CustomPainter {
  ArenaPainter({required this.engine, required this.fx, required this.clock})
    : super(repaint: clock);

  final GameEngine engine;
  final EffectsLayer fx;
  final ValueListenable<double> clock;

  final Map<int, double> _rot = {};
  final Map<int, MaskFilter> _blurs = {};
  final List<Finger> _drawOrder = [];
  final Paint _p = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..blendMode = BlendMode.plus;
  final Paint _haloPaint = Paint()..blendMode = BlendMode.plus;
  double _last = 0;

  MaskFilter _blur(double sigma) => _blurs.putIfAbsent(
    (sigma * 4).round(),
    () => MaskFilter.blur(BlurStyle.normal, sigma),
  );

  /// Base outer ring radius scaled by [kRingScale] (§3.3).
  @visibleForTesting
  static double computeBaseRadius(double shortestSide) =>
      (shortestSide * 0.14).clamp(44.0, 64.0).toDouble() * kRingScale;

  /// Safety cap preventing winner swell from exceeding narrow phone screens.
  @visibleForTesting
  static double clampWinnerRadius(double radius, double shortestSide) =>
      math.min(radius, shortestSide * 0.46);

  @override
  void paint(Canvas canvas, Size size) {
    final now = clock.value;
    final dt = (now - _last).clamp(0.0, 50.0).toDouble();
    _last = now;
    final shortestSide = size.shortestSide;
    final base = computeBaseRadius(shortestSide);

    // Draw newest fingers first so newer rings appear beneath older ones (§4.5).
    _drawOrder
      ..clear()
      ..addAll(engine.fingers.values);
    for (var i = _drawOrder.length - 1; i >= 0; i--) {
      final f = _drawOrder[i];
      final age = now - f.bornMs - engine.cfg.spawnDebounceMs;
      if (age >= 0) {
        _finger(canvas, f, age, now, dt, base, shortestSide);
      }
    }

    if (engine.fingers.isEmpty && _rot.isNotEmpty) {
      _rot.clear();
    }

    fx.paint(canvas, now, base, size);
  }

  void _finger(
    Canvas c,
    Finger f,
    double age,
    double now,
    double dt,
    double base,
    double shortestSide,
  ) {
    final e = engine;
    final cfg = e.cfg;
    final sc = easeOutBack((age / 240.0).clamp(0.0, 1.0).toDouble());
    var r = base * sc;
    var a = (sc * 1.4).clamp(0.0, 1.0).toDouble();
    var color = Palette.finger[f.colorIndex];
    var k = 1.0;
    var w = 3.2 * kRingScale;
    var halo = false;

    final speed =
        1.0 +
        (e.phase == Phase.gather ? 3.0 * e.holdProgress : 0.0) +
        (e.phase == Phase.hop ? (e.duel ? 5.0 : 4.0) : 0.0);
    var rot = (_rot[f.id] ?? f.id * 0.7) + dt * 0.0012 * speed;
    _rot[f.id] = rot;

    final cs = e.collapseStart[f.id];
    if (cs != null) {
      // Eliminated circle collapsing (380ms) -> gone for the rest of the round (§3.4b).
      final t = ((now - cs) / cfg.collapseMs).clamp(0.0, 1.0).toDouble();
      if (t >= 1.0) return;
      r *= 1.0 - t * t * t;
      a *= 1.0 - t;
      k = 1.5;
      color = Color.lerp(
        color,
        const Color(0xFFFFFFFF),
        (t / 0.4).clamp(0.0, 1.0),
      )!;
      rot += dt * 0.0012 * 5.0;
      _rot[f.id] = rot;
    } else if (e.phase == Phase.hop) {
      final pulse = e.pulseAt(now);
      if (pulse != 0.0) {
        r *= 1.0 + pulse;
        if (e.isBeatStage && pulse > 0.0) {
          k *= 1.0 + 0.3 * (pulse / 0.08).clamp(0.0, 1.0);
        }
      }
      if (f.id == e.hotId) {
        color = Palette.hot;
        k = 1.9;
        w = 4.2 * kRingScale;
        halo = true;
        r *= 1.10 + 0.04 * math.sin(now / 40.0);
      }
    } else if (e.phase == Phase.lock) {
      final lt = now - e.lockedAtMs;
      if (f.id == e.winnerId) {
        final t = (lt / cfg.swellMs).clamp(0.0, 1.0).toDouble();
        r = clampWinnerRadius(
          r * (1.0 + 1.1 * easeOutBack(t) + 0.03 * math.sin(now / 90.0)),
          shortestSide,
        );
        color = Palette.winner;
        k = 2.4;
        w = 5.5 * kRingScale;
        halo = true;
      } else if (cfg.dimInsteadOfHide) {
        a *= 0.35;
      } else {
        a *= lt < cfg.nonWinnerFadeDelayMs
            ? 1.0
            : (1.0 - (lt - cfg.nonWinnerFadeDelayMs) / cfg.nonWinnerFadeMs)
                  .clamp(0.0, 1.0)
                  .toDouble();
        if (a <= 0.01) return;
      }
    }

    c.save();
    c.translate(f.pos.dx, f.pos.dy);
    if (halo) {
      final hr = r * 1.15;
      _haloPaint.shader = ui.Gradient.radial(Offset.zero, hr, [
        color.withValues(alpha: 0.67 * a),
        color.withValues(alpha: 0.0),
      ]);
      c.drawCircle(Offset.zero, hr, _haloPaint);
    }
    _ring(c, r, w, color, a, rot, 3, 9.0 * kRingScale * k);
    _ring(c, r * 0.72, w * 0.8, color, a, -rot * 1.6, 5, 7.0 * kRingScale * k);
    _ring(
      c,
      r * 0.46,
      w * 0.6,
      color,
      a * 0.8,
      rot * 2.4,
      2,
      5.5 * kRingScale * k,
    );
    c.restore();
  }

  void _ring(
    Canvas c,
    double r,
    double w,
    Color col,
    double a,
    double rot,
    int n,
    double sigma,
  ) {
    if (r <= 0.5) return;
    final rect = Rect.fromCircle(center: Offset.zero, radius: r);
    final seg = 2.0 * math.pi / n;
    final sweep = seg * 0.62;
    _p
      ..color = col.withValues(alpha: a * 0.55)
      ..strokeWidth = w * 2.2
      ..maskFilter = _blur(sigma);
    for (var i = 0; i < n; i++) {
      c.drawArc(rect, rot + i * seg, sweep, false, _p);
    }
    _p
      ..color = col.withValues(alpha: a)
      ..strokeWidth = w
      ..maskFilter = null;
    for (var i = 0; i < n; i++) {
      c.drawArc(rect, rot + i * seg, sweep, false, _p);
    }
  }

  @override
  bool shouldRepaint(ArenaPainter oldDelegate) =>
      oldDelegate.engine != engine || oldDelegate.fx != fx;
}
