import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';

import '../core/palette.dart';
import '../core/rng.dart';
import 'elimination_strategy.dart';
import 'events.dart';
import 'finger.dart';
import 'game_config.dart';
import 'hop_and_lock_strategy.dart';
import 'reveal_strategy.dart';

/// Top-level round phases.
enum Phase { idle, gather, hop, lock }

/// Pure-Dart multi-touch game state machine driving both Hop & Lock and
/// Elimination modes.
class GameEngine extends ChangeNotifier {
  GameEngine({this.cfg = const GameConfig(), Rng? rng, int initialRound = 0})
    : _rng = rng ?? SecureRng(),
      _mode = cfg.mode,
      round = initialRound;

  final GameConfig cfg;
  final Rng _rng;
  final _ev = StreamController<EngineEvent>.broadcast(sync: true);

  Stream<EngineEvent> get events => _ev.stream;

  Phase phase = Phase.idle;
  final Map<int, Finger> fingers = {};
  int? hotId;
  int? winnerId;
  int round;
  double nowMs = 0;
  double lockedAtMs = 0;
  double _stableSince = 0;
  GameMode _mode;
  RevealStrategy? _strategy;

  GameMode get mode => _mode;

  /// Updates the active mode; takes effect at the start of the next reveal (E9).
  void setMode(GameMode nextMode) {
    if (_mode == nextMode) return;
    _mode = nextMode;
    notifyListeners();
  }

  /// Syncs the displayed round counter (e.g. from persisted daily count).
  void setRoundCount(int value) {
    if (round == value) return;
    round = value;
    notifyListeners();
  }

  int get armedCount => fingers.values
      .where((f) => nowMs - f.bornMs >= cfg.spawnDebounceMs)
      .length;

  double get holdProgress =>
      (phase == Phase.gather && armedCount >= cfg.minPlayers)
      ? ((nowMs - _stableSince) / cfg.holdMs).clamp(0.0, 1.0).toDouble()
      : 0.0;

  Set<int> get eliminated => _strategy?.eliminated ?? const {};
  Map<int, double> get collapseStart => _strategy?.collapseStartMs ?? const {};
  bool get duel => _strategy?.duel ?? false;
  double pulseAt(double now) => _strategy?.pulseAt(now) ?? 0.0;
  bool get isBeatStage =>
      _strategy is EliminationStrategy &&
      (_strategy! as EliminationStrategy).isBeatStage;

  void pointerDown(int id, Offset p, double now, {double radiusMajor = 0.0}) {
    nowMs = now;
    if (phase != Phase.idle && phase != Phase.gather) return; // R2 / E6
    if (fingers.containsKey(id)) return;
    if (cfg.enableRadiusMajorFilter && radiusMajor > cfg.maxRadiusMajor) return;
    if (fingers.length >= cfg.maxPlayers) {
      _emit(const Rejected()); // R6
      return;
    }
    final used = fingers.values.map((f) => f.colorIndex).toSet();
    final color = List<int>.generate(
      Palette.finger.length,
      (i) => i,
    ).firstWhere((i) => !used.contains(i));
    fingers[id] = Finger(id, p, color, now);
    phase = Phase.gather;
    _stableSince = now;
    _emit(FingerAdded(fingers.length));
    notifyListeners();
  }

  void pointerMove(int id, Offset p) {
    final f = fingers[id];
    if (f != null && !f.lifted) {
      f.pos = p;
    }
  }

  void pointerUp(int id, double now) {
    // Also invoked for pointercancel (R5).
    nowMs = now;
    final f = fingers[id];
    if (f == null) return;
    switch (phase) {
      case Phase.lock: // R4
        f.lifted = true;
        if (fingers.values.every((x) => x.lifted)) {
          _reset();
          return;
        }
      case Phase.hop: // R3 / E4 / E5
        if (_strategy != null && _strategy!.eliminated.contains(id)) {
          f.lifted = true;
        } else {
          fingers.remove(id);
          _cancel();
        }
      case Phase.gather:
        fingers.remove(id);
        if (fingers.isEmpty) {
          phase = Phase.idle;
        } else {
          _stableSince = now;
        }
      case Phase.idle:
        fingers.remove(id);
    }
    notifyListeners();
  }

  void hardReset(double now) {
    nowMs = now;
    if (phase != Phase.idle || fingers.isNotEmpty) {
      _reset(); // R7
    }
  }

  void tick(double ms) {
    nowMs = ms;
    if (phase == Phase.gather &&
        armedCount >= cfg.minPlayers &&
        ms - _stableSince >= cfg.holdMs) {
      _startHop();
    } else if (phase == Phase.hop) {
      _stepHop();
    }
  }

  void _startHop() {
    final ids = fingers.keys.toList(growable: false);
    _strategy = _mode == GameMode.elimination
        ? EliminationStrategy(cfg, _rng)
        : HopAndLockStrategy(cfg, _rng);
    _strategy!.begin(ids, nowMs, _emit);
    winnerId = _strategy!.winnerId;
    hotId = _strategy!.hotId;
    phase = Phase.hop;
    _emit(const HopStarted());
    notifyListeners();
  }

  void _stepHop() {
    if (_strategy!.step(nowMs)) {
      _lock();
    } else {
      hotId = _strategy!.hotId;
    }
  }

  void _lock() {
    phase = Phase.lock;
    lockedAtMs = nowMs;
    hotId = winnerId;
    round++;
    _emit(Locked(winnerId!));
    notifyListeners();
  }

  void _cancel() {
    _strategy = null;
    hotId = null;
    winnerId = null;
    phase = fingers.isEmpty ? Phase.idle : Phase.gather;
    _stableSince = nowMs;
    _emit(const RoundCancelled());
  }

  void _reset() {
    _strategy = null;
    fingers.clear();
    phase = Phase.idle;
    hotId = null;
    winnerId = null;
    _emit(const RoundReset());
    notifyListeners();
  }

  void _emit(EngineEvent e) {
    if (!_ev.isClosed) {
      _ev.add(e);
    }
  }

  @override
  void dispose() {
    _ev.close();
    super.dispose();
  }
}
