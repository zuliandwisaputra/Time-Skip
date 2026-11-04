import '../models/runner_config.dart';

class ScoreManager {
  const ScoreManager(this.config);
  final RunnerConfig config;
  int calculate(double distance) =>
      (distance * config.pointsPerMeter * config.baseMultiplier).floor();
  int shardBonus(int collectedShards) =>
      collectedShards * config.shardBonusPerShard;
  int finalScore(double distance, int collectedShards) =>
      calculate(distance) + shardBonus(collectedShards);
}
