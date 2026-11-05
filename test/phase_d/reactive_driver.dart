import 'dart:math' as math;
import 'package:time_skip/features/game/models/power_up_type.dart';
import 'package:time_skip/features/game/models/run_state.dart';
import 'package:time_skip/features/game/systems/runner_session.dart';

/// Independent, delayed observer. Never reads safeLane, plans, certificates,
/// RNG, future rows or director state. Only live visible threats and telegraphs.
class ReactiveDriver {
  ReactiveDriver({
    this.greedy = false,
    this.useShift = false,
    this.magnet = false,
    this.latency = .6,
  });
  final bool greedy, useShift, magnet;
  final double latency;
  int? rowId, target;
  double observedAt = 0, nextControl = 0;
  String action = 'run';
  void update(RunnerSession s) {
    if (s.timeAlive + 1e-9 < nextControl) return;
    nextControl = s.timeAlive + .1;
    if (magnet && !s.powerUps.magnetActive) {
      s.powerUps.activate(PowerUpType.magnet);
    }
    final visible =
        s.obstacles
            .where(
              (o) => o.active && o.distanceAhead > -.7 && o.distanceAhead < 55,
            )
            .toList()
          ..sort((a, b) => a.distanceAhead.compareTo(b.distanceAhead));
    if (visible.isEmpty) {
      rowId = null;
      target = null;
      return;
    }
    final first = visible.first;
    final row = visible
        .where((o) => (o.distanceAhead - first.distanceAhead).abs() < 1)
        .toList();
    final id = row.map((o) => o.id).reduce(math.min);
    if (id != rowId) {
      rowId = id;
      observedAt = s.timeAlive;
      target = null;
      action = 'run';
    }
    if (s.timeAlive - observedAt + 1e-9 < latency) return;
    if (target == null) {
      final options = <(int, String, double)>[];
      for (var lane = 0; lane < 3; lane++) {
        // Footprints/direction arrows reveal the advertised swept path.
        final hazards = row
            .where(
              (o) =>
                  lane >= o.reservedMinLane - .45 &&
                  lane <= o.reservedMaxLane + .45,
            )
            .toList();
        String? choice;
        if (hazards.isEmpty) {
          choice = 'run';
        } else if (hazards.every(
          (o) =>
              o.motion == null &&
              o.cyberMotion == null &&
              o.prehistoricMotion == null &&
              o.hitbox.bottom == 0 &&
              o.hitbox.top < s.movement.config.jumpHeight,
        )) {
          choice = 'jump';
        } else if (hazards.every(
          (o) =>
              o.motion == null &&
              o.cyberMotion == null &&
              o.prehistoricMotion == null &&
              o.hitbox.bottom >= s.movement.config.slidingHeight,
        )) {
          choice = 'slide';
        }
        if (choice == null) continue;
        final coins = s.collectibles.shards
            .where(
              (c) =>
                  c.lane == lane &&
                  c.distanceAhead > 0 &&
                  c.distanceAhead <= first.distanceAhead + 20,
            )
            .length;
        final cost =
            (lane - s.movement.lanePosition).abs() * .5 +
            (choice == 'run' ? 0 : 1) -
            (greedy ? coins * .8 : 0);
        options.add((lane, choice, cost));
      }
      options.sort((a, b) => a.$3.compareTo(b.$3));
      if (options.isEmpty) return;
      if (useShift &&
          options.first.$2 != 'run' &&
          s.energy.canShift &&
          s.timeShift.cooldownRemaining <= 0) {
        s.requestTimeShift();
        return;
      }
      target = options.first.$1;
      action = options.first.$2;
    }
    if (!s.movement.isChangingLane && s.movement.targetLane != target) {
      if (s.movement.targetLane < target!) {
        s.movement.moveRight();
      } else {
        s.movement.moveLeft();
      }
    }
    final arrival = first.distanceAhead / s.movement.runSpeed;
    if (s.movement.state == MovementState.running && first.distanceAhead > 0) {
      if (action == 'jump' &&
          arrival <= s.movement.config.jumpDuration / 2 + .03) {
        s.movement.jump();
      }
      if (action == 'slide' &&
          arrival <= s.movement.config.slideDuration / 2 + .03) {
        s.movement.slide();
      }
    }
  }
}
