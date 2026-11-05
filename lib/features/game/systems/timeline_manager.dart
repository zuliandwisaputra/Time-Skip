import '../models/cyber_hazard_motion.dart';
import '../models/city_hazard_motion.dart';
import '../models/era_type.dart';
import '../world/era/era_catalog.dart';
import '../models/simulation_snapshots.dart';
import 'dart:math' as math;

import '../models/obstacle_data.dart';
import '../models/runner_config.dart';
import '../models/time_shift_config.dart';
import '../models/timeline_state.dart';
import '../models/timeline_variant.dart';
import 'era_manager.dart';
import 'runner_movement.dart';
import 'spawn_manager.dart';

class TimelineManager {
  TimelineManager(this.config, this.runner, {EraManager? era})
    : era = era ?? EraManager(),
      _state = config.initialTimeline;
  final TimeShiftConfig config;
  final RunnerConfig runner;
  final EraManager era;
  TimelineState _state;
  TimelineState get state => _state;
  final List<TimelineObstacleSet> _groups = [];
  List<TimelineObstacleSet> get groups => List.unmodifiable(_groups);
  List<ObstacleData> get allObstacles => _groups.expand((g) => g.all).toList();
  List<ObstacleData> get obstacles =>
      _groups.expand((g) => g.enabled(_state)).toList();

  /// Preserve a common escape lane while genuinely changing occupied lanes.
  /// A two-barrier row becomes one barrier in B, opening an additional route.
  TimelineObstacleSet pair(SpawnPlan plan) {
    if (plan.alternate != null) {
      return TimelineObstacleSet(
        primary: plan.obstacles,
        alternate: plan.alternate!,
      );
    }
    final first = plan.obstacles.first;
    final alternateLane = [
      0,
      1,
      2,
    ].firstWhere((lane) => lane != plan.safeLane && lane != first.lane);
    final alternateDefinition = EraCatalog.configFor(
      first.definition?.era ?? era.current,
    ).alternateFor(first.definition, first.type);
    return TimelineObstacleSet(
      primary: plan.obstacles,
      alternate: [
        ObstacleData.fromConfig(
          id: -first.id - 1,
          lane: alternateLane,
          distanceAhead: first.distanceAhead,
          type: first.type,
          config: runner,
          definition: alternateDefinition,
          cyberMotion: CyberHazardMotion.forSpawn(
            alternateDefinition.cyberKind,
            alternateLane,
            plan.safeLane,
            warningDuration: first.cyberMotion?.warningDuration ?? 1.2,
          ),
          motion: era.current == EraType.modern
              ? CityHazardMotion.forSpawn(
                  alternateDefinition.cityKind,
                  alternateLane,
                  plan.safeLane,
                  warningDuration: first.motion?.warningDuration ?? 1.2,
                )
              : null,
        ),
      ],
    );
  }

  void add(TimelineObstacleSet group) => _groups.add(group);

  double safetyDistance(RunnerMovement player) => math.max(
    config.timelineShiftSafetyDistance,
    math.max(runner.maxSpeed, player.runSpeed) *
            (runner.reactionTime +
                runner.safetyMargin +
                player.actionRemaining +
                2 * player.config.laneChangeDuration +
                (player.isChangingLane
                    ? player.config.laneChangeDuration
                    : 0)) +
        (runner.playerDepth + runner.obstacleDepth) / 2,
  );

  void switchTimeline(RunnerMovement player) {
    final target = _state.other;
    final radius = safetyDistance(player);
    for (final group in _groups) {
      // Never activate these later inside the collision zone, even after re-shift.
      group.suppressNear(target, radius);
    }
    _state = target;
  }

  void removeExpired() =>
      _groups.removeWhere((g) => g.all.every((o) => !o.active));

  void clearWorld({TimelineState? target}) {
    for (final obstacle in allObstacles) {
      obstacle.active = false;
    }
    _groups.clear();
    if (target != null) _state = target;
  }

  void reset() => clearWorld(target: config.initialTimeline);

  TimelineSnapshot capture() =>
      (state: _state, groups: _groups.map((g) => g.copy()).toList());
  void restore(TimelineSnapshot s) {
    clearWorld(target: s.state);
    _groups.addAll(s.groups.map((g) => g.copy()));
  }

  void suppressRecovery(RunnerMovement player) {
    for (final group in _groups) {
      group.suppressNear(TimelineState.primary, safetyDistance(player));
      group.suppressNear(TimelineState.alternate, safetyDistance(player));
    }
  }
}
