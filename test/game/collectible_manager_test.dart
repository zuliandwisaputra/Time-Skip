import 'package:time_skip/features/game/models/power_up_config.dart';
import 'package:time_skip/features/game/models/portal_config.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_skip/features/game/models/collectible_config.dart';
import 'package:time_skip/features/game/models/collectible_data.dart';
import 'package:time_skip/features/game/models/movement_config.dart';
import 'package:time_skip/features/game/models/obstacle_data.dart';
import 'package:time_skip/features/game/models/obstacle_type.dart';
import 'package:time_skip/features/game/models/run_state.dart';
import 'package:time_skip/features/game/models/runner_config.dart';
import 'package:time_skip/features/game/systems/collectible_manager.dart';
import 'package:time_skip/features/game/systems/collision_manager.dart';
import 'package:time_skip/features/game/systems/runner_movement.dart';
import 'package:time_skip/features/game/systems/runner_session.dart';
import 'package:time_skip/features/game/systems/score_manager.dart';
import 'package:time_skip/features/game/systems/spawn_manager.dart';

import 'runner_session_test.dart' show simulate, align;

const config = CollectibleConfig();
const rules = RunnerConfig();
const movement = MovementConfig();
const standing = PlayerCollisionPose(2, 0, 1.5, 0.52);

ObstacleData barrier(int lane, double distance) => ObstacleData.fromConfig(
  id: lane,
  lane: lane,
  distanceAhead: distance,
  type: ObstacleType.lane,
);

CollectibleData shard({int lane = 1, double z = 0, double height = 0.8}) =>
    CollectibleData(
      id: 0,
      lane: lane,
      distanceAhead: z,
      elevation: height,
      halfExtent: config.halfExtent,
      pattern: ShardPattern.line,
    );

CollectibleManager manager() => CollectibleManager(config, rules, movement);
SpawnPlan safePlan() => SpawnPlan([barrier(0, 55), barrier(2, 55)], 1, 2, 1);

void main() {
  test('spawns distinct crystals in a safe lane and reserves the route', () {
    final m = manager();
    final plan = safePlan();
    final crystals = m.spawnForPlan(
      plan,
      RunnerMovement(movement),
      plan.obstacles,
    );
    expect(crystals, hasLength(5));
    expect(crystals.map((s) => s.id).toSet(), hasLength(5));
    expect(crystals.map((s) => s.distanceAhead), [35, 40, 45, 50, 55]);
    expect(crystals.every((s) => s.active && s.lane == 1), isTrue);
    expect(
      crystals.every((s) => s.type == CollectibleType.chronoShard),
      isTrue,
    );
    expect(m.reservationCount, greaterThan(0));
    for (final crystal in crystals) {
      for (final obstacle in plan.obstacles) {
        expect(crystal.lane, isNot(obstacle.lane));
      }
    }
  });

  test(
    'cycles line, lane change and reward patterns when corridors are safe',
    () {
      final m = manager();
      final player = RunnerMovement(movement);
      final plan = safePlan();
      for (final pattern in [
        ShardPattern.line,
        ShardPattern.laneChange,
        ShardPattern.afterObstacle,
      ]) {
        final crystals = m.spawnForPlan(plan, player, plan.obstacles);
        expect(crystals, isNotEmpty, reason: pattern.name);
        expect(crystals.every((s) => s.pattern == pattern), isTrue);
        if (pattern == ShardPattern.laneChange) {
          expect(crystals.map((s) => s.lane), [0, 1, 2]);
        }
        if (pattern == ShardPattern.afterObstacle) {
          expect(crystals.first.distanceAhead, greaterThan(55));
        }
        m.advance(200, standing, standing, allowCollection: false);
        m.beginFrame();
        expect(m.shards, isEmpty);
        expect(m.reservationCount, 0);
      }
    },
  );

  test('rejects shard inside a barrier and a barrier between trail points', () {
    final safety = manager().safety;
    final player = RunnerMovement(movement);
    for (final z in [35.0, 37.5]) {
      expect(
        safety.validate(
          [shard(z: 35), shard(z: 40)],
          player,
          [barrier(1, z)],
          [],
        ),
        isNull,
      );
    }
  });

  test('rejects insufficient reaction lead and impossible lane changes', () {
    final safety = manager().safety;
    final player = RunnerMovement(movement);
    expect(safety.validate([shard(z: 5)], player, [], []), isNull);
    expect(
      safety.validate(
        [shard(lane: 0, z: 35), shard(lane: 2, z: 40)],
        player,
        [],
        [],
      ),
      isNull,
    );
    player.jump();
    expect(safety.validate([shard(z: 25)], player, [], []), isNull);
  });

  test('does not interleave a new trail with existing rewards', () {
    final safety = manager().safety;
    expect(
      safety.validate(
        [shard(z: 35)],
        RunnerMovement(movement),
        [],
        [shard(z: 40)],
      ),
      isNull,
    );
  });

  test('unsafe wave is omitted instead of offering fatal rewards', () {
    final m = manager();
    final blocked = [for (var lane = 0; lane < 3; lane++) barrier(lane, 35)];
    expect(
      m.spawnForPlan(safePlan(), RunnerMovement(movement), blocked),
      isEmpty,
    );
    expect(m.shards, isEmpty);
    expect(m.reservationCount, 0);
  });

  test('later obstacles cannot intersect a reserved reward corridor', () {
    final m = manager();
    final plan = safePlan();
    m.spawnForPlan(plan, RunnerMovement(movement), plan.obstacles);
    expect(m.allowsObstaclePlan(SpawnPlan([barrier(1, 40)], 0, 2, 1)), isFalse);
    expect(m.allowsObstaclePlan(SpawnPlan([barrier(0, 40)], 1, 2, 1)), isTrue);
    // The exit/recovery window is reserved too.
    expect(m.allowsObstaclePlan(SpawnPlan([barrier(1, 65)], 0, 2, 1)), isFalse);
    m.advance(200, standing, standing, allowCollection: false);
    expect(m.allowsObstaclePlan(SpawnPlan([barrier(1, 40)], 0, 2, 1)), isTrue);
  });

  test(
    'obstacle rejection defers without consuming IDs or obstacle pattern',
    () {
      final spawner = SpawnManager(rules, movement);
      final player = RunnerMovement(movement);
      expect(spawner.update(5, player, [], 4, isAllowed: (_) => false), isNull);
      expect(spawner.lastPlan, isNull);
      expect(spawner.timeUntilSpawn, 0);
      final plan = spawner.update(0.01, player, [], 4, isAllowed: (_) => true)!;
      expect(plan.obstacles.first.id, 0);
      expect(plan.obstacles.first.type, ObstacleType.lane);
    },
  );

  test('pickup immediately deactivates and increments exactly once', () {
    final m = manager();
    final crystal = shard();
    expect(m.tryCollect(crystal, standing, standing, 0.8), isTrue);
    expect(crystal.active, isFalse);
    expect(crystal.collected, isTrue);
    expect(m.collectedCount, 1);
    expect(m.tryCollect(crystal, standing, standing, 0.8), isFalse);
    expect(m.collectedCount, 1);
    expect(m.takePickupEvents(), [crystal]);
    expect(m.takePickupEvents(), isEmpty);
  });

  test('pickup tests actual X, Z and vertical hitbox, not target lane', () {
    final m = manager();
    expect(m.tryCollect(shard(lane: 0), standing, standing, 0.8), isFalse);
    expect(m.tryCollect(shard(z: 2), standing, standing, 3), isFalse);
    const highJump = PlayerCollisionPose(2, 1.35, 2.85, 0.52);
    expect(m.tryCollect(shard(), highJump, highJump, 0.8), isFalse);
    const sliding = PlayerCollisionPose(2, 0, 0.6, 0.52);
    expect(m.tryCollect(shard(), sliding, sliding, 0.8), isTrue);
    expect(m.collectedCount, 1);
  });

  test(
    'swept pickup catches fast travel but requires simultaneous overlap',
    () {
      final m = manager();
      expect(m.tryCollect(shard(z: -3), standing, standing, 3), isTrue);
      const left = PlayerCollisionPose(0, 0, 1.5, 0.52);
      expect(m.tryCollect(shard(lane: 0, z: 0.4), left, standing, 3), isFalse);
    },
  );

  test('missed shards and corridor reservations expire without rewards', () {
    final m = manager();
    final plan = safePlan();
    final crystals = m.spawnForPlan(
      plan,
      RunnerMovement(movement),
      plan.obstacles,
    );
    m.advance(200, standing, standing, allowCollection: false);
    expect(m.shards, isEmpty);
    expect(m.pickupEvents, isEmpty);
    expect(m.collectedCount, 0);
    expect(m.reservationCount, 0);
    expect(crystals.every((s) => !s.active && !s.collected), isTrue);
  });

  test(
    'collected shards leave active storage, and reset clears all run state',
    () {
      final m = manager();
      final plan = safePlan();
      final crystals = m.spawnForPlan(
        plan,
        RunnerMovement(movement),
        plan.obstacles,
      );
      crystals.first.distanceAhead = 0.5;
      m.advance(0.2, standing, standing);
      expect(m.collectedCount, 1);
      expect(m.shards, hasLength(4));
      expect(m.pickupEvents, hasLength(1));
      m.reset();
      expect(m.collectedCount, 0);
      expect(m.shards, isEmpty);
      expect(m.pickupEvents, isEmpty);
      expect(m.reservationCount, 0);
      expect(crystals.every((s) => !s.active), isTrue);
      final fresh = m.spawnForPlan(
        plan,
        RunnerMovement(movement),
        plan.obstacles,
      );
      expect(fresh.first.id, 0);
      expect(fresh.every((s) => s.active && !s.collected), isTrue);
      expect(fresh.first, isNot(same(crystals.first)));
    },
  );

  test('final score adds tunable shard bonus to floored distance points', () {
    const score = ScoreManager(rules);
    expect(score.calculate(1250), 12500);
    expect(score.shardBonus(44), 2200);
    expect(score.finalScore(1250, 44), 14700);
    expect(score.finalScore(12.345, 0), 123);
    expect(
      const ScoreManager(
        RunnerConfig(shardBonusPerShard: 20),
      ).finalScore(10, 3),
      160,
    );
  });

  test(
    'pause freezes collectibles, count, reserved corridors and spawn timer',
    () {
      final session = RunnerSession();
      simulate(session, 1.2);
      final crystals = session.collectibles.shards;
      expect(crystals, isNotEmpty);
      final positions = crystals.map((s) => s.distanceAhead).toList();
      final reservations = session.collectibles.reservationCount;
      final timer = session.spawner.timeUntilSpawn;
      session.pause();
      simulate(session, 5);
      expect(session.collectibles.shards, crystals);
      expect(crystals.map((s) => s.distanceAhead), positions);
      expect(session.collectedShards, 0);
      expect(session.collectibles.reservationCount, reservations);
      expect(session.spawner.timeUntilSpawn, timer);
      session.resume();
      session.update(1 / 60);
      expect(crystals.first.distanceAhead, lessThan(positions.first));
    },
  );

  test('run result freezes earned bonus; restart and Home clear rewards', () {
    final session = RunnerSession();
    simulate(session, 1.2);
    final crystal = session.collectibles.shards.first;
    align(session.movement, crystal.lane);
    crystal.distanceAhead = 0.4;
    session.update(1 / 60);
    expect(session.collectedShards, 1);
    expect(session.state, RunState.playing);
    final hazard = session.obstacles.first;
    align(session.movement, hazard.lane);
    hazard.distanceAhead = 0.6;
    session.update(1 / 60);
    expect(session.state, RunState.gameOver);
    final result = session.result!;
    expect(result.collectedShards, 1);
    expect(result.shardBonus, 50);
    expect(result.baseScore, session.score);
    expect(result.score, session.score + 50);
    session.update(5);
    expect(session.result, same(result));
    for (final menu in [false, true]) {
      session.reset(menu: menu);
      expect(session.collectedShards, 0);
      expect(session.shardBonus, 0);
      expect(session.collectibles.shards, isEmpty);
      expect(session.collectibles.reservationCount, 0);
      expect(session.result, isNull);
    }
  });
  test(
    '100 waves keep rewards bounded and expose all patterns at Hard speed',
    () {
      final session = RunnerSession(
        portalConfig: const PortalConfig(enabled: false),
        powerUpConfig: const PowerUpConfig(enabled: false),
      );
      final patterns = <ShardPattern>{};
      SpawnPlan? seen;
      SpawnPlan? approaching;
      final pending = <SpawnPlan>[];
      var rows = 0;
      var reaction = 0.0;
      var peakShards = 0;
      var peakReservations = 0;
      for (var frame = 0; frame < 60 * 900 && rows < 100; frame++) {
        final plan = session.spawner.lastPlan;
        if (plan != null && !identical(plan, seen)) {
          seen = plan;
          pending.add(plan);
          rows++;
        }
        // Finish the nearest row before reacting to a row behind it.
        pending.removeWhere(
          (p) => p.obstacles.every((o) => o.distanceAhead < -1),
        );
        final nearest = pending.isEmpty ? null : pending.first;
        if (!identical(nearest, approaching)) {
          approaching = nearest;
          reaction = rules.reactionTime;
        }
        if (approaching != null) {
          reaction -= 1 / 60;
          if (reaction <= 0 && !session.movement.isChangingLane) {
            if (session.movement.targetLane < approaching.safeLane) {
              session.movement.moveRight();
            }
            if (session.movement.targetLane > approaching.safeLane) {
              session.movement.moveLeft();
            }
          }
        }
        session.update(1 / 60);
        final shards = session.collectibles.shards;
        patterns.addAll(shards.map((s) => s.pattern));
        if (shards.length > peakShards) peakShards = shards.length;
        if (session.collectibles.reservationCount > peakReservations) {
          peakReservations = session.collectibles.reservationCount;
        }
        for (final crystal in shards) {
          for (final hazard in session.obstacles) {
            if (hazard.lane == crystal.lane) {
              expect(
                (crystal.distanceAhead - hazard.distanceAhead).abs(),
                greaterThan(crystal.halfExtent + hazard.hitbox.depth / 2),
              );
            }
          }
        }
        expect(session.state, RunState.playing, reason: 'wave $rows');
      }
      expect(rows, 100);
      expect(patterns, {
        ShardPattern.line,
        ShardPattern.laneChange,
        ShardPattern.afterObstacle,
      });
      expect(session.movement.runSpeed, rules.maxSpeed);
      expect(session.collectedShards, greaterThan(0));
      expect(peakShards, lessThanOrEqualTo(15));
      expect(peakReservations, lessThanOrEqualTo(30));
    },
  );
}
