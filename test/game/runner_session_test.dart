import 'package:time_skip/features/game/models/power_up_config.dart';
import 'package:time_skip/features/game/models/portal_config.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_skip/features/game/models/movement_config.dart';
import 'package:time_skip/features/game/models/obstacle_data.dart';
import 'package:time_skip/features/game/models/obstacle_type.dart';
import 'package:time_skip/features/game/models/run_state.dart';
import 'package:time_skip/features/game/models/runner_config.dart';
import 'package:time_skip/features/game/systems/collision_manager.dart';
import 'package:time_skip/features/game/systems/difficulty_manager.dart';
import 'package:time_skip/features/game/systems/runner_movement.dart';
import 'package:time_skip/features/game/systems/runner_session.dart';
import 'package:time_skip/features/game/systems/score_manager.dart';
import 'package:time_skip/features/game/systems/spawn_manager.dart';

void simulate(RunnerSession session, double seconds, {double step = 1 / 60}) {
  for (var t = 0.0; t < seconds - 1e-9; t += step) {
    session.update(step);
  }
}

void align(RunnerMovement movement, int lane) {
  while (movement.targetLane > lane) {
    movement.moveLeft();
  }
  while (movement.targetLane < lane) {
    movement.moveRight();
  }
  movement.update(movement.config.laneChangeDuration);
}

void main() {
  const rules = RunnerConfig();
  const motion = MovementConfig();
  const collision = CollisionManager(rules, 2);
  const standing = PlayerCollisionPose(2, 0, 1.5, 0.52);
  const crouching = PlayerCollisionPose(2, 0, 0.6, 0.52);
  const airborne = PlayerCollisionPose(2, 1, 2.5, 0.52);
  ObstacleData obstacle(ObstacleType type, {int lane = 1, double z = -0.2}) =>
      ObstacleData.fromConfig(id: 1, lane: lane, distanceAhead: z, type: type);

  test(
    'lane barrier is fatal for running, jumping and sliding in its lane',
    () {
      for (final pose in [standing, crouching, airborne]) {
        expect(
          collision.collides(obstacle(ObstacleType.lane), pose, pose, 0.8),
          isTrue,
        );
      }
      expect(
        collision.collides(
          obstacle(ObstacleType.lane, lane: 0),
          standing,
          standing,
          0.8,
        ),
        isFalse,
      );
    },
  );

  test('jump obstacle checks actual clearance, not merely a jumping flag', () {
    final block = obstacle(ObstacleType.jump);
    expect(collision.collides(block, standing, standing, 0.8), isTrue);
    const lowJump = PlayerCollisionPose(2, 0.2, 1.7, 0.52);
    expect(collision.collides(block, lowJump, lowJump, 0.8), isTrue);
    expect(collision.collides(block, airborne, airborne, 0.8), isFalse);
    expect(collision.collides(block, crouching, crouching, 0.8), isTrue);
  });

  test('slide gate allows the low hitbox and rejects running or jumping', () {
    final gate = obstacle(ObstacleType.slide);
    expect(collision.collides(gate, crouching, crouching, 0.8), isFalse);
    expect(collision.collides(gate, standing, standing, 0.8), isTrue);
    expect(collision.collides(gate, airborne, airborne, 0.8), isTrue);
  });

  test(
    'swept collision catches an obstacle crossing the entire player in one step',
    () {
      final barrier = obstacle(ObstacleType.lane, z: -3);
      expect(collision.collides(barrier, standing, standing, 3), isTrue);
      barrier.active = false;
      expect(collision.collides(barrier, standing, standing, 3), isFalse);
    },
  );

  test('lane switch uses physical position, not the new target lane', () {
    final player = RunnerMovement(motion);
    player.moveLeft();
    final before = PlayerCollisionPose.fromMovement(player);
    player.update(0.01);
    expect(player.targetLane, 0);
    expect(
      collision.collides(
        obstacle(ObstacleType.lane),
        before,
        PlayerCollisionPose.fromMovement(player),
        0.8,
      ),
      isTrue,
    );
    player.update(0.2);
    final cleared = PlayerCollisionPose.fromMovement(player);
    expect(
      collision.collides(obstacle(ObstacleType.lane), cleared, cleared, 0.8),
      isFalse,
    );
  });

  test(
    'swept X and Z must overlap at the same time, not just in their unions',
    () {
      const left = PlayerCollisionPose(0, 0, 1.5, 0.52);
      // The player leaves lane 0 before this barrier reaches the player.
      expect(
        collision.collides(
          obstacle(ObstacleType.lane, lane: 0, z: 0.5),
          left,
          standing,
          3,
        ),
        isFalse,
      );
    },
  );

  test('spawn waits for grace and produces distant in-bounds obstacles', () {
    final session = RunnerSession();
    simulate(session, 0.5);
    expect(session.obstacles, isEmpty);
    simulate(session, 0.6);
    expect(session.obstacles, isNotEmpty);
    for (final o in session.obstacles) {
      expect(o.lane, inInclusiveRange(0, 2));
      expect(o.distanceAhead, greaterThan(50));
      expect(o.active, isTrue);
    }
    final plan = session.spawner.lastPlan!;
    expect(plan.obstacles.any((o) => o.lane == plan.safeLane), isFalse);
    expect(plan.minimumLeadTime, greaterThanOrEqualTo(plan.requiredLeadTime));
  });

  test(
    'spawn defers when current action and lane travel cannot fit the lead time',
    () {
      const shortLead = RunnerConfig(spawnDistance: 5, initialGrace: 0);
      final spawner = SpawnManager(shortLead, motion);
      final player = RunnerMovement(motion)
        ..jump()
        ..moveLeft();
      expect(spawner.update(0.1, player, [], 4), isNull);
      expect(spawner.lastPlan, isNull);
    },
  );

  test(
    'spawn row spacing remains safe even with an aggressive configured interval',
    () {
      const fastSpawn = RunnerConfig(
        initialSpawnInterval: 0.1,
        minimumSpawnInterval: 0.1,
        initialGrace: 0,
      );
      final spawner = SpawnManager(fastSpawn, motion);
      final player = RunnerMovement(motion);
      final first = spawner.update(0.01, player, [], 0.1)!;
      expect(spawner.update(10, player, first.obstacles, 0.1), isNull);
      for (final o in first.obstacles) {
        o.distanceAhead -= spawner.minimumRowGap + 0.1;
      }
      expect(spawner.update(0.01, player, first.obstacles, 0.1), isNotNull);
    },
  );

  test(
    'patterns include all types and a two-blocked-lane row with a reachable escape',
    () {
      final spawner = SpawnManager(rules, motion);
      final player = RunnerMovement(motion);
      final types = <ObstacleType>{};
      for (var i = 0; i < 4; i++) {
        final plan = spawner.update(10, player, [], 4)!;
        types.addAll(plan.obstacles.map((o) => o.type));
        expect(plan.obstacles.any((o) => o.lane == plan.safeLane), isFalse);
        expect(plan.requiredLeadTime, lessThanOrEqualTo(plan.minimumLeadTime));
        if (i == 3) expect(plan.obstacles, hasLength(2));
      }
      expect(types, ObstacleType.values.toSet());
    },
  );

  test('distance integrates gameplay speed and the separate score formula', () {
    final session = RunnerSession();
    simulate(session, 0.5);
    expect(session.distance, closeTo(6, 0.01));
    expect(session.timeAlive, closeTo(0.5, 1e-8));
    expect(session.score, 60);
    expect(
      const ScoreManager(
        RunnerConfig(pointsPerMeter: 2, baseMultiplier: 3),
      ).calculate(10),
      60,
    );
  });

  test(
    'pause freezes movement, obstacles, distance, score and spawn countdown',
    () {
      final session = RunnerSession();
      simulate(session, 1.2);
      session.movement.jump();
      session.update(1 / 60);
      session.pause();
      final distance = session.distance;
      final score = session.score;
      final z = session.obstacles.first.distanceAhead;
      final timer = session.spawner.timeUntilSpawn;
      final height = session.movement.elevation;
      session.update(50);
      expect(session.distance, distance);
      expect(session.score, score);
      expect(session.obstacles.first.distanceAhead, z);
      expect(session.spawner.timeUntilSpawn, timer);
      expect(session.movement.elevation, height);
      session.resume();
      session.update(50); // One capped frame, never a 50-second catch-up.
      expect(session.distance - distance, lessThan(1));
      expect(session.spawner.timeUntilSpawn, lessThan(timer));
    },
  );

  test(
    'difficulty is continuous, monotonically increases, and caps at Hard',
    () {
      const difficulty = DifficultyManager(rules, 12);
      var previous = difficulty.at(0);
      for (var metres = 10; metres <= 2000; metres += 10) {
        final next = difficulty.at(metres.toDouble());
        expect(next.speed, greaterThanOrEqualTo(previous.speed));
        expect(next.spawnInterval, lessThanOrEqualTo(previous.spawnInterval));
        previous = next;
      }
      expect(difficulty.at(499).band, DifficultyBand.easy);
      expect(difficulty.at(500).band, DifficultyBand.normal);
      expect(difficulty.at(1500).band, DifficultyBand.hard);
      expect(difficulty.at(10000).speed, rules.maxSpeed);
      expect(difficulty.at(10000).spawnInterval, rules.minimumSpawnInterval);
      expect(
        (difficulty.at(500.001).speed - difficulty.at(499.999).speed).abs(),
        lessThan(0.001),
      );
    },
  );

  test('fatal collision freezes result and reset clears all run state', () {
    final session = RunnerSession();
    simulate(session, 1.1);
    final hazard = session.obstacles.first;
    align(session.movement, hazard.lane);
    hazard.distanceAhead = 0.7;
    simulate(session, 0.1);
    expect(session.state, RunState.gameOver);
    final result = session.result!;
    final timer = session.spawner.timeUntilSpawn;
    session.update(5);
    session.resume();
    expect(session.state, RunState.gameOver);
    expect(session.distance, result.distance);
    expect(session.score, result.score);
    expect(session.spawner.timeUntilSpawn, timer);
    session.reset();
    expect(hazard.active, isFalse);
    expect(session.obstacles, isEmpty);
    expect(session.result, isNull);
    expect(session.distance, 0);
    expect(session.score, 0);
    expect(session.timeAlive, 0);
    expect(session.movement.targetLane, 1);
    expect(session.movement.lanePosition, 1);
    expect(session.movement.state, MovementState.running);
    expect(session.movement.elevation, 0);
    expect(session.movement.runSpeed, motion.runSpeed);
    expect(session.spawner.timeUntilSpawn, rules.initialGrace);
    expect(session.spawner.lastPlan, isNull);
    simulate(session, 0.2);
    expect(session.distance, greaterThan(0));
  });

  test('reset also restores a mid-air or sliding player and stops at Home', () {
    final session = RunnerSession();
    session.movement.jump();
    session.update(0.05);
    session.reset();
    expect(session.movement.elevation, 0);
    session.movement.slide();
    session.movement.runSpeed = 24;
    session.reset(menu: true);
    session.update(10);
    expect(session.state, RunState.menu);
    expect(session.distance, 0);
    expect(session.movement.bodyHeight, motion.standingHeight);
    expect(session.movement.runSpeed, motion.runSpeed);
  });

  for (final fps in [30, 60, 120]) {
    test(
      'safe routes survive 100 rows at $fps FPS, including maximum difficulty',
      () {
        final session = RunnerSession(
          config: RunnerConfig(spawnSeed: fps),
          portalConfig: const PortalConfig(enabled: false),
          powerUpConfig: const PowerUpConfig(enabled: false),
        );
        SpawnPlan? seen;
        var reaction = 0.0;
        var rows = 0;
        var peakActive = 0;
        for (var frame = 0; frame < fps * 600 && rows < 100; frame++) {
          final plan = session.spawner.lastPlan;
          if (plan != null && !identical(plan, seen)) {
            seen = plan;
            reaction = rules.reactionTime;
            rows++;
          }
          if (seen != null) {
            reaction -= 1 / fps;
            if (reaction <= 0 && !session.movement.isChangingLane) {
              if (session.movement.targetLane < seen.safeLane) {
                session.movement.moveRight();
              }
              if (session.movement.targetLane > seen.safeLane) {
                session.movement.moveLeft();
              }
            }
          }
          session.update(1 / fps);
          peakActive = session.obstacles.length > peakActive
              ? session.obstacles.length
              : peakActive;
          expect(
            session.state,
            RunState.playing,
            reason: 'row $rows, frame $frame at $fps FPS',
          );
        }
        expect(rows, 100);
        expect(session.distance, greaterThan(rules.hardDistance));
        expect(
          peakActive,
          lessThanOrEqualTo(6),
        ); // Passed obstacles are discarded.
        expect(session.movement.runSpeed, rules.maxSpeed);
      },
    );
  }
}
