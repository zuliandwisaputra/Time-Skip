import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_skip/features/game/models/cyber_hazard_motion.dart';
import 'package:time_skip/features/game/models/era_type.dart';
import 'package:time_skip/features/game/models/portal_config.dart';
import 'package:time_skip/features/game/models/runner_config.dart';
import 'package:time_skip/features/game/models/spawn_plan.dart';
import 'package:time_skip/features/game/models/obstacle_data.dart';
import 'package:time_skip/features/game/models/collectible_data.dart';
import 'package:time_skip/features/game/models/timeline_state.dart';
import 'package:time_skip/features/game/models/run_state.dart';
import 'package:time_skip/features/game/models/power_up_type.dart';
import 'package:time_skip/features/game/rendering/cyber_city_art.dart';
import 'package:time_skip/features/game/world/runner_projection.dart';
import 'package:time_skip/features/game/components/environment/environment_component.dart';
import 'package:time_skip/features/game/collectibles/patterns/shard_pattern_planner.dart';
import 'package:time_skip/features/game/systems/collision_manager.dart';
import 'package:time_skip/features/game/time_skip_game.dart';
import 'package:time_skip/models/character_config.dart';
import '../polish/visual_polish_test.dart' show mount, picture;
import '../game_smoke_test.dart' show advance;
import '../game/power_up_system_test.dart' show grant;

void fixture(TimeSkipGame game) {
  final s = game.session;
  var id = 100;
  // Staged visual review fixture; production spawn safety is tested separately.
  for (final entry in [
    (CyberObstacleKind.securityDrone, 0, 20.0),
    (CyberObstacleKind.cargoContainer, 1, 26.0),
    (CyberObstacleKind.laserGate, 2, 32.0),
  ]) {
    final def = s.era.config.obstaclePool.singleWhere(
      (d) => d.cyberKind == entry.$1,
    );
    final o = ObstacleData.fromConfig(
      id: id++,
      lane: entry.$2,
      distanceAhead: entry.$3,
      type: def.behavior,
      definition: def,
      cyberMotion: (CyberHazardMotion.forSpawn(
        def.cyberKind,
        entry.$2,
        (entry.$2 + 1) % 3,
      )?..elapsed = 2),
    );
    s.timeline.add(s.timeline.pair(SpawnPlan([o], (entry.$2 + 1) % 3, 3, 1)));
  }
  final planner = ShardPatternPlanner(
    s.collectibles.config,
    s.config,
    s.collectibles.safety,
  );
  final shards = planner
      .candidates(ShardPattern.threeLaneWave, 1, s.movement, 900)
      .expand((b) => b)
      .toList();
  for (final shard in shards) {
    shard.distanceAhead += 10;
  }
  s.collectibles.restore((
    nextId: 1000,
    pattern: 3,
    count: 0,
    items: shards,
    routes: [],
  ));
}

void main() {
  testWidgets(
    'close laser/drone review uses actual depth, shard atlas and collision dimensions',
    (tester) async {
      final g = TimeSkipGame(
        initialEra: EraType.cyber,
        runnerConfig: const RunnerConfig(initialGrace: 10000),
        portalConfig: const PortalConfig(enabled: false),
      );
      await mount(tester, g);
      fixture(g);
      for (final o in g.session.timeline.allObstacles) {
        o.distanceAhead -= 12;
      }
      await advance(tester, 32);
      await picture(tester, 'phase-c-laser-drone-close');
      expect(g.session.state, RunState.playing);
      expect(g.obstacleLayer.children.length, 3);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  for (final character in [CharacterCatalog.julian, CharacterCatalog.salsa]) {
    testWidgets(
      'Cyber City ${character.name} timeline A/B and three lane rewards render',
      (tester) async {
        final g = TimeSkipGame(
          character: character,
          initialEra: EraType.cyber,
          runnerConfig: const RunnerConfig(initialGrace: 10000),
          portalConfig: const PortalConfig(enabled: false),
        );
        await mount(tester, g);
        fixture(g);
        await advance(tester, 32);
        expect(g.collectibleLayer.children.map((c) => c.data.lane).toSet(), {
          0,
          1,
          2,
        });
        expect(g.environment.children, hasLength(3));
        final primary = g.obstacleLayer.children.map((c) => c.data.id).toSet();
        await picture(tester, 'phase-c-${character.id}-a');
        if (character.id == 'kai') {
          await picture(tester, 'phase-c-laser-drone-shards');
        }
        expect(g.requestTimeShift(), true);
        await advance(tester, 350);
        expect(g.session.timeline.state, TimelineState.alternate);
        expect(
          g.obstacleLayer.children.map((c) => c.data.id).toSet(),
          isNot(primary),
        );
        expect(
          g.obstacleLayer.children.map((c) => c.data).toSet(),
          g.session.obstacles.toSet(),
        );
        await picture(tester, 'phase-c-${character.id}-b');
        tester.view.physicalSize = const Size(320, 568);
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pump();
        await tester.pump();
        await picture(tester, 'phase-c-${character.id}-compact');
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }
  testWidgets(
    'warning and moving presenter follow the actual collider through pause and resize',
    (tester) async {
      final g = TimeSkipGame(
        initialEra: EraType.cyber,
        runnerConfig: const RunnerConfig(initialGrace: 10000),
        portalConfig: const PortalConfig(enabled: false),
      );
      await mount(tester, g);
      final def = g.session.era.config.obstaclePool.singleWhere(
        (d) => d.cyberKind == CyberObstacleKind.hoverTraffic,
      );
      final motion = CyberHazardMotion.forSpawn(def.cyberKind, 2, 0)!;
      final o = ObstacleData.fromConfig(
        id: 91,
        lane: 2,
        distanceAhead: 40,
        type: def.behavior,
        definition: def,
        cyberMotion: motion,
      );
      g.session.timeline.add(g.session.timeline.pair(SpawnPlan([o], 0, 3, 1)));
      await advance(tester, 32);
      final component = g.obstacleLayer.children.single;
      expect(motion.warning, true);
      await picture(tester, 'phase-c-warning');
      g.setPaused(true);
      final frozen = motion.elapsed;
      await advance(tester, 500);
      expect(motion.elapsed, frozen);
      g.setPaused(false);
      await advance(tester, 1400);
      expect(motion.warning, false);
      expect(motion.progress, lessThan(1));
      for (final size in [const Size(390, 844), const Size(320, 568)]) {
        tester.view.physicalSize = size;
        await tester.pump();
        await tester.pump();
        final p = RunnerProjection(size),
            depth = p.obstacleDepth(
              o.distanceAhead,
              g.session.config.spawnDistance,
            );
        expect(
          component.position.x,
          closeTo(p.project(o.visualLane, depth).dx, .001),
        );
        expect(
          component.position.y,
          closeTo(
            p.project(o.visualLane, depth).dy -
                o.lift * p.verticalAtDepth(depth),
            .001,
          ),
        );
        expect(
          component.localHitbox.height,
          closeTo(
            (o.hitbox.top - o.hitbox.bottom) * p.verticalAtDepth(depth),
            .001,
          ),
        );
      }
      await picture(tester, 'phase-c-moving-car');
      await advance(tester, 500);
      expect(motion.progress, 1);
      grant(g.session, PowerUpType.boost);
      grant(g.session, PowerUpType.magnet, id: 9001);
      g.movement.jump();
      await advance(tester, 160);
      expect(g.movement.elevation, greaterThan(0));
      expect(g.session.powerUps.boostActive, true);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  testWidgets(
    'eight portals retain rewards and difficulty, clean old city layers and reuse decoded atlases',
    (tester) async {
      final g = TimeSkipGame(
        initialEra: EraType.modern,
        runnerConfig: const RunnerConfig(initialGrace: 10000),
        portalConfig: const PortalConfig(
          firstPortalDistance: 0,
          minDistanceBetweenPortals: 100,
          maxDistanceBetweenPortals: 100,
          eraSequence: [EraType.modern, EraType.cyber, EraType.prehistoric],
        ),
      );
      await mount(tester, g);
      final props = CyberCityArt.props, skyline = CyberCityArt.skyline;
      expect(skyline!.width, 1024);
      expect(CyberCityArt.surface!.width, 768);
      g.session.distance = 2000;
      final pose = PlayerCollisionPose.fromMovement(g.movement);
      g.session.collectibles.tryCollect(
        CollectibleData(
          id: 900,
          lane: 1,
          distanceAhead: 0,
          elevation: .8,
          halfExtent: .22,
          pattern: ShardPattern.line,
        ),
        pose,
        pose,
        0,
      );
      for (var i = 0; i < 8; i++) {
        if (i > 0) {
          g.session.distance += 150;
          await advance(tester, 32);
        }
        final old = g.environment.children.toList();
        expect(g.session.portals.portal, isNotNull);
        if (i == 0) {
          g.session.portals.portal!.distanceAhead = 18;
          await advance(tester, 32);
          await picture(tester, 'phase-c-portal-approach');
        }
        g.session.portals.portal!.distanceAhead = .3;
        await advance(tester, 16);
        expect(g.session.state, RunState.transitioning);
        final distance = g.session.distance, score = g.session.score;
        for (
          var frame = 0;
          frame < 100 && g.session.state == RunState.transitioning;
          frame++
        ) {
          await advance(tester, 16);
        }
        expect(g.session.state, RunState.playing);
        expect(
          g.session.era.current,
          [EraType.cyber, EraType.prehistoric, EraType.modern][i % 3],
        );
        expect(g.session.distance, closeTo(distance, 1));
        expect(g.movement.runSpeed, g.session.config.maxSpeed);
        expect(g.session.score, greaterThanOrEqualTo(score));
        expect(g.session.collectedShards, 1);
        expect(g.session.portals.protects(g.session.distance), true);
        expect(g.session.spawner.era, same(g.session.era));
        expect(old.every((c) => !c.enabled && c.parent == null), true);
        expect(g.environment.children, hasLength(3));
        expect(g.children.whereType<EnvironmentComponent>(), hasLength(3));
        expect(CyberCityArt.props, same(props));
        expect(CyberCityArt.skyline, same(skyline));
        if (i == 0) await picture(tester, 'phase-c-portal-arrival');
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
