/// Synchronous events emitted by [GameEngine] for sensory and visual FX.
sealed class EngineEvent {
  const EngineEvent();
}

class FingerAdded extends EngineEvent {
  const FingerAdded(this.count);
  final int count;
}

class HopStarted extends EngineEvent {
  const HopStarted();
}

class Hopped extends EngineEvent {
  const Hopped(this.step);
  final int step;
}

class Locked extends EngineEvent {
  const Locked(this.winnerId);
  final int winnerId;
}

class RoundCancelled extends EngineEvent {
  const RoundCancelled();
}

class RoundReset extends EngineEvent {
  const RoundReset();
}

class Rejected extends EngineEvent {
  const Rejected();
}

class ElimStarted extends EngineEvent {
  const ElimStarted();
}

class Eliminated extends EngineEvent {
  const Eliminated(this.id, this.remaining);
  final int id;
  final int remaining;
}

class Beat extends EngineEvent {
  const Beat(this.remaining);
  final int remaining;
}

class DuelHeartbeat extends EngineEvent {
  const DuelHeartbeat();
}
