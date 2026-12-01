/// Monotonic millisecond clock abstraction so tests can drive time deterministically.
abstract interface class AppClock {
  /// Returns the current elapsed time in milliseconds.
  double nowMs();
}

/// Production clock backed by a monotonic [Stopwatch].
class StopwatchClock implements AppClock {
  StopwatchClock() {
    _sw.start();
  }

  final Stopwatch _sw = Stopwatch();

  @override
  double nowMs() => _sw.elapsedMicroseconds / 1000.0;
}

/// Deterministic test clock whose value advances only when explicitly stepped.
class FakeClock implements AppClock {
  FakeClock([this.value = 0.0]);

  double value;

  void advance(double ms) {
    value += ms;
  }

  @override
  double nowMs() => value;
}
