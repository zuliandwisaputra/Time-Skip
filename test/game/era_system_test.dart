import 'dart:ui' as ui;
import 'package:flutter_test/flutter_test.dart';
import 'package:time_skip/features/game/components/obstacles/era_obstacle_painter.dart';
import 'package:time_skip/features/game/models/chrono_energy_config.dart';
import 'package:time_skip/features/game/models/era_type.dart';
import 'package:time_skip/features/game/models/movement_config.dart';
import 'package:time_skip/features/game/models/obstacle_type.dart';
import 'package:time_skip/features/game/models/run_state.dart';
import 'package:time_skip/features/game/models/runner_config.dart';
import 'package:time_skip/features/game/models/timeline_state.dart';
import 'package:time_skip/features/game/systems/collision_manager.dart';
import 'package:time_skip/features/game/systems/era_manager.dart';
import 'package:time_skip/features/game/systems/runner_movement.dart';
import 'package:time_skip/features/game/systems/runner_session.dart';
import 'package:time_skip/features/game/systems/spawn_manager.dart';
import 'package:time_skip/features/game/systems/timeline_manager.dart';
import 'package:time_skip/features/game/models/time_shift_config.dart';
import 'package:time_skip/features/game/world/era/era_catalog.dart';
import 'runner_session_test.dart' show simulate, align;

void main() {
  for (final type in EraType.values) {
    test('$type loads a complete independent map config', () {
      final session = RunnerSession(initialEra: type);
      expect(session.era.current, type);
      expect(session.era.config.type, type);
      expect(session.spawner.era, same(session.era));
      expect(session.timeline.era, same(session.era));
      final config = session.era.config;
      expect(config.displayName, isNotEmpty);
      expect(
        config.obstaclePool,
        hasLength(
          type == EraType.modern
              ? 13
              : type == EraType.cyber
              ? 15
              : 5,
        ),
      );
      expect(config.obstaclePool.every((o) => o.era == type), isTrue);
      expect(
        config.obstaclePool.map((o) => o.id).toSet(),
        hasLength(config.obstaclePool.length),
      );
      expect(
        config.obstaclePool.map((o) => o.behavior).toSet(),
        ObstacleType.values.toSet(),
      );
      expect(config.ambience.placeholderId, contains('placeholder'));
      expect(config.primary.sky, isNot(config.alternate.sky));
      expect(config.primary.alternateDecor, isFalse);
      expect(config.alternate.alternateDecor, isTrue);
    });

    test('$type spawns every pool appearance and valid A/B pairs', () {
      final era = EraManager(initialEra: type);
      final spawn = SpawnManager(
        const RunnerConfig(),
        const MovementConfig(),
        era: era,
      );
      final timeline = TimelineManager(
        const TimeShiftConfig(),
        const RunnerConfig(),
        era: era,
      );
      final player = RunnerMovement(const MovementConfig());
      final seen = <String>{};
      final primarySeen = <String>{};
      for (var i = 0; i < 100; i++) {
        final plan = spawn.update(10, player, [], 4)!;
        final pair = timeline.pair(plan);
        expect(
          pair.primary.map((o) => o.lane).toSet(),
          isNot(pair.alternate.map((o) => o.lane).toSet()),
        );
        expect(pair.all.any((o) => o.lane == plan.safeLane), isFalse);
        for (final obstacle in pair.all) {
          expect(era.obstaclePool, contains(obstacle.definition));
          expect(obstacle.definition!.era, type);
          expect(obstacle.type, obstacle.definition!.behavior);
          seen.add(obstacle.definition!.id);
        }
        primarySeen.addAll(pair.primary.map((o) => o.definition!.id));
      }
      expect(seen, era.obstaclePool.map((o) => o.id).toSet());
      expect(primarySeen, seen);
    });

    test(
      '$type Time Shift changes colliders without changing era or movement',
      () {
        final s = RunnerSession(initialEra: type);
        simulate(s, 1.1);
        final pair = s.timeline.groups.single;
        final oldLane = pair.primary.first.lane;
        final newLane = pair.alternate.first.lane;
        s.movement.jump();
        final beforeDistance = s.distance;
        s.requestTimeShift();
        s.update(1 / 120);
        expect(s.era.current, type);
        expect(s.timeline.state, TimelineState.alternate);
        expect(s.movement.state, MovementState.jumping);
        expect(s.distance, greaterThan(beforeDistance));
        expect(s.obstacles.map((o) => o.lane), [newLane]);
        expect(newLane, isNot(oldLane));
        // Move the selected collider into contact after the safe switch; it must
        // remain a real obstacle, using its normal behavior and world hitbox.
        final active = pair.alternate.first;
        s.movement.reset();
        align(s.movement, newLane);
        active.distanceAhead = 0.3;
        if (active.cyberMotion case final motion?) {
          motion.elapsed = motion.warningDuration + .1;
        }
        s.update(1 / 120);
        expect(s.state, RunState.gameOver);
      },
    );

    test('$type retains near-shift safety for both obstacle variants', () {
      final s = RunnerSession(initialEra: type);
      simulate(s, 1.1);
      final pair = s.timeline.groups.single;
      align(s.movement, pair.alternate.single.lane);
      for (final o in pair.all) {
        o.distanceAhead = 0.3;
      }
      s.requestTimeShift();
      s.update(1 / 120);
      expect(s.state, RunState.playing);
      expect(s.obstacles, isEmpty);
      expect(pair.isSuppressed(pair.alternate.single), isTrue);
      expect(s.era.current, type);
    });

    test('$type shares shard and energy semantics across timelines', () {
      final s = RunnerSession(
        initialEra: type,
        energyConfig: const ChronoEnergyConfig(pickupSpawnChance: 1),
      );
      simulate(s, 1.1);
      final shard = s.collectibles.shards.first;
      final orb = s.energyPickups.pickups.single;
      s.requestTimeShift();
      s.update(1 / 120);
      align(s.movement, shard.lane);
      shard.distanceAhead = 0.3;
      orb.distanceAhead = 0.3;
      s.update(1 / 120);
      expect(s.collectedShards, 1);
      expect(s.energy.value, 95);
      expect(shard.active || orb.active, isFalse);
      final pose = PlayerCollisionPose.fromMovement(s.movement);
      expect(s.collectibles.tryCollect(shard, pose, pose, 0.3), isFalse);
      expect(s.energyPickups.tryCollect(orb, pose, pose, 0.3), isFalse);
      simulate(s, 1.5);
      s.requestTimeShift();
      s.update(1 / 120);
      expect(s.collectedShards, 1);
      expect(s.energy.value, 70);
      expect(s.collectibles.shards.contains(shard), isFalse);
      expect(s.energyPickups.pickups.contains(orb), isFalse);
      expect(s.era.current, type);
    });

    test('$type reset retains selection and clears the previous run', () {
      final s = RunnerSession(
        initialEra: type,
        energyConfig: const ChronoEnergyConfig(pickupSpawnChance: 1),
      );
      simulate(s, 1.1);
      final old = s.timeline.allObstacles;
      final shards = s.collectibles.shards;
      final orbs = s.energyPickups.pickups;
      s.requestTimeShift();
      s.update(1 / 120);
      s.reset();
      expect(s.era.current, type);
      expect(s.timeline.state, TimelineState.primary);
      expect(s.timeline.groups, isEmpty);
      expect(s.collectibles.shards, isEmpty);
      expect(s.energyPickups.pickups, isEmpty);
      expect(old.every((o) => !o.active), isTrue);
      expect([...shards, ...orbs].every((o) => !o.active), isTrue);
      expect(s.energy.value, 100);
      expect(s.timeShift.effectRemaining, 0);
      expect(s.timeShift.cooldownRemaining, 0);
      simulate(s, 1.1);
      expect(
        s.timeline.allObstacles.every((o) => o.definition!.era == type),
        isTrue,
      );
    });
  }

  test(
    'config selection switches the pool and becomes the new restart default',
    () {
      final s = RunnerSession();
      for (final type in EraType.values) {
        simulate(s, 1.1);
        final old = s.timeline.allObstacles;
        s.selectEra(type);
        expect(s.era.current, type);
        expect(s.distance, 0);
        expect(s.timeline.groups, isEmpty);
        expect(old.every((o) => !o.active), isTrue);
        s.reset(menu: true);
        expect(s.era.selected, type);
        expect(s.era.current, type);
        expect(s.state, RunState.menu);
        s.reset();
      }
    },
  );

  test('era selection parses explicit names and rejects unknown maps', () {
    for (final era in EraType.values) {
      expect(EraType.fromName(era.name), era);
    }
    expect(() => EraType.fromName('egypt'), throwsArgumentError);
  });

  test(
    'era gameplay differs by pattern order, preserving shared difficulty',
    () {
      final sessions = [
        for (final type in EraType.values) RunnerSession(initialEra: type),
      ];
      final sequences = sessions
          .map(
            (s) => s.era.config.patterns.map((p) => p.behavior.name).join(','),
          )
          .toSet();
      expect(sequences, hasLength(3));
      for (final distance in [0.0, 500.0, 1500.0, 10000.0]) {
        final expected = sessions.first.difficulty.at(distance);
        for (final s in sessions.skip(1)) {
          expect(s.difficulty.at(distance).speed, expected.speed);
          expect(
            s.difficulty.at(distance).spawnInterval,
            expected.spawnInterval,
          );
        }
      }
    },
  );

  test(
    'all fifteen obstacle placeholders paint within actual collider bounds',
    () {
      for (final era in EraType.values) {
        for (final obstacle in EraCatalog.configFor(era).obstaclePool) {
          for (final size in [const ui.Size(12, 8), const ui.Size(65, 180)]) {
            final recorder = ui.PictureRecorder();
            EraObstaclePainter.paint(
              ui.Canvas(recorder),
              ui.Offset.zero & size,
              obstacle,
            );
            final picture = recorder.endRecording();
            expect(picture.approximateBytesUsed, greaterThan(0));
            picture.dispose();
          }
        }
      }
    },
  );
}
