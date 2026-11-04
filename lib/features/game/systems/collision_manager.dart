import 'dart:math' as math;

import '../models/obstacle_data.dart';
import '../models/runner_config.dart';
import 'runner_movement.dart';

class PlayerCollisionPose {
  const PlayerCollisionPose(this.x, this.bottom, this.top, this.width);
  factory PlayerCollisionPose.fromMovement(RunnerMovement movement) =>
      PlayerCollisionPose(
        movement.lanePosition * movement.config.laneWidth,
        movement.elevation,
        movement.elevation + movement.bodyHeight,
        movement.config.playerWidth * movement.config.hitboxWidthFactor,
      );
  final double x, bottom, top, width;
}

/// Swept world-space bounds: target lane and screen pixels are never colliders.
class CollisionManager {
  const CollisionManager(this.config, this.laneWidth);
  final RunnerConfig config;
  final double laneWidth;

  bool collides(
    ObstacleData obstacle,
    PlayerCollisionPose before,
    PlayerCollisionPose after,
    double previousDistance,
  ) {
    if (!obstacle.active) return false;
    var enter = 0.0;
    var exit = 1.0;
    bool intersect(double start, double end, double low, double high) {
      final delta = end - start;
      if (delta.abs() < 1e-12) return start > low && start < high;
      final a = (low - start) / delta;
      final b = (high - start) / delta;
      enter = math.max(enter, math.min(a, b));
      exit = math.min(exit, math.max(a, b));
      return enter < exit;
    }

    final zRadius = (obstacle.hitbox.depth + config.playerDepth) / 2;
    if (!intersect(
      previousDistance,
      obstacle.distanceAhead,
      -zRadius,
      zRadius,
    )) {
      return false;
    }
    final xRadius = (obstacle.hitbox.width + before.width) / 2;
    if (!intersect(
      before.x - obstacle.lane * laneWidth,
      after.x - obstacle.lane * laneWidth,
      -xRadius,
      xRadius,
    )) {
      return false;
    }
    if (!intersect(
      before.top,
      after.top,
      obstacle.hitbox.bottom,
      double.infinity,
    )) {
      return false;
    }
    if (!intersect(
      before.bottom,
      after.bottom,
      double.negativeInfinity,
      obstacle.hitbox.top,
    )) {
      return false;
    }
    return enter < exit;
  }
}
