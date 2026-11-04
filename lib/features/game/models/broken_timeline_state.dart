enum BrokenPhase { normal, warning, active }

class BrokenTimelineState {
  const BrokenTimelineState({
    this.phase = BrokenPhase.normal,
    this.distance = 0,
    this.shards = 0,
    this.shifts = 0,
    this.warningSeconds = 0,
  });
  final BrokenPhase phase;
  final double distance;
  final int shards, shifts, warningSeconds;
  @override
  bool operator ==(Object other) =>
      other is BrokenTimelineState &&
      phase == other.phase &&
      distance == other.distance &&
      shards == other.shards &&
      shifts == other.shifts &&
      warningSeconds == other.warningSeconds;
  @override
  int get hashCode =>
      Object.hash(phase, distance, shards, shifts, warningSeconds);
}
