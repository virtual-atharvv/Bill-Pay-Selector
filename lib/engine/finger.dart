import 'dart:ui';

/// Tracks one active touch pointer and its bound colour index for a round.
class Finger {
  Finger(this.id, this.pos, this.colorIndex, this.bornMs);

  final int id;
  Offset pos;
  final int colorIndex;
  final double bornMs;
  bool lifted = false;
}
