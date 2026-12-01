import 'dart:math';

/// Random integer source used by reveal strategies.
abstract interface class Rng {
  /// Returns a uniformly distributed integer in `[0, max)`.
  int nextInt(int max);
}

/// Cryptographically secure RNG for production fairness.
class SecureRng implements Rng {
  final Random _r = Random.secure();

  @override
  int nextInt(int max) => _r.nextInt(max);
}

/// Deterministic RNG for reproducible unit tests.
class SeededRng implements Rng {
  SeededRng(int seed) : _r = Random(seed);

  final Random _r;

  @override
  int nextInt(int max) => _r.nextInt(max);
}
