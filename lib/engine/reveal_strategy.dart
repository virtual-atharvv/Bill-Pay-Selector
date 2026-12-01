import 'events.dart';

/// Strategy interface shared by Hop & Lock and Elimination reveal modes.
abstract interface class RevealStrategy {
  /// Starts the reveal phase with the armed [fingerIds] at timestamp [nowMs].
  void begin(
    List<int> fingerIds,
    double nowMs,
    void Function(EngineEvent) emit,
  );

  /// Advances reveal state to [nowMs]; returns `true` when the payer locks.
  bool step(double nowMs);

  /// Currently highlighted circle id, or `null` when none is hot.
  int? get hotId;

  /// Chosen payer id (determined once at reveal start).
  int get winnerId;

  /// Finger ids already eliminated during this round (empty in Hop & Lock).
  Set<int> get eliminated;

  /// Collapse start timestamps keyed by eliminated finger id.
  Map<int, double> get collapseStartMs;

  /// Extra fractional radius pulse for remaining circles at [nowMs].
  double pulseAt(double nowMs);

  /// Whether elimination has reached the final two-circle duel.
  bool get duel;
}
