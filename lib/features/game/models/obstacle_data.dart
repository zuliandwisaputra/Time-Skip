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
  );

  factory ObstacleData.fromConfig({
    required int id,
    required int lane,
    required double distanceAhead,
    required ObstacleType type,
    RunnerConfig config = const RunnerConfig(),
    EraObstacle? definition,
  }) => ObstacleData(
    id: id,
    lane: lane,
    distanceAhead: distanceAhead,
    type: type,
    definition: definition,
    hitbox: ObstacleHitbox(
      width: config.obstacleWidth,
      depth: config.obstacleDepth,
      bottom: type == ObstacleType.slide ? config.slideClearance : 0,
      top: switch (type) {
        ObstacleType.lane => config.barrierHeight,
        ObstacleType.jump => config.jumpObstacleHeight,
        ObstacleType.slide => config.slideTop,
      },
    ),
  );

  final int id, lane;
  final ObstacleType type;
  final EraObstacle? definition;
  final ObstacleHitbox hitbox;
  final CollisionBehavior collisionBehavior = CollisionBehavior.fatal;
  double distanceAhead;
  bool active;
}
