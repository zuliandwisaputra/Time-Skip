import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_skip/config/game_balance.dart';
import 'package:time_skip/features/game/models/broken_timeline_config.dart';
import 'package:time_skip/features/game/models/collectible_data.dart';
import 'package:time_skip/features/game/models/cyber_hazard_motion.dart';
import 'package:time_skip/features/game/models/era_type.dart';
import 'package:time_skip/features/game/models/portal_config.dart';
import 'package:time_skip/features/game/models/power_up_type.dart';
import 'package:time_skip/features/game/models/runner_config.dart';
import 'package:time_skip/features/game/models/run_state.dart';
import 'package:time_skip/features/game/models/spawn_plan.dart';
import 'package:time_skip/features/game/systems/runner_session.dart';
import 'package:time_skip/features/game/time_skip_game.dart';
import 'package:time_skip/models/game_settings.dart';
import '../polish/visual_polish_test.dart' show mount, picture;
import '../game_smoke_test.dart' show advance;
import '../game/power_up_system_test.dart' show grant, tick, fatal;
import 'cyber_hazard_test.dart' show hazard;
import 'cyber_scene_test.dart' show fixture;

void main() {
  test(
    'Cyber three-lane Magnet collects deterministic rewards at 30/60/120 Hz and Rewind cannot duplicate them',
    () {
      final totals = <int>[];
      for (final fps in [30, 60, 120]) {
        final s = RunnerSession(
          initialEra: EraType.cyber,
          config: const RunnerConfig(initialGrace: 10000),
          collectibleConfig: GameBalance.collectibles,
          portalConfig: const PortalConfig(enabled: false),
        );
        grant(s, PowerUpType.magnet);
        grant(s, PowerUpType.rewind, id: 9001);
        final items = [
          for (var i = 0; i < 12; i++)
            CollectibleData(
              id: i,
              lane: i % 3,
              distanceAhead: 16 + (i ~/ 3) * 8,
              elevation: .8,
              halfExtent: .22,
              pattern: ShardPattern.threeLaneWave,
            ),
        ];
        s.collectibles.restore((
          nextId: 12,
          pattern: 3,
          count: 0,
          items: items,
          routes: [],
        ));
        tick(s, 4, fps: fps);
        expect(s.collectedShards, 12);
        fatal(s);
        expect(s.rewind.revision, 1);
        tick(s, 3, fps: fps);
        expect(s.collectedShards, 12);
        totals.add(s.collectedShards);
      }
      expect(totals, [12, 12, 12]);
    },
  );
  for (final quality in GraphicsQuality.values) {
    testWidgets(
      'Cyber $quality size changes preserve hazard clock and Run Again removes presenters',
      (tester) async {
        final g = TimeSkipGame(
          initialEra: EraType.cyber,
          settings: GameSettings(graphics: quality),
          runnerConfig: const RunnerConfig(initialGrace: 10000),
          portalConfig: const PortalConfig(enabled: false),
        );
        await mount(tester, g);
        fixture(g);
        await advance(tester, 32);
        final ids = g.session.obstacles.map((o) => o.id).toList();
        final clocks = g.session.obstacles
            .map((o) => o.cyberMotion?.elapsed)
            .toList();
        g.setPaused(true);
        for (final size in [
          const Size(320, 568),
          const Size(412, 915),
          const Size(600, 960),
        ]) {
          tester.view.physicalSize = size;
          await tester.pump();
          await tester.pump();
          expect(g.session.obstacles.map((o) => o.id).toList(), ids);
          expect(
            g.session.obstacles.map((o) => o.cyberMotion?.elapsed).toList(),
            clocks,
          );
          expect(tester.takeException(), isNull);
        }
        await picture(tester, 'phase-c-quality-${quality.name}');
        final old = g.obstacleLayer.children.toList();
        g.runAgain();
        await advance(tester, 32);
        expect(g.obstacleLayer.children, isEmpty);
        expect(old.every((c) => c.parent == null), true);
        expect(g.collectibleLayer.children, isEmpty);
        expect(g.environment.children, hasLength(3));
        expect(g.session.state, RunState.playing);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }
  testWidgets(
    'Broken Timeline renders and rewinds new Cyber hazards in every era',
    (tester) async {
      for (final era in EraType.values) {
        final g = TimeSkipGame(
          initialEra: era,
          runnerConfig: const RunnerConfig(initialGrace: 10000),
          brokenConfig: const BrokenTimelineConfig(activationDistance: 0),
          portalConfig: const PortalConfig(enabled: false),
        );
        await mount(tester, g);
        expect(g.session.broken.active, true);
        final o = hazard(
          CyberObstacleKind.sweepingLaser,
          lane: 2,
          safeLane: 1,
          z: 100,
        );
        g.session.timeline.add(
          g.session.timeline.pair(SpawnPlan([o], 1, 4, 1.2)),
        );
        grant(g.session, PowerUpType.rewind);
        await advance(tester, 3200);
        final age = o.cyberMotion!.elapsed;
        expect(
          g.obstacleLayer.children.single.data.definition!.cyberKind,
          CyberObstacleKind.sweepingLaser,
        );
        fatal(g.session);
        await advance(tester, 16);
        expect(g.session.rewind.revision, 1);
        final restored = g.session.timeline.allObstacles.firstWhere(
          (v) => v.id == o.id,
        );
        expect(restored.cyberMotion!.elapsed, lessThan(age));
        expect(g.session.broken.active, true);
        expect(g.requestTimeShift(), true);
        await advance(tester, 32);
        expect(
          g.obstacleLayer.children.map((c) => c.data).toSet(),
          g.session.obstacles.toSet(),
        );
        expect(tester.takeException(), isNull);
        if (era == EraType.cyber) await picture(tester, 'phase-c-broken');
        await tester.pumpWidget(const SizedBox.shrink());
      }
    },
  );
}
