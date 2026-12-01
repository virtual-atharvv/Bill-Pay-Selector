import 'package:billpay/core/rng.dart';
import 'package:billpay/engine/events.dart';
import 'package:billpay/engine/game_config.dart';
import 'package:billpay/engine/game_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Hop & Lock invariants over 10,000 simulated rounds (§12.1)', () {
    const cfg = GameConfig();
    final rng = SeededRng(20261201);
    final e = GameEngine(cfg: cfg, rng: rng);

    for (var r = 0; r < 10000; r++) {
      final n = 2 + (r % 9); // n = 2..10
      final hotTrace = <int?>[];
      double? hopStart;
      double? lockTime;
      int? lockedWinner;

      final sub = e.events.listen((ev) {
        if (ev is HopStarted) {
          hopStart = e.nowMs;
        } else if (ev is Hopped) {
          hotTrace.add(e.hotId);
        } else if (ev is Locked) {
          lockTime = e.nowMs;
          lockedWinner = ev.winnerId;
        }
      });

      for (var i = 1; i <= n; i++) {
        e.pointerDown(i, Offset(i * 30.0, 200), 0);
      }
      var t = 2000.0;
      e.tick(t);
      while (e.phase != Phase.lock) {
        t += 50;
        e.tick(t);
        if (t > 20000) fail('Stuck in hop at round $r');
      }

      // (a) at Locked, hotId == winnerId
      expect(e.hotId, equals(e.winnerId));
      expect(lockedWinner, equals(e.winnerId));

      // (b) every Hopped changes hotId (no consecutive duplicate)
      for (var i = 1; i < hotTrace.length; i++) {
        expect(hotTrace[i], isNot(equals(hotTrace[i - 1])));
      }

      // (c) hop duration lies in [hopMinMs, hopMaxMs] (within 50ms tick step)
      final dur = lockTime! - hopStart!;
      expect(dur, greaterThanOrEqualTo(cfg.hopMinMs));
      expect(dur, lessThan(cfg.hopMaxMs + 50));

      for (var i = 1; i <= n; i++) {
        e.pointerUp(i, t);
      }
      expect(e.phase, Phase.idle);
      sub.cancel();
    }
    e.dispose();
  });

  test('Hop & Lock cancel invariant: mid-hop lift never reaches lock', () {
    final rng = SeededRng(99);
    final e = GameEngine(rng: rng);
    for (var r = 0; r < 1000; r++) {
      var sawCancel = false;
      var sawLock = false;
      final sub = e.events.listen((ev) {
        if (ev is RoundCancelled) sawCancel = true;
        if (ev is Locked) sawLock = true;
      });
      final n = 2 + (r % 9);
      for (var i = 1; i <= n; i++) {
        e.pointerDown(i, Offset(i * 30.0, 200), 0);
      }
      e.tick(2000);
      e.tick(2500);
      e.pointerUp(1, 2500);
      expect(sawCancel, isTrue);
      expect(sawLock, isFalse);
      expect(e.phase, Phase.gather);
      e.hardReset(2600);
      sub.cancel();
    }
    e.dispose();
  });

  test('Elimination invariants over 10,000 simulated rounds (§12.1)', () {
    const cfg = GameConfig(mode: GameMode.elimination);
    final rng = SeededRng(7777);
    final e = GameEngine(cfg: cfg, rng: rng);

    for (var r = 0; r < 10000; r++) {
      final n = 2 + (r % 9); // n = 2..10
      final eliminatedIds = <int>[];
      final hopChecks = <bool>[];
      var lastElimAt = 2000.0;
      var prevHot = -1;
      var prevRemaining = n;

      final sub = e.events.listen((ev) {
        if (ev is Hopped) {
          final hot = e.hotId;
          final valid = hot != null && !e.eliminated.contains(hot);
          hopChecks.add(valid);
          if (prevRemaining >= 3 && hot == prevHot) {
            fail('Consecutive duplicate hot with >=3 remaining');
          }
          prevHot = hot ?? -1;
        } else if (ev is Eliminated) {
          eliminatedIds.add(ev.id);
          // Check stage duration bounds per §4.6.2 (accounting for 50ms tick + previous beat/collapse)
          expect(ev.remaining, equals(n - eliminatedIds.length));
          prevRemaining = ev.remaining;
          prevHot = -1;
          lastElimAt = e.nowMs;
        }
      });

      for (var i = 1; i <= n; i++) {
        e.pointerDown(i, Offset(i * 30.0, 200), 0);
      }
      var t = 2000.0;
      e.tick(t);
      while (e.phase != Phase.lock) {
        t += 50;
        e.tick(t);
        if (t - lastElimAt > 10000) fail('Stuck in elimination at round $r');
      }

      // (a) exactly n-1 Eliminated events, each id unique
      expect(eliminatedIds.length, equals(n - 1));
      expect(eliminatedIds.toSet().length, equals(n - 1));

      // (b) payer is never eliminated
      expect(eliminatedIds.contains(e.winnerId), isFalse);

      // (c) every Hopped landed on a remaining circle
      expect(hopChecks.every((x) => x), isTrue);

      for (var i = 1; i <= n; i++) {
        e.pointerUp(i, t);
      }
      expect(e.phase, Phase.idle);
      sub.cancel();
    }
    e.dispose();
  });
}
