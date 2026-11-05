import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_skip/features/game/components/environment/environment_component.dart';
import 'package:time_skip/features/game/components/obstacle_component.dart';
import 'package:time_skip/features/game/components/chrono_energy_pickup_component.dart';
import 'package:time_skip/features/game/components/chrono_shard_component.dart';
import 'package:time_skip/features/game/models/chrono_energy_config.dart';
import 'package:time_skip/features/game/models/era_type.dart';
import 'package:time_skip/features/game/models/run_state.dart';
import 'package:time_skip/features/game/models/timeline_state.dart';
import 'package:time_skip/features/game/presentation/game_screen.dart';
import 'package:time_skip/features/game/time_skip_game.dart';
import '../game_smoke_test.dart' show advance;
import 'time_shift_scene_test.dart' show alignGame;

const captureKey = ValueKey('era-capture');
Future<TimeSkipGame> mountEra(WidgetTester tester, EraType era) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  final game = TimeSkipGame(
    initialEra: era,
    energyConfig: const ChronoEnergyConfig(pickupSpawnChance: 1),
  );
  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: RepaintBoundary(
        key: captureKey,
        child: GameScreen(game: game),
      ),
    ),
  );
  await tester.pump();
  await tester.runAsync(() => game.loaded);
  await advance(tester, 32);
  return game;
}

Future<void> capture(WidgetTester tester, String name) async {
  if (!const bool.fromEnvironment('CAPTURE_ERA')) return;
  await tester.runAsync(() async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(captureKey),
    );
    final image = await boundary.toImage();
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    await File(
      '/tmp/time-skip-era-$name.png',
    ).writeAsBytes(data!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  for (final era in EraType.values) {
    testWidgets(
      '$era renders its environment, obstacles and both timeline visuals',
      (tester) async {
        final game = await mountEra(tester, era);
        expect(game.session.era.current, era);
        expect(find.text(game.session.era.config.displayName), findsOneWidget);
        expect(game.environment.children, hasLength(3));
        expect(
          game.environment.children.every(
            (c) => c.loadedEra == era && c.isMounted,
          ),
          isTrue,
        );
        final palette = game.environment.children.first.palette;
        await advance(tester, 2000);
        final old = game.obstacleLayer.children.toList();
        expect(old, isNotEmpty);
        expect(old.every((c) => c.data.definition?.era == era), isTrue);
        expect(
          game.collectibleLayer.children.first.era,
          same(game.session.era),
        );
        expect(
          game.energyPickupLayer.children.single.era,
          same(game.session.era),
        );
        await capture(tester, '${era.name}-a');
        await tester.tap(find.byKey(const ValueKey('time-shift-button')));
        await advance(tester, 16);
        expect(game.session.era.current, era);
        expect(game.track.timeline, TimelineState.alternate);
        expect(game.environment.children.first.palette, isNot(palette));
        expect(game.environment.children.first.palette.alternateDecor, isTrue);
        expect(
          game.obstacleLayer.children.map((c) => c.data).toSet(),
          game.session.obstacles.toSet(),
        );
        expect(old.every((c) => !c.presented && c.parent == null), isTrue);
        expect(game.session.timeShift.effectStrength, greaterThan(0));
        await advance(tester, 320);
        await capture(tester, '${era.name}-b');
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '$era pause freezes parallax, and resize preserves world state',
      (tester) async {
        final game = await mountEra(tester, era);
        await advance(tester, 1200);
        game.requestTimeShift();
        await advance(tester, 16);
        game.lifecycleStateChange(AppLifecycleState.inactive);
        await tester.pump();
        final layers = game.environment.children;
        final phases = layers.map((c) => c.phase).toList();
        final cycles = layers.map((c) => c.cycle).toList();
        final z = game.session.obstacles.map((o) => o.distanceAhead).toList();
        final hud = game.chronoHud.value;
        await advance(tester, 1000);
        expect(layers.map((c) => c.phase), phases);
        expect(layers.map((c) => c.cycle), cycles);
        expect(game.session.obstacles.map((o) => o.distanceAhead), z);
        expect(game.chronoHud.value, hud);
        for (final viewport in [
          const Size(320, 568),
          const Size(430, 932),
          const Size(768, 1024),
        ]) {
          tester.view.physicalSize = viewport;
          await tester.pump();
          await tester.pump();
          expect(layers.every((c) => c.viewport == viewport), isTrue);
          expect(layers.map((c) => c.phase), phases);
          expect(game.session.obstacles.map((o) => o.distanceAhead), z);
          expect(game.session.era.current, era);
          expect(tester.takeException(), isNull);
        }
        game.lifecycleStateChange(AppLifecycleState.resumed);
        expect(game.session.state, RunState.paused);
        await tester.tap(find.text('RESUME'));
        await advance(tester, 100);
        expect(layers.first.phase, greaterThan(phases.first));
        expect(
          game.chronoHud.value.cooldownRemaining,
          lessThan(hud.cooldownRemaining),
        );
        expect(game.environment.children, layers);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '$era pickup and Game Over restart remove all previous components',
      (tester) async {
        final game = await mountEra(tester, era);
        await advance(tester, 1200);
        game.requestTimeShift();
        await advance(tester, 16);
        final shard = game.session.collectibles.shards.first;
        final orb = game.session.energyPickups.pickups.single;
        await alignGame(tester, game, shard.lane);
        shard.distanceAhead = 0.3;
        orb.distanceAhead = 0.3;
        await advance(tester, 16);
        expect(game.session.collectedShards, 1);
        expect(game.session.energy.value, 95);
        expect(game.energyPickupLayer.children, isEmpty);
        final oldEnvironment = game.environment.children;
        final oldObstacles = game.obstacleLayer.children.toList();
        final oldShards = game.collectibleLayer.children.toList();
        final hazard = game.session.obstacles.first;
        await alignGame(tester, game, hazard.lane);
        hazard.distanceAhead = 0.3;
        // This fixture forces a fatal contact, so an on/off Cyber platform must
        // be in its active phase. Inactive timing is tested separately in C.
        if (hazard.cyberMotion case final motion?) {
          motion.elapsed = motion.warningDuration + .1;
        }
        await advance(tester, 16);
        expect(game.session.state, RunState.gameOver);
        await tester.tap(find.text('RUN AGAIN'));
        await advance(tester, 32);
        expect(game.session.era.current, era);
        expect(game.session.timeline.state, TimelineState.primary);
        expect(game.session.energy.value, 100);
        expect(game.session.collectedShards, 0);
        expect(game.session.timeShift.cooldownRemaining, 0);
        expect(game.session.timeShift.effectRemaining, 0);
        expect(
          oldEnvironment.every((c) => !c.enabled && c.parent == null),
          isTrue,
        );
        expect(
          [...oldObstacles, ...oldShards].every((c) => c.parent == null),
          isTrue,
        );
        expect(game.children.whereType<EnvironmentComponent>(), hasLength(3));
        expect(game.children.whereType<ObstacleComponent>(), isEmpty);
        expect(game.children.whereType<ChronoShardComponent>(), isEmpty);
        expect(game.children.whereType<ChronoEnergyPickupComponent>(), isEmpty);
        expect(
          game.environment.children.every((c) => c.loadedEra == era),
          isTrue,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'repeated debug map selection cleans the old era with bounded component count',
    (tester) async {
      final game = await mountEra(tester, EraType.prehistoric);
      var peak = 0;
      for (var i = 0; i < 12; i++) {
        await advance(tester, 1200);
        final oldLayers = game.environment.children;
        final oldObstacles = game.obstacleLayer.children.toList();
        final oldOrbs = game.energyPickupLayer.children.toList();
        final oldShards = game.collectibleLayer.children.toList();
        if (game.children.length > peak) peak = game.children.length;
        if (i.isEven) game.setPaused(true);
        final selected = EraType.values[i % 3];
        game.selectEra(selected);
        await advance(tester, 32);
        expect(game.session.era.current, selected);
        expect(game.session.distance, lessThan(1));
        expect(game.session.timeline.state, TimelineState.primary);
        expect(game.session.energy.value, 100);
        expect(game.session.timeShift.pending, isFalse);
        expect(game.session.obstacles, isEmpty);
        expect(game.session.collectibles.shards, isEmpty);
        expect(game.session.energyPickups.pickups, isEmpty);
        expect(oldLayers.every((c) => !c.enabled && c.parent == null), isTrue);
        expect(
          [
            ...oldObstacles,
            ...oldOrbs,
            ...oldShards,
          ].every((c) => c.parent == null),
          isTrue,
        );
        expect(game.children.whereType<EnvironmentComponent>(), hasLength(3));
        expect(
          game.environment.children.every((c) => c.loadedEra == selected),
          isTrue,
        );
        expect(find.text(game.session.era.config.displayName), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
      // Phase D has a bounded 18-shard burst instead of six; allow the
      // additional live presenters while still detecting cleanup accumulation.
      expect(peak, lessThanOrEqualTo(32));
      game.goHome();
      await tester.pump();
      expect(game.session.era.current, EraType.cyber);
      expect(game.environment.children.every((c) => c.phase == 0), isTrue);
      await advance(tester, 1000);
      expect(game.environment.children.every((c) => c.phase == 0), isTrue);
      expect(tester.takeException(), isNull);
    },
  );
}
