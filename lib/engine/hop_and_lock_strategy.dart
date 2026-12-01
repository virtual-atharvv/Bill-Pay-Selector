import '../core/rng.dart';
import 'events.dart';
import 'game_config.dart';
import 'reveal_strategy.dart';

/// Classic video-parity reveal: glow hops across all circles, then locks on one.
class HopAndLockStrategy implements RevealStrategy {
  HopAndLockStrategy(this.cfg, this._rng);

  final GameConfig cfg;
  final Rng _rng;

  late List<int> _ids;
  late void Function(EngineEvent) _emit;
  late int _winnerId;
  int? _hotId;
  double _hopEnd = 0;
  double _nextHop = 0;
  int _step = 0;

  @override
  int? get hotId => _hotId;

  @override
  int get winnerId => _winnerId;

  @override
  Set<int> get eliminated => const {};

  @override
  Map<int, double> get collapseStartMs => const {};

  @override
  bool get duel => false;

  @override
  double pulseAt(double nowMs) => 0.0;

  @override
  void begin(
    List<int> fingerIds,
    double nowMs,
    void Function(EngineEvent) emit,
  ) {
    _ids = List<int>.of(fingerIds, growable: false);
    _emit = emit;
    _winnerId = _ids[_rng.nextInt(_ids.length)];
    _hotId = _ids[_rng.nextInt(_ids.length)];
    _hopEnd =
        nowMs + cfg.hopMinMs + _rng.nextInt(cfg.hopMaxMs - cfg.hopMinMs + 1);
    _nextHop = nowMs + 150;
    _step = 0;
  }

  @override
  bool step(double nowMs) {
    final left = _hopEnd - nowMs;
    if (nowMs >= _nextHop && left > cfg.forceWinnerWindowMs) {
      final others = _ids.where((i) => i != _hotId).toList(growable: false);
      _hotId = others[_rng.nextInt(others.length)];
      _nextHop =
          nowMs +
          cfg.hopIntervalMinMs +
          _rng.nextInt(cfg.hopIntervalMaxMs - cfg.hopIntervalMinMs + 1);
      _emit(Hopped(++_step));
    }
    if (left <= cfg.forceWinnerWindowMs) {
      _hotId = _winnerId;
    }
    return left <= 0;
  }
}
