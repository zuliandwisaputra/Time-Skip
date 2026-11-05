import 'dart:math' as math;
import '../../models/collectible_config.dart';
import '../../models/collectible_data.dart';
import '../../models/obstacle_data.dart';
import '../../models/runner_config.dart';
import '../../systems/collectible_safety.dart';
import '../../systems/runner_movement.dart';

/// Independent, deterministic reward branches. No branch requires collecting its siblings.
class ShardPatternPlanner {
  const ShardPatternPlanner(this.config, this.runner, this.safety);
  final CollectibleConfig config;
  final RunnerConfig runner;
  final CollectibleSafety safety;
  static const sequence = [
    ShardPattern.line,
    ShardPattern.doubleLane,
    ShardPattern.threeLaneWave,
    ShardPattern.zigzag,
    ShardPattern.jumpArc,
    ShardPattern.snake,
    ShardPattern.afterObstacle,
  ];
  List<List<CollectibleData>> candidates(
    ShardPattern pattern,
    int safeLane,
    RunnerMovement player,
    int startId,
  ) {
    final speed = math.max(runner.maxSpeed, player.runSpeed);
    final branches = <List<(int, double, double)>>[];
    final lead = math.max(
      24.0,
      speed *
              (runner.reactionTime +
                  runner.safetyMargin +
                  player.actionRemaining +
                  2 * player.config.laneChangeDuration) +
          2,
    );
    final step =
        speed *
            (runner.reactionTime +
                runner.safetyMargin +
                player.config.laneChangeDuration) +
        2;
    List<(int, double, double)> line(int lane, double start, int count) => [
      for (var i = 0; i < count; i++) (lane, start + i * 3.2, config.elevation),
    ];
    List<(int, double, double)> winding(List<int> lanes) {
      // Pass the current obstacle row in its certified common escape lane,
      // then change lanes beyond it. This works in both timeline variants.
      var distance = math.max(
        lead + step,
        runner.spawnDistance + config.rewardOffset,
      );
      var previous = safeLane;
      final points = <(int, double, double)>[
        (safeLane, lead, config.elevation),
        (safeLane, distance, config.elevation),
      ];
      for (final lane in lanes) {
        if (lane == previous) continue;
        distance += step * (lane - previous).abs();
        points.add((lane, distance, config.elevation));
        previous = lane;
      }
      return points;
    }

    switch (pattern) {
      case ShardPattern.line:
        branches.add(line(safeLane, lead, 6));
      case ShardPattern.laneChange:
      case ShardPattern.zigzag:
        branches.add(winding(safeLane == 2 ? [1, 0] : [0, 1, 2]));
      case ShardPattern.doubleLane:
        branches.add(line(safeLane, lead, 6));
        branches.add(line((safeLane + 1) % 3, lead + 2, 6));
      case ShardPattern.threeLaneWave:
        for (var lane = 0; lane < 3; lane++) {
          branches.add(line(lane, lead + (lane == 1 ? 0 : 4), 5));
        }
      case ShardPattern.jumpArc:
        branches.add([
          for (var i = 0; i < 6; i++)
            (
              safeLane,
              lead + i * player.runSpeed * player.config.jumpDuration / 7,
              config.elevation +
                  4 *
                      player.config.jumpHeight *
                      ((i + 1) / 7) *
                      (1 - (i + 1) / 7),
            ),
        ]);
      case ShardPattern.snake:
        branches.add(winding([0, 1, 2, 1, 0]));
      case ShardPattern.afterObstacle:
        branches.add(
          line(safeLane, runner.spawnDistance + config.rewardOffset, 6),
        );
    }
    var id = startId;
    return [
      for (final branch in branches)
        [
          for (final p in branch)
            CollectibleData(
              id: id++,
              lane: p.$1,
              distanceAhead: p.$2,
              elevation: p.$3,
              halfExtent: config.halfExtent,
              pattern: pattern,
            ),
        ],
    ];
  }

  List<CollectibleRouteSegment>? validate(
    List<CollectibleData> branch,
    RunnerMovement player,
    List<ObstacleData> obstacles,
  ) {
    if (branch.isEmpty) return null;
    final speed = math.max(runner.maxSpeed, player.runSpeed);
    final first = branch.first;
    final lead =
        runner.reactionTime +
        runner.safetyMargin +
        player.actionRemaining +
        ((first.lane - player.lanePosition).abs().ceil() +
                (player.isChangingLane ? 1 : 0)) *
            player.config.laneChangeDuration;
    if ((first.distanceAhead - runner.playerDepth / 2 - first.halfExtent) /
            speed <
        lead) {
      return null;
    }
    final route = <CollectibleRouteSegment>[];
    // The player may choose this branch after responding to hazards already ahead.
    // Entry corridor is checked too, so reward never telegraphs an impossible crossing.
    route.add(
      CollectibleRouteSegment(
        0,
        first.distanceAhead,
        math.min(player.lanePosition, first.lane.toDouble()),
        math.max(player.lanePosition, first.lane.toDouble()),
      ),
    );
    for (var i = 1; i < branch.length; i++) {
      final a = branch[i - 1], b = branch[i];
      final gap = b.distanceAhead - a.distanceAhead;
      if (gap <= config.halfExtent * 2) return null;
      if (a.lane != b.lane &&
          gap / speed <
              runner.reactionTime +
                  runner.safetyMargin +
                  (a.lane - b.lane).abs() * player.config.laneChangeDuration) {
        return null;
      }
      route.add(
        CollectibleRouteSegment(
          a.distanceAhead,
          b.distanceAhead,
          math.min(a.lane, b.lane).toDouble(),
          math.max(a.lane, b.lane).toDouble(),
        ),
      );
    }
    final last = branch.last;
    route.add(
      CollectibleRouteSegment(
        last.distanceAhead,
        last.distanceAhead +
            speed * (player.config.laneChangeDuration + runner.safetyMargin),
        last.lane.toDouble(),
        last.lane.toDouble(),
      ),
    );
    if (route.any((r) => obstacles.any((o) => safety.conflicts(r, o)))) {
      return null;
    }
    // Arc is sampled from the existing jump parabola. Collision-safe corridor
    // includes landing; no jump-only route is used as the mandatory escape lane.
    return route;
  }
}
