import '../models/cyber_hazard_motion.dart';
import '../models/city_hazard_motion.dart';
import '../models/era_type.dart';
import 'broken_timeline_manager.dart';
import '../world/era/mixed_obstacle_pool.dart';
import '../models/spawn_plan.dart';
export '../models/spawn_plan.dart';
import '../models/simulation_snapshots.dart';
import 'dart:math' as math;

import '../models/movement_config.dart';
import '../models/obstacle_data.dart';
import '../models/runner_config.dart';
import 'era_manager.dart';
import 'runner_movement.dart';

/// One simple row at a time, with a reachable lane escape even for jump/slide rows.
class SpawnManager {
  SpawnManager(this.config, this.movementConfig, {EraManager? era, this.broken})
    : era = era ?? EraManager(),
      _random = math.Random(config.spawnSeed),
      timeUntilSpawn = config.initialGrace;
  final BrokenTimelineManager? broken;
  final RunnerConfig config;
  final EraManager era;
  final MovementConfig movementConfig;
  late math.Random _random;
  double timeUntilSpawn;
  int _randomCalls = 0;
  int _nextId = 0;
  int _patternIndex = 0;
  SpawnPlan? lastPlan;

  // Budget for reacting, completing the current action, and crossing two lanes.
  double get minimumRowGap =>
      config.maxSpeed *
          (config.reactionTime +
              2 * movementConfig.laneChangeDuration +
              math.max(
                movementConfig.jumpDuration,
                movementConfig.slideDuration,
              ) +
              config.safetyMargin) +
      config.obstacleDepth +
      config.playerDepth;

  double requiredLeadTime(RunnerMovement player, int safeLane) =>
      config.reactionTime +
      player.actionRemaining +
      (player.isChangingLane ? movementConfig.laneChangeDuration : 0) +
      (safeLane - player.lanePosition).abs().ceil() *
          movementConfig.laneChangeDuration +
      config.safetyMargin;

  SpawnPlan? update(
    double dt,
    RunnerMovement player,
    List<ObstacleData> existing,
    double requestedInterval, {
    bool Function(SpawnPlan)? isAllowed,
  }) {
    timeUntilSpawn = math.max(0, timeUntilSpawn - dt);
    if (timeUntilSpawn > 1e-9) return null;
    // Use max speed, not just current speed: future acceleration cannot shrink
    // the promised response/recovery window below this conservative bound.
    for (final obstacle in existing.where((o) => o.active)) {
      if (config.spawnDistance - obstacle.distanceAhead < minimumRowGap) {
        return null;
      }
    }
    final lead =
        (config.spawnDistance -
            (config.obstacleDepth + config.playerDepth) / 2) /
        config.maxSpeed;
    _randomCalls++;
    final candidates = [0, 1, 2]..shuffle(_random);
    final safeLanes = candidates
        .where((lane) => requiredLeadTime(player, lane) <= lead)
        .toList();
    if (safeLanes.isEmpty) return null; // Defer rather than emit an unsafe row.

    final safeLane = safeLanes.first;
    final blocked = [0, 1, 2].where((lane) => lane != safeLane).toList();
    final pattern =
        era.config.patterns[_patternIndex % era.config.patterns.length];
    final type = pattern.behavior;
    // Favor a hazard in the current lane, but never close the certified escape.
    final target = blocked.contains(player.targetLane)
        ? player.targetLane
        : blocked.first;
    final lanes = pattern.blockedLanes == 2 ? blocked : [target];
    final obstacles = <ObstacleData>[];
    for (final lane in lanes) {
      final id = _nextId + lanes.indexOf(lane);
      final definition = broken?.active == true
          ? MixedObstaclePool.pick(type, id)
          : era.config.obstacleFor(type, id);
      final warning = math.max(
        1.2,
        config.reactionTime +
            config.safetyMargin +
            2 * movementConfig.laneChangeDuration,
      );
      final motion = era.current == EraType.modern
          ? CityHazardMotion.forSpawn(
              definition.cityKind,
              lane,
              safeLane,
              warningDuration: warning,
            )
          : null;
      final cyber = CyberHazardMotion.forSpawn(
        definition.cyberKind,
        lane,
        safeLane,
        warningDuration: warning,
      );
      if (cyber != null &&
          lead < warning + cyber.moveDuration + config.safetyMargin) {
        return null;
      }
      // A moving threat has to complete its advertised approach before reaching
      // the collision plane even at max normal speed. Otherwise defer the row.
      if (motion != null &&
          lead < warning + motion.moveDuration + config.safetyMargin) {
        return null;
      }
      obstacles.add(
        ObstacleData.fromConfig(
          id: id,
          lane: lane,
          distanceAhead: config.spawnDistance,
          type: type,
          config: config,
          definition: definition,
          motion: motion,
          cyberMotion: cyber,
        ),
      );
    }
    final candidate = SpawnPlan(
      obstacles,
      safeLane,
      lead,
      requiredLeadTime(player, safeLane),
    );
    if (isAllowed != null && !isAllowed(candidate)) return null;
    _nextId += obstacles.length;
    _patternIndex++;
    timeUntilSpawn = requestedInterval;
    return lastPlan = candidate;
  }

  void beginEra() {
    timeUntilSpawn = config.initialGrace;
    _patternIndex = 0;
    lastPlan = null;
  }

  void reset() {
    _random = math.Random(config.spawnSeed);
    _randomCalls = 0;
    timeUntilSpawn = config.initialGrace;
    _nextId = 0;
    _patternIndex = 0;
    lastPlan = null;
  }

  SpawnSnapshot capture() => (
    random: _randomCalls,
    nextId: _nextId,
    pattern: _patternIndex,
    remaining: timeUntilSpawn,
    lastPlan: lastPlan?.copy(),
  );
  void restore(SpawnSnapshot s) {
    _random = math.Random(config.spawnSeed);
    _randomCalls = s.random;
    for (var i = 0; i < _randomCalls; i++) {
      [0, 1, 2].shuffle(_random);
    }
    _nextId = s.nextId;
    _patternIndex = s.pattern;
    timeUntilSpawn = s.remaining;
    lastPlan = s.lastPlan?.copy();
  }
}
