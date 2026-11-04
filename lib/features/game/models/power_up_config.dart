import 'power_up_type.dart';

class PowerUpConfig {
  const PowerUpConfig({
    this.enabled = true,
    this.magnetDuration = 8,
    this.magnetRadius = 12,
    this.magnetPullSpeed = 28,
    this.boostDuration = 5,
    this.boostSpeedMultiplier = 1.75,
    this.boostExitSafetyDuration = 0.8,
    this.rewindDuration = 3,
    this.rewindBufferDuration = 5,
    this.rewindSnapshotInterval = 0.1,
    this.rewindSafetyDuration = 0.8,
    this.rewindEffectDuration = 0.65,
    this.maxRewindPerRun = 1,
    this.spawnChance = 0.55,
    this.spawnSpacing = 180,
    this.maxSpawnSpacing = 280,
    this.spawnDistance = 55,
    this.safetyMargin = 1.5,
    this.pickupRadius = 0.4,
    this.stackingBehavior = StackingBehavior.refresh,
    this.maxStackMultiplier = 2,
    this.seed = 91,
  }) : assert(magnetDuration > 0 && magnetRadius > 0 && magnetPullSpeed > 0),
       assert(boostDuration > 0 && boostSpeedMultiplier >= 1),
       assert(boostExitSafetyDuration > 0),
       assert(rewindDuration > 0 && rewindBufferDuration >= rewindDuration),
       assert(
         rewindSnapshotInterval > 0 && rewindSnapshotInterval <= rewindDuration,
       ),
       assert(rewindSafetyDuration > 0 && rewindEffectDuration > 0),
       assert(maxRewindPerRun >= 0 && maxRewindPerRun <= 1),
       assert(spawnChance >= 0 && spawnChance <= 1),
       assert(spawnSpacing > 0 && maxSpawnSpacing >= spawnSpacing),
       assert(spawnDistance > 0 && safetyMargin >= 0 && pickupRadius > 0),
       assert(maxStackMultiplier >= 1);
  final bool enabled;
  final double magnetDuration, magnetRadius, magnetPullSpeed;
  final double boostDuration, boostSpeedMultiplier, boostExitSafetyDuration;
  final double rewindDuration, rewindBufferDuration, rewindSnapshotInterval;
  final double rewindSafetyDuration, rewindEffectDuration;
  final int maxRewindPerRun;
  final double spawnChance, spawnSpacing, maxSpawnSpacing, spawnDistance;
  final double safetyMargin, pickupRadius, maxStackMultiplier;
  final StackingBehavior stackingBehavior;
  final int seed;
}
