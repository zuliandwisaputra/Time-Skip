class BrokenTimelineConfig {
  const BrokenTimelineConfig({
    this.enabled = true,
    this.activationDistance = 5000,
    this.warningDistance = 72,
    this.spawnIntervalMultiplier = .85,
    this.shardBonusRate = .25,
    this.scoreBonusPerMeter = 2.5,
    this.visualIntensity = .7,
  }) : assert(activationDistance >= 0 && warningDistance >= 0),
       assert(spawnIntervalMultiplier > 0),
       assert(shardBonusRate >= 0 && scoreBonusPerMeter >= 0),
       assert(visualIntensity >= 0 && visualIntensity <= 1);
  final bool enabled;
  final double activationDistance,
      warningDistance,
      spawnIntervalMultiplier,
      shardBonusRate,
      scoreBonusPerMeter,
      visualIntensity;
}
