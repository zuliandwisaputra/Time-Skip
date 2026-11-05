import '../challenges/challenge_config.dart';
import '../challenges/challenge_director.dart';
import '../challenges/playtest_metrics.dart';
import '../models/game_event.dart';
import '../models/broken_timeline_config.dart';
import 'broken_timeline_manager.dart';
import 'gameplay_events.dart';
import '../models/power_up_type.dart';
import '../models/collectible_data.dart';
import '../models/power_up_config.dart';
import '../models/game_snapshot.dart';
import 'power_up_manager.dart';
import 'power_up_pickup_manager.dart';
import 'rewind_manager.dart';
import 'reward_ledger.dart';
import 'dart:math' as math;

import '../models/chrono_energy_config.dart';
import '../models/collectible_config.dart';
import '../models/era_type.dart';
import '../models/movement_config.dart';
import '../models/portal_config.dart';
import '../models/portal_data.dart';
import '../models/timeline_state.dart';
import 'portal_manager.dart';
import 'era_transition_manager.dart';
import '../models/obstacle_data.dart';
import '../models/run_result.dart';
import '../models/run_state.dart';
import '../models/runner_config.dart';
import '../models/time_shift_config.dart';
import '../models/timeline_variant.dart';
import 'chrono_energy_manager.dart';
import 'collectible_manager.dart';
import 'collision_manager.dart';
import 'difficulty_manager.dart';
import 'energy_pickup_manager.dart';
import 'era_manager.dart';
import 'runner_movement.dart';
import 'score_manager.dart';
import 'spawn_manager.dart';
import 'time_shift_manager.dart';
import 'timeline_manager.dart';

/// Owns the run simulation; Flame components only present its current state.
class RunnerSession {
  RunnerSession({
    ChallengeConfig challengeConfig = const ChallengeConfig(),
    MovementConfig movementConfig = const MovementConfig(),
    this.config = const RunnerConfig(),
    CollectibleConfig collectibleConfig = const CollectibleConfig(),
    ChronoEnergyConfig energyConfig = const ChronoEnergyConfig(),
    TimeShiftConfig shiftConfig = const TimeShiftConfig(),
    EraType initialEra = EraType.prehistoric,
    PortalConfig portalConfig = const PortalConfig(),
    PowerUpConfig powerUpConfig = const PowerUpConfig(),
    BrokenTimelineConfig brokenConfig = const BrokenTimelineConfig(),
  }) : challenge = ChallengeDirector(challengeConfig, config),
       broken = BrokenTimelineManager(brokenConfig),
       powerUps = PowerUpManager(powerUpConfig),
       rewind = RewindManager(powerUpConfig),
       movement = RunnerMovement(movementConfig),
       difficulty = DifficultyManager(config, movementConfig.runSpeed),
       scoreManager = ScoreManager(config),
       collectibles = CollectibleManager(
         collectibleConfig,
         config,
         movementConfig,
       ),
       energy = ChronoEnergyManager(energyConfig),
       era = EraManager(initialEra: initialEra),
       portals = PortalManager(portalConfig, config, movementConfig),
       transition = EraTransitionManager(portalConfig),
       collisions = CollisionManager(config, movementConfig.laneWidth) {
    timeline = TimelineManager(shiftConfig, config, era: era);
    spawner = SpawnManager(config, movementConfig, era: era, broken: broken);
    _visitedEras.add(era.current.name);
    powerUps.onActivated = (type) {
      playtest.power(type.name);
      if (type != PowerUpType.rewind) _usedPowers.add(type.name);
    };
    timeShift = TimeShiftManager(shiftConfig, energy, timeline);
    energyPickups = EnergyPickupManager(
      energyConfig,
      config,
      movementConfig,
      energy,
    );
    collectibles.ledger = powerUpConfig.enabled ? rewards : null;
    energyPickups.ledger = powerUpConfig.enabled ? rewards : null;
    powerUpPickups = PowerUpPickupManager(
      powerUpConfig,
      config,
      movementConfig,
      powerUps,
      rewards,
    );
    if (config.maxSpeed < movementConfig.runSpeed) {
      throw ArgumentError('maxSpeed must be at least the starting runSpeed');
    }
    if (config.obstacleWidth > movementConfig.laneWidth ||
        config.spawnDistance <=
            (config.obstacleDepth + config.playerDepth) / 2) {
      throw ArgumentError(
        'Obstacles must fit one lane and spawn ahead of the player',
      );
    }
    if (config.jumpObstacleHeight >= movementConfig.jumpHeight ||
        config.barrierHeight <= movementConfig.jumpHeight ||
        config.slideClearance < movementConfig.slidingHeight ||
        config.slideClearance >= movementConfig.standingHeight ||
        config.slideTop <= movementConfig.jumpHeight) {
      throw ArgumentError(
        'Obstacle bounds must permit the intended jump/slide action',
      );
    }
  }

  final ChallengeDirector challenge;
  final PlaytestMetrics playtest = PlaytestMetrics();
  final BrokenTimelineManager broken;
  final GameplayEvents events = GameplayEvents();
  final Set<String> _visitedEras = {}, _usedPowers = {};
  bool _combo = false, _fatalEver = false;
  double _cleanDistance = 0;
  RunMetrics get metrics => RunMetrics(
    distance: distance,
    seconds: timeAlive,
    score:
        scoreManager.finalScore(distance, collectedShards) + broken.scoreBonus,
    shards: collectedShards,
    shifts: totalTimeShifts,
    portals: portals.entries,
    rewinds: powerUps.rewindsUsed,
    eras: Set.unmodifiable(_visitedEras),
    powers: Set.unmodifiable(_usedPowers),
    cleanDistance: _cleanDistance,
    combo: _combo,
    brokenEntries: broken.everEntered ? 1 : 0,
    brokenDistance: broken.distance,
    brokenShards: broken.shards,
    brokenShifts: broken.shifts,
  );
  final RewardLedger rewards = RewardLedger();
  final PowerUpManager powerUps;
  final RewindManager rewind;
  late final PowerUpPickupManager powerUpPickups;
  final RunnerConfig config;
  final RunnerMovement movement;
  final DifficultyManager difficulty;
  final ScoreManager scoreManager;
  final CollectibleManager collectibles;
  late final SpawnManager spawner;
  final CollisionManager collisions;
  final ChronoEnergyManager energy;
  final EraManager era;
  final PortalManager portals;
  final EraTransitionManager transition;
  late final TimelineManager timeline;
  late final TimeShiftManager timeShift;
  late final EnergyPickupManager energyPickups;
  List<ObstacleData> get obstacles => List.unmodifiable(timeline.obstacles);
  RunState _state = RunState.playing;
  RunState _resumeState = RunState.playing;
  RunState get state => _state;
  double distance = 0;
  double timeAlive = 0;
  int totalTimeShifts = 0;
  double lastTravel = 0;
  double lastGameplayTime = 0;
  RunResult? result;

  /// Live HUD remains base score; the shard bonus is added to the final result.
  int get totalScore =>
      scoreManager.finalScore(distance, collectedShards) + broken.scoreBonus;
  int get score => scoreManager.calculate(distance);
  int get collectedShards => collectibles.collectedCount;
  int get shardBonus => scoreManager.shardBonus(collectedShards);

  bool requestTimeShift() => _state == RunState.playing && timeShift.request();

  void pause() {
    timeShift.cancelPending();
    if (_state == RunState.playing || _state == RunState.transitioning) {
      _resumeState = _state;
      _state = RunState.paused;
    }
  }

  void resume() {
    if (_state == RunState.paused) _state = _resumeState;
  }

  /// Returns actual simulated time; no catch-up backlog after pause or a hitch.
  double update(double dt) {
    lastTravel = 0;
    lastGameplayTime = 0;
    if ((_state != RunState.playing && _state != RunState.transitioning) ||
        !dt.isFinite ||
        dt <= 0) {
      return 0;
    }
    collectibles.beginFrame();
    var remaining = math.min(dt, movement.config.maxFrameDelta);
    var consumed = 0.0;
    while (remaining > 1e-10 &&
        (_state == RunState.playing || _state == RunState.transitioning)) {
      final step = math.min(remaining, config.simulationStep);
      if (_state == RunState.transitioning) {
        final tick = transition.step(step);
        if (tick.commit) {
          era.enter(transition.target!);
          _visitedEras.add(era.current.name);
          timeline.clearWorld(
            target: portals.config.timelineResetOnTransition
                ? TimelineState.primary
                : null,
          );
          spawner.beginEra();
        }
        if (tick.finished) {
          portals.finishTransition(distance);
          rewind.boundary(timeAlive);
          _state = RunState.playing;
        }
        consumed += step;
        remaining -= step;
        continue;
      }
      _recordSnapshot();
      rewind.step(step);
      if (powerUps.step(step)) timeline.suppressRecovery(movement);
      transition.advanceTitle(step);
      final shiftsBefore = timeShift.activationCount;
      timeShift.step(step, movement);
      totalTimeShifts += timeShift.activationCount - shiftsBefore;
      if (broken.active) {
        broken.shifts += timeShift.activationCount - shiftsBefore;
      }
      final level = difficulty.at(distance);
      movement.runSpeed =
          level.speed *
          (powerUps.boostActive ? powerUps.config.boostSpeedMultiplier : 1);
      final before = PlayerCollisionPose.fromMovement(movement);
      movement.update(step);
      final after = PlayerCollisionPose.fromMovement(movement);
      final travel = movement.runSpeed * step;
      var hit = false;
      ObstacleData? hitObstacle;
      // Iterate variants directly: avoid a collider Set and flattened Lists
      // on every 1/120s collision step, preserving identical active/suppressed rules.
      final protected =
          powerUps.protected ||
          rewind.safetyRemaining > 1e-9 ||
          portals.protects(distance);
      for (final group in timeline.groups) {
        for (final variant in const [
          TimelineState.primary,
          TimelineState.alternate,
        ]) {
          for (final obstacle in group.variant(variant)) {
            final previous = obstacle.distanceAhead;
            final previousLane = obstacle.visualLane,
                previousLift = obstacle.lift;
            final previousCyberElapsed = obstacle.cyberMotion?.elapsed;
            obstacle.prehistoricMotion?.step(step);
            obstacle.motion?.step(step);
            obstacle.cyberMotion?.step(step);
            obstacle.distanceAhead -= travel;
            if (!protected &&
                variant == timeline.state &&
                obstacle.active &&
                !group.isSuppressed(obstacle) &&
                collisions.collides(
                  obstacle,
                  before,
                  after,
                  previous,
                  previousLane: previousLane,
                  previousLift: previousLift,
                  previousCyberElapsed: previousCyberElapsed,
                )) {
              hit = true;
              hitObstacle ??= obstacle;
            }
            if (challenge.config.enabled &&
                variant == timeline.state &&
                !protected &&
                obstacle.active &&
                !group.isSuppressed(obstacle) &&
                previous > 0 &&
                obstacle.distanceAhead <= 0) {
              final separation =
                  ((movement.lanePosition - obstacle.visualLane) *
                          movement.config.laneWidth)
                      .abs();
              final edge =
                  (obstacle.hitbox.width +
                      movement.config.playerWidth *
                          movement.config.hitboxWidthFactor) /
                  2;
              if (separation > edge && separation < edge + .4) {
                playtest.nearMisses++;
              }
            }
            if (obstacle.distanceAhead < -config.despawnDistance) {
              obstacle.active = false;
            }
          }
        }
      }
      timeline.removeExpired();
      // Fatal collision wins this substep; no pickup is awarded after death.
      final shardsBefore = collectedShards;
      collectibles.advance(
        travel,
        before,
        after,
        allowCollection: !hit,
        magnetRadius: powerUps.magnetActive ? powerUps.config.magnetRadius : 0,
        pullSpeed: powerUps.config.magnetPullSpeed,
        dt: step,
      );
      energyPickups.advance(travel, before, after, allowCollection: !hit);
      powerUpPickups.advance(travel, before, after, allowCollection: !hit);
      broken.advance(distance, travel, movement.runSpeed);
      if (broken.active) broken.shards += collectedShards - shardsBefore;
      _combo = _combo || powerUps.magnetActive && powerUps.boostActive;
      distance += travel;
      if (!hit && !_fatalEver) {
        _cleanDistance = math.max(_cleanDistance, distance);
      }
      timeAlive += step;
      lastGameplayTime += step;
      lastTravel += travel;
      consumed += step;
      remaining -= step;
      if (hit) {
        if (challenge.config.enabled && hitObstacle != null) {
          playtest.hit(hitObstacle, distance);
        }
        _fatalEver = true;
        if (_tryRewind()) {
          lastTravel = 0;
          lastGameplayTime = 0;
          break;
        }
        rewind.buffer.clear();
        rewards.clear();
        _state = RunState.gameOver;
        if (challenge.config.enabled) playtest.finish(distance);
        result = RunResult(
          distance: distance,
          score:
              scoreManager.finalScore(distance, collectedShards) +
              broken.scoreBonus,
          brokenScoreBonus: broken.scoreBonus,
          brokenShardBonus: broken.shardBonus,
          brokenTimelineEntries: broken.everEntered ? 1 : 0,
          brokenTimelineDistance: broken.distance,
          objectiveMetrics: metrics,
          baseScore: score,
          collectedShards: collectedShards,
          shardBonus: shardBonus,
          timeAlive: timeAlive,
          totalTimeShifts: totalTimeShifts,
          totalPortalsEntered: portals.entries,
          totalRewindsUsed: powerUps.rewindsUsed,
        );
        break;
      }
      final entry = portals.advance(travel, before, after);
      if (entry != null) {
        _enterPortal(entry);
        continue;
      }
      portals.trySpawn(
        distance: distance,
        currentEra: era.current,
        player: movement,
        obstacles: timeline.allObstacles,
        collectibles: [
          ...collectibles.shards,
          ...energyPickups.pickups,
          ...powerUpPickups.pickups,
        ],
        timeSinceShift: timeShift.timeSinceActivation,
        approachSpeed: movement.runSpeed,
      );
      if (!portals.canSpawnObstacles(distance)) {
        challenge.boundary(timeAlive);
        continue;
      }
      powerUpPickups.trySpawn(distance, movement, timeline.allObstacles, [
        ...collectibles.shards,
        ...energyPickups.pickups,
      ], allowed: !powerUps.boostActive);
      // Avoid spawning short reaction windows at boosted velocity. Existing
      // waves still travel and are safely passed; normal spawning resumes later.
      if (powerUps.boostActive) {
        challenge.boundary(timeAlive);
        continue;
      }
      TimelineObstacleSet? approvedPair;
      bool admit(SpawnPlan candidate) {
        final pair = timeline.pair(candidate);
        final both = SpawnPlan(
          pair.all.toList(),
          candidate.safeLane,
          candidate.minimumLeadTime,
          candidate.requiredLeadTime,
        );
        if (!collectibles.allowsObstaclePlan(both) ||
            !energyPickups.allowsObstaclePlan(both) ||
            !powerUpPickups.allowsObstaclePlan(both)) {
          return false;
        }
        approvedPair = pair;
        return true;
      }

      final plan = challenge.config.enabled
          ? challenge.update(
              time: timeAlive,
              distance: distance,
              era: era.current,
              player: movement,
              primary: timeline.groups
                  .expand((g) => g.enabled(TimelineState.primary))
                  .toList(),
              alternate: timeline.groups
                  .expand((g) => g.enabled(TimelineState.alternate))
                  .toList(),
              shiftReady: energy.canShift && timeShift.cooldownRemaining <= 0,
              broken: broken.active,
              portalDistance: portals.config.enabled
                  ? portals.nextPortalDistance
                  : double.infinity,
              blocked: false,
              admit: admit,
            )
          : spawner.update(
              step,
              movement,
              timeline.allObstacles,
              level.spawnInterval *
                  (broken.active ? broken.config.spawnIntervalMultiplier : 1),
              isAllowed: admit,
            );
      if (plan != null) {
        timeline.add(approvedPair!);
        if (challenge.config.enabled) spawner.lastPlan = plan;
        final trail = challenge.config.enabled
            ? collectibles.spawnChallengeTrail(
                plan,
                movement,
                timeline.allObstacles,
                budget: challenge.rewardBudget(timeAlive),
                density: challenge.config.at(distance).density,
                riskMultiplier: challenge.config.rewardRiskMultiplier,
                reactionTime: challenge.config.reactionTime,
                recoveryTime: challenge.config.recoveryTime,
                other: [...energyPickups.pickups, ...powerUpPickups.pickups],
              )
            : collectibles.spawnForPlan(
                plan,
                movement,
                timeline.allObstacles,
                richEra: true,
                otherCollectibles: [
                  ...energyPickups.pickups,
                  ...powerUpPickups.pickups,
                ],
              );
        if (challenge.config.enabled) challenge.spendRewards(trail.length);
        energyPickups.spawnForTrail(trail, movement, timeline.allObstacles, [
          ...collectibles.shards,
          ...powerUpPickups.pickups,
        ]);
      }
    }
    events.publish(
      metrics,
      lastGameplayTime,
      completed: _state == RunState.gameOver,
    );
    return consumed;
  }

  void _enterPortal(PortalData entry) {
    if (_state != RunState.playing ||
        !transition.begin(era.current, entry.targetEra, entry.lane)) {
      return;
    }
    _state = RunState.transitioning;
    challenge.boundary(timeAlive);
    rewind.boundary(timeAlive);
    rewards.clear();
    powerUpPickups.clearWorld();
    // Clear world entities while keeping run rewards, resource, IDs and progression.
    timeline.clearWorld();
    collectibles.clearWorld();
    energyPickups.clearWorld();
    timeShift.prepareEraTransition(
      resetCooldown: portals.config.resetShiftCooldownOnTransition,
    );
  }

  GameSnapshot captureSnapshot() {
    final pose = PlayerCollisionPose.fromMovement(movement);
    final safe = !timeline.obstacles.any(
      (o) => collisions.collides(o, pose, pose, o.distanceAhead),
    );
    return GameSnapshot(
      challenge: challenge.capture(),
      simulationTime: timeAlive,
      distance: distance,
      baseScore: score,
      era: era.current,
      movement: movement.capture(),
      spawner: spawner.capture(),
      timeline: timeline.capture(),
      shards: collectibles.capture(),
      energyPickups: energyPickups.capture(),
      energy: energy.value,
      shift: timeShift.capture(),
      portal: portals.capture(),
      transition: transition.capture(),
      powers: powerUps.state,
      powerPickups: powerUpPickups.capture(),
      collectedIds: rewards.snapshot,
      safe: safe,
      broken: broken.state,
    );
  }

  void _recordSnapshot() {
    if (!powerUps.config.enabled ||
        timeAlive + 1e-9 < rewind.nextSnapshotTime) {
      return;
    }
    rewind.nextSnapshotTime =
        timeAlive + powerUps.config.rewindSnapshotInterval;
    if (powerUps.rewindsUsed < powerUps.config.maxRewindPerRun) {
      rewind.buffer.add(captureSnapshot());
    }
    rewards.prune(
      rewind.buffer.oldest?.minimumSerials ??
          {
            CollectibleType.chronoShard: collectibles.minimumSerial,
            CollectibleType.chronoEnergy: energyPickups.minimumSerial,
            CollectibleType.powerUp: powerUpPickups.minimumSerial,
          },
    );
  }

  bool _tryRewind() {
    if (!powerUps.canRewind) return false;
    final saved = rewind.buffer.select(timeAlive, era.current);
    if (saved == null || !powerUps.consumeRewind()) return false;
    // Restore detached copies, then publish exactly once after the substep.
    if (saved.challenge != null) challenge.restore(saved.challenge!);
    broken.restore(saved.broken);
    _usedPowers.add(PowerUpType.rewind.name);
    movement.restore(saved.movement);
    spawner.restore(saved.spawner);
    timeline.restore(saved.timeline);
    collectibles.restore(saved.shards);
    energyPickups.restore(saved.energyPickups);
    energy.restore(saved.energy);
    timeShift.restore(saved.shift);
    portals.restore(saved.portal);
    transition.restore(saved.transition);
    powerUps.restore(saved.powers);
    powerUpPickups.restore(saved.powerPickups);
    distance = saved.distance;
    timeAlive = saved.simulationTime;
    timeline.suppressRecovery(movement);
    rewind.restored(timeAlive);
    result = null;
    _state = RunState.playing;
    return true;
  }

  /// Debug/config selection begins a clean run; no in-run era transition.
  void selectEra(EraType selected) {
    era.select(selected);
    reset();
  }

  void reset({bool menu = false}) {
    challenge.reset();
    broken.reset();
    events.reset();
    _usedPowers.clear();
    _combo = false;
    _fatalEver = false;
    _cleanDistance = 0;
    powerUps.reset();
    powerUpPickups.reset();
    rewind.reset();
    rewards.clear();
    era.reset();
    _visitedEras
      ..clear()
      ..add(era.current.name);
    portals.reset();
    transition.reset();
    timeline.reset();
    energy.reset();
    energyPickups.reset();
    timeShift.reset();
    movement.reset();
    spawner.reset();
    collectibles.reset();
    distance = 0;
    timeAlive = 0;
    totalTimeShifts = 0;
    lastTravel = 0;
    result = null;
    lastGameplayTime = 0;
    _resumeState = RunState.playing;
    _state = menu ? RunState.menu : RunState.playing;
  }
}
