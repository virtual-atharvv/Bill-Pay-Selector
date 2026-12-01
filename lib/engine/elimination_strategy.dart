import 'dart:math' as math;

import '../core/rng.dart';
import 'events.dart';
import 'game_config.dart';
import 'reveal_strategy.dart';

/// Internal sub-stages inside Elimination mode's reveal phase.
enum ElimStage { hopping, collapsing, beat }

/// Elimination reveal: Fisher-Yates shuffle at start, eliminates n-1 circles,
/// and locks onto the final remaining payer.
class EliminationStrategy implements RevealStrategy {
  EliminationStrategy(this.cfg, this._rng);

  final GameConfig cfg;
  final Rng _rng;

  late List<int> _order; // _order.last is the payer
  final Set<int> _gone = {};
  final Map<int, double> _collapseAt = {};
  int _k = 0;
  int _step = 0;
  int _beatLen = 500;
  int? _hot;
  ElimStage _stage = ElimStage.hopping;
  double _stageStart = 0;
  double _stageEnd = 0;
  double _nextHop = 0;
  double _nextBeat = 0;
  double _beatStart = 0;
  late void Function(EngineEvent) _emit;

  int get remaining => _order.length - _gone.length;
  int get _target => _order[_k];
  List<int> get _alive =>
      _order.where((i) => !_gone.contains(i)).toList(growable: false);

  /// Current sub-stage (exposed for deterministic unit-test assertions).
  ElimStage get stage => _stage;

  /// True during the post-collapse beat pulse (not the duel heartbeat).
  bool get isBeatStage => _stage == ElimStage.beat;

  @override
  Set<int> get eliminated => _gone;

  @override
  Map<int, double> get collapseStartMs => _collapseAt;

  @override
  int get winnerId => _order.last;

  @override
  int? get hotId => _stage == ElimStage.hopping ? _hot : null;

  @override
  bool get duel => remaining == 2;

  @override
  double pulseAt(double nowMs) {
    if (_stage == ElimStage.beat && _beatLen > 0) {
      final p = ((nowMs - _beatStart) / _beatLen).clamp(0.0, 1.0);
      return 0.08 * math.sin(math.pi * p);
    }
    if (duel && _stage == ElimStage.hopping) {
      return 0.06 * math.sin(2.0 * math.pi * nowMs / cfg.duelHeartbeatMs);
    }
    return 0.0;
  }

  @override
  void begin(
    List<int> fingerIds,
    double nowMs,
    void Function(EngineEvent) emit,
  ) {
    _emit = emit;
    _order = List<int>.of(fingerIds);
    for (var i = _order.length - 1; i > 0; i--) {
      final j = _rng.nextInt(i + 1);
      final t = _order[i];
      _order[i] = _order[j];
      _order[j] = t;
    }
    _k = 0;
    _gone.clear();
    _collapseAt.clear();
    _startHop(nowMs);
  }

  void _startHop(double now) {
    final rem = remaining;
    final (lo, hi, beat) = rem >= 7
        ? (600, 800, 250)
        : rem >= 5
        ? (900, 1100, 300)
        : rem >= 3
        ? (1100, 1500, 500)
        : (2800, 3600, 0);
    _beatLen = beat;
    _stage = ElimStage.hopping;
    _stageStart = now;
    _step = 0;
    _stageEnd = now + lo + _rng.nextInt(hi - lo + 1);
    final alive = _alive;
    _hot = alive[_rng.nextInt(alive.length)];
    _nextHop = now + 150;
    _nextBeat = now + cfg.duelHeartbeatMs;
  }

  @override
  bool step(double nowMs) {
    switch (_stage) {
      case ElimStage.hopping:
        final left = _stageEnd - nowMs;
        if (nowMs >= _nextHop && left > cfg.forceWinnerWindowMs) {
          final others = _alive.where((i) => i != _hot).toList(growable: false);
          _hot = others[_rng.nextInt(others.length)];
          final span = (_stageEnd - _stageStart).clamp(1.0, double.infinity);
          final p = ((nowMs - _stageStart) / span).clamp(0.0, 1.0);
          final iv = duel
              ? cfg.hopIntervalMinMs +
                    (cfg.duelIntervalMaxMs - cfg.hopIntervalMinMs) *
                        math.pow(p, 1.5)
              : cfg.hopIntervalMinMs +
                    _rng.nextInt(
                      cfg.hopIntervalMaxMs - cfg.hopIntervalMinMs + 1,
                    );
          _nextHop = nowMs + iv;
          _emit(Hopped(++_step));
        }
        if (duel && nowMs >= _nextBeat) {
          _nextBeat = nowMs + cfg.duelHeartbeatMs;
          _emit(const DuelHeartbeat());
        }
        if (left <= cfg.forceWinnerWindowMs) {
          _hot = _target;
        }
        if (left <= 0) {
          final targetId = _target;
          _gone.add(targetId);
          _collapseAt[targetId] = nowMs;
          _stage = ElimStage.collapsing;
          _stageStart = nowMs;
          _emit(Eliminated(targetId, remaining));
        }
        return false;
      case ElimStage.collapsing:
        if (nowMs - _stageStart >= cfg.collapseMs) {
          if (remaining <= 1) {
            return true;
          }
          _k++;
          _stage = ElimStage.beat;
          _stageStart = _beatStart = nowMs;
          _emit(Beat(remaining));
        }
        return false;
      case ElimStage.beat:
        if (nowMs - _stageStart >= _beatLen) {
          _startHop(nowMs);
        }
        return false;
    }
  }
}
