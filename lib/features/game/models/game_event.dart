enum GameEventType {
  runStarted,
  progress,
  shardCollected,
  timeShiftUsed,
  portalEntered,
  powerUpUsed,
  rewindUsed,
  eraEntered,
  brokenTimelineEntered,
  runCompleted,
}

/// Cumulative per-run observations make duplicate events and rollback harmless.
class RunMetrics {
  const RunMetrics({
    this.distance = 0,
    this.seconds = 0,
    this.score = 0,
    this.shards = 0,
    this.shifts = 0,
    this.portals = 0,
    this.rewinds = 0,
    this.eras = const {},
    this.powers = const {},
    this.cleanDistance = 0,
    this.combo = false,
    this.brokenEntries = 0,
    this.brokenDistance = 0,
    this.brokenShards = 0,
    this.brokenShifts = 0,
  });
  final double distance, seconds, cleanDistance, brokenDistance;
  final int score,
      shards,
      shifts,
      portals,
      rewinds,
      brokenEntries,
      brokenShards,
      brokenShifts;
  final Set<String> eras, powers;
  final bool combo;
}

class GameEvent {
  const GameEvent(this.sequence, this.type, this.metrics);
  final int sequence;
  final GameEventType type;
  final RunMetrics metrics;
}
