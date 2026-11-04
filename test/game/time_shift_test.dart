import 'package:flutter_test/flutter_test.dart';
import 'package:time_skip/features/game/models/chrono_energy_config.dart';
import 'package:time_skip/features/game/models/collectible_config.dart';
import 'package:time_skip/features/game/models/collectible_data.dart';
import 'package:time_skip/features/game/models/movement_config.dart';
import 'package:time_skip/features/game/models/obstacle_data.dart';
import 'package:time_skip/features/game/models/obstacle_type.dart';
import 'package:time_skip/features/game/models/run_state.dart';
import 'package:time_skip/features/game/models/runner_config.dart';
import 'package:time_skip/features/game/models/time_shift_config.dart';
import 'package:time_skip/features/game/models/timeline_state.dart';
import 'package:time_skip/features/game/models/timeline_variant.dart';
import 'package:time_skip/features/game/systems/chrono_energy_manager.dart';
import 'package:time_skip/features/game/systems/collectible_manager.dart';
import 'package:time_skip/features/game/systems/collision_manager.dart';
import 'package:time_skip/features/game/systems/energy_pickup_manager.dart';
import 'package:time_skip/features/game/systems/runner_movement.dart';
import 'package:time_skip/features/game/systems/runner_session.dart';
import 'package:time_skip/features/game/systems/spawn_manager.dart';
import 'package:time_skip/features/game/systems/time_shift_manager.dart';
import 'package:time_skip/features/game/systems/timeline_manager.dart';

import 'runner_session_test.dart' show simulate, align;

const rules = RunnerConfig();
const motion = MovementConfig();
const energyRules = ChronoEnergyConfig();
const standing = PlayerCollisionPose(2, 0, 1.5, 0.52);

CollectibleData energyOrb({int id = -1, int lane = 1, double z = 0}) =>
    CollectibleData(
      id: id,
      lane: lane,
      distanceAhead: z,
      elevation: 0.8,
      halfExtent: 0.28,
      pattern: ShardPattern.line,
      type: CollectibleType.chronoEnergy,
    );

ObstacleData hazard(int id, int lane, double z) => ObstacleData.fromConfig(
  id: id,
  lane: lane,
  distanceAhead: z,
  type: ObstacleType.lane,
);

TimelineObstacleSet pairAt(double z) => TimelineObstacleSet(
  primary: [hazard(100, 1, z)],
  alternate: [hazard(-101, 0, z)],
);

void main() {
  test('energy starts at 100, clamps at maximum and refuses overspending', () {
    final energy = ChronoEnergyManager(energyRules);
    expect(energy.value, 100);
    energy.restorePickup();
    expect(energy.value, 100);
    for (var i = 0; i < 4; i++) {
      expect(energy.spendForShift(), isTrue);
      expect(energy.value, 100 - (i + 1) * 25);
    }
    expect(energy.spendForShift(), isFalse);
    expect(energy.value, 0);
    energy.restorePickup();
    expect(energy.value, 20);
    expect(energy.spendForShift(), isFalse);
    expect(energy.value, 20);
    energy.reset();
    expect(energy.value, 100);
  });

  test('energy initial value, cost, restore and cap are tunable', () {
    final energy = ChronoEnergyManager(
      const ChronoEnergyConfig(
        maximum: 80,
        initial: 40,
        shiftCost: 15,
        pickupRestore: 70,
      ),
    );
    expect(energy.value, 40);
    energy.spendForShift();
    expect(energy.value, 25);
    energy.restorePickup();
    expect(energy.value, 80);
    energy.reset();
    expect(energy.value, 40);
  });

  test(
    'a queued shift commits timeline, energy, cooldown and effect together',
    () {
      final s = RunnerSession();
      final pair = pairAt(50);
      s.timeline.add(pair);
      expect(s.requestTimeShift(), isTrue);
      expect(s.requestTimeShift(), isFalse);
      expect(s.energy.value, 100);
      expect(s.timeline.state, TimelineState.primary);
      expect(s.obstacles, pair.primary);
      s.update(1 / 120);
      expect(s.energy.value, 75);
      expect(s.timeline.state, TimelineState.alternate);
      expect(s.obstacles, pair.alternate);
      expect(s.timeShift.cooldownRemaining, 1.5);
      expect(s.timeShift.effectRemaining, 0.3);
      expect(s.timeShift.activationCount, 1);
      expect(s.requestTimeShift(), isFalse);
      expect(s.energy.value, 75);
    },
  );

  test(
    'A to B to A after cooldown keeps distance, score and speed progressing',
    () {
      final s = RunnerSession(config: const RunnerConfig(initialGrace: 1000));
      simulate(s, 0.5);
      final distance = s.distance;
      final score = s.score;
      final speed = s.movement.runSpeed;
      expect(s.requestTimeShift(), isTrue);
      s.update(1 / 120);
      expect(s.timeline.state, TimelineState.alternate);
      expect(s.distance, greaterThan(distance));
      expect(s.distance - distance, lessThan(0.11));
      expect(s.score, greaterThanOrEqualTo(score));
      expect(s.movement.runSpeed, closeTo(speed, 0.001));
      simulate(s, 1.5);
      expect(s.timeShift.status, TimeShiftStatus.ready);
      expect(s.requestTimeShift(), isTrue);
      s.update(1 / 120);
      expect(s.timeline.state, TimelineState.primary);
      expect(s.energy.value, 50);
      expect(s.timeShift.activationCount, 2);
    },
  );

  for (final state in [MovementState.jumping, MovementState.sliding]) {
    test('shift preserves $state and an interpolated lane change', () {
      final s = RunnerSession();
      state == MovementState.jumping ? s.movement.jump() : s.movement.slide();
      s.movement.moveRight();
      s.update(0.05);
      final reference = RunnerSession();
      state == MovementState.jumping
          ? reference.movement.jump()
          : reference.movement.slide();
      reference.movement.moveRight();
      reference.update(0.05);
      final height = s.movement.elevation;
      s.requestTimeShift();
      s.update(1 / 120);
      reference.update(1 / 120);
      expect(s.movement.state, state);
      expect(s.movement.targetLane, 2);
      expect(s.movement.lanePosition, reference.movement.lanePosition);
      expect(s.movement.elevation, reference.movement.elevation);
      expect(s.movement.actionRemaining, reference.movement.actionRemaining);
      expect(s.distance, reference.distance);
      expect(s.score, reference.score); // No Time Shift score bonus.
      if (state == MovementState.jumping) {
        expect(s.movement.elevation, greaterThan(height));
      }
    });
  }

  test('standing lane stays the same across a shift', () {
    final s = RunnerSession();
    align(s.movement, 0);
    s.requestTimeShift();
    s.update(1 / 120);
    expect(s.movement.lanePosition, 0);
    expect(s.movement.targetLane, 0);
    expect(s.movement.state, MovementState.running);
  });

  test(
    'insufficient energy rejects input without a partial switch or charge',
    () {
      final s = RunnerSession(
        energyConfig: const ChronoEnergyConfig(initial: 24),
      );
      expect(s.requestTimeShift(), isFalse);
      simulate(s, 0.5);
      expect(s.energy.value, 24); // No passive regeneration.
      expect(s.timeline.state, TimelineState.primary);
      expect(s.timeShift.status, TimeShiftStatus.insufficientEnergy);
      expect(s.timeShift.cooldownRemaining, 0);
      expect(s.timeShift.effectRemaining, 0);
    },
  );

  test('pause freezes cooldown, effect, energy, both variants and pickups', () {
    final s = RunnerSession(
      energyConfig: const ChronoEnergyConfig(pickupSpawnChance: 1),
    );
    simulate(s, 1.1);
    s.requestTimeShift();
    s.update(1 / 120);
    expect(s.energyPickups.pickups, isNotEmpty);
    s.pause();
    final cooldown = s.timeShift.cooldownRemaining;
    final effect = s.timeShift.effectRemaining;
    final positions = s.timeline.allObstacles
        .map((o) => o.distanceAhead)
        .toList();
    final pickupPositions = s.energyPickups.pickups
        .map((o) => o.distanceAhead)
        .toList();
    expect(s.requestTimeShift(), isFalse);
    simulate(s, 5);
    expect(s.energy.value, 75);
    expect(s.timeShift.cooldownRemaining, cooldown);
    expect(s.timeShift.effectRemaining, effect);
    expect(s.timeline.allObstacles.map((o) => o.distanceAhead), positions);
    expect(
      s.energyPickups.pickups.map((o) => o.distanceAhead),
      pickupPositions,
    );
    s.resume();
    s.update(1 / 120);
    expect(s.timeShift.cooldownRemaining, closeTo(cooldown - 1 / 120, 1e-8));
    expect(s.timeShift.effectRemaining, lessThan(effect));
  });

  test('pause cancels uncommitted input rather than firing on resume', () {
    final s = RunnerSession();
    s.requestTimeShift();
    s.pause();
    expect(s.timeShift.pending, isFalse);
    s.resume();
    s.update(1 / 120);
    expect(s.energy.value, 100);
    expect(s.timeline.state, TimelineState.primary);
  });

  test('menu and Game Over reject shift and preserve final state', () {
    final s = RunnerSession();
    s.timeline.add(pairAt(0.3));
    s.update(1 / 120);
    expect(s.state, RunState.gameOver);
    expect(s.requestTimeShift(), isFalse);
    expect(s.energy.value, 100);
    final result = s.result;
    s.update(10);
    expect(s.result, same(result));
    s.reset(menu: true);
    expect(s.requestTimeShift(), isFalse);
    expect(s.energy.value, 100);
  });

  test('pair generation changes occupancy and keeps a common escape lane', () {
    final timeline = TimelineManager(const TimeShiftConfig(), rules);
    final spawner = SpawnManager(rules, motion);
    final player = RunnerMovement(motion);
    final ids = <int>{};
    for (var i = 0; i < 100; i++) {
      final plan = spawner.update(10, player, [], 4)!;
      final pair = timeline.pair(plan);
      expect(
        pair.primary.map((o) => o.lane).toSet(),
        isNot(pair.alternate.map((o) => o.lane).toSet()),
      );
      expect(pair.all.any((o) => o.lane == plan.safeLane), isFalse);
      for (final obstacle in pair.all) {
        expect(
          ids.add(obstacle.id),
          isTrue,
          reason: 'IDs must be unique across variants',
        );
        expect(obstacle.distanceAhead, 55);
        expect(obstacle.active, isTrue);
      }
      expect(pair.primary.length, lessThan(3));
      expect(pair.alternate.length, lessThan(3));
    }
  });

  test('collision uses A until commit and B immediately after commit', () {
    final normal = RunnerSession();
    normal.timeline.add(pairAt(50));
    normal.timeline.groups.single.primary.single.distanceAhead = 0.3;
    normal.update(1 / 120);
    expect(normal.state, RunState.gameOver);

    final shifted = RunnerSession();
    final pair = pairAt(50);
    shifted.timeline.add(pair);
    pair.primary.single.distanceAhead = 0.3;
    shifted.requestTimeShift();
    shifted.update(1 / 120);
    expect(
      shifted.state,
      RunState.playing,
    ); // The old collider vanished atomically.
    expect(shifted.obstacles, pair.alternate);
    align(shifted.movement, 0);
    pair.alternate.single.distanceAhead = 0.3;
    shifted.update(1 / 120);
    expect(
      shifted.state,
      RunState.gameOver,
    ); // New collider is real, not a tint.
  });

  test('new hazards inside safety radius stay suppressed until despawn', () {
    final s = RunnerSession();
    final pair = pairAt(0.2);
    s.timeline.add(pair);
    align(s.movement, 0); // B would otherwise spawn inside the player.
    s.requestTimeShift();
    s.update(1 / 120);
    expect(s.state, RunState.playing);
    expect(pair.isSuppressed(pair.alternate.single), isTrue);
    expect(s.obstacles, isEmpty);
    simulate(s, 0.6);
    expect(s.state, RunState.playing);
    expect(s.obstacles, isEmpty);
    simulate(s, 0.2);
    expect(s.timeline.groups, isEmpty);
  });

  test(
    'safety distance is configurable and budgets unfinished jump/lane actions',
    () {
      final timeline = TimelineManager(
        const TimeShiftConfig(timelineShiftSafetyDistance: 40),
        rules,
      );
      final player = RunnerMovement(motion);
      expect(timeline.safetyDistance(player), 40);
      player.jump();
      player.moveRight();
      final radius = timeline.safetyDistance(player);
      expect(radius, greaterThan(50));
      final pair = pairAt(radius - 0.01);
      timeline.add(pair);
      timeline.switchTimeline(player);
      expect(timeline.obstacles, isEmpty);
    },
  );

  test(
    'hazards outside safety radius remain enabled with enough reaction time',
    () {
      final s = RunnerSession();
      final radius = s.timeline.safetyDistance(s.movement);
      final pair = pairAt(radius + 1);
      s.timeline.add(pair);
      s.requestTimeShift();
      s.update(1 / 120);
      expect(s.obstacles, pair.alternate);
      expect(pair.isSuppressed(pair.alternate.single), isFalse);
      expect(
        s.obstacles.single.distanceAhead / rules.maxSpeed,
        greaterThan(rules.reactionTime + 2 * motion.laneChangeDuration),
      );
    },
  );

  test('rapidly returning timelines cannot resurrect a suppressed hazard', () {
    final s = RunnerSession(shiftConfig: const TimeShiftConfig(cooldown: 0.01));
    final pair = pairAt(3);
    s.timeline.add(pair);
    s.requestTimeShift();
    s.update(1 / 120);
    for (var i = 0; i < 6; i++) {
      simulate(s, 0.02);
      expect(s.requestTimeShift(), isTrue);
      s.update(1 / 120);
      s.energy.restorePickup();
      s.energy.restorePickup();
      expect(s.obstacles, isEmpty);
      expect(s.state, RunState.playing);
    }
  });

  test('energy pickup restores once and never increments shard reward', () {
    final s = RunnerSession();
    s.energy.spendForShift();
    final orb = energyOrb();
    expect(s.collectibles.tryCollect(orb, standing, standing, 0.5), isFalse);
    expect(s.energyPickups.tryCollect(orb, standing, standing, 0.5), isTrue);
    expect(s.energy.value, 95);
    expect(orb.active, isFalse);
    expect(orb.collected, isTrue);
    expect(s.energyPickups.tryCollect(orb, standing, standing, 0.5), isFalse);
    expect(s.energy.value, 95);
    expect(s.collectedShards, 0);
    final shard = CollectibleData(
      id: 0,
      lane: 1,
      distanceAhead: 0,
      elevation: 0.8,
      halfExtent: 0.22,
      pattern: ShardPattern.line,
    );
    expect(s.energyPickups.tryCollect(shard, standing, standing, 0.5), isFalse);
    expect(s.collectibles.tryCollect(shard, standing, standing, 0.5), isTrue);
    expect(s.energy.value, 95);
    expect(s.collectedShards, 1);
  });

  test('energy pickup clamps overflow and uses physical lane and height', () {
    final s = RunnerSession();
    s.energy.spendForShift();
    expect(
      s.energyPickups.tryCollect(energyOrb(lane: 0), standing, standing, 0.5),
      isFalse,
    );
    const air = PlayerCollisionPose(2, 1.35, 2.85, 0.52);
    expect(s.energyPickups.tryCollect(energyOrb(), air, air, 0.5), isFalse);
    expect(
      s.energyPickups.tryCollect(energyOrb(), standing, standing, 0.5),
      isTrue,
    );
    expect(
      s.energyPickups.tryCollect(energyOrb(id: -2), standing, standing, 0.5),
      isTrue,
    );
    expect(s.energy.value, 100);
  });

  test(
    'energy spawn chance, safety in both variants and rarity are enforced',
    () {
      final player = RunnerMovement(motion);
      final shards = CollectibleManager(
        const CollectibleConfig(),
        rules,
        motion,
      );
      final plan = SpawnPlan([hazard(0, 0, 55), hazard(1, 2, 55)], 1, 2, 1);
      final trail = shards.spawnForPlan(plan, player, plan.obstacles);
      final energy = ChronoEnergyManager(energyRules);
      final never = EnergyPickupManager(
        const ChronoEnergyConfig(pickupSpawnChance: 0),
        rules,
        motion,
        energy,
      );
      expect(never.spawnForTrail(trail, player, plan.obstacles, trail), isNull);
      final always = EnergyPickupManager(
        const ChronoEnergyConfig(pickupSpawnChance: 1),
        rules,
        motion,
        energy,
      );
      final orb = always.spawnForTrail(trail, player, plan.obstacles, trail)!;
      expect(always.pickups, hasLength(1));
      expect(trail, hasLength(5)); // Shards were not replaced.
      expect(orb.lane, 1);
      expect(orb.distanceAhead, 57.5);
      expect(always.reservationCount, greaterThan(0));
      expect(
        always.allowsObstaclePlan(SpawnPlan([hazard(2, 1, 57.5)], 0, 2, 1)),
        isFalse,
      );
      always.reset();
      expect(
        always.spawnForTrail(trail, player, [
          ...plan.obstacles,
          hazard(-2, 1, 57.5),
        ], trail),
        isNull,
      );
    },
  );

  test(
    'energy and shard identity survive shifts; collected items never return',
    () {
      final s = RunnerSession(
        energyConfig: const ChronoEnergyConfig(pickupSpawnChance: 1),
      );
      simulate(s, 1.1);
      final shards = s.collectibles.shards;
      final pickups = s.energyPickups.pickups;
      expect(pickups, hasLength(1));
      s.requestTimeShift();
      s.update(1 / 120);
      expect(s.collectibles.shards, shards);
      expect(s.energyPickups.pickups, pickups);
      final shard = shards.first;
      final orb = pickups.single;
      align(s.movement, shard.lane);
      shard.distanceAhead = 0.3;
      orb.distanceAhead = 0.3;
      s.update(1 / 120);
      expect(s.collectedShards, 1);
      expect(s.energy.value, 95);
      expect(s.collectibles.shards.contains(shard), isFalse);
      expect(s.energyPickups.pickups, isEmpty);
      simulate(s, 1.5);
      expect(s.requestTimeShift(), isTrue);
      s.update(1 / 120);
      expect(s.collectedShards, 1);
      expect(s.energy.value, 70);
      expect(shard.collected && orb.collected, isTrue);
      expect(shard.active || orb.active, isFalse);
      expect(s.collectibles.shards.contains(shard), isFalse);
      expect(s.energyPickups.pickups.contains(orb), isFalse);
    },
  );

  test(
    'energy pickup lifecycle removes collected and missed models and reservations',
    () {
      final s = RunnerSession(
        energyConfig: const ChronoEnergyConfig(pickupSpawnChance: 1),
      );
      simulate(s, 1.1);
      final orb = s.energyPickups.pickups.single;
      s.energyPickups.advance(200, standing, standing, allowCollection: false);
      expect(orb.active, isFalse);
      expect(orb.collected, isFalse);
      expect(s.energyPickups.pickups, isEmpty);
      expect(s.energyPickups.reservationCount, 0);
    },
  );

  test(
    'Run Again resets both variants, energy, requests, effects and collectibles',
    () {
      final s = RunnerSession(
        energyConfig: const ChronoEnergyConfig(pickupSpawnChance: 1),
      );
      simulate(s, 1.1);
      final oldObstacles = s.timeline.allObstacles;
      final oldPickups = s.energyPickups.pickups;
      final oldShards = s.collectibles.shards;
      s.requestTimeShift();
      s.update(1 / 120);
      expect(s.timeline.state, TimelineState.alternate);
      s.reset();
      expect(s.energy.value, 100);
      expect(s.timeline.state, TimelineState.primary);
      expect(s.timeline.groups, isEmpty);
      expect(s.timeShift.cooldownRemaining, 0);
      expect(s.timeShift.effectRemaining, 0);
      expect(s.timeShift.pending, isFalse);
      expect(s.timeShift.activationCount, 0);
      expect(s.energyPickups.pickups, isEmpty);
      expect(s.energyPickups.reservationCount, 0);
      expect(s.collectibles.shards, isEmpty);
      expect(oldObstacles.every((o) => !o.active), isTrue);
      expect([...oldShards, ...oldPickups].every((p) => !p.active), isTrue);
      simulate(s, 1.1);
      expect(s.obstacles.every((o) => o.id >= 0), isTrue);
      expect(s.energyPickups.pickups.single, isNot(same(oldPickups.single)));
    },
  );

  test('configurable initial timeline is restored on reset', () {
    final s = RunnerSession(
      shiftConfig: const TimeShiftConfig(
        initialTimeline: TimelineState.alternate,
      ),
    );
    expect(s.timeline.state, TimelineState.alternate);
    s.requestTimeShift();
    s.update(1 / 120);
    expect(s.timeline.state, TimelineState.primary);
    s.reset();
    expect(s.timeline.state, TimelineState.alternate);
  });
}
