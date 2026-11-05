import 'dart:math' as math;

import '../models/collectible_config.dart';
import '../models/collectible_data.dart';
import '../models/movement_config.dart';
import '../models/obstacle_data.dart';
import '../models/runner_config.dart';
import 'runner_movement.dart';

/// Every offered trail has a lane-only escape route; no hidden jump/slide demand.
class CollectibleSafety {
  const CollectibleSafety(this.config, this.runner, this.movement);
  final CollectibleConfig config;
  final RunnerConfig runner;
  final MovementConfig movement;

  bool conflicts(CollectibleRouteSegment segment, ObstacleData obstacle) {
    if (!obstacle.active) return false;
    final zPadding =
        runner.playerDepth / 2 + config.halfExtent + config.safetyPadding;
    if (obstacle.distanceAhead + obstacle.hitbox.depth / 2 <
            segment.near - zPadding ||
        obstacle.distanceAhead - obstacle.hitbox.depth / 2 >
            segment.far + zPadding) {
      return false;
    }
    final xPadding = math.max(
      movement.playerWidth * movement.hitboxWidthFactor / 2,
      config.halfExtent,
    );
    final minX = obstacle.reservedMinLane * movement.laneWidth;
    final maxX = obstacle.reservedMaxLane * movement.laneWidth;
    return maxX + obstacle.hitbox.width / 2 >=
            segment.minLane * movement.laneWidth - xPadding &&
        minX - obstacle.hitbox.width / 2 <=
            segment.maxLane * movement.laneWidth + xPadding;
  }

  List<CollectibleRouteSegment>? validate(
    List<CollectibleData> shards,
    RunnerMovement player,
    List<ObstacleData> obstacles,
    List<CollectibleData> existing,
  ) {
    if (shards.isEmpty) return null;
    final first = shards.first;
    final lead =
        runner.reactionTime +
        runner.safetyMargin +
        player.actionRemaining +
        (player.isChangingLane ? movement.laneChangeDuration : 0) +
        (first.lane - player.lanePosition).abs().ceil() *
            movement.laneChangeDuration;
    if ((first.distanceAhead - runner.playerDepth / 2 - first.halfExtent) /
            runner.maxSpeed <
        lead) {
      return null;
    }
    final route = <CollectibleRouteSegment>[];

    List<CollectibleRouteSegment>? connect(
      CollectibleData from,
      CollectibleData to,
    ) {
      final gap = to.distanceAhead - from.distanceAhead;
      if (gap <= 2 * config.halfExtent) return null;
      if (from.lane == to.lane) {
        return [
          CollectibleRouteSegment(
            from.distanceAhead,
            to.distanceAhead,
            from.lane.toDouble(),
            from.lane.toDouble(),
          ),
        ];
      }
      // Place reaction and lane movement in distance space using maximum speed.
      // At lower speeds the same corridor only provides more time to respond.
      final start =
          from.distanceAhead +
          runner.maxSpeed * (runner.reactionTime + runner.safetyMargin);
      final end =
          start +
          runner.maxSpeed *
              (to.lane - from.lane).abs() *
              movement.laneChangeDuration;
      if (end + 2 * config.halfExtent > to.distanceAhead) return null;
      return [
        CollectibleRouteSegment(
          from.distanceAhead,
          start,
          from.lane.toDouble(),
          from.lane.toDouble(),
        ),
        CollectibleRouteSegment(
          start,
          end,
          math.min(from.lane, to.lane).toDouble(),
          math.max(from.lane, to.lane).toDouble(),
        ),
        CollectibleRouteSegment(
          end,
          to.distanceAhead,
          to.lane.toDouble(),
          to.lane.toDouble(),
        ),
      ];
    }

    final pending =
        existing.where((s) => s.active && s.distanceAhead >= 0).toList()
          ..sort((a, b) => a.distanceAhead.compareTo(b.distanceAhead));
    if (pending.isNotEmpty) {
      final connection = connect(pending.last, first);
      if (connection == null) {
        return null; // Never interleave conflicting trails.
      }
      // Existing waypoints already have a certified, reserved route. Extend
      // its tail instead of demanding a new direct path through that route's hazards.
      route.addAll(connection);
    } else {
      route.add(
        CollectibleRouteSegment(
          0,
          first.distanceAhead,
          math.min(player.lanePosition, first.lane.toDouble()),
          math.max(player.lanePosition, first.lane.toDouble()),
        ),
      );
    }
    for (var i = 1; i < shards.length; i++) {
      final connection = connect(shards[i - 1], shards[i]);
      if (connection == null) return null;
      route.addAll(connection);
    }
    final last = shards.last;
    final recovery =
        runner.maxSpeed *
        (runner.reactionTime +
            2 * movement.laneChangeDuration +
            runner.safetyMargin);
    route.add(
      CollectibleRouteSegment(
        last.distanceAhead,
        last.distanceAhead + recovery,
        last.lane.toDouble(),
        last.lane.toDouble(),
      ),
    );
    if (route.any((segment) => obstacles.any((o) => conflicts(segment, o)))) {
      return null;
    }
    return route;
  }
}
