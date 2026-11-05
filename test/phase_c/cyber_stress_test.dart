import 'package:time_skip/features/game/models/era_type.dart';
import 'package:time_skip/features/game/models/cyber_hazard_motion.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_skip/config/game_balance.dart';
import 'package:time_skip/features/game/models/portal_config.dart';
import 'package:time_skip/features/game/models/power_up_config.dart';
import 'package:time_skip/features/game/models/runner_config.dart';
import 'package:time_skip/features/game/models/spawn_plan.dart';
import 'package:time_skip/features/game/models/run_state.dart';
import 'package:time_skip/features/game/models/collectible_data.dart';
import 'package:time_skip/features/game/systems/runner_session.dart';

void main() {
  for (final fps in [30, 60, 120]) {
    test(
      'Cyber City keeps 100 safe moving obstacle rows and bounded models at $fps FPS',
      () {
        final s = RunnerSession(
          initialEra: EraType.cyber,
          collectibleConfig: GameBalance.collectibles,
          config: const RunnerConfig(spawnSeed: 73),
          portalConfig: const PortalConfig(enabled: false),
          powerUpConfig: const PowerUpConfig(enabled: false),
        );
        SpawnPlan? seen;
        SpawnPlan? navigating;
        final queue = <SpawnPlan>[];
        var reaction = 0.0, rows = 0, peak = 0, routes = 0;
        final patterns = <ShardPattern>{};
        final shardIds = <int>{};
        final kinds = <CyberObstacleKind>{};
        final energy = <int>{};
        for (var frame = 0; frame < fps * 700 && rows < 100; frame++) {
          final plan = s.spawner.lastPlan;
          if (plan != null && !identical(plan, seen)) {
            seen = plan;
            queue.add(plan);
            rows++;
          }
          queue.removeWhere(
            (p) => p.obstacles.every((o) => o.distanceAhead < -1),
          );
          final next = queue.firstOrNull;
          if (next != null && !identical(next, navigating)) {
            navigating = next;
            reaction = s.config.reactionTime;
          }
          if (next != null) {
            reaction -= 1 / fps;
            if (reaction <= 0 && !s.movement.isChangingLane) {
              if (s.movement.targetLane < next.safeLane) s.movement.moveRight();
              if (s.movement.targetLane > next.safeLane) s.movement.moveLeft();
            }
          }
          s.energy.restore(
            0,
          ); // Prove no Shift or emergency energy is required.
          s.update(1 / fps);
          expect(
            s.state,
            RunState.playing,
            reason:
                'row $rows at ${s.distance} m, target ${s.movement.targetLane}, last safe ${seen?.safeLane}, obstacles ${s.obstacles.map((o) => "${o.id}:${o.lane}:${o.distanceAhead.toStringAsFixed(1)}").join(",")}',
          );
          final shards = s.collectibles.shards;
          kinds.addAll(
            s.timeline.allObstacles
                .map((o) => o.definition?.cyberKind)
                .whereType<CyberObstacleKind>(),
          );
          energy.addAll(s.energyPickups.pickups.map((o) => o.id));
          patterns.addAll(shards.map((v) => v.pattern));
          shardIds.addAll(shards.map((v) => v.id));
          if (shards.length > peak) peak = shards.length;
          if (s.collectibles.reservationCount > routes) {
            routes = s.collectibles.reservationCount;
          }
        }
        expect(rows, 100);
        expect(kinds, containsAll(CyberObstacleKind.values));
        expect(energy, isNotEmpty);
        expect(s.distance, greaterThan(1500));
        expect(
          peak,
          lessThanOrEqualTo(GameBalance.collectibles.maxActiveShards),
        );
        expect(routes, lessThan(200));
        expect(
          patterns,
          containsAll(
            ShardPattern.values.where((p) => p != ShardPattern.laneChange),
          ),
        );
        expect(shardIds.length, greaterThan(500));
        // Diagnostic is a deterministic simulation measure, not a device FPS benchmark.
        // ignore: avoid_print
        print(
          'Phase C $fps Hz: ${s.distance.round()} m; $rows rows; ${shardIds.length} spawned shards; peak $peak; routes $routes; patterns ${patterns.length}; city kinds ${kinds.length}; energy ${energy.length}',
        );
      },
    );
  }
}
