import 'package:billpay/core/rng.dart';
import 'package:billpay/engine/events.dart';
import 'package:billpay/engine/game_config.dart';
import 'package:billpay/engine/game_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Hop & Lock transitions (§4.1)', () {
    test('idle -> gather on pointerDown, emits FingerAdded', () {
      final e = GameEngine(rng: SeededRng(1));
      final ev = <EngineEvent>[];
      e.events.listen(ev.add);

      e.pointerDown(1, const Offset(100, 200), 0);
      expect(e.phase, Phase.gather);
      expect(e.fingers.length, 1);
      expect(ev.single, isA<FingerAdded>());
      expect((ev.single as FingerAdded).count, 1);
      e.dispose();
    });

    test('gather -> gather on additional finger, resets hold timer', () {
      final e = GameEngine(rng: SeededRng(1));
      e.pointerDown(1, const Offset(100, 200), 0);
      e.tick(1500);
      e.pointerDown(2, const Offset(200, 200), 1500);

      // Hold timer must have reset at t=1500: at t=3400 (1900ms after 2nd finger) still gather.
      e.tick(3400);
      expect(e.phase, Phase.gather);

      // At t=3500 (2000ms after 2nd finger), transitions to hop.
      e.tick(3500);
      expect(e.phase, Phase.hop);
      e.dispose();
    });

    test('gather rejects >= maxPlayers with Rejected (R6)', () {
      final e = GameEngine(rng: SeededRng(1));
      final ev = <EngineEvent>[];
      e.events.listen(ev.add);

      for (var i = 1; i <= 10; i++) {
        e.pointerDown(i, Offset(i * 30.0, 200), 0);
      }
      expect(e.fingers.length, 10);
      expect(e.fingers.values.map((f) => f.colorIndex).toSet().length, 10);

      e.pointerDown(11, const Offset(330, 200), 10);
      expect(e.fingers.length, 10);
      expect(ev.last, isA<Rejected>());
      e.dispose();
    });

    test('gather pointerUp resets timer and returns to idle when empty', () {
      final e = GameEngine(rng: SeededRng(1));
      e.pointerDown(1, const Offset(10, 10), 0);
      e.pointerDown(2, const Offset(20, 20), 0);
      e.pointerDown(3, const Offset(30, 30), 0);
      e.tick(1800);

      e.pointerUp(3, 1800);
      expect(e.phase, Phase.gather);
      // Timer reset at 1800ms -> still gather at 3700ms.
      e.tick(3700);
      expect(e.phase, Phase.gather);

      e.pointerUp(2, 3700);
      e.pointerUp(1, 3710);
      expect(e.phase, Phase.idle);
      expect(e.fingers, isEmpty);
      e.dispose();
    });

    test('spawn debounce prevents premature hop before armedCount >= min', () {
      final e = GameEngine(rng: SeededRng(1));
      e.pointerDown(1, const Offset(10, 10), 0);
      e.pointerDown(2, const Offset(20, 20), 1980);
      // At t=2000, finger 2 has only been down 20ms (< spawnDebounceMs=60ms)
      // and timer reset to 1980 anyway.
      e.tick(2000);
      expect(e.phase, Phase.gather);
      expect(e.armedCount, 1);

      e.tick(2040);
      expect(e.armedCount, 2);
      expect(e.phase, Phase.gather);

      e.tick(3980);
      expect(e.phase, Phase.hop);
      e.dispose();
    });

    test('hop ignores extra fingers (R2), forces winner in last 200ms, locks', () {
      final e = GameEngine(rng: SeededRng(42));
      final ev = <EngineEvent>[];
      e.events.listen(ev.add);

      e.pointerDown(1, const Offset(10, 10), 0);
      e.pointerDown(2, const Offset(20, 20), 0);
      e.tick(2000);
      expect(e.phase, Phase.hop);
      expect(ev.any((x) => x is HopStarted), isTrue);

      // Extra finger during hop ignored (R2)
      e.pointerDown(3, const Offset(30, 30), 2100);
      expect(e.fingers.length, 2);

      var t = 2000.0;
      while (e.phase != Phase.lock) {
        t += 50;
        e.tick(t);
      }
      expect(e.hotId, e.winnerId);
      expect(e.round, 1);
      expect(ev.last, isA<Locked>());

      // Extra finger during lock ignored (R2)
      e.pointerDown(4, const Offset(40, 40), t);
      expect(e.fingers.length, 2);
      e.dispose();
    });

    test('hop pointerUp cancels round (R3) and returns to gather/idle', () {
      final e = GameEngine(rng: SeededRng(7));
      final ev = <EngineEvent>[];
      e.events.listen(ev.add);

      e.pointerDown(1, const Offset(10, 10), 0);
      e.pointerDown(2, const Offset(20, 20), 0);
      e.pointerDown(3, const Offset(30, 30), 0);
      e.tick(2000);
      expect(e.phase, Phase.hop);

      e.pointerUp(2, 2500);
      expect(e.phase, Phase.gather);
      expect(e.hotId, isNull);
      expect(e.winnerId, isNull);
      expect(ev.last, isA<RoundCancelled>());

      // Lift remaining fingers -> idle
      e.pointerUp(1, 2600);
      e.pointerUp(3, 2700);
      expect(e.phase, Phase.idle);
      e.dispose();
    });

    test('lock keeps lifted fingers until all lifted, then resets (R4)', () {
      final e = GameEngine(rng: SeededRng(9));
      final ev = <EngineEvent>[];
      e.events.listen(ev.add);

      e.pointerDown(1, const Offset(10, 10), 0);
      e.pointerDown(2, const Offset(20, 20), 0);
      var t = 2000.0;
      e.tick(t);
      while (e.phase != Phase.lock) {
        t += 50;
        e.tick(t);
      }

      e.pointerUp(1, t + 100);
      expect(e.phase, Phase.lock);
      expect(e.fingers[1]!.lifted, isTrue);
      expect(e.fingers.length, 2);

      e.pointerUp(2, t + 200);
      expect(e.phase, Phase.idle);
      expect(e.fingers, isEmpty);
      expect(ev.last, isA<RoundReset>());
      e.dispose();
    });

    test('hardReset clears active round from any phase (R7)', () {
      final e = GameEngine(rng: SeededRng(3));
      e.pointerDown(1, const Offset(10, 10), 0);
      e.pointerDown(2, const Offset(20, 20), 0);
      e.tick(2000);
      expect(e.phase, Phase.hop);

      e.hardReset(2100);
      expect(e.phase, Phase.idle);
      expect(e.fingers, isEmpty);
      expect(e.hotId, isNull);
      expect(e.winnerId, isNull);
      e.dispose();
    });

    test('palette assigns first free colour index after finger lifts', () {
      final e = GameEngine(rng: SeededRng(1));
      e.pointerDown(1, const Offset(10, 10), 0);
      e.pointerDown(2, const Offset(20, 20), 0);
      e.pointerDown(3, const Offset(30, 30), 0);
      expect(e.fingers[1]!.colorIndex, 0);
      expect(e.fingers[2]!.colorIndex, 1);
      expect(e.fingers[3]!.colorIndex, 2);

      e.pointerUp(2, 100);
      e.pointerDown(4, const Offset(40, 40), 150);
      expect(e.fingers[4]!.colorIndex, 1);
      e.dispose();
    });
  });

  group('Elimination transitions (§4.6.4)', () {
    test('runs hopping -> collapsing -> beat -> ... -> final duel -> lock', () {
      final e = GameEngine(
        cfg: const GameConfig(mode: GameMode.elimination),
        rng: SeededRng(123),
      );
      final ev = <EngineEvent>[];
      e.events.listen(ev.add);

      e.pointerDown(1, const Offset(10, 10), 0);
      e.pointerDown(2, const Offset(20, 20), 0);
      e.pointerDown(3, const Offset(30, 30), 0);
      e.tick(2000);
      expect(e.phase, Phase.hop);

      var t = 2000.0;
      while (e.phase != Phase.lock) {
        t += 20;
        e.tick(t);
      }

      final elims = ev.whereType<Eliminated>().toList();
      final beats = ev.whereType<Beat>().toList();
      final heartbeats = ev.whereType<DuelHeartbeat>().toList();

      expect(elims.length, 2);
      expect(elims[0].remaining, 2);
      expect(elims[1].remaining, 1);
      expect(beats.length, 1);
      expect(beats[0].remaining, 2);
      expect(heartbeats, isNotEmpty);
      expect(elims.map((x) => x.id).contains(e.winnerId), isFalse);
      expect(e.round, 1);
      e.dispose();
    });

    test('eliminated player may lift freely (E4), remaining player cancels (E5)', () {
      final e = GameEngine(
        cfg: const GameConfig(mode: GameMode.elimination),
        rng: SeededRng(5),
      );
      final ev = <EngineEvent>[];
      e.events.listen(ev.add);

      e.pointerDown(1, const Offset(10, 10), 0);
      e.pointerDown(2, const Offset(20, 20), 0);
      e.pointerDown(3, const Offset(30, 30), 0);
      var t = 2000.0;
      e.tick(t);

      // Step until first elimination
      while (e.eliminated.isEmpty) {
        t += 20;
        e.tick(t);
      }
      final safeId = e.eliminated.first;
      final remainingId = [1, 2, 3].firstWhere((id) => id != safeId);

      // Eliminated finger lifts -> NO cancel!
      e.pointerUp(safeId, t + 10);
      expect(e.phase, Phase.hop);
      expect(e.fingers[safeId]!.lifted, isTrue);
      expect(ev.whereType<RoundCancelled>(), isEmpty);

      // Remaining finger lifts -> cancels round!
      e.pointerUp(remainingId, t + 20);
      expect(e.phase, Phase.gather);
      expect(ev.whereType<RoundCancelled>().length, 1);
      e.dispose();
    });

    test('mode is read once at reveal start (E9)', () {
      final e = GameEngine(rng: SeededRng(7));
      e.pointerDown(1, const Offset(10, 10), 0);
      e.pointerDown(2, const Offset(20, 20), 0);
      e.pointerDown(3, const Offset(30, 30), 0);
      e.tick(2000);
      expect(e.phase, Phase.hop);

      // Switching mode mid-hop should NOT turn Hop & Lock into Elimination
      e.setMode(GameMode.elimination);
      final ev = <EngineEvent>[];
      e.events.listen(ev.add);
      var t = 2000.0;
      while (e.phase != Phase.lock) {
        t += 50;
        e.tick(t);
      }
      expect(ev.whereType<Eliminated>(), isEmpty);
      e.dispose();
    });
  });
}
