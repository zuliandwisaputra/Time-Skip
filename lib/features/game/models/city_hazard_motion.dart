import 'dart:math' as math;

enum CityObstacleKind {
  barrier,
  cone,
  parkedCar,
  materials,
  tyres,
  crates,
  roadSign,
  gate,
  crossingCar,
  mergingBus,
  craneDrop,
  movingGate,
  constructionVehicle;

  bool get moving => index >= crossingCar.index;
  bool get vertical => this == craneDrop || this == movingGate;
  // City silhouettes need believable height, while remaining above the existing
  // 1.35-unit jump apex. This does not change Prehistoric/Cyber collision rules.
  double get blockingHeight => this == mergingBus
      ? 1.8
      : this == roadSign
      ? 1.7
      : 1.6;
}

/// Simulation-owned motion. Warning, movement, rendering and collision share this
/// clock; copies are included in the existing obstacle/rewind snapshots.
class CityHazardMotion {
  CityHazardMotion({
    required this.kind,
    required this.sourceLane,
    required this.targetLane,
    this.warningDuration = 1.2,
    this.moveDuration = .65,
    this.elapsed = 0,
    this.cycling = false,
  }) : assert(kind.moving),
       assert(warningDuration >= 0),
       assert(moveDuration > 0);
  final bool cycling;
  final CityObstacleKind kind;
  final double sourceLane, targetLane, warningDuration, moveDuration;
  double elapsed;
  double get phase =>
      cycling ? elapsed % (warningDuration + 2 * moveDuration + 1.9) : elapsed;
  double get progress {
    final t = phase - warningDuration;
    if (!cycling || t <= moveDuration) return (t / moveDuration).clamp(0, 1);
    if (t < moveDuration + .9) return 1;
    return (1 - (t - moveDuration - .9) / moveDuration).clamp(0, 1);
  }

  bool get warning => phase < warningDuration;
  bool get settled => progress >= 1;
  double get lane => sourceLane + (targetLane - sourceLane) * progress;
  double get lift => kind.vertical
      ? (kind == CityObstacleKind.craneDrop ? 6 : 3) * (1 - progress)
      : 0;
  double get minimumLane => math.min(sourceLane, targetLane);
  double get maximumLane => math.max(sourceLane, targetLane);
  void step(double dt) {
    elapsed = cycling
        ? elapsed + dt
        : math.min(elapsed + dt, warningDuration + moveDuration);
  }

  CityHazardMotion copy() => CityHazardMotion(
    kind: kind,
    sourceLane: sourceLane,
    targetLane: targetLane,
    warningDuration: warningDuration,
    moveDuration: moveDuration,
    elapsed: elapsed,
    cycling: cycling,
  );
  static CityHazardMotion? forSpawn(
    CityObstacleKind? kind,
    int lane,
    int safeLane, {
    double warningDuration = 1.2,
    bool cycling = false,
  }) {
    if (kind == null || !kind.moving) return null;
    // Never cross the common escape lane. With the middle lane safe, outer
    // vehicles enter from the sidewalk; otherwise they cross the two blocked lanes.
    final source = kind.vertical
        ? lane.toDouble()
        : safeLane == 1
        ? (lane == 0 ? -.7 : 2.7)
        : [0, 1, 2].firstWhere((n) => n != lane && n != safeLane).toDouble();
    return CityHazardMotion(
      kind: kind,
      sourceLane: source,
      targetLane: lane.toDouble(),
      warningDuration: warningDuration,
      cycling: cycling,
    );
  }
}
