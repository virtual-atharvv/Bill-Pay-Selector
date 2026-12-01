/// Available reveal modes in v1.
enum GameMode { hopAndLock, elimination }

/// Engine and choreography timing defaults from implementation.md §4.2.
class GameConfig {
  const GameConfig({
    this.holdMs = 2000,
    this.hopMinMs = 3500,
    this.hopMaxMs = 5500,
    this.hopIntervalMinMs = 130,
    this.hopIntervalMaxMs = 190,
    this.forceWinnerWindowMs = 200,
    this.minPlayers = 2,
    this.maxPlayers = 10,
    this.spawnDebounceMs = 60,
    this.swellMs = 520,
    this.nonWinnerFadeDelayMs = 600,
    this.nonWinnerFadeMs = 400,
    this.mode = GameMode.hopAndLock,
    this.collapseMs = 380,
    this.duelHeartbeatMs = 700,
    this.duelIntervalMaxMs = 330,
    this.enableFinaleFx = true,
    this.dimInsteadOfHide = false,
    this.enableRadiusMajorFilter = false,
    this.maxRadiusMajor = 80.0,
  });

  final int holdMs;
  final int hopMinMs;
  final int hopMaxMs;
  final int hopIntervalMinMs;
  final int hopIntervalMaxMs;
  final int forceWinnerWindowMs;
  final int minPlayers;
  final int maxPlayers;
  final int spawnDebounceMs;
  final int swellMs;
  final int nonWinnerFadeDelayMs;
  final int nonWinnerFadeMs;
  final GameMode mode;
  final int collapseMs;
  final int duelHeartbeatMs;
  final int duelIntervalMaxMs;
  final bool enableFinaleFx;
  final bool dimInsteadOfHide;
  final bool enableRadiusMajorFilter;
  final double maxRadiusMajor;

  GameConfig copyWith({
    int? holdMs,
    int? hopMinMs,
    int? hopMaxMs,
    int? hopIntervalMinMs,
    int? hopIntervalMaxMs,
    int? forceWinnerWindowMs,
    int? minPlayers,
    int? maxPlayers,
    int? spawnDebounceMs,
    int? swellMs,
    int? nonWinnerFadeDelayMs,
    int? nonWinnerFadeMs,
    GameMode? mode,
    int? collapseMs,
    int? duelHeartbeatMs,
    int? duelIntervalMaxMs,
    bool? enableFinaleFx,
    bool? dimInsteadOfHide,
    bool? enableRadiusMajorFilter,
    double? maxRadiusMajor,
  }) {
    return GameConfig(
      holdMs: holdMs ?? this.holdMs,
      hopMinMs: hopMinMs ?? this.hopMinMs,
      hopMaxMs: hopMaxMs ?? this.hopMaxMs,
      hopIntervalMinMs: hopIntervalMinMs ?? this.hopIntervalMinMs,
      hopIntervalMaxMs: hopIntervalMaxMs ?? this.hopIntervalMaxMs,
      forceWinnerWindowMs: forceWinnerWindowMs ?? this.forceWinnerWindowMs,
      minPlayers: minPlayers ?? this.minPlayers,
      maxPlayers: maxPlayers ?? this.maxPlayers,
      spawnDebounceMs: spawnDebounceMs ?? this.spawnDebounceMs,
      swellMs: swellMs ?? this.swellMs,
      nonWinnerFadeDelayMs: nonWinnerFadeDelayMs ?? this.nonWinnerFadeDelayMs,
      nonWinnerFadeMs: nonWinnerFadeMs ?? this.nonWinnerFadeMs,
      mode: mode ?? this.mode,
      collapseMs: collapseMs ?? this.collapseMs,
      duelHeartbeatMs: duelHeartbeatMs ?? this.duelHeartbeatMs,
      duelIntervalMaxMs: duelIntervalMaxMs ?? this.duelIntervalMaxMs,
      enableFinaleFx: enableFinaleFx ?? this.enableFinaleFx,
      dimInsteadOfHide: dimInsteadOfHide ?? this.dimInsteadOfHide,
      enableRadiusMajorFilter:
          enableRadiusMajorFilter ?? this.enableRadiusMajorFilter,
      maxRadiusMajor: maxRadiusMajor ?? this.maxRadiusMajor,
    );
  }
}
