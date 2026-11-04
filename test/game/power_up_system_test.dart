import 'package:flutter_test/flutter_test.dart';
import 'package:time_skip/features/game/models/chrono_energy_config.dart';
import 'package:time_skip/features/game/models/collectible_data.dart';
import 'package:time_skip/features/game/models/era_type.dart';
import 'package:time_skip/features/game/models/portal_config.dart';
import 'package:time_skip/features/game/models/power_up_config.dart';
import 'package:time_skip/features/game/models/power_up_pickup_data.dart';
import 'package:time_skip/features/game/models/power_up_type.dart';
import 'package:time_skip/features/game/models/run_state.dart';
import 'package:time_skip/features/game/models/runner_config.dart';
import 'package:time_skip/features/game/models/timeline_state.dart';
import 'package:time_skip/features/game/models/timeline_variant.dart';
import 'package:time_skip/features/game/systems/collision_manager.dart';
import 'package:time_skip/features/game/systems/power_up_manager.dart';
import 'package:time_skip/features/game/systems/runner_session.dart';
import 'package:time_skip/features/game/systems/spawn_manager.dart';
import 'portal_system_test.dart' show barrier, enter, finish;

RunnerSession quiet({
  PowerUpConfig powers = const PowerUpConfig(spawnChance: 0),
  PortalConfig portal = const PortalConfig(enabled: false),
  EraType era = EraType.prehistoric,
}) => RunnerSession(
  config: const RunnerConfig(initialGrace: 10000),
  powerUpConfig: powers,
  portalConfig: portal,
  initialEra: era,
  energyConfig: const ChronoEnergyConfig(pickupSpawnChance: 1),
);
void tick(RunnerSession s, double seconds, {int fps = 120}) {
  for (var i = 0; i < (seconds * fps).round(); i++) {
    s.update(1 / fps);
  }
}

void grant(RunnerSession s, PowerUpType type, {int id = 9000}) {
  final p = PowerUpPickupData(
    id: id,
    lane: s.movement.targetLane,
    distanceAhead: 0,
    halfExtent: .4,
    powerUp: type,
  );
  final pose = PlayerCollisionPose.fromMovement(s.movement);
  expect(s.powerUpPickups.tryCollect(p, pose, pose, 0), isTrue);
}

void fatal(RunnerSession s) {
  final o = barrier(s.movement.targetLane, .3);
  s.timeline.add(TimelineObstacleSet(primary: [o], alternate: [o.copy()]));
  s.update(1 / 120);
}

List<CollectibleData> trail(RunnerSession s) =>
    s.collectibles.spawnForPlan(const SpawnPlan([], 1, 10, 1), s.movement, []);

void main() {
  for (final type in PowerUpType.values) {
    test('$type pickup activates once and is nonfatal', () {
      final s = quiet();
      final p = PowerUpPickupData(
        id: 0,
        lane: 1,
        distanceAhead: .2,
        halfExtent: .4,
        powerUp: type,
      );
      final pose = PlayerCollisionPose.fromMovement(s.movement);
      expect(s.powerUpPickups.tryCollect(p, pose, pose, .3), isTrue);
      expect(p.active, isFalse);
      expect(p.collected, isTrue);
      expect(s.powerUpPickups.tryCollect(p, pose, pose, .3), isFalse);
      expect(s.state, RunState.playing);
      switch (type) {
        case PowerUpType.magnet:
          expect(s.powerUps.magnetRemaining, 8);
        case PowerUpType.boost:
          expect(s.powerUps.boostRemaining, 5);
        case PowerUpType.rewind:
          expect(s.powerUps.canRewind, isTrue);
      }
    });
  }
  test(
    'power pickup spawn has a seeded rare schedule and reserves a safe route',
    () {
      const config = PowerUpConfig(
        spawnChance: 1,
        spawnSpacing: 10,
        maxSpawnSpacing: 20,
      );
      final s = quiet(powers: config);
      final m = s.powerUpPickups;
      expect(m.trySpawn(9, s.movement, [], [], allowed: true), isNull);
      for (final lane in [0, 1, 2]) {
        expect(
          m.trySpawn(10, s.movement, [barrier(lane, 30)], [], allowed: false),
          isNull,
        );
      }
      expect(
        m.trySpawn(10, s.movement, [barrier(1, 54)], [], allowed: true),
        isNull,
      );
      final item = m.trySpawn(10, s.movement, [], [], allowed: true)!;
      expect(item.lane, 1);
      expect(item.distanceAhead, 55);
      expect(m.nextDistance, inInclusiveRange(20, 30));
      expect(m.reservationCount, greaterThan(0));
      expect(
        m.allowsObstaclePlan(SpawnPlan([barrier(1, 55)], 0, 3, 1)),
        isFalse,
      );
      final next = m.nextDistance;
      s.reset();
      expect(
        m.trySpawn(10, s.movement, [], [], allowed: true)!.powerUp,
        PowerUpType.magnet,
      );
      expect(m.nextDistance, next);
    },
  );
  test(
    'power pickups defer for actions, existing rewards, portal and inadequate lead time',
    () {
      const config = PowerUpConfig(
        spawnChance: 1,
        spawnSpacing: 1,
        maxSpawnSpacing: 1,
      );
      final s = quiet(powers: config);
      final items = trail(s);
      expect(
        s.powerUpPickups.trySpawn(2, s.movement, [], items, allowed: true),
        isNull,
      );
      s.movement.jump();
      expect(
        s.powerUpPickups.trySpawn(2, s.movement, [], [], allowed: true),
        isNull,
      );
      tick(s, 1);
      expect(
        s.powerUpPickups.trySpawn(20, s.movement, [], [], allowed: false),
        isNull,
      );
      final near = quiet(
        powers: const PowerUpConfig(
          spawnChance: 1,
          spawnSpacing: 1,
          maxSpawnSpacing: 1,
          spawnDistance: 2,
        ),
      );
      expect(
        near.powerUpPickups.trySpawn(2, near.movement, [], [], allowed: true),
        isNull,
      );
    },
  );
  test(
    'Magnet pulls only shards inside radius, including across lanes and in air',
    () {
      for (final action in ['jump', 'slide', 'lane']) {
        final s = quiet();
        final items = trail(s);
        final attracted = items.first;
        final far = items.last;
        final orb = s.energyPickups.spawnForTrail(
          items,
          s.movement,
          [],
          items,
        )!;
        attracted.distanceAhead = 8;
        far.distanceAhead = 40;
        final orbElevation = orb.elevation;
        grant(s, PowerUpType.magnet);
        if (action == 'jump') s.movement.jump();
        if (action == 'slide') s.movement.slide();
        if (action == 'lane') s.movement.moveLeft();
        final before = attracted.distanceAhead;
        s.update(1 / 120);
        expect(attracted.distanceAhead, lessThan(before - s.lastTravel));
        expect(far.attractedLane, isNull);
        expect(orb.attractedLane, isNull);
        expect(orb.elevation, orbElevation);
        tick(s, .5);
        expect(attracted.collected, isTrue);
        final count = s.collectedShards;
        final pose = PlayerCollisionPose.fromMovement(s.movement);
        expect(s.collectibles.tryCollect(attracted, pose, pose, 0), isFalse);
        expect(s.collectedShards, count);
      }
    },
  );
  test('Magnet does not attract energy or power-up pickups', () {
    final s = quiet(
      powers: const PowerUpConfig(
        spawnChance: 1,
        spawnSpacing: 1,
        maxSpawnSpacing: 1,
      ),
    );
    final power = s.powerUpPickups.trySpawn(
      2,
      s.movement,
      [],
      [],
      allowed: true,
    )!..distanceAhead = 8;
    final items = trail(s);
    final orb = s.energyPickups.spawnForTrail(items, s.movement, [], items)!
      ..distanceAhead = 8;
    grant(s, PowerUpType.magnet);
    s.movement.moveLeft();
    tick(s, .25);
    expect(power.attractedLane, isNull);
    expect(orb.attractedLane, isNull);
    expect(power.collected, isFalse);
    expect(orb.collected, isFalse);
  });
  test('Magnet captures cross-lane shards even at maximum boosted speed', () {
    final s = quiet();
    s.distance = 1600;
    final items = trail(s);
    final shard = items.first..distanceAhead = 10;
    grant(s, PowerUpType.magnet);
    grant(s, PowerUpType.boost, id: 9001);
    s.movement.moveLeft();
    tick(s, .2);
    s.movement.moveLeft();
    tick(s, .5);
    expect(shard.collected, isTrue);
    expect(s.powerUps.boostActive, isTrue);
  });

  test(
    'Boost multiplies actual speed/distance and returns to current difficulty',
    () {
      final s = quiet();
      s.distance = 1600;
      grant(s, PowerUpType.boost);
      final start = s.distance;
      s.update(1 / 120);
      expect(s.movement.runSpeed, 42);
      expect(s.distance - start, closeTo(42 / 120, 1e-8));
      expect(s.score, s.scoreManager.calculate(s.distance));
      fatal(s);
      expect(s.state, RunState.playing);
      tick(s, 5.1);
      expect(s.powerUps.boostActive, isFalse);
      expect(s.movement.runSpeed, 24);
      expect(s.difficulty.at(s.distance).speed, 24);
    },
  );
  test(
    'Boost expiry suppresses both nearby variants and has recovery protection',
    () {
      final s = quiet(
        powers: const PowerUpConfig(spawnChance: 0, boostDuration: .1),
      );
      grant(s, PowerUpType.boost);
      final near = barrier(1, 5);
      s.timeline.add(
        TimelineObstacleSet(primary: [near], alternate: [near.copy()]),
      );
      tick(s, .2);
      expect(s.powerUps.boostActive, isFalse);
      expect(s.powerUps.exitSafetyRemaining, greaterThan(0));
      expect(s.obstacles, isEmpty);
      expect(s.state, RunState.playing);
      tick(s, 1);
      expect(s.state, RunState.playing);
    },
  );
  test(
    'Magnet and Boost coexist; refresh and capped extend are configurable',
    () {
      for (final behavior in StackingBehavior.values) {
        final p = PowerUpManager(PowerUpConfig(stackingBehavior: behavior));
        p.activate(PowerUpType.magnet);
        p.activate(PowerUpType.boost);
        p.step(1);
        p.activate(PowerUpType.magnet);
        p.activate(PowerUpType.boost);
        expect(
          p.magnetRemaining,
          behavior == StackingBehavior.refresh ? 8 : 15,
        );
        expect(p.boostRemaining, behavior == StackingBehavior.refresh ? 5 : 9);
        for (var i = 0; i < 10; i++) {
          p.activate(PowerUpType.magnet);
          p.activate(PowerUpType.boost);
        }
        expect(p.magnetRemaining, lessThanOrEqualTo(16));
        expect(p.boostRemaining, lessThanOrEqualTo(10));
      }
    },
  );
  test(
    'pause freezes powers, attraction, actual travel and snapshot buffer',
    () {
      final s = quiet();
      final item = trail(s).first..distanceAhead = 8;
      grant(s, PowerUpType.magnet);
      grant(s, PowerUpType.boost, id: 9001);
      tick(s, .1);
      s.pause();
      final frozen = (
        s.powerUps.state,
        s.distance,
        item.distanceAhead,
        s.rewind.buffer.length,
      );
      s.update(60);
      expect((
        s.powerUps.state,
        s.distance,
        item.distanceAhead,
        s.rewind.buffer.length,
      ), frozen);
      s.resume();
      s.update(1 / 120);
      expect(s.distance, greaterThan(frozen.$2));
    },
  );
  test(
    'Time Shift preserves active powers and Boost remains nonfatal on both timelines',
    () {
      final s = quiet();
      grant(s, PowerUpType.magnet);
      grant(s, PowerUpType.boost, id: 9001);
      s.requestTimeShift();
      s.update(1 / 120);
      expect(s.timeline.state, TimelineState.alternate);
      expect(s.powerUps.magnetActive, isTrue);
      expect(s.powerUps.boostActive, isTrue);
      fatal(s);
      expect(s.state, RunState.playing);
      expect(s.energy.value, 75);
      final shard = trail(s).first..distanceAhead = 8;
      tick(s, .5);
      expect(shard.collected, isTrue);
    },
  );
  test(
    'portal retains powers/charge and freezes durations while clearing snapshots',
    () {
      final s = quiet(portal: const PortalConfig(firstPortalDistance: 0));
      s.update(1 / 120);
      grant(s, PowerUpType.magnet);
      grant(s, PowerUpType.boost, id: 9001);
      grant(s, PowerUpType.rewind, id: 9002);
      enter(s);
      final powers = s.powerUps.state;
      expect(s.rewind.buffer.length, 0);
      finish(s);
      expect(s.powerUps.state, powers);
      expect(s.era.current, EraType.modern);
      s.update(1 / 120);
      expect(
        s.rewind.buffer.snapshots.every((p) => p.era == EraType.modern),
        isTrue,
      );
      expect(s.powerUps.canRewind, isTrue);
      final shard = trail(s).first..distanceAhead = 8;
      tick(s, .5);
      expect(shard.collected, isTrue);
    },
  );
  test(
    'fatal collision atomically restores three-second snapshot and all movement/world fields',
    () {
      for (final sliding in [false, true]) {
        final s = quiet(era: EraType.cyber);
        grant(s, PowerUpType.rewind);
        final far = barrier(2, 200);
        s.timeline.add(
          TimelineObstacleSet(primary: [far], alternate: [far.copy()]),
        );
        tick(s, 2.8);
        s.movement.moveLeft();
        sliding ? s.movement.slide() : s.movement.jump();
        s.requestTimeShift();
        tick(s, 3.35);
        final saved = s.rewind.buffer.select(
          s.timeAlive + 1 / 120,
          s.era.current,
        )!;
        expect(
          saved.movement.state,
          sliding ? MovementState.sliding : MovementState.jumping,
        );
        final before = s.timeAlive;
        fatal(s);
        expect(s.state, RunState.playing);
        expect(s.result, isNull);
        expect(before - s.timeAlive, closeTo(3, .11));
        expect(s.timeAlive, saved.simulationTime);
        expect(s.movement.capture(), saved.movement);
        expect(s.distance, saved.distance);
        expect(s.score, saved.baseScore);
        expect(s.era.current, EraType.cyber);
        expect(s.timeline.state, saved.timeline.state);
        expect(s.energy.value, saved.energy);
        expect(s.timeShift.capture(), saved.shift);
        expect(s.spawner.capture().random, saved.spawner.random);
        expect(s.portals.capture().nextDistance, saved.portal.nextDistance);
        expect(
          s.timeline.allObstacles.map((o) => o.distanceAhead),
          saved.timeline.groups
              .expand((g) => g.all)
              .map((o) => o.distanceAhead),
        );
        expect(s.rewind.revision, 1);
        expect(s.powerUps.rewindsUsed, 1);
        expect(s.powerUps.canRewind, isFalse);
        expect(s.rewind.buffer.length, 0);
        expect(s.rewind.safetyRemaining, .8);
      }
    },
  );
  test(
    'Rewind protection prevents instant death and a second fatal collision ends run',
    () {
      final s = quiet();
      grant(s, PowerUpType.rewind);
      tick(s, 4);
      fatal(s);
      expect(s.rewind.revision, 1);
      fatal(s);
      expect(s.state, RunState.playing);
      tick(s, 1);
      grant(s, PowerUpType.rewind, id: 9001);
      expect(s.powerUps.canRewind, isFalse);
      fatal(s);
      expect(s.state, RunState.gameOver);
      expect(s.rewind.buffer.length, 0);
      expect(s.rewards.length, 0);
    },
  );
  test(
    'Rewind cannot cross portal and selects earliest safe arrival if history is short',
    () {
      final s = quiet(
        portal: const PortalConfig(
          firstPortalDistance: 0,
          safetyDistanceAfterPortal: 0,
        ),
      );
      grant(s, PowerUpType.rewind);
      tick(s, .5);
      enter(s);
      finish(s);
      final arrival = s.timeAlive;
      tick(s, .5);
      fatal(s);
      expect(s.state, RunState.playing);
      expect(s.era.current, EraType.modern);
      expect(s.timeAlive, greaterThanOrEqualTo(arrival));
      expect(s.timeAlive, lessThan(arrival + .15));
      expect(s.portals.entries, 1);
      expect(s.transition.active, isFalse);
    },
  );
  test(
    'banked shards and pickup tombstones survive Rewind without duplicating any reward type',
    () {
      final s = quiet(
        powers: const PowerUpConfig(
          spawnChance: 1,
          spawnSpacing: 1,
          maxSpawnSpacing: 1,
        ),
      );
      grant(s, PowerUpType.rewind);
      final power = s.powerUpPickups.trySpawn(
        2,
        s.movement,
        [],
        [],
        allowed: true,
      )!;
      final shards = trail(s);
      final shard = shards.first;
      final orb = s.energyPickups.spawnForTrail(
        shards,
        s.movement,
        [],
        shards,
      )!;
      // Keep these exact IDs alive across the target snapshot, then collect them.
      power.distanceAhead = 100;
      shard.distanceAhead = 100;
      orb.distanceAhead = 100;
      tick(s, 3.1);
      final pose = PlayerCollisionPose.fromMovement(s.movement);
      shard.distanceAhead = 0;
      orb.distanceAhead = 0;
      power.distanceAhead = 0;
      s.energy.spendForShift();
      expect(s.collectibles.tryCollect(shard, pose, pose, 0), isTrue);
      expect(s.energyPickups.tryCollect(orb, pose, pose, 0), isTrue);
      expect(s.powerUpPickups.tryCollect(power, pose, pose, 0), isTrue);
      final count = s.collectedShards;
      tick(s, 3);
      fatal(s);
      expect(s.state, RunState.playing);
      expect(s.collectedShards, greaterThanOrEqualTo(count));
      expect(s.collectibles.shards.any((p) => p.id == shard.id), isFalse);
      expect(s.energyPickups.pickups.any((p) => p.id == orb.id), isFalse);
      expect(s.powerUpPickups.pickups.any((p) => p.id == power.id), isFalse);
      final restoredCount = s.collectedShards, energy = s.energy.value;
      final standing = PlayerCollisionPose.fromMovement(s.movement);
      final replayShard = shard.copy()
        ..active = true
        ..distanceAhead = 0;
      final replayOrb = orb.copy()
        ..active = true
        ..distanceAhead = 0;
      final replayPower = power.copy()
        ..active = true
        ..distanceAhead = 0;
      expect(
        s.collectibles.tryCollect(replayShard, standing, standing, 0),
        isFalse,
      );
      expect(
        s.energyPickups.tryCollect(replayOrb, standing, standing, 0),
        isFalse,
      );
      expect(
        s.powerUpPickups.tryCollect(replayPower, standing, standing, 0),
        isFalse,
      );
      expect(s.collectedShards, restoredCount);
      expect(s.energy.value, energy);
    },
  );
  test(
    'snapshot copies are detached and buffer size remains bounded during long play',
    () {
      final s = quiet();
      final item = trail(s).first;
      s.update(1 / 120);
      final saved = s.rewind.buffer.snapshots.first;
      final z = saved.shards.items.first.distanceAhead;
      item.distanceAhead = 0;
      tick(s, 60);
      expect(saved.shards.items.first.distanceAhead, z);
      expect(s.rewind.buffer.length, lessThanOrEqualTo(51));
      expect(
        s.rewind.buffer.snapshots.last.simulationTime -
            s.rewind.buffer.oldest!.simulationTime,
        lessThanOrEqualTo(5.001),
      );
      expect(s.rewards.length, lessThan(20));
    },
  );
  test(
    'Boost still collects shard, energy and another power during obstacle contact',
    () {
      final s = quiet(
        powers: const PowerUpConfig(
          spawnChance: 1,
          spawnSpacing: 1,
          maxSpawnSpacing: 1,
        ),
      );
      final p = s.powerUpPickups.trySpawn(
        2,
        s.movement,
        [],
        [],
        allowed: true,
      )!;
      final shards = trail(s);
      final orb = s.energyPickups.spawnForTrail(
        shards,
        s.movement,
        [],
        shards,
      )!;
      grant(s, PowerUpType.boost);
      s.energy.spendForShift();
      p.distanceAhead = .3;
      shards.first.distanceAhead = .3;
      orb.distanceAhead = .3;
      fatal(s);
      expect(s.state, RunState.playing);
      expect(s.collectedShards, 1);
      expect(s.energy.value, 95);
      expect(s.powerUps.magnetActive, isTrue);
      expect(s.powerUps.boostActive, isTrue);
    },
  );
  test(
    'Rewind restores power timers and wins fatal contact before simultaneous portal entry',
    () {
      final s = quiet(
        portal: const PortalConfig(firstPortalDistance: 0),
        powers: const PowerUpConfig(spawnChance: 0, boostDuration: .4),
      );
      grant(s, PowerUpType.rewind);
      grant(s, PowerUpType.magnet, id: 9001);
      grant(s, PowerUpType.boost, id: 9002);
      tick(s, 1.5);
      final saved = s.rewind.buffer.select(
        s.timeAlive + 1 / 120,
        s.era.current,
      )!;
      s.portals.portal!.distanceAhead = .3;
      fatal(s);
      expect(s.state, RunState.playing);
      expect(s.rewind.revision, 1);
      expect(s.portals.entries, 0);
      expect(s.transition.active, isFalse);
      expect(s.powerUps.magnetRemaining, saved.powers.magnetRemaining);
      expect(s.powerUps.boostRemaining, saved.powers.boostRemaining);
      expect(s.powerUps.rewindsUsed, 1);
    },
  );
  test(
    'manager snapshot restore reproduces original obstacle, energy and portal RNG streams',
    () {
      final s = quiet(portal: const PortalConfig(firstPortalDistance: 0));
      for (var i = 0; i < 12; i++) {
        s.spawner.timeUntilSpawn = 0;
        s.spawner.update(.01, s.movement, [], 4);
      }
      final spawn = s.spawner.capture();
      s.spawner.timeUntilSpawn = 0;
      final expected = s.spawner.update(.01, s.movement, [], 4)!;
      s.spawner.restore(spawn);
      s.spawner.timeUntilSpawn = 0;
      final actual = s.spawner.update(.01, s.movement, [], 4)!;
      expect(actual.safeLane, expected.safeLane);
      expect(
        actual.obstacles.map((o) => (o.id, o.type, o.definition?.id)),
        expected.obstacles.map((o) => (o.id, o.type, o.definition?.id)),
      );
      final shards = trail(s);
      s.energyPickups.spawnForTrail(shards, s.movement, [], shards);
      final orbs = s.energyPickups.capture();
      s.energyPickups.clearWorld();
      final a = s.energyPickups.spawnForTrail(shards, s.movement, [], shards)!;
      s.energyPickups.restore(orbs);
      s.energyPickups.clearWorld();
      final b = s.energyPickups.spawnForTrail(shards, s.movement, [], shards)!;
      expect((a.id, a.lane, a.distanceAhead), (b.id, b.lane, b.distanceAhead));
      final portal = s.portals.capture();
      s.portals.trySpawn(
        distance: 100,
        currentEra: s.era.current,
        player: s.movement,
        obstacles: [],
        collectibles: [],
        timeSinceShift: 10,
      );
      final schedule = s.portals.nextPortalDistance;
      s.portals.restore(portal);
      s.portals.trySpawn(
        distance: 100,
        currentEra: s.era.current,
        player: s.movement,
        obstacles: [],
        collectibles: [],
        timeSinceShift: 10,
      );
      expect(s.portals.nextPortalDistance, schedule);
    },
  );

  test(
    'Run Again clears all powers/history/pickups and allows a new Rewind charge',
    () {
      final s = quiet(
        powers: const PowerUpConfig(
          spawnChance: 1,
          spawnSpacing: 1,
          maxSpawnSpacing: 1,
        ),
      );
      grant(s, PowerUpType.rewind);
      tick(s, 4);
      fatal(s);
      grant(s, PowerUpType.magnet, id: 9001);
      grant(s, PowerUpType.boost, id: 9002);
      s.reset();
      expect(s.powerUps.magnetActive, isFalse);
      expect(s.powerUps.boostActive, isFalse);
      expect(s.powerUps.rewindReady, isFalse);
      expect(s.powerUps.rewindsUsed, 0);
      expect(s.rewind.buffer.length, 0);
      expect(s.rewind.effectRemaining, 0);
      expect(s.rewards.length, 0);
      expect(s.powerUpPickups.pickups, isEmpty);
      expect(s.powerUpPickups.nextDistance, 1);
      grant(s, PowerUpType.rewind);
      expect(s.powerUps.canRewind, isTrue);
    },
  );
}
