import 'dart:ui';

import 'package:billpay/core/rng.dart';
import 'package:billpay/core/tokens.dart';
import 'package:billpay/engine/game_config.dart';
import 'package:billpay/engine/game_engine.dart';
import 'package:billpay/render/arena_painter.dart';
import 'package:billpay/render/effects_layer.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void _paintAt(ArenaPainter painter, Size size) {
  final rec = PictureRecorder();
  final canvas = Canvas(rec);
  painter.paint(canvas, size);
  rec.endRecording().dispose();
}

void main() {
  test('ArenaPainter & EffectsLayer render all phases without error', () {
    final clock = ValueNotifier<double>(0);
    final engine = GameEngine(rng: SeededRng(11));
    final fx = EffectsLayer();
    final painter = ArenaPainter(engine: engine, fx: fx, clock: clock);
    const size = Size(400, 800);

    // Idle
    _paintAt(painter, size);

    // Gather
    engine.pointerDown(1, const Offset(100, 300), 0);
    engine.pointerDown(2, const Offset(250, 300), 0);
    engine.pointerDown(3, const Offset(180, 500), 0);
    clock.value = 100;
    engine.tick(100);
    _paintAt(painter, size);

    // Hop
    clock.value = 2000;
    engine.tick(2000);
    expect(engine.phase, Phase.hop);
    clock.value = 2200;
    engine.tick(2200);
    _paintAt(painter, size);

    // Lock + burst
    var t = 2200.0;
    while (engine.phase != Phase.lock) {
      t += 50;
      clock.value = t;
      engine.tick(t);
    }
    fx.burst(engine.fingers[engine.winnerId]!.pos, t);
    clock.value = t + 300;
    _paintAt(painter, size);
    clock.value = t + 1100;
    _paintAt(painter, size);

    engine.dispose();
    clock.dispose();
  });

  test('ArenaPainter & EffectsLayer render elimination collapse & duel', () {
    final clock = ValueNotifier<double>(0);
    final engine = GameEngine(
      cfg: const GameConfig(mode: GameMode.elimination),
      rng: SeededRng(21),
    );
    final fx = EffectsLayer();
    final painter = ArenaPainter(engine: engine, fx: fx, clock: clock);
    const size = Size(400, 800);

    engine.pointerDown(1, const Offset(100, 300), 0);
    engine.pointerDown(2, const Offset(250, 300), 0);
    engine.pointerDown(3, const Offset(180, 500), 0);
    clock.value = 2000;
    engine.tick(2000);

    var t = 2000.0;
    while (engine.eliminated.isEmpty) {
      t += 20;
      clock.value = t;
      engine.tick(t);
    }
    final goneId = engine.eliminated.first;
    fx.puff(engine.fingers[goneId]!.pos, const Color(0xFFFF9F1C), t);
    clock.value = t + 100;
    _paintAt(painter, size);

    // Advance into duel and lock
    while (engine.phase != Phase.lock) {
      t += 20;
      clock.value = t;
      engine.tick(t);
      if (engine.duel) {
        _paintAt(painter, size);
      }
    }
    _paintAt(painter, size);

    engine.dispose();
    clock.dispose();
  });

  test('ring scale x1.14 and winner swell safety cap (V-02)', () {
    expect(kRingScale, 1.14);
    expect(ArenaPainter.computeBaseRadius(200), closeTo(44.0 * 1.14, 1e-6));
    expect(ArenaPainter.computeBaseRadius(360), closeTo(50.4 * 1.14, 1e-6));
    expect(ArenaPainter.computeBaseRadius(600), closeTo(64.0 * 1.14, 1e-6));

    // Winner swell on a narrow 220 dp screen is clamped to 0.46 * shortestSide.
    expect(ArenaPainter.clampWinnerRadius(120.0, 220.0), closeTo(101.2, 1e-6));
    expect(ArenaPainter.clampWinnerRadius(110.0, 360.0), closeTo(110.0, 1e-6));

    // 10 simultaneous fingers paint cleanly on a small screen.
    final clock = ValueNotifier<double>(0);
    final engine = GameEngine(rng: SeededRng(99));
    final fx = EffectsLayer();
    final painter = ArenaPainter(engine: engine, fx: fx, clock: clock);
    for (var i = 1; i <= 10; i++) {
      engine.pointerDown(i, Offset(30.0 * (i % 5), 100.0 + i * 25.0), 0);
    }
    clock.value = 500;
    engine.tick(500);
    _paintAt(painter, const Size(320, 640));

    engine.dispose();
    clock.dispose();
  });
}
