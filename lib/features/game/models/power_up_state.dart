class PowerUpState {
  const PowerUpState({
    this.magnetRemaining = 0,
    this.boostRemaining = 0,
    this.exitSafetyRemaining = 0,
    this.rewindReady = false,
    this.rewindsUsed = 0,
  });
  final double magnetRemaining, boostRemaining, exitSafetyRemaining;
  final bool rewindReady;
  final int rewindsUsed;
  bool get magnetActive => magnetRemaining > 1e-9;
  bool get boostActive => boostRemaining > 1e-9;
  @override
  bool operator ==(Object other) =>
      other is PowerUpState &&
      magnetRemaining == other.magnetRemaining &&
      boostRemaining == other.boostRemaining &&
      exitSafetyRemaining == other.exitSafetyRemaining &&
      rewindReady == other.rewindReady &&
      rewindsUsed == other.rewindsUsed;
  @override
  int get hashCode => Object.hash(
    magnetRemaining,
    boostRemaining,
    exitSafetyRemaining,
    rewindReady,
    rewindsUsed,
  );
}
