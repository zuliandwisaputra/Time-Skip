/// Tunable stage-two rules. Distances are simulation metres, times are seconds.
class RunnerConfig {
  const RunnerConfig({
    this.maxSpeed = 24,
    this.normalDistance = 500,
    this.hardDistance = 1500,
    this.initialSpawnInterval = 4,
    this.minimumSpawnInterval = 2.8,
    this.initialGrace = 1,
    this.spawnDistance = 55,
    this.despawnDistance = 8,
    this.reactionTime = 0.45,
    this.safetyMargin = 0.25,
    this.obstacleWidth = 1.45,
    this.obstacleDepth = 0.65,
    this.barrierHeight = 4,
    this.jumpObstacleHeight = 0.55,
    this.slideClearance = 0.8,
    this.slideTop = 4,
    this.playerDepth = 0.5,
    this.pointsPerMeter = 10,
    this.baseMultiplier = 1,
    this.shardBonusPerShard = 50,
    this.simulationStep = 1 / 120,
    this.spawnSeed = 17,
  }) : assert(maxSpeed > 0),
       assert(normalDistance > 0 && hardDistance > normalDistance),
       assert(
         initialSpawnInterval >= minimumSpawnInterval &&
             minimumSpawnInterval > 0,
       ),
       assert(initialGrace >= 0),
       assert(spawnDistance > 0 && despawnDistance > 0),
       assert(reactionTime >= 0 && safetyMargin >= 0),
       assert(obstacleWidth > 0 && obstacleDepth > 0),
       assert(jumpObstacleHeight > 0 && barrierHeight > jumpObstacleHeight),
       assert(slideClearance > 0 && slideTop > slideClearance),
       assert(playerDepth > 0),
       assert(pointsPerMeter >= 0 && baseMultiplier > 0),
       assert(shardBonusPerShard >= 0),
       assert(simulationStep > 0);

  final double maxSpeed, normalDistance, hardDistance;
  final double initialSpawnInterval, minimumSpawnInterval, initialGrace;
  final double spawnDistance, despawnDistance, reactionTime, safetyMargin;
  final double obstacleWidth, obstacleDepth, barrierHeight, jumpObstacleHeight;
  final double slideClearance, slideTop, playerDepth;
  final double pointsPerMeter, baseMultiplier, simulationStep;
  final int spawnSeed, shardBonusPerShard;
}
