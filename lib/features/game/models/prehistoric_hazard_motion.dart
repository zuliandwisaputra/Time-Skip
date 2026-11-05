import 'dart:math' as math;

enum PrehistoricHazardKind {
  dinosaur,
  fallingRock,
  fallingTree,
  lava,
  plant,
  overheadLog,
}

class PrehistoricHazardMotion {
  PrehistoricHazardMotion({
    required this.kind,
    required this.sourceLane,
    required this.targetLane,
    this.warningDuration = 1.6,
    this.moveDuration = .65,
    this.elapsed = 0,
  });
  final PrehistoricHazardKind kind;
  final double sourceLane, targetLane, warningDuration, moveDuration;
  double elapsed;
  bool get warning => elapsed < warningDuration;
  double get progress =>
      ((elapsed - warningDuration) / moveDuration).clamp(0, 1);
  double get lane => sourceLane + (targetLane - sourceLane) * progress;
  double get lift => kind == PrehistoricHazardKind.fallingRock
      ? 5 * (1 - progress)
      : kind == PrehistoricHazardKind.fallingTree
      ? 3 * (1 - progress)
      : 0;
  double get minimumLane => math.min(sourceLane, targetLane);
  double get maximumLane => math.max(sourceLane, targetLane);
  void step(double dt) {
    elapsed += dt;
  }

  PrehistoricHazardMotion copy() => PrehistoricHazardMotion(
    kind: kind,
    sourceLane: sourceLane,
    targetLane: targetLane,
    warningDuration: warningDuration,
    moveDuration: moveDuration,
    elapsed: elapsed,
  );
}
