import 'package:flutter_test/flutter_test.dart';
import 'package:time_skip/models/character_config.dart';
import 'package:time_skip/models/player_progress.dart';
import 'package:time_skip/features/objectives/objective_state.dart';
import 'package:time_skip/features/game/rendering/track_surface_renderer.dart';
import 'package:time_skip/features/game/models/collectible_config.dart';
import 'package:time_skip/features/game/models/collectible_data.dart';
import 'package:time_skip/features/game/models/movement_config.dart';
import 'package:time_skip/features/game/models/runner_config.dart';
import 'package:time_skip/features/game/models/obstacle_data.dart';
import 'package:time_skip/features/game/models/obstacle_type.dart';
import 'package:time_skip/features/game/models/spawn_plan.dart';
import 'package:time_skip/features/game/systems/collectible_manager.dart';
import 'package:time_skip/features/game/systems/collectible_safety.dart';
import 'package:time_skip/features/game/systems/runner_movement.dart';
import 'package:time_skip/features/game/systems/collision_manager.dart';
import 'package:time_skip/features/game/systems/reward_ledger.dart';
import 'package:time_skip/features/game/collectibles/patterns/shard_pattern_planner.dart';

const config = CollectibleConfig(richPatterns: true);
const runner = RunnerConfig();
const movement = MovementConfig();
const plan = SpawnPlan([], 1, 10, 1);
ShardPatternPlanner planner() => const ShardPatternPlanner(
  config,
  runner,
  CollectibleSafety(config, runner, movement),
);
void main() {
  test(
    'ground texture follows world travel and stays continuous at the phase wrap',
    () {
      // One fixed texel moves from 20 m to 19 m ahead after one metre of travel.
      final a = TrackSurfaceRenderer.surfaceV(20, 2, 1254);
      final b = TrackSurfaceRenderer.surfaceV(19, 3, 1254);
      expect(b, a);
      // Resetting the bounded phase must change UV only by one repeated tile.
      final before = TrackSurfaceRenderer.surfaceV(16, 6, 1254);
      final after = TrackSurfaceRenderer.surfaceV(16, 0, 1254);
      expect(before - after, closeTo(1254, .00001));
    },
  );
  test(
    'legacy selections, wallet, stats and objectives survive additive free character normalization',
    () {
      for (final id in ['kai', 'nova', 'zero', 'rex', 'astra']) {
        final old = PlayerProgress(
          chronoShardWallet: 8132,
          bestScore: 25000,
          selectedCharacterId: id,
          unlockedCharacterIds: {'kai', id},
          totalRuns: 12,
          objectives: ObjectiveState.fromJson({
            ...ObjectiveState().toJson(),
            'achievements': {
              'firstSkip': {'value': 1.0, 'claimed': true},
              'runner': {'value': 420.0, 'claimed': false},
            },
            'eras': ['prehistoric', 'modern'],
          }),
        );
        final data = old.toJson()..['unlockedCharacterIds'] = ['kai', id];
        final restored = PlayerProgress.fromJson(data);
        expect(restored.selectedCharacterId, id);
        expect(restored.chronoShardWallet, 8132);
        expect(restored.bestScore, 25000);
        expect(restored.totalRuns, 12);
        expect(
          restored.unlockedCharacterIds,
          containsAll({'kai', 'salsa', id}),
        );
        expect(restored.objectives.toJson(), old.objectives.toJson());
        expect(
          PlayerProgress.fromJson(restored.toJson()).toJson(),
          restored.toJson(),
        );
      }
      expect(CharacterCatalog.kai.name, 'JULIAN');
      expect(CharacterCatalog.salsa.unlockCost, 0);
      expect(PlayerProgress().unlockedCharacterIds, {'kai', 'salsa'});
    },
  );
  test(
    'seven named patterns are deterministic, branched and have validated safe exits',
    () {
      final p = planner(), player = RunnerMovement(movement);
      expect(ShardPatternPlanner.sequence.length, 7);
      for (final kind in ShardPatternPlanner.sequence) {
        final branches = p.candidates(kind, 1, player, 40);
        for (final b in branches) {
          expect(p.validate(b, player, []), isNotNull, reason: kind.name);
          expect(b.map((s) => s.id).toSet(), hasLength(b.length));
        }
        if (kind == ShardPattern.threeLaneWave) {
          expect(branches.map((b) => b.first.lane).toSet(), {0, 1, 2});
        }
        if (kind == ShardPattern.doubleLane) expect(branches, hasLength(2));
        if (kind == ShardPattern.line) {
          expect(branches.single.length, inInclusiveRange(5, 8));
        }
      }
    },
  );
  test(
    'a blocked branch is rejected while an independent safe reward branch survives',
    () {
      final p = planner(), player = RunnerMovement(movement);
      final obstacle = ObstacleData.fromConfig(
        id: 1,
        lane: 1,
        distanceAhead: 36,
        type: ObstacleType.lane,
      );
      final branches = p.candidates(ShardPattern.threeLaneWave, 1, player, 0);
      expect(p.validate(branches[1], player, [obstacle]), isNull);
      expect(p.validate(branches[0], player, [obstacle]), isNotNull);
      expect(p.validate(branches[2], player, [obstacle]), isNotNull);
    },
  );
  test(
    'jump arc fits the actual jump at 12/24/42 speed without infinite jump',
    () {
      for (final speed in [12.0, 24.0, 42.0]) {
        final player = RunnerMovement(movement)..runSpeed = speed;
        final manager = CollectibleManager(config, runner, movement);
        final arc = planner()
            .candidates(ShardPattern.jumpArc, 1, player, 0)
            .single;
        expect(planner().validate(arc, player, []), isNotNull);
        expect(
          arc.any((s) => s.elevation > movement.standingHeight + s.halfExtent),
          true,
        );
        player.jump();
        for (var i = 0; i < arc.length; i++) {
          player.update(movement.jumpDuration / 7);
          final shard = arc[i]..distanceAhead = 0;
          final pose = PlayerCollisionPose.fromMovement(player);
          expect(
            manager.tryCollect(shard, pose, pose, 0),
            true,
            reason: 'speed $speed point $i',
          );
        }
      }
    },
  );
  test(
    'branch IDs and live models stay bounded; rewind cannot reclaim a banked shard',
    () {
      final m = CollectibleManager(config, runner, movement)
        ..ledger = RewardLedger();
      final player = RunnerMovement(movement);
      m.spawnForPlan(plan, player, []);
      final snapshot = m.capture();
      final first = m.shards.first;
      player.moveLeft();
      // First production straight branch is in the center.
      player.reset();
      first.distanceAhead = 0;
      final pose = PlayerCollisionPose.fromMovement(player);
      expect(m.tryCollect(first, pose, pose, 0), true);
      final banked = first.id;
      m.restore(snapshot);
      expect(m.shards.any((s) => s.id == banked), false);
      for (var i = 0; i < 100; i++) {
        m.spawnForPlan(plan, player, []);
      }
      expect(m.shards.length, lessThanOrEqualTo(config.maxActiveShards));
      expect(m.shards.map((s) => s.id).toSet().length, m.shards.length);
      expect(m.collectedCount, 1);
    },
  );
  test(
    'Magnet collects all optional branches exactly once at 30/60/120 FPS',
    () {
      final results = <int>[];
      for (final fps in [30, 60, 120]) {
        final m = CollectibleManager(config, runner, movement)
          ..ledger = RewardLedger();
        final player = RunnerMovement(movement);
        // Cycle to the three-lane wave with no active obstacles or prior shards.
        m.spawnForPlan(plan, player, []);
        m.clearWorld();
        m.spawnForPlan(plan, player, []);
        m.clearWorld();
        final spawned = m.spawnForPlan(plan, player, []);
        expect(spawned.map((s) => s.lane).toSet(), {0, 1, 2});
        final pose = PlayerCollisionPose.fromMovement(player);
        for (var i = 0; i < fps * 6; i++) {
          m.advance(
            12 / fps,
            pose,
            pose,
            magnetRadius: 12,
            pullSpeed: 28,
            dt: 1 / fps,
          );
        }
        results.add(m.collectedCount);
        expect(m.collectedCount, spawned.length);
        final count = m.collectedCount;
        m.advance(100, pose, pose, magnetRadius: 12, pullSpeed: 28, dt: 1);
        expect(m.collectedCount, count);
      }
      expect(results.toSet(), hasLength(1));
    },
  );
}
