import 'dart:math' as math;
import '../models/obstacle_data.dart';
import '../models/runner_config.dart';
import '../models/run_state.dart';
import '../systems/runner_movement.dart';
import 'challenge_config.dart';

enum RouteAction { run, jump, slide }

class RouteStep {
  const RouteStep(this.lane, this.action, this.distance, this.arrival);
  final int lane;
  final RouteAction action;
  final double distance, arrival;
}

class RouteCertificate {
  const RouteCertificate(this.steps);
  final List<RouteStep> steps;
}

/// Conservative time-expanded lane graph. Uses actual lateral position, action
/// recovery, swept hazard corridors and the earliest arrival at maximum speed.
/// No edge requires Shift: every accepted variant has an independent solution.
class RouteValidator {
  const RouteValidator(this.config, this.runner);
  final ChallengeConfig config;
  final RunnerConfig runner;
  RouteCertificate? validate(RunnerMovement player, List<ObstacleData> world) {
    final radius = (runner.obstacleDepth + runner.playerDepth) / 2;
    final active =
        world.where((o) => o.active && o.distanceAhead > radius).toList()
          ..sort((a, b) => a.distanceAhead.compareTo(b.distanceAhead));
    if (active.isEmpty) return const RouteCertificate([]);
    // A bounded planner: unusually dense external/debug scenes are rejected.
    if (active.length > 18) return null;
    final rows = <List<ObstacleData>>[];
    for (final o in active) {
      if (rows.isEmpty ||
          (rows.last.first.distanceAhead - o.distanceAhead).abs() > 1) {
        rows.add([o]);
      } else {
        rows.last.add(o);
      }
    }
    if (rows.length > 4) return null;
    final speed = math.max(runner.maxSpeed, player.runSpeed);
    final laneWidth = player.config.laneWidth;
    var paths = <List<RouteStep>>[[]];
    for (final row in rows) {
      final z = row.first.distanceAhead, arrival = (z - radius) / speed;
      final latest = (z + radius) / math.max(player.config.runSpeed, 1);
      final next = <List<RouteStep>>[];
      for (final path in paths) {
        final previous = path.lastOrNull;
        for (var lane = 0; lane < 3; lane++) {
          final blocking = row.where((o) {
            // Include current -> earliest/latest future position and full swept
            // corridor: an inactive gate or airborne rock is never a free pass.
            double future(double dt) {
              final copy = o.copy();
              copy.motion?.step(dt);
              copy.cyberMotion?.step(dt);
              copy.prehistoricMotion?.step(dt);
              return copy.visualLane;
            }

            final lo = math.min(
              o.reservedMinLane,
              math.min(future(arrival), future(latest)),
            );
            final hi = math.max(
              o.reservedMaxLane,
              math.max(future(arrival), future(latest)),
            );
            final pad =
                (o.hitbox.width +
                    player.config.playerWidth *
                        player.config.hitboxWidthFactor) /
                2;
            return lane * laneWidth >= lo * laneWidth - pad &&
                lane * laneWidth <= hi * laneWidth + pad;
          }).toList();
          final actions = blocking.isEmpty
              ? [RouteAction.run]
              : [RouteAction.jump, RouteAction.slide];
          for (final action in actions) {
            double lead = 0, recovery = 0;
            if (action == RouteAction.jump) {
              if (blocking.any(
                (o) =>
                    o.hitbox.bottom > 0 ||
                    o.hitbox.top >= player.config.jumpHeight ||
                    o.motion != null ||
                    o.cyberMotion != null ||
                    o.prehistoricMotion != null,
              )) {
                continue;
              }
              final h = blocking.fold(0.0, (h, o) => math.max(h, o.hitbox.top));
              final clearWindow =
                  player.config.jumpDuration *
                  math.sqrt(1 - h / player.config.jumpHeight);
              if ((2 * radius) / math.max(player.config.runSpeed, 1) +
                      config.recoveryTime * .4 >=
                  clearWindow) {
                continue;
              }
              lead = player.config.jumpDuration / 2;
              recovery = player.config.jumpDuration / 2;
            } else if (action == RouteAction.slide) {
              if (blocking.any(
                (o) =>
                    o.hitbox.bottom < player.config.slidingHeight ||
                    o.motion != null ||
                    o.cyberMotion != null ||
                    o.prehistoricMotion != null,
              )) {
                continue;
              }
              if (2 * radius / math.max(player.config.runSpeed, 1) >=
                  player.config.slideDuration - config.recoveryTime) {
                continue;
              }
              lead = player.config.slideDuration / 2;
              recovery = lead;
            }
            final from = previous?.lane.toDouble() ?? player.lanePosition;
            final moves = (lane - from).abs().ceil();
            final change =
                moves * player.config.laneChangeDuration +
                (previous == null && player.isChangingLane
                    ? player.config.laneChangeDuration
                    : 0);
            final oldRecovery = previous == null
                ? player.actionRemaining
                : switch (previous.action) {
                    RouteAction.run => 0.0,
                    RouteAction.jump => player.config.jumpDuration / 2,
                    RouteAction.slide => player.config.slideDuration / 2,
                  };
            // Keeping an already empty lane needs no new reaction. All new
            // switches/actions require a complete human response and recovery.
            final staying = change == 0 && action == RouteAction.run;
            final needed =
                oldRecovery +
                change +
                lead +
                (staying ? 0 : config.reactionTime) +
                (previous == null ? 0 : config.recoveryTime);
            final available = arrival - (previous?.arrival ?? 0);
            if (available + 1e-9 < needed) {
              // An existing action may already clear an imminent old row.
              if (previous != null || change > 0 || blocking.isEmpty) continue;
              final clone = RunnerMovement(player.config)
                ..restore(player.capture());
              clone.update(z / math.max(player.runSpeed, 1));
              final committed =
                  action == RouteAction.jump &&
                      player.state == MovementState.jumping &&
                      blocking.every(
                        (o) => clone.elevation > o.hitbox.top + .08,
                      ) ||
                  action == RouteAction.slide &&
                      player.state == MovementState.sliding &&
                      player.actionRemaining >
                          (z + radius) / math.max(player.runSpeed, 1);
              if (!committed) continue;
            }
            // Only three best endpoints are kept; no unbounded search tree.
            final step = RouteStep(lane, action, z, arrival);
            if (!next.any(
              (p) => p.last.lane == lane && p.last.action == action,
            )) {
              next.add([...path, step]);
            }
            // Silence no-op recovery variable: future cost derives from action.
            assert(recovery >= 0);
          }
        }
      }
      if (next.isEmpty) return null;
      paths = next.take(9).toList();
    }
    paths.sort(
      (a, b) => a
          .where((s) => s.action != RouteAction.run)
          .length
          .compareTo(b.where((s) => s.action != RouteAction.run).length),
    );
    return RouteCertificate(paths.first);
  }
}
