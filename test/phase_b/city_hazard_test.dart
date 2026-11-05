import 'package:flutter_test/flutter_test.dart';
import 'package:time_skip/features/game/models/city_hazard_motion.dart';
import 'package:time_skip/features/game/models/era_type.dart';
import 'package:time_skip/features/game/models/obstacle_data.dart';
import 'package:time_skip/features/game/models/obstacle_type.dart';
import 'package:time_skip/features/game/models/runner_config.dart';
import 'package:time_skip/features/game/models/movement_config.dart';
import 'package:time_skip/features/game/models/collectible_config.dart';
import 'package:time_skip/features/game/models/collectible_data.dart';
import 'package:time_skip/features/game/models/portal_config.dart';
import 'package:time_skip/features/game/models/run_state.dart';
import 'package:time_skip/features/game/models/power_up_type.dart';
import 'package:time_skip/features/game/models/spawn_plan.dart';
import 'package:time_skip/features/game/models/timeline_variant.dart';
import 'package:time_skip/features/game/systems/runner_session.dart';
import 'package:time_skip/features/game/systems/collision_manager.dart';
import 'package:time_skip/features/game/systems/collectible_safety.dart';
import 'package:time_skip/features/game/world/era/modern_config.dart';
import '../game/power_up_system_test.dart' show tick, grant, fatal;

const rules = RunnerConfig();
const collision = CollisionManager(rules, 2);
ObstacleData hazard(
  CityObstacleKind kind, {
  int lane = 2,
  int safeLane = 0,
  double z = 0,
}) {
  final def = modernEra.obstaclePool.singleWhere((d) => d.cityKind == kind);
  return ObstacleData.fromConfig(
    id: 20,
    lane: lane,
    distanceAhead: z,
    type: def.behavior,
    definition: def,
    motion: CityHazardMotion.forSpawn(kind, lane, safeLane),
  );
}

void main() {
  test(
    'all five motion paths preserve the common escape lane for every target',
    () {
      for (final kind in CityObstacleKind.values.where((k) => k.moving)) {
        for (var safe = 0; safe < 3; safe++) {
          for (var target = 0; target < 3; target++) {
            if (target == safe) continue;
            final o = hazard(kind, lane: target, safeLane: safe);
            final motion = o.motion!;
            expect(
              motion.warningDuration,
              greaterThanOrEqualTo(
                rules.reactionTime + rules.safetyMargin + .4,
              ),
            );
            final safePose = PlayerCollisionPose(safe * 2, 0, 1.5, .52);
            for (var i = 0; i < 240; i++) {
              final x = o.visualLane, y = o.lift;
              motion.step(1 / 120);
              expect(
                collision.collides(
                  o,
                  safePose,
                  safePose,
                  0,
                  previousLane: x,
                  previousLift: y,
                ),
                false,
                reason: '$kind safe $safe target $target',
              );
            }
            expect(motion.settled, true);
            expect(o.visualLane, target.toDouble());
            expect(o.lift, 0);
          }
        }
      }
    },
  );
  test(
    'lateral swept collision follows the moving body, never just the target lane',
    () {
      final o = hazard(CityObstacleKind.crossingCar, lane: 2, safeLane: 0);
      const source = PlayerCollisionPose(2, 0, 1.5, .52),
          target = PlayerCollisionPose(4, 0, 1.5, .52);
      expect(collision.collides(o, source, source, 0), true);
      expect(collision.collides(o, target, target, 0), false);
      o.motion!.elapsed = o.motion!.warningDuration;
      final previous = o.visualLane;
      o.motion!.step(o.motion!.moveDuration);
      const between = PlayerCollisionPose(3, 0, 1.5, .52);
      expect(
        collision.collides(o, between, between, 0, previousLane: previous),
        true,
      );
      expect(collision.collides(o, source, source, 0), false);
      expect(collision.collides(o, target, target, 0), true);
    },
  );
  test(
    'crane warning has no invisible ground collider; drop sweeps vertical bounds',
    () {
      final o = hazard(CityObstacleKind.craneDrop);
      const pose = PlayerCollisionPose(4, 0, 1.5, .52);
      expect(o.motion!.warning, true);
      expect(collision.collides(o, pose, pose, 0), false);
      o.motion!.step(o.motion!.warningDuration);
      final lift = o.lift;
      o.motion!.step(o.motion!.moveDuration);
      expect(collision.collides(o, pose, pose, 0, previousLift: lift), true);
    },
  );
  test(
    'all thirteen city silhouettes retain valid jump slide and dodge semantics',
    () {
      for (final d in modernEra.obstaclePool) {
        final o = ObstacleData.fromConfig(
          id: 1,
          lane: 1,
          distanceAhead: 0,
          type: d.behavior,
          definition: d,
        );
        const running = PlayerCollisionPose(2, 0, 1.5, .52);
        const jumping = PlayerCollisionPose(2, 1.35, 2.85, .52);
        const sliding = PlayerCollisionPose(2, 0, .6, .52);
        expect(collision.collides(o, running, running, 0), true);
        expect(
          collision.collides(o, jumping, jumping, 0),
          d.behavior != ObstacleType.jump,
        );
        expect(
          collision.collides(o, sliding, sliding, 0),
          d.behavior != ObstacleType.slide,
        );
      }
    },
  );
  test(
    'shard and future spawn reservations cover the complete moving corridor',
    () {
      const safety = CollectibleSafety(
        CollectibleConfig(),
        rules,
        MovementConfig(),
      );
      final car = hazard(CityObstacleKind.crossingCar, z: 35);
      for (final lane in [1.0, 2.0]) {
        expect(
          safety.conflicts(CollectibleRouteSegment(30, 40, lane, lane), car),
          true,
        );
      }
      expect(
        safety.conflicts(CollectibleRouteSegment(30, 40, 0, 0), car),
        false,
      );
      // Vertical clearance during the warning is not a promise that a shard is safe.
      final drop = hazard(CityObstacleKind.craneDrop, z: 35);
      expect(
        safety.conflicts(CollectibleRouteSegment(30, 40, 2, 2), drop),
        true,
      );
    },
  );
  test(
    'pause and timeline snapshots freeze and restore motion without shared mutable state',
    () {
      final s = RunnerSession(
        initialEra: EraType.modern,
        config: const RunnerConfig(initialGrace: 10000),
        portalConfig: const PortalConfig(enabled: false),
      );
      final o = hazard(CityObstacleKind.crossingCar, z: 55);
      s.timeline.add(s.timeline.pair(SpawnPlan([o], 0, 3, 1.1)));
      tick(s, .5);
      final before = s.timeline.capture(), age = o.motion!.elapsed;
      s.pause();
      tick(s, 2);
      expect(o.motion!.elapsed, age);
      s.resume();
      tick(s, .8);
      expect(o.motion!.elapsed, greaterThan(age));
      s.timeline.restore(before);
      final restored = s.timeline.allObstacles.first;
      expect(restored.motion!.elapsed, age);
      restored.motion!.step(.1);
      expect(before.groups.first.primary.first.motion!.elapsed, age);
    },
  );
  test(
    'actual Rewind restores a moving hazard and leaves banked rewards claimed',
    () {
      final s = RunnerSession(
        initialEra: EraType.modern,
        config: const RunnerConfig(initialGrace: 10000),
        portalConfig: const PortalConfig(enabled: false),
      );
      final o = hazard(
        CityObstacleKind.craneDrop,
        lane: 2,
        safeLane: 1,
        z: 100,
      );
      s.timeline.add(TimelineObstacleSet(primary: [o], alternate: [o.copy()]));
      grant(s, PowerUpType.rewind);
      tick(s, 3.2);
      final settled = o.motion!.elapsed;
      final pose = PlayerCollisionPose.fromMovement(s.movement);
      final shard = CollectibleData(
        id: 901,
        lane: 1,
        distanceAhead: 0,
        elevation: .8,
        halfExtent: .22,
        pattern: ShardPattern.line,
      );
      expect(s.collectibles.tryCollect(shard, pose, pose, 0), true);
      fatal(s);
      expect(s.state, RunState.playing);
      expect(s.rewind.revision, 1);
      expect(s.collectedShards, 1);
      final restored = s.timeline.allObstacles.where((x) => x.id == 20).first;
      expect(restored.motion!.elapsed, lessThan(settled));
      final duplicate = shard.copy()..active = true;
      expect(s.collectibles.tryCollect(duplicate, pose, pose, 0), false);
    },
  );
}
