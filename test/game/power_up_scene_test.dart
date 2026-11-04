import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_skip/features/game/components/power_up_pickup_component.dart';
import 'package:time_skip/features/game/components/power_up_effect_component.dart';
import 'package:time_skip/features/game/components/environment/environment_component.dart';
import 'package:time_skip/features/game/models/chrono_energy_config.dart';
import 'package:time_skip/features/game/models/portal_config.dart';
import 'package:time_skip/features/game/models/power_up_config.dart';
import 'package:time_skip/features/game/models/power_up_pickup_data.dart';
import 'package:time_skip/features/game/models/power_up_type.dart';
import 'package:time_skip/features/game/models/run_state.dart';
import 'package:time_skip/features/game/models/runner_config.dart';
import 'package:time_skip/features/game/models/timeline_state.dart';
import 'package:time_skip/features/game/models/timeline_variant.dart';
import 'package:time_skip/features/game/presentation/game_screen.dart';
import 'package:time_skip/features/game/time_skip_game.dart';
import '../game_smoke_test.dart' show advance;
import 'portal_system_test.dart' show barrier;
import 'power_up_system_test.dart' show trail;

const captureKey = ValueKey('power-capture');
Future<TimeSkipGame> mountPowers(
  WidgetTester tester, {
  PortalConfig portal = const PortalConfig(enabled: false),
  PowerUpConfig powers = const PowerUpConfig(spawnChance: 0),
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  final game = TimeSkipGame(
    runnerConfig: const RunnerConfig(initialGrace: 10000),
    portalConfig: portal,
    powerUpConfig: powers,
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

void placeBadge(
  TimeSkipGame game,
  PowerUpType type, {
  double z = 20,
  int id = 8000,
}) {
  final m = game.session.powerUpPickups,
      old = game.session.powerUpPickups.capture();
  m.restore((
    random: old.random,
    nextId: id + 1,
    nextDistance: old.nextDistance,
    routes: old.routes,
    items: [
      PowerUpPickupData(
        id: id,
        lane: game.movement.targetLane,
        distanceAhead: z,
        halfExtent: .4,
        powerUp: type,
      ),
    ],
  ));
}

void hit(TimeSkipGame game) {
  final o = barrier(game.movement.targetLane, .3);
  game.session.timeline.add(
    TimelineObstacleSet(primary: [o], alternate: [o.copy()]),
  );
}

Future<void> capture(WidgetTester tester, String name) async {
  if (!const bool.fromEnvironment('CAPTURE_POWER_UP')) return;
  await tester.runAsync(() async {
    final b = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(captureKey),
    );
    final i = await b.toImage();
    final data = await i.toByteData(format: ui.ImageByteFormat.png);
    await File(
      '/tmp/time-skip-power-$name.png',
    ).writeAsBytes(data!.buffer.asUint8List());
    i.dispose();
  });
}

void main() {
  for (final type in PowerUpType.values) {
    testWidgets(
      '$type renders a distinct badge and disappears immediately after pickup',
      (tester) async {
        final game = await mountPowers(tester);
        placeBadge(game, type);
        await advance(tester, 16);
        final component = game.powerUpPickupLayer.children.single;
        expect(component.data.powerUp, type);
        expect(component.size.x, greaterThan(0));
        expect(component.isMounted, isTrue);
        await capture(tester, 'badge-${type.name}');
        component.data.distanceAhead = .3;
        await advance(tester, 16);
        expect(component.parent, isNull);
        expect(game.powerUpPickupLayer.children, isEmpty);
        final key = switch (type) {
          PowerUpType.magnet => 'magnet-timer',
          PowerUpType.boost => 'boost-timer',
          PowerUpType.rewind => 'rewind-status',
        };
        expect(find.byKey(ValueKey(key)), findsOneWidget);
        expect(game.session.state, RunState.playing);
        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets(
    'power timers, zoom and attraction freeze on background; compact HUD resizes safely',
    (tester) async {
      final game = await mountPowers(tester);
      placeBadge(game, PowerUpType.magnet, z: .3);
      await advance(tester, 16);
      placeBadge(game, PowerUpType.boost, z: .3, id: 8001);
      await advance(tester, 100);
      final shard = trail(game.session).first..distanceAhead = 9;
      await advance(tester, 32);
      expect(game.visualZoom, greaterThan(1));
      expect(game.visualZoom, lessThanOrEqualTo(1.025));
      await capture(tester, 'active');
      game.lifecycleStateChange(AppLifecycleState.inactive);
      await tester.pump();
      final frozen = (
        game.session.powerUps.state,
        game.session.distance,
        shard.distanceAhead,
        game.visualZoom,
        game.session.rewind.buffer.length,
      );
      for (final size in [
        const Size(320, 568),
        const Size(430, 932),
        const Size(768, 1024),
      ]) {
        tester.view.physicalSize = size;
        await advance(tester, 1000);
        expect((
          game.session.powerUps.state,
          game.session.distance,
          shard.distanceAhead,
          game.visualZoom,
          game.session.rewind.buffer.length,
        ), frozen);
        expect(tester.takeException(), isNull);
      }
      game.lifecycleStateChange(AppLifecycleState.resumed);
      expect(game.session.state, RunState.paused);
      await tester.tap(find.text('RESUME'));
      await advance(tester, 100);
      expect(
        game.session.powerUps.magnetRemaining,
        lessThan(frozen.$1.magnetRemaining),
      );
      expect(game.session.distance, greaterThan(frozen.$2));
    },
  );
  testWidgets(
    'Rewind restores presenters atomically without a Game Over overlay, then shows USED',
    (tester) async {
      final game = await mountPowers(tester);
      placeBadge(game, PowerUpType.rewind, z: .3);
      await advance(tester, 16);
      final items = trail(game.session);
      game.session.energyPickups.spawnForTrail(items, game.movement, [], items);
      await advance(tester, 2800);
      await tester.tap(find.byKey(const ValueKey('time-shift-button')));
      await advance(tester, 3200);
      final old = [
        ...game.obstacleLayer.children,
        ...game.collectibleLayer.children,
        ...game.energyPickupLayer.children,
      ];
      final distance = game.session.distance;
      hit(game);
      await advance(tester, 16);
      expect(game.session.rewind.revision, 1);
      expect(game.session.distance, lessThan(distance - 20));
      expect(game.session.state, RunState.playing);
      expect(find.text('RUN AGAIN'), findsNothing);
      expect(find.text('REWIND'), findsOneWidget);
      expect(game.track.timeline, game.session.timeline.state);
      expect(
        game.obstacleLayer.children.map((c) => c.data).toSet(),
        game.session.obstacles.toSet(),
      );
      expect(old.every((c) => c.parent == null), isTrue);
      expect(game.children.whereType<PowerUpEffectComponent>(), hasLength(1));
      await capture(tester, 'rewind');
      await tester.tap(find.byTooltip('Pause'));
      await tester.pump();
      final effect = game.session.rewind.effectRemaining;
      await advance(tester, 1000);
      expect(game.session.rewind.effectRemaining, effect);
      await tester.tap(find.text('RESUME'));
      await advance(tester, 1000);
      expect(find.text('REWIND USED'), findsOneWidget);
      hit(game);
      await advance(tester, 16);
      expect(game.session.state, RunState.gameOver);
      expect(find.text('RUN AGAIN'), findsOneWidget);
      await tester.tap(find.text('RUN AGAIN'));
      await advance(tester, 32);
      expect(game.session.powerUps.rewindsUsed, 0);
      expect(game.session.powerUps.rewindReady, isFalse);
      expect(game.session.rewind.buffer.length, lessThanOrEqualTo(1));
      expect(game.session.rewind.effectRemaining, 0);
      expect(game.powerUpPickupLayer.children, isEmpty);
      expect(find.byKey(const ValueKey('rewind-status')), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'portal keeps active powers on HUD and Time Shift works in new era',
    (tester) async {
      final game = await mountPowers(
        tester,
        portal: const PortalConfig(firstPortalDistance: 0),
      );
      placeBadge(game, PowerUpType.magnet, z: .3);
      await advance(tester, 16);
      placeBadge(game, PowerUpType.boost, z: .3, id: 8001);
      await advance(tester, 16);
      placeBadge(game, PowerUpType.rewind, z: .3, id: 8002);
      await advance(tester, 16);
      game.session.portals.portal!.distanceAhead = .3;
      await advance(tester, 16);
      final state = game.session.powerUps.state;
      expect(game.session.state, RunState.transitioning);
      await advance(tester, 800);
      expect(game.session.powerUps.state, state);
      expect(game.session.rewind.buffer.length, 0);
      expect(find.byKey(const ValueKey('magnet-timer')), findsOneWidget);
      expect(find.byKey(const ValueKey('boost-timer')), findsOneWidget);
      expect(find.text('REWIND READY'), findsOneWidget);
      await advance(tester, 500);
      expect(game.session.state, RunState.playing);
      await tester.tap(find.byKey(const ValueKey('time-shift-button')));
      await advance(tester, 16);
      expect(game.session.timeline.state, TimelineState.alternate);
      expect(
        game.session.powerUps.magnetActive && game.session.powerUps.boostActive,
        isTrue,
      );
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    '30 restore/restart scene cycles detach old components with bounded count',
    (tester) async {
      final game = await mountPowers(tester);
      var peak = 0;
      for (var i = 0; i < 30; i++) {
        placeBadge(game, PowerUpType.rewind, z: .3);
        // Drive simulation directly at 120 Hz; render at inspection boundaries.
        for (var step = 0; step < 480; step++) {
          game.update(1 / 120);
        }
        await tester.pump();
        final old = [
          ...game.environment.children,
          ...game.collectibleLayer.children,
          ...game.powerUpPickupLayer.children,
        ];
        hit(game);
        game.update(1 / 120);
        await tester.pump();
        expect(game.session.rewind.revision, 1);
        expect(old.every((c) => c.parent == null), isTrue);
        expect(game.children.whereType<EnvironmentComponent>(), hasLength(3));
        expect(game.children.whereType<PowerUpEffectComponent>(), hasLength(1));
        expect(game.children.whereType<PowerUpPickupComponent>(), isEmpty);
        if (game.children.length > peak) peak = game.children.length;
        expect(game.children.length, lessThanOrEqualTo(11));
        game.runAgain();
        await tester.pump();
        expect(game.session.rewind.buffer.length, 0);
        expect(game.session.powerUps.rewindsUsed, 0);
      }
      // ignore: avoid_print
      print(
        'Rewind scene: 30 restore/restart cycles, peakRootComponents=$peak',
      );
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('normal production scheduling presents a power-up on the track', (
    tester,
  ) async {
    final game = await mountPowers(
      tester,
      powers: const PowerUpConfig(
        spawnChance: 1,
        spawnSpacing: 1,
        maxSpawnSpacing: 1,
      ),
    );
    await advance(tester, 150);
    expect(game.powerUpPickupLayer.children, hasLength(1));
    final old = game.powerUpPickupLayer.children.single;
    game.goHome();
    await tester.pump();
    expect(old.parent, isNull);
    expect(game.powerUpPickupLayer.children, isEmpty);
    expect(game.session.rewind.buffer.length, 0);
    await tester.tap(find.text('RUN'));
    await advance(tester, 150);
    expect(game.powerUpPickupLayer.children, hasLength(1));
    expect(tester.takeException(), isNull);
  });
}
