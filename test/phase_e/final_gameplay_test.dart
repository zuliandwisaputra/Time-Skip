import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_skip/config/game_balance.dart';
import 'package:time_skip/features/game/challenges/challenge_config.dart';
import 'package:time_skip/features/game/challenges/challenge_pattern.dart';
import 'package:time_skip/features/game/models/era_type.dart';
import 'package:time_skip/features/game/models/portal_config.dart';
import 'package:time_skip/features/game/models/power_up_config.dart';
import 'package:time_skip/features/game/models/run_state.dart';
import 'package:time_skip/features/game/models/runner_config.dart';
import 'package:time_skip/features/game/systems/runner_session.dart';
import 'package:time_skip/features/game/time_skip_game.dart';
import 'package:time_skip/models/character_config.dart';
import 'package:time_skip/models/game_settings.dart';
import '../phase_d/reactive_driver.dart';
import '../polish/visual_polish_test.dart' show mount, picture;
import '../game_smoke_test.dart' show advance;
import 'final_ui_test.dart' show fonts;

void main() {
  for (final character in [CharacterCatalog.julian, CharacterCatalog.salsa]) {
    testWidgets(
      '${character.name} animation frames remain grounded, resize and pause safely',
      (tester) async {
        await fonts(tester);
        final game = TimeSkipGame(
          character: character,
          runnerConfig: const RunnerConfig(initialGrace: 10000),
          portalConfig: const PortalConfig(enabled: false),
        );
        await mount(tester, game);
        for (var frame = 0; frame < 8; frame++) {
          await advance(tester, 80);
          await picture(
            tester,
            'final-${character.name.toLowerCase()}-run-$frame',
          );
        }
        final ground = game.player.position.y;
        game.movement.jump();
        for (var frame = 0; frame < 5; frame++) {
          await advance(tester, 160);
          expect(game.player.position.y, lessThanOrEqualTo(ground + .001));
          await picture(
            tester,
            'final-${character.name.toLowerCase()}-jump-$frame',
          );
        }
        await advance(tester, 32);
        expect(game.player.position.y, closeTo(ground, .001));
        game.movement.slide();
        for (var frame = 0; frame < 5; frame++) {
          await advance(tester, 130);
          await picture(
            tester,
            'final-${character.name.toLowerCase()}-slide-$frame',
          );
        }
        await advance(tester, 32);
        game.movement.moveRight();
        for (var frame = 0; frame < 5; frame++) {
          await advance(tester, 40);
          await picture(
            tester,
            'final-${character.name.toLowerCase()}-lane-$frame',
          );
        }
        final position = game.player.position.clone();
        game.setPaused(true);
        await advance(tester, 500);
        expect(game.player.position, position);
        game.session.challenge.event = ChallengeEvent.constructionChaos;
        game.session.challenge.eventEnd = game.session.timeAlive + 20;
        tester.view.physicalSize = const Size(280, 568);
        game.setPaused(false);
        await advance(tester, 32);
        await picture(
          tester,
          'final-${character.name.toLowerCase()}-narrow-warning',
        );
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }
  test(
    '0.70s conservative alternative retains reachable routes at every band without changing production',
    () {
      final report = <Map<String, Object>>[];
      for (final reaction in [.55, .70]) {
        for (final seed in [17, 73, 211]) {
          for (final start in [0.0, 500.0, 1500.0, 3000.0, 5000.0]) {
            final session = RunnerSession(
              challengeConfig: ChallengeConfig(
                enabled: true,
                reactionTime: reaction,
              ),
              config: RunnerConfig(spawnSeed: seed),
              collectibleConfig: GameBalance.collectibles,
              initialEra: EraType.values[seed % 3],
              portalConfig: const PortalConfig(enabled: false),
              powerUpConfig: const PowerUpConfig(spawnChance: 0),
            );
            session.distance = start;
            final bot = ReactiveDriver(latency: .7, greedy: seed == 73);
            for (var i = 0; i < 120 * 90; i++) {
              session.energy.restore(0);
              bot.update(session);
              session.update(1 / 120);
              expect(
                session.state,
                RunState.playing,
                reason: '$reaction/$seed/$start at ${session.timeAlive}',
              );
            }
            report.add({
              'reaction': reaction,
              'seed': seed,
              'start': start,
              'rows': session.challenge.spawned,
              'shards': session.collectedShards,
              'rowGap': session.challenge.rowGap(session.movement),
            });
          }
        }
      }
      expect(GameBalance.challenges.reactionTime, .55);
      File(
        '/tmp/phase-e-reaction-audit.json',
      ).writeAsStringSync(const JsonEncoder.withIndent('  ').convert(report));
    },
  );
  testWidgets(
    'graphics quality changes presentation budgets but not live D simulation',
    (tester) async {
      final reports = <Map<String, Object>>[];
      for (final quality in GraphicsQuality.values) {
        final game = TimeSkipGame(settings: GameSettings(graphics: quality));
        await mount(tester, game);
        game.runAgain();
        final bot = ReactiveDriver(useShift: true);
        var peak = 0;
        for (var i = 0; i < 60 * 120; i++) {
          bot.update(game.session);
          game.update(1 / 60);
          if (i % 60 == 0) await tester.pump();
          if (game.children.length > peak) peak = game.children.length;
          expect(game.session.state, isNot(RunState.gameOver));
        }
        reports.add({
          'quality': quality.name,
          'distance': game.session.distance,
          'shards': game.session.collectedShards,
          'rows': game.session.challenge.spawned,
          'portals': game.session.portals.entries,
          'peakRoots': peak,
        });
        await tester.pumpWidget(const SizedBox.shrink());
      }
      for (final key in ['distance', 'shards', 'rows', 'portals']) {
        expect(reports.map((r) => r[key]).toSet(), hasLength(1), reason: key);
      }
      File(
        '/tmp/phase-e-quality-audit.json',
      ).writeAsStringSync(const JsonEncoder.withIndent('  ').convert(reports));
    },
  );
}
