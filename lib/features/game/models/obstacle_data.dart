import 'prehistoric_hazard_motion.dart';
import 'cyber_hazard_motion.dart';
import 'city_hazard_motion.dart';
import 'era_obstacle.dart';
import 'obstacle_type.dart';
import 'runner_config.dart';

class ObstacleHitbox {
  const ObstacleHitbox({
    required this.width,
    required this.depth,
    required this.bottom,
    required this.top,
  });
  final double width, depth, bottom, top;
}

/// Pure gameplay data; no Component, canvas coordinates, or asset dependency.
class ObstacleData {
  ObstacleData({
    required this.id,
    required this.lane,
    required this.distanceAhead,
    required this.type,
    required this.hitbox,
    this.active = true,
    this.definition,
    this.motion,
    this.prehistoricMotion,
    this.challengePattern,
    this.cyberMotion,
  }) : assert(lane >= 0 && lane <= 2),
       assert(definition == null || definition.behavior == type);

  ObstacleData copy() => ObstacleData(
    id: id,
    lane: lane,
    distanceAhead: distanceAhead,
    type: type,
    hitbox: hitbox,
    active: active,
    definition: definition,
    motion: motion?.copy(),
    prehistoricMotion: prehistoricMotion?.copy(),
    challengePattern: challengePattern,
    cyberMotion: cyberMotion?.copy(),
  );

  factory ObstacleData.fromConfig({
    required int id,
    required int lane,
    required double distanceAhead,
    required ObstacleType type,
    RunnerConfig config = const RunnerConfig(),
    EraObstacle? definition,
    CityHazardMotion? motion,
    PrehistoricHazardMotion? prehistoricMotion,
    String? challengePattern,
    CyberHazardMotion? cyberMotion,
  }) => ObstacleData(
    id: id,
    lane: lane,
    distanceAhead: distanceAhead,
    type: type,
    definition: definition,
    motion: motion,
    prehistoricMotion: prehistoricMotion,
    challengePattern: challengePattern,
    cyberMotion: cyberMotion,
    hitbox: ObstacleHitbox(
      width: config.obstacleWidth,
      depth: config.obstacleDepth,
      bottom: type == ObstacleType.slide ? config.slideClearance : 0,
      top: switch (type) {
        ObstacleType.lane =>
          definition?.prehistoricKind == PrehistoricHazardKind.dinosaur
              ? .75
              : definition?.cyberKind != null ||
                    definition?.prehistoricKind != null
              ? 1.6
              : definition?.cityKind?.blockingHeight ?? config.barrierHeight,
        ObstacleType.jump => config.jumpObstacleHeight,
        ObstacleType.slide =>
          definition?.cityKind == null &&
                  definition?.cyberKind == null &&
                  definition?.prehistoricKind == null
              ? config.slideTop
              : 1.9,
      },
    ),
  );

  final String? challengePattern;
  final PrehistoricHazardMotion? prehistoricMotion;
  final CityHazardMotion? motion;
  final CyberHazardMotion? cyberMotion;
  bool get dangerous => cyberMotion?.dangerous ?? true;
  double get visualLane =>
      prehistoricMotion?.lane ??
      cyberMotion?.lane ??
      motion?.lane ??
      lane.toDouble();
  double get lift =>
      prehistoricMotion?.lift ?? cyberMotion?.lift ?? motion?.lift ?? 0;
  double get reservedMinLane =>
      prehistoricMotion?.minimumLane ??
      cyberMotion?.minimumLane ??
      motion?.minimumLane ??
      lane.toDouble();
  double get reservedMaxLane =>
      prehistoricMotion?.maximumLane ??
      cyberMotion?.maximumLane ??
      motion?.maximumLane ??
      lane.toDouble();
  final int id, lane;
  final ObstacleType type;
  final EraObstacle? definition;
  final ObstacleHitbox hitbox;
  final CollisionBehavior collisionBehavior = CollisionBehavior.fatal;
  double distanceAhead;
  bool active;
}
