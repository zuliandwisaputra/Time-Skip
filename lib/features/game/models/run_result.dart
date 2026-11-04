import 'game_event.dart';

class RunResult {
  const RunResult({
    required this.distance,
    required this.score,
    required this.timeAlive,
    this.collectedShards = 0,
    this.shardBonus = 0,
    this.brokenScoreBonus = 0,
    this.brokenShardBonus = 0,
    this.brokenTimelineEntries = 0,
    this.brokenTimelineDistance = 0,
    this.objectiveMetrics,
    this.totalTimeShifts = 0,
    this.totalPortalsEntered = 0,
    this.totalRewindsUsed = 0,
    int? baseScore,
  }) : baseScore = baseScore ?? score;
  final int totalTimeShifts, totalPortalsEntered, totalRewindsUsed;
  final int brokenScoreBonus, brokenShardBonus, brokenTimelineEntries;
  final double brokenTimelineDistance;
  final RunMetrics? objectiveMetrics;
  int get walletReward => collectedShards + brokenShardBonus;
  final double distance, timeAlive;
  final int score, baseScore, collectedShards, shardBonus;
}

class RunHud {
  const RunHud(this.distance, this.score, [this.collectedShards = 0]);
  final int distance, score, collectedShards;
  @override
  bool operator ==(Object other) =>
      other is RunHud &&
      distance == other.distance &&
      score == other.score &&
      collectedShards == other.collectedShards;
  @override
  int get hashCode => Object.hash(distance, score, collectedShards);
}
