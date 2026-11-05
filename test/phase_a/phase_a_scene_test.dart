import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_skip/features/game/models/obstacle_data.dart';
import 'package:time_skip/features/game/models/obstacle_type.dart';
import 'package:time_skip/features/game/models/portal_config.dart';
import 'package:time_skip/features/game/models/runner_config.dart';
import 'package:time_skip/features/game/models/spawn_plan.dart';
import 'package:time_skip/features/game/models/collectible_data.dart';
import 'package:time_skip/features/game/collectibles/patterns/shard_pattern_planner.dart';
import 'package:time_skip/features/game/time_skip_game.dart';
import 'package:time_skip/features/game/world/runner_projection.dart';
import 'package:time_skip/models/character_config.dart';
import 'package:time_skip/features/characters/character_preview.dart';
import 'package:time_skip/models/player_progress.dart';
import '../polish/visual_polish_test.dart' show mount, picture;
import '../game_smoke_test.dart' show advance;
import '../app/application_flow_test.dart' show mountApp, home, back;

void main() {
  testWidgets(
    'both lead characters are selectable for free and persist without spending',
    (tester) async {
      final h = await mountApp(
        tester,
        progress: PlayerProgress(
          chronoShardWallet: 137,
          tutorialCompleted: true,
        ),
      );
      await home(tester);
      await tester.tap(find.text('CHARACTERS'));
      await tester.pumpAndSettle();
      expect(find.text('JULIAN'), findsWidgets);
      expect(find.text('SALSA'), findsWidgets);
      final select = find.byKey(const ValueKey('select-salsa'));
      await tester.ensureVisible(select);
      await tester.pumpAndSettle();
      await tester.tap(select);
      await tester.pumpAndSettle();
      expect(h.controller.progress.selectedCharacterId, 'salsa');
      expect(h.controller.progress.chronoShardWallet, 137);
      expect(find.byType(CharacterPreview), findsWidgets);
      await back(tester);
      await tester.tap(find.text('RUN'));
      await tester.pump();
      await tester.pump();
      expect(h.games.single.character.id, 'salsa');
      expect(tester.takeException(), isNull);
    },
  );

  for (final character in [CharacterCatalog.julian, CharacterCatalog.salsa]) {
    testWidgets(
      '${character.name} real assets, lane projection and slide bounds survive resize',
      (tester) async {
        final game = TimeSkipGame(
          character: character,
          runnerConfig: const RunnerConfig(initialGrace: 10000),
          portalConfig: const PortalConfig(enabled: false),
        );
        await mount(tester, game);
        final s = game.session;
        // Deterministic art review fixture, not a claim about a randomly generated run.
        final obstacles = [
          for (final type in ObstacleType.values)
            ObstacleData.fromConfig(
              id: 800 + type.index,
              lane: type.index,
              distanceAhead: 12 + type.index * 6,
              type: type,
              definition: s.era.config.obstacleFor(type, 0),
            ),
        ];
        s.timeline.add(s.timeline.pair(SpawnPlan(obstacles, 1, 10, 1)));
        final planner = ShardPatternPlanner(
          s.collectibles.config,
          s.config,
          s.collectibles.safety,
        );
        final points = planner
            .candidates(ShardPattern.threeLaneWave, 1, s.movement, 700)
            .expand((b) => b)
            .toList();
        s.collectibles.restore((
          nextId: 800,
          pattern: 3,
          count: 0,
          items: points,
          routes: [],
        ));
        await advance(tester, 32);
        expect(find.text('TIME SKIP'), findsNothing);
        final shift = tester.getSize(
          find.byKey(const ValueKey('time-shift-button')),
        );
        expect(shift.width, 72);
        expect(shift.height, 72);
        await picture(tester, 'phase-a-${character.id}');
        final before = game.player.localHitbox.height;
        for (final size in [const Size(390, 844), const Size(320, 568)]) {
          tester.view.physicalSize = size;
          await tester.pump();
          await tester.pump();
          final p = RunnerProjection(size);
          expect(
            game.player.position.x,
            closeTo(p.project(1, RunnerProjection.playerDepth).dx, .01),
          );
          expect(
            game.player.localHitbox.height,
            closeTo(
              game.movement.bodyHeight *
                  p.verticalAtDepth(RunnerProjection.playerDepth),
              .01,
            ),
          );
          for (final obstacle in game.obstacleLayer.children) {
            final depth = p.obstacleDepth(
              obstacle.data.distanceAhead,
              s.config.spawnDistance,
            );
            expect(
              obstacle.localHitbox.height,
              closeTo(
                (obstacle.data.hitbox.top - obstacle.data.hitbox.bottom) *
                    p.verticalAtDepth(depth),
                .01,
              ),
            );
            expect(
              obstacle.position.y,
              closeTo(p.project(obstacle.data.lane.toDouble(), depth).dy, .01),
            );
          }
        }
        game.movement.slide();
        await advance(tester, 32);
        expect(game.player.localHitbox.height, lessThan(before));
        await picture(tester, 'phase-a-${character.id}-slide');
        await advance(tester, 750);
        game.movement.jump();
        await advance(tester, 250);
        expect(game.movement.elevation, greaterThan(0));
        await picture(tester, 'phase-a-${character.id}-jump');
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }
}
