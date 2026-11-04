import 'package:flutter_test/flutter_test.dart';
import 'package:time_skip/features/game/models/broken_timeline_config.dart';
import 'package:time_skip/features/game/models/broken_timeline_state.dart';
import 'package:time_skip/features/game/models/era_type.dart';
import 'package:time_skip/features/game/models/game_event.dart';
import 'package:time_skip/features/game/models/obstacle_type.dart';
import 'package:time_skip/features/game/models/portal_config.dart';
import 'package:time_skip/features/game/models/power_up_config.dart';
import 'package:time_skip/features/game/models/power_up_type.dart';
import 'package:time_skip/features/game/models/run_state.dart';
import 'package:time_skip/features/game/models/runner_config.dart';
import 'package:time_skip/features/game/models/timeline_state.dart';
import 'package:time_skip/features/game/systems/broken_timeline_manager.dart';
import 'package:time_skip/features/game/systems/runner_session.dart';
import 'package:time_skip/features/game/world/era/mixed_obstacle_pool.dart';
import 'power_up_system_test.dart' show tick, grant, fatal, trail;
import 'portal_system_test.dart' show earlyPortals, enter, finish;

RunnerSession brokenQuiet({
  double threshold = 0,
  PortalConfig portals = const PortalConfig(enabled: false),
}) => RunnerSession(
  config: const RunnerConfig(initialGrace: 10000),
  powerUpConfig: const PowerUpConfig(spawnChance: 0),
  portalConfig: portals,
  brokenConfig: BrokenTimelineConfig(activationDistance: threshold),
);
void main() {
  test(
    'default 5000 threshold warns 3 2 1, activates exactly once and counts only active travel',
    () {
      final b = BrokenTimelineManager(const BrokenTimelineConfig());
      b.advance(0, 4927, 24);
      expect(b.phase, BrokenPhase.normal);
      b.advance(4927, 1, 24);
      expect(b.phase, BrokenPhase.warning);
      expect(b.warningSeconds, 3);
      b.advance(4928, 24, 24);
      expect(b.warningSeconds, 2);
      b.advance(4952, 24, 24);
      expect(b.warningSeconds, 1);
      b.advance(4976, 23.99, 24);
      expect(b.active, false);
      b.advance(4999.99, .01, 24);
      expect(b.active, true);
      expect(b.distance, closeTo(0, 1e-8));
      b.advance(5000, 1000, 24);
      expect(b.distance, 1000);
      expect(b.everEntered, true);
      b.reset();
      expect(b.state, const BrokenTimelineState());
      expect(b.everEntered, false);
    },
  );
  test(
    'disabled phase and configurable bonuses do not alter base difficulty',
    () {
      final off = BrokenTimelineManager(
        const BrokenTimelineConfig(enabled: false),
      );
      off.advance(0, 10000, 24);
      expect(off.active, false);
      final b = BrokenTimelineManager(
        const BrokenTimelineConfig(
          activationDistance: 100,
          shardBonusRate: .25,
          scoreBonusPerMeter: 2.5,
        ),
      );
      b.advance(90, 15, 12);
      expect(b.distance, 5);
      b.shards = 7;
      expect(b.shardBonus, 1);
      expect(b.scoreBonus, 12);
      b.shards = 8;
      expect(b.shardBonus, 2);
    },
  );
  test(
    'mixed pool covers every era and behavior with matching colliders and safe A/B plans',
    () {
      for (final behavior in ObstacleType.values) {
        expect({
          for (var i = 0; i < 30; i++) MixedObstaclePool.pick(behavior, i).era,
        }, EraType.values.toSet());
        for (var i = 0; i < 30; i++) {
          expect(MixedObstaclePool.pick(behavior, i).behavior, behavior);
        }
      }
      final s = brokenQuiet();
      s.update(1 / 120);
      s.spawner.timeUntilSpawn = 0;
      final seen = <EraType>{};
      for (var n = 0; n < 30; n++) {
        final plan = s.spawner.update(10, s.movement, [], 1)!;
        final pair = s.timeline.pair(plan);
        expect(
          plan.minimumLeadTime,
          greaterThanOrEqualTo(plan.requiredLeadTime),
        );
        expect(pair.all.every((o) => o.lane != plan.safeLane), true);
        for (final o in pair.all) {
          seen.add(o.definition!.era);
          expect(o.type, o.definition!.behavior);
          expect(o.hitbox.width, s.config.obstacleWidth);
        }
        expect(
          pair.alternate.first.definition!.era,
          pair.primary.first.definition!.era,
        );
      }
      expect(seen, EraType.values.toSet());
    },
  );
  test(
    'phase stays active through shifts, portal changes dominant era and pause freezes all phase values',
    () {
      final s = brokenQuiet(portals: earlyPortals);
      final events = <GameEvent>[];
      s.events.listener = events.add;
      s.update(1 / 120);
      expect(s.broken.active, true);
      expect(s.requestTimeShift(), true);
      s.update(1 / 120);
      expect(s.timeline.state, TimelineState.alternate);
      expect(s.broken.shifts, 1);
      enter(s);
      finish(s);
      expect(s.era.current, EraType.modern);
      expect(s.broken.active, true);
      final frozen = (s.broken.state, s.distance, s.timeAlive, s.energy.value);
      s.pause();
      tick(s, 2);
      expect((s.broken.state, s.distance, s.timeAlive, s.energy.value), frozen);
      s.resume();
      expect(
        events.where((e) => e.type == GameEventType.brokenTimelineEntered),
        hasLength(1),
      );
      expect(s.metrics.eras, {'prehistoric', 'modern'});
      s.reset();
      expect(s.broken.state, const BrokenTimelineState());
      expect(s.metrics.shifts, 0);
      expect(s.metrics.eras, {'prehistoric'});
    },
  );
  test(
    'Magnet collects in Broken phase, Boost coexists and physical shards get one quarter bonus',
    () {
      final s = brokenQuiet();
      s.update(1 / 120);
      grant(s, PowerUpType.magnet);
      grant(s, PowerUpType.boost, id: 9001);
      trail(s);
      tick(s, 2);
      expect(s.collectedShards, greaterThan(0));
      expect(s.broken.shards, s.collectedShards);
      expect(s.broken.shardBonus, (s.collectedShards * .25).floor());
      expect(s.metrics.combo, true);
      expect(s.metrics.powers, {'magnet', 'boost'});
      expect(
        s.movement.runSpeed,
        greaterThan(s.difficulty.at(s.distance).speed),
      );
      tick(s, 5);
      fatal(s);
      expect(s.state, RunState.gameOver);
      final r = s.result!;
      expect(r.score, r.baseScore + r.shardBonus + r.brokenScoreBonus);
      expect(r.walletReward, r.collectedShards + r.brokenShardBonus);
      expect(r.brokenTimelineDistance, s.broken.distance);
      expect(r.objectiveMetrics!.score, r.score);
    },
  );
  test(
    'Rewind restores post-milestone phase, distance and dominant era without duplicating shards',
    () {
      final s = brokenQuiet();
      grant(s, PowerUpType.rewind);
      grant(s, PowerUpType.magnet, id: 9001);
      trail(s);
      tick(s, 6);
      final snapshot = s.rewind.buffer.select(
        s.timeAlive + 1 / 120,
        s.era.current,
      )!;
      final banked = s.collectedShards,
          bonus = s.broken.shardBonus,
          clean = s.metrics.cleanDistance;
      final old = s.timeline.allObstacles.toList();
      fatal(s);
      expect(s.rewind.revision, 1);
      expect(s.broken.active, true);
      expect(s.broken.distance, snapshot.broken.distance);
      expect(s.era.current, snapshot.era);
      expect(s.broken.shardBonus, bonus);
      expect(old.every((o) => !o.active), true);
      tick(s, 2);
      expect(s.collectedShards, banked);
      expect(s.metrics.cleanDistance, clean);
      expect(s.metrics.powers, contains('rewind'));
      expect(s.metrics.rewinds, 1);
      expect(s.metrics.brokenEntries, 1);
    },
  );
  test(
    'rewinding across activation threshold never unbreaks an entered phase',
    () {
      final s = brokenQuiet(threshold: 60);
      grant(s, PowerUpType.rewind);
      tick(s, 6);
      expect(s.broken.active, true);
      final snapshot = s.rewind.buffer.select(
        s.timeAlive + 1 / 120,
        s.era.current,
      )!;
      expect(snapshot.broken.phase, isNot(BrokenPhase.active));
      fatal(s);
      expect(s.distance, lessThan(60));
      expect(s.broken.active, true);
      expect(s.broken.distance, 0);
      tick(s, 1);
      expect(s.broken.distance, greaterThan(0));
      expect(s.metrics.brokenEntries, 1);
    },
  );
  test(
    'fatal collision before 2000 prevents clean-distance achievement even after Rewind',
    () {
      final s = brokenQuiet();
      grant(s, PowerUpType.rewind);
      tick(s, 5);
      final before = s.metrics.cleanDistance;
      fatal(s);
      tick(s, 120);
      expect(s.distance, greaterThan(2000));
      expect(s.metrics.cleanDistance, before);
    },
  );
}
