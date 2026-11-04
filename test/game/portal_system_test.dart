import 'package:flutter_test/flutter_test.dart';
import 'package:time_skip/features/game/models/chrono_energy_config.dart';
import 'package:time_skip/features/game/models/collectible_data.dart';
import 'package:time_skip/features/game/models/era_type.dart';
import 'package:time_skip/features/game/models/movement_config.dart';
import 'package:time_skip/features/game/models/obstacle_data.dart';
import 'package:time_skip/features/game/models/obstacle_type.dart';
import 'package:time_skip/features/game/models/portal_config.dart';
import 'package:time_skip/features/game/models/portal_data.dart';
import 'package:time_skip/features/game/models/run_state.dart';
import 'package:time_skip/features/game/models/runner_config.dart';
import 'package:time_skip/features/game/models/timeline_state.dart';
import 'package:time_skip/features/game/models/timeline_variant.dart';
import 'package:time_skip/features/game/systems/collision_manager.dart';
import 'package:time_skip/features/game/systems/portal_manager.dart';
import 'package:time_skip/features/game/systems/portal_trigger.dart';
import 'package:time_skip/features/game/systems/runner_movement.dart';
import 'package:time_skip/features/game/systems/runner_session.dart';
import 'package:time_skip/features/game/world/era/era_catalog.dart';
import 'runner_session_test.dart' show simulate, align;

const earlyPortals = PortalConfig(
  firstPortalDistance: 0,
  minDistanceBetweenPortals: 1000,
  maxDistanceBetweenPortals: 1000,
);
const standing = PlayerCollisionPose(2, 0, 1.5, 0.52);
PortalManager manager([PortalConfig config = const PortalConfig()]) =>
    PortalManager(config, const RunnerConfig(), const MovementConfig());
ObstacleData barrier(int lane, double z) => ObstacleData.fromConfig(
  id: lane,
  lane: lane,
  distanceAhead: z,
  type: ObstacleType.lane,
);
CollectibleData shard({int id = 1, double z = 0}) => CollectibleData(
  id: id,
  lane: 1,
  distanceAhead: z,
  elevation: 0.8,
  halfExtent: 0.22,
  pattern: ShardPattern.line,
);
PortalData? propose(
  PortalManager m, {
  double distance = 750,
  RunnerMovement? player,
  List<ObstacleData> obstacles = const [],
  List<CollectibleData> collectibles = const [],
  double shiftAge = 100,
}) => m.trySpawn(
  distance: distance,
  currentEra: EraType.prehistoric,
  player: player ?? RunnerMovement(const MovementConfig()),
  obstacles: obstacles,
  collectibles: collectibles,
  timeSinceShift: shiftAge,
);

void enter(RunnerSession s) {
  if (s.portals.portal == null) s.update(1 / 120);
  expect(s.portals.portal, isNotNull);
  s.portals.portal!.distanceAhead = 0.3;
  s.update(1 / 120);
  expect(s.state, RunState.transitioning);
}

void finish(RunnerSession s) {
  for (var i = 0; i < 500 && s.state == RunState.transitioning; i++) {
    s.update(1 / 120);
  }
  expect(s.state, RunState.playing);
}

void main() {
  test('default portal waits until 750m and reserves the approach', () {
    final m = manager();
    expect(m.nextPortalDistance, 750);
    expect(m.canSpawnObstacles(749), isTrue);
    expect(propose(m, distance: 749.99), isNull);
    expect(m.canSpawnObstacles(750), isFalse);
    final p = propose(m)!;
    expect(p.distanceAhead, 55);
    expect(p.lane, 1);
    expect(p.targetEra, EraType.modern);
    expect(p.active, isTrue);
    expect(p.triggered, isFalse);
    expect(m.nextPortalDistance, inInclusiveRange(1500, 1950));
    expect(propose(m), isNull);
    expect(m.canSpawnObstacles(751), isFalse);
  });

  test(
    'portal defers for hazards in either lane/variant or before-portal safety margin',
    () {
      for (final lane in [0, 1, 2]) {
        for (final z in [0.0, 25.0, 55.0, 80.0]) {
          final m = manager();
          expect(propose(m, obstacles: [barrier(lane, z)]), isNull);
          expect(m.nextPortalDistance, 750);
        }
      }
      expect(propose(manager(), obstacles: [barrier(0, -5)]), isNotNull);
      final generous = manager(
        const PortalConfig(safetyDistanceBeforePortal: 70),
      );
      expect(propose(generous, obstacles: [barrier(0, -5)]), isNull);
    },
  );

  test('jump/slide recovery, lane animation and recent shift defer portal', () {
    for (final slide in [false, true]) {
      final player = RunnerMovement(const MovementConfig());
      slide ? player.slide() : player.jump();
      final m = manager();
      expect(propose(m, player: player), isNull);
      for (var i = 0; i < 120; i++) {
        player.update(1 / 120);
      }
      expect(propose(m, player: player), isNotNull);
    }
    final player = RunnerMovement(const MovementConfig())..moveRight();
    expect(propose(manager(), player: player), isNull);
    expect(propose(manager(), shiftAge: 0.74), isNull);
    expect(propose(manager(), shiftAge: 0.75), isNotNull);
  });

  test(
    'portal waits for reward trails and rejects inadequate reaction time',
    () {
      expect(propose(manager(), collectibles: [shard(z: 20)]), isNull);
      expect(propose(manager(), collectibles: [shard(z: -3)]), isNotNull);
      expect(propose(manager(const PortalConfig(spawnDistance: 2))), isNull);
      expect(propose(manager(const PortalConfig(enabled: false))), isNull);
      expect(
        () => manager(const PortalConfig(eraSequence: [])),
        throwsArgumentError,
      );
    },
  );

  test('portal starts in a reachable current lane with adequate lead time', () {
    for (final lane in [0, 1, 2]) {
      final player = RunnerMovement(const MovementConfig());
      align(player, lane);
      final portal = propose(manager(), player: player)!;
      expect(portal.lane, lane);
      expect((portal.distanceAhead - 0.75) / 24, greaterThan(0.9));
      expect(
        [
          barrier(0, -5),
          barrier(2, -5),
        ].every((o) => (o.distanceAhead - portal.distanceAhead).abs() > 30),
        isTrue,
      );
    }
  });

  test(
    'seeded milestone intervals repeat after reset and missed portals expire',
    () {
      final m = manager();
      final intervals = <double>[];
      for (var run = 0; run < 2; run++) {
        final distances = <double>[];
        for (var i = 0; i < 8; i++) {
          final distance = m.nextPortalDistance;
          final portal = propose(m, distance: distance)!;
          distances.add(m.nextPortalDistance - distance);
          const left = PlayerCollisionPose(0, 0, 1.5, 0.52);
          expect(m.advance(100, left, left), isNull);
          expect(portal.active, isFalse);
          expect(portal.triggered, isFalse);
          expect(m.portal, isNull);
          expect(m.canSpawnObstacles(distance + 100), isTrue);
        }
        if (run == 0) {
          intervals.addAll(distances);
        } else {
          expect(distances, intervals);
        }
        m.reset();
      }
    },
  );

  test('swept portal trigger works once and uses actual body position', () {
    final m = manager();
    final portal = propose(m)!;
    portal.distanceAhead = 2;
    expect(m.advance(5, standing, standing), same(portal));
    expect(portal.triggered, isTrue);
    expect(portal.active, isFalse);
    expect(m.entries, 1);
    expect(m.advance(1, standing, standing), isNull);
    const trigger = PortalTrigger(0.5, 2);
    final leftPortal = PortalData(
      id: 1,
      lane: 0,
      distanceAhead: 0.5,
      targetEra: EraType.modern,
      triggerSize: const PortalTriggerSize(),
    );
    const left = PlayerCollisionPose(0, 0, 1.5, 0.52);
    expect(trigger.intersects(leftPortal, left, standing, 3), isFalse);
    expect(trigger.intersects(leftPortal, standing, standing, 0.5), isFalse);
  });

  for (final era in EraType.values) {
    test('$era portal commits next map at midpoint and resets timeline A', () {
      final s = RunnerSession(initialEra: era, portalConfig: earlyPortals);
      s.update(1 / 120);
      s.requestTimeShift();
      s.update(1 / 120);
      expect(s.timeline.state, TimelineState.alternate);
      final portal = s.portals.portal!;
      enter(s);
      expect(s.portals.portal, isNull);
      expect(portal.triggered && !portal.active, isTrue);
      simulate(s, 0.5, step: 1 / 120);
      expect(s.era.current, era);
      expect(s.timeline.state, TimelineState.alternate);
      simulate(s, 0.15, step: 1 / 120);
      expect(s.era.current, earlyPortals.nextEra(era));
      expect(s.timeline.state, TimelineState.primary);
      expect(s.state, RunState.transitioning);
      expect(s.requestTimeShift(), isFalse);
      finish(s);
      expect(s.portals.entries, 1);
      expect(s.transition.titleOpacity, 1);
      expect(EraCatalog.configFor(s.era.current).subtitle, isNotEmpty);
      expect(s.timeShift.cooldownRemaining, 0);
      expect(s.timeShift.effectRemaining, 0);
      expect(s.requestTimeShift(), isTrue);
      s.update(1 / 120);
      expect(s.timeline.state, TimelineState.alternate);
      expect(s.era.current, earlyPortals.nextEra(era));
    });
  }

  test(
    'era sequence is data-driven and loops without changing restart selection',
    () {
      const config = PortalConfig(
        eraSequence: [EraType.cyber, EraType.prehistoric, EraType.modern],
      );
      expect(config.nextEra(EraType.cyber), EraType.prehistoric);
      expect(config.nextEra(EraType.prehistoric), EraType.modern);
      expect(config.nextEra(EraType.modern), EraType.cyber);
      final s = RunnerSession(
        initialEra: EraType.modern,
        portalConfig: earlyPortals,
      );
      enter(s);
      finish(s);
      expect(s.era.current, EraType.cyber);
      expect(s.era.selected, EraType.modern);
      s.reset();
      expect(s.era.current, EraType.modern);
    },
  );

  test(
    'distance, score, shards, energy, difficulty, speed and action survive portal',
    () {
      final s = RunnerSession(
        portalConfig: earlyPortals,
        energyConfig: const ChronoEnergyConfig(initial: 70),
      );
      s.distance = 1600;
      s.update(1 / 120);
      s.requestTimeShift();
      s.update(1 / 120);
      expect(s.energy.value, 45);
      final item = shard();
      expect(s.collectibles.tryCollect(item, standing, standing, 0), isTrue);
      s.movement.jump();
      s.update(0.05);
      enter(s);
      final snapshot = (
        s.distance,
        s.score,
        s.collectedShards,
        s.energy.value,
        s.movement.runSpeed,
        s.timeAlive,
        s.movement.elevation,
        s.movement.actionRemaining,
      );
      expect(s.movement.state, MovementState.jumping);
      finish(s);
      expect((
        s.distance,
        s.score,
        s.collectedShards,
        s.energy.value,
        s.movement.runSpeed,
        s.timeAlive,
        s.movement.elevation,
        s.movement.actionRemaining,
      ), snapshot);
      expect(s.difficulty.at(s.distance).speed, 24);
      expect(s.movement.state, MovementState.jumping);
      s.update(1 / 120);
      expect(s.distance, greaterThan(snapshot.$1));
      expect(s.distance - snapshot.$1, lessThan(0.21));
      expect(s.collectedShards, 1);
      expect(s.energy.value, 45);
      expect(s.score, s.scoreManager.calculate(s.distance));
    },
  );

  test(
    'portal preserves slide and timeline/cooldown when reset policy is disabled',
    () {
      final s = RunnerSession(
        portalConfig: const PortalConfig(
          firstPortalDistance: 0,
          timelineResetOnTransition: false,
          resetShiftCooldownOnTransition: false,
        ),
      );
      s.update(1 / 120);
      s.requestTimeShift();
      s.update(1 / 120);
      s.movement.slide();
      enter(s);
      final cooldown = s.timeShift.cooldownRemaining;
      final action = s.movement.actionRemaining;
      finish(s);
      expect(s.timeline.state, TimelineState.alternate);
      expect(s.movement.state, MovementState.sliding);
      expect(s.movement.actionRemaining, action);
      expect(s.timeShift.cooldownRemaining, cooldown);
      expect(s.timeShift.effectRemaining, 0);
      expect(s.requestTimeShift(), isFalse);
      simulate(s, 1.6);
      expect(s.requestTimeShift(), isTrue);
    },
  );

  test(
    'portal entry clears both variants, all live pickups and reservations',
    () {
      final s = RunnerSession(
        portalConfig: const PortalConfig(firstPortalDistance: 100),
        energyConfig: const ChronoEnergyConfig(pickupSpawnChance: 1),
      );
      simulate(s, 1.1);
      final obstacles = s.timeline.allObstacles;
      final shards = s.collectibles.shards;
      final orbs = s.energyPickups.pickups;
      s.collectibles.tryCollect(shard(id: 999), standing, standing, 0);
      s.energy.spendForShift();
      // Arrange a portal contact next to existing world data to exercise cleanup.
      s.portals.nextPortalDistance = s.distance;
      s.portals.trySpawn(
        distance: s.distance,
        currentEra: s.era.current,
        player: s.movement,
        obstacles: [],
        collectibles: [],
        timeSinceShift: 100,
      );
      enter(s);
      expect(obstacles.every((o) => !o.active), isTrue);
      expect([...shards, ...orbs].every((o) => !o.active), isTrue);
      expect(s.timeline.groups, isEmpty);
      expect(s.collectibles.shards, isEmpty);
      expect(s.energyPickups.pickups, isEmpty);
      expect(s.collectibles.reservationCount, 0);
      expect(s.energyPickups.reservationCount, 0);
      expect(s.collectedShards, 1);
      expect(s.energy.value, 75);
      finish(s);
      expect(s.collectedShards, 1);
      expect(s.energy.value, 75);
    },
  );

  test(
    'post-portal safety zone has no spawning and no stale fatal collision',
    () {
      final s = RunnerSession(portalConfig: earlyPortals);
      enter(s);
      finish(s);
      final entry = s.distance;
      expect(s.portals.safeUntilDistance, closeTo(entry + 30, 1e-8));
      // Defensive stale collider injection must not kill during protected travel.
      s.timeline.add(
        TimelineObstacleSet(primary: [barrier(1, 0.3)], alternate: []),
      );
      s.update(1 / 120);
      expect(s.state, RunState.playing);
      while (s.distance < entry + 29) {
        s.update(1 / 120);
        expect(s.spawner.lastPlan, isNull);
        expect(s.state, RunState.playing);
      }
      while (s.spawner.lastPlan == null) {
        s.update(1 / 120);
      }
      expect(s.distance, greaterThanOrEqualTo(entry + 30));
      expect(s.obstacles.every((o) => o.distanceAhead > 50), isTrue);
      expect(
        s.obstacles.every((o) => o.definition!.era == EraType.modern),
        isTrue,
      );
    },
  );

  test('Game Over wins simultaneous fatal and portal contact', () {
    final s = RunnerSession(portalConfig: earlyPortals);
    s.update(1 / 120);
    final portal = s.portals.portal!..distanceAhead = 0.3;
    s.timeline.add(
      TimelineObstacleSet(primary: [barrier(1, 0.3)], alternate: []),
    );
    s.update(1 / 120);
    expect(s.state, RunState.gameOver);
    expect(s.transition.active, isFalse);
    expect(portal.triggered, isFalse);
    expect(s.portals.entries, 0);
    expect(s.era.current, EraType.prehistoric);
    final result = s.result;
    simulate(s, 5);
    expect(s.result, same(result));
    expect(s.transition.active, isFalse);
  });

  test(
    'pause freezes portal, schedule and transition; resume does not catch up',
    () {
      final s = RunnerSession(portalConfig: earlyPortals);
      s.update(1 / 120);
      final portal = s.portals.portal!;
      final z = portal.distanceAhead;
      final schedule = s.portals.nextPortalDistance;
      s.pause();
      s.update(60);
      expect(portal.distanceAhead, z);
      expect(s.portals.nextPortalDistance, schedule);
      s.resume();
      enter(s);
      simulate(s, 0.3, step: 1 / 120);
      s.pause();
      final elapsed = s.transition.elapsed;
      final distance = s.distance;
      s.update(60);
      expect(s.transition.elapsed, elapsed);
      expect(s.distance, distance);
      expect(s.requestTimeShift(), isFalse);
      s.resume();
      expect(s.state, RunState.transitioning);
      s.update(60);
      expect(s.transition.elapsed - elapsed, closeTo(1 / 15, 1e-8));
      expect(s.distance, distance);
      expect(s.portals.nextPortalDistance, schedule);
      finish(s);
    },
  );

  test(
    'Run Again during transition resets era, schedule, resources and clocks',
    () {
      final s = RunnerSession(portalConfig: earlyPortals);
      enter(s);
      simulate(s, 0.7, step: 1 / 120);
      expect(s.era.current, EraType.modern);
      s.pause();
      s.reset();
      expect(s.era.current, EraType.prehistoric);
      expect(s.timeline.state, TimelineState.primary);
      expect(s.state, RunState.playing);
      expect(s.portals.nextPortalDistance, 0);
      expect(s.portals.entries, 0);
      expect(s.portals.portal, isNull);
      expect(s.transition.active, isFalse);
      expect(s.transition.titleOpacity, 0);
      expect(s.distance, 0);
      expect(s.score, 0);
      expect(s.collectedShards, 0);
      expect(s.energy.value, 100);
      expect(s.movement.runSpeed, 12);
      expect(s.timeShift.cooldownRemaining, 0);
    },
  );

  test(
    'preparation stops waves until existing hazards and rewards have passed',
    () {
      final s = RunnerSession(
        portalConfig: const PortalConfig(firstPortalDistance: 15),
      );
      simulate(s, 1.1);
      expect(s.obstacles, isNotEmpty);
      simulate(s, 0.2);
      expect(s.portals.preparing(s.distance), isTrue);
      final wave = s.spawner.lastPlan;
      align(s.movement, wave!.safeLane);
      while (s.portals.portal == null && s.distance < 200) {
        s.update(1 / 120);
        expect(s.state, RunState.playing);
        expect(s.spawner.lastPlan, same(wave));
      }
      expect(s.portals.portal, isNotNull);
      expect(s.distance, greaterThan(15));
      expect(s.obstacles.every((o) => o.distanceAhead < 0), isTrue);
      expect(s.portals.portal!.lane, wave.safeLane);
    },
  );
}
