/// Tunable run-only collectibles. Distances and hitboxes are world units.
class CollectibleConfig {
  const CollectibleConfig({
    this.richPatterns = false,
    this.maxActiveShards = 96,
    this.lineCount = 5,
    this.spacing = 5,
    this.laneStepSpacing = 24,
    this.rewardCount = 3,
    this.rewardOffset = 8,
    this.elevation = 0.8,
    this.halfExtent = 0.22,
    this.safetyPadding = 0.5,
    this.pickupDuration = 0.28,
  }) : assert(maxActiveShards > 0),
       assert(lineCount > 0 && rewardCount > 0),
       assert(spacing > 0 && laneStepSpacing > 0 && rewardOffset > 0),
       assert(elevation >= 0 && halfExtent > 0 && safetyPadding >= 0),
       assert(pickupDuration > 0);
  final bool richPatterns;
  final int maxActiveShards;
  final int lineCount, rewardCount;
  final double spacing, laneStepSpacing, rewardOffset;
  final double elevation, halfExtent, safetyPadding, pickupDuration;
}
