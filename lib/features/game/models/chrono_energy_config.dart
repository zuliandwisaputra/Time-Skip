class ChronoEnergyConfig {
  const ChronoEnergyConfig({
    this.maximum = 100,
    this.initial = 100,
    this.shiftCost = 25,
    this.pickupRestore = 20,
    this.pickupSpawnChance = 0.35,
    this.pickupHalfExtent = 0.28,
    this.pickupSafetyMargin = 0.75,
    this.pickupTrailOffset = 2.5,
    this.pickupElevation = 0.8,
    this.pickupSeed = 41,
  }) : assert(maximum > 0 && maximum <= 100),
       assert(initial >= 0 && initial <= maximum),
       assert(shiftCost > 0 && shiftCost <= maximum),
       assert(pickupRestore > 0),
       assert(pickupSpawnChance >= 0 && pickupSpawnChance <= 1),
       assert(pickupHalfExtent > 0 && pickupSafetyMargin >= 0),
       assert(pickupTrailOffset > 0 && pickupElevation >= 0);
  final double maximum, initial, shiftCost, pickupRestore;
  final double pickupSpawnChance, pickupHalfExtent, pickupSafetyMargin;
  final double pickupTrailOffset, pickupElevation;
  final int pickupSeed;
}
