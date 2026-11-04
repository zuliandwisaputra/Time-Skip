import '../models/simulation_snapshots.dart';
import 'dart:math' as math;
import '../models/collectible_data.dart';
import '../models/era_type.dart';
import '../models/movement_config.dart';
import '../models/obstacle_data.dart';
import '../models/portal_config.dart';
import '../models/portal_data.dart';
import '../models/runner_config.dart';
import 'collision_manager.dart';
import 'portal_trigger.dart';
import 'runner_movement.dart';

/// Milestones are minimum spawn distances. Preparation reserves a clean approach.
class PortalManager {
  PortalManager(this.config, this.runner, MovementConfig movement)
    : _random = math.Random(config.seed),
      nextPortalDistance = config.firstPortalDistance,
      trigger = PortalTrigger(runner.playerDepth, movement.laneWidth) {
    if (config.eraSequence.isEmpty) {
      throw ArgumentError('eraSequence must not be empty');
    }
  }
  final PortalConfig config;
  final RunnerConfig runner;
  final PortalTrigger trigger;
  math.Random _random;
  int _randomCalls = 0;
  int _nextId = 0;
  PortalData? portal;
  double nextPortalDistance;
  double safeUntilDistance = 0;
  int entries = 0;
  bool preparing(double distance) =>
      config.enabled && portal == null && distance >= nextPortalDistance;
  bool protects(double distance) => distance < safeUntilDistance - 1e-9;
  bool canSpawnObstacles(double distance) =>
      !protects(distance) && portal == null && !preparing(distance);

  PortalData? trySpawn({
    required double distance,
    required EraType currentEra,
    required RunnerMovement player,
    required List<ObstacleData> obstacles,
    required List<CollectibleData> collectibles,
    required double timeSinceShift,
    double approachSpeed = 0,
  }) {
    if (!preparing(distance) ||
        protects(distance) ||
        timeSinceShift < config.shiftSafetyDelay ||
        player.actionRemaining > 1e-9 ||
        player.isChangingLane) {
      return null;
    }
    final padding = (runner.playerDepth + config.portalTriggerSize.depth) / 2;
    final lead =
        (config.spawnDistance - padding) /
        math.max(runner.maxSpeed, approachSpeed);
    if (lead <
        runner.reactionTime +
            runner.safetyMargin +
            player.config.laneChangeDuration) {
      return null;
    }
    // Both timelines and the full approach must be clear. Future waves are gated
    // until entry/miss, so neither a shift nor another spawn can turn it fatal.
    for (final obstacle in obstacles.where((o) => o.active)) {
      if (obstacle.distanceAhead >= -padding - obstacle.hitbox.depth / 2 &&
          obstacle.distanceAhead <=
              config.spawnDistance +
                  config.safetyDistanceBeforePortal +
                  obstacle.hitbox.depth / 2) {
        return null;
      }
      if ((obstacle.distanceAhead - config.spawnDistance).abs() <
          config.safetyDistanceBeforePortal +
              padding +
              obstacle.hitbox.depth / 2) {
        return null;
      }
    }
    // Finish visible reward trails before presenting the single portal target.
    if (collectibles.any((c) => c.active && c.distanceAhead >= -padding)) {
      return null;
    }
    portal = PortalData(
      id: _nextId++,
      lane: player.targetLane,
      distanceAhead: config.spawnDistance,
      targetEra: config.nextEra(currentEra),
      triggerSize: config.portalTriggerSize,
    );
    nextPortalDistance =
        distance +
        config.minDistanceBetweenPortals +
        _nextRandom() *
            (config.maxDistanceBetweenPortals -
                config.minDistanceBetweenPortals);
    return portal;
  }

  PortalData? advance(
    double travel,
    PlayerCollisionPose before,
    PlayerCollisionPose after,
  ) {
    final current = portal;
    if (current == null) return null;
    final previous = current.distanceAhead;
    current.distanceAhead -= travel;
    if (trigger.intersects(current, before, after, previous)) {
      current.triggered = true;
      current.active = false;
      portal = null;
      entries++;
      return current;
    }
    if (current.distanceAhead < -runner.despawnDistance) {
      current.active = false;
      portal =
          null; // A missed portal does not lock the obstacle spawner forever.
    }
    return null;
  }

  void finishTransition(double distance) =>
      safeUntilDistance = distance + config.safetyDistanceAfterPortal;
  void reset() {
    portal?.active = false;
    portal = null;
    nextPortalDistance = config.firstPortalDistance;
    safeUntilDistance = 0;
    entries = 0;
    _nextId = 0;
    _random = math.Random(config.seed);
    _randomCalls = 0;
  }

  PortalSnapshot capture() => (
    random: _randomCalls,
    nextId: _nextId,
    entries: entries,
    nextDistance: nextPortalDistance,
    safeUntil: safeUntilDistance,
    portal: portal?.copy(),
  );
  void restore(PortalSnapshot s) {
    portal?.active = false;
    _random = math.Random(config.seed);
    _randomCalls = s.random;
    for (var i = 0; i < _randomCalls; i++) {
      _random.nextDouble();
    }
    _nextId = s.nextId;
    entries = s.entries;
    nextPortalDistance = s.nextDistance;
    safeUntilDistance = s.safeUntil;
    portal = s.portal?.copy();
  }

  double _nextRandom() {
    _randomCalls++;
    return _random.nextDouble();
  }
}
