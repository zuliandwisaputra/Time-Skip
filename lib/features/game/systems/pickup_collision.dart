import 'dart:math' as math;

import '../models/collectible_data.dart';
import 'collision_manager.dart';

/// Shared nonfatal swept geometry; resource/reward ownership stays separate.
class PickupCollision {
  const PickupCollision(this.playerDepth, this.laneWidth);
  final double playerDepth, laneWidth;
  bool intersects(
    CollectibleData shard,
    PlayerCollisionPose before,
    PlayerCollisionPose after,
    double previousDistance,
  ) {
    if (!shard.active) return false;
    var enter = 0.0;
    var exit = 1.0;
    bool intersects(double start, double end, double low, double high) {
      final delta = end - start;
      if (delta.abs() < 1e-12) return start >= low && start <= high;
      final a = (low - start) / delta;
      final b = (high - start) / delta;
      enter = math.max(enter, math.min(a, b));
      exit = math.min(exit, math.max(a, b));
      return enter <= exit;
    }

    final zRadius = playerDepth / 2 + shard.halfExtent;
    final xRadius = before.width / 2 + shard.halfExtent;
    if (!intersects(previousDistance, shard.distanceAhead, -zRadius, zRadius) ||
        !intersects(
          before.x - shard.visualLane * laneWidth,
          after.x - shard.visualLane * laneWidth,
          -xRadius,
          xRadius,
        ) ||
        !intersects(
          before.top,
          after.top,
          shard.elevation - shard.halfExtent,
          double.infinity,
        ) ||
        !intersects(
          before.bottom,
          after.bottom,
          double.negativeInfinity,
          shard.elevation + shard.halfExtent,
        )) {
      return false;
    }
    return true;
  }
}
