import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_skip/features/game/components/environment/environment_component.dart';
import 'package:time_skip/features/game/components/portal_component.dart';
import 'package:time_skip/features/game/components/era_transition_effect_component.dart';
import 'package:time_skip/features/game/input/swipe_input.dart';
import 'package:time_skip/features/game/models/chrono_energy_config.dart';
import 'package:time_skip/features/game/models/era_type.dart';
import 'package:time_skip/features/game/models/portal_config.dart';
import 'package:time_skip/features/game/models/run_state.dart';
import 'package:time_skip/features/game/models/timeline_state.dart';
import 'package:time_skip/features/game/models/timeline_variant.dart';
import 'package:time_skip/features/game/presentation/game_screen.dart';
import 'package:time_skip/features/game/time_skip_game.dart';
import '../game_smoke_test.dart' show advance;
import 'time_shift_scene_test.dart' show alignGame;
import 'portal_system_test.dart' show earlyPortals, barrier;

const captureKey = ValueKey('portal-capture');
Future<TimeSkipGame> mountPortal(
  WidgetTester tester, {
  PortalConfig config = earlyPortals,
  EraType initialEra = EraType.prehistoric,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  final game = TimeSkipGame(
    portalConfig: config,
    initialEra: initialEra,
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
  if (!const bool.fromEnvironment('CAPTURE_PORTAL')) return;
  await tester.runAsync(() async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(captureKey),
    );
    final image = await boundary.toImage();
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    await File(
      '/tmp/time-skip-portal-$name.png',
    ).writeAsBytes(data!.buffer.asUint8List());
    image.dispose();
  });
}

Future<void> enterPortal(WidgetTester tester, TimeSkipGame game) async {
  expect(game.session.portals.portal, isNotNull);
  game.session.portals.portal!.distanceAhead = 0.3;
  await advance(tester, 16);
  expect(game.session.state, RunState.transitioning);
}

void main() {
  testWidgets(
    'portal approaches, pauses and renders with responsive geometry',
    (tester) async {
      final game = await mountPortal(tester);
      final portal = game.portalLayer.component!;
      expect(portal.isMounted, isTrue);
      expect(portal.localTrigger.width, greaterThan(0));
      final width = portal.size.x;
      await advance(tester, 2400);
      expect(portal.size.x, greaterThan(width));
      await capture(tester, 'approach');
      await tester.tap(find.byTooltip('Pause'));
      await tester.pump();
      final snapshot = (
        portal.rotationPhase,
        portal.data.distanceAhead,
        game.session.portals.nextPortalDistance,
      );
      await advance(tester, 1000);
      expect((
        portal.rotationPhase,
        portal.data.distanceAhead,
        game.session.portals.nextPortalDistance,
      ), snapshot);
      tester.view.physicalSize = const Size(320, 568);
      await tester.pump();
      await tester.pump();
      expect(portal.position.x, closeTo(160, 0.01));
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('RESUME'));
      await advance(tester, 100);
      expect(portal.data.distanceAhead, lessThan(snapshot.$2));
    },
  );

  for (final era in EraType.values) {
    testWidgets(
      '$era transitions atomically, blocks input, shows title and restores Time Shift',
      (tester) async {
        final game = await mountPortal(tester, initialEra: era);
        final oldEnvironment = game.environment.children;
        final oldPortal = game.portalLayer.component!;
        game.requestTimeShift();
        await advance(tester, 16);
        expect(game.session.timeline.state, TimelineState.alternate);
        await enterPortal(tester, game);
        final frozen = (
          game.session.distance,
          game.session.score,
          game.session.energy.value,
          game.movement.targetLane,
        );
        expect(oldPortal.parent, isNull);
        expect(game.portalLayer.component, isNull);
        expect(
          tester
              .widget<FilledButton>(
                find.byKey(const ValueKey('time-shift-button')),
              )
              .onPressed,
          isNull,
        );
        game.handleSwipe(SwipeDirection.left);
        await tester.drag(find.byType(SwipeInput), const Offset(0, -100));
        expect(game.movement.targetLane, frozen.$4);
        expect(game.requestTimeShift(), isFalse);
        await advance(tester, 250);
        expect(game.session.era.current, era);
        await advance(tester, 400);
        expect(game.session.era.current, earlyPortals.nextEra(era));
        expect(game.session.timeline.state, TimelineState.primary);
        expect(
          oldEnvironment.every((c) => !c.enabled && c.parent == null),
          isTrue,
        );
        expect(
          game.environment.children.every(
            (c) => c.loadedEra == game.session.era.current,
          ),
          isTrue,
        );
        expect(game.children.whereType<EnvironmentComponent>(), hasLength(3));
        expect(
          find.byKey(const ValueKey('era-transition-title')),
          findsOneWidget,
        );
        expect(find.text(game.session.era.config.subtitle), findsOneWidget);
        expect((
          game.session.distance,
          game.session.score,
          game.session.energy.value,
          game.movement.targetLane,
        ), frozen);
        await capture(tester, 'transition-${era.name}');
        await advance(tester, 650);
        expect(game.session.state, RunState.playing);
        expect(game.session.energy.value, 75);
        await capture(tester, 'arrival-${era.name}');
        await tester.tap(find.byKey(const ValueKey('time-shift-button')));
        await advance(tester, 16);
        expect(game.session.timeline.state, TimelineState.alternate);
        expect(game.session.era.current, earlyPortals.nextEra(era));
        expect(game.session.energy.value, 50);
        await advance(tester, 1700);
        expect(
          find.byKey(const ValueKey('era-transition-title')),
          findsNothing,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'background and manual pause freeze transition across viewport changes',
    (tester) async {
      final game = await mountPortal(tester);
      await enterPortal(tester, game);
      await advance(tester, 650);
      await tester.tap(find.byTooltip('Pause'));
      await tester.pump();
      final snapshot = (
        game.session.transition.elapsed,
        game.session.distance,
        game.eraTitle.value,
        game.session.portals.nextPortalDistance,
      );
      for (final size in [
        const Size(320, 568),
        const Size(430, 932),
        const Size(768, 1024),
      ]) {
        tester.view.physicalSize = size;
        await advance(tester, 1000);
        expect(
          game.environment.children.every((c) => c.viewport == size),
          isTrue,
        );
        expect((
          game.session.transition.elapsed,
          game.session.distance,
          game.eraTitle.value,
          game.session.portals.nextPortalDistance,
        ), snapshot);
        expect(tester.takeException(), isNull);
      }
      await tester.tap(find.text('RESUME'));
      await advance(tester, 32);
      expect(game.session.state, RunState.transitioning);
      expect(game.session.transition.elapsed - snapshot.$1, lessThan(0.05));
      game.lifecycleStateChange(AppLifecycleState.inactive);
      await tester.pump();
      final elapsed = game.session.transition.elapsed;
      await advance(tester, 2000);
      game.lifecycleStateChange(AppLifecycleState.resumed);
      expect(game.session.state, RunState.paused);
      expect(game.session.transition.elapsed, elapsed);
      await tester.tap(find.text('RESUME'));
      await advance(tester, 600);
      expect(game.session.state, RunState.playing);
      expect(game.session.portals.entries, 1);
    },
  );

  testWidgets(
    'portal removes old world and pickup effects without losing rewards',
    (tester) async {
      final game = await mountPortal(
        tester,
        config: const PortalConfig(firstPortalDistance: 100),
      );
      await advance(tester, 1200);
      final shard = game.session.collectibles.shards.first;
      await alignGame(tester, game, shard.lane);
      shard.distanceAhead = 0.3;
      await advance(tester, 16);
      expect(game.session.collectedShards, 1);
      final effects = game.collectibleLayer.effects.toList();
      expect(effects, isNotEmpty);
      final oldWorld = [
        ...game.obstacleLayer.children,
        ...game.collectibleLayer.children,
        ...game.energyPickupLayer.children,
      ];
      expect(oldWorld, isNotEmpty);
      final s = game.session;
      // Force an otherwise disallowed contact to verify stale world cleanup.
      s.portals.nextPortalDistance = s.distance;
      s.portals.trySpawn(
        distance: s.distance,
        currentEra: s.era.current,
        player: s.movement,
        obstacles: [],
        collectibles: [],
        timeSinceShift: 100,
      );
      await enterPortal(tester, game);
      expect(oldWorld.every((c) => c.parent == null), isTrue);
      expect(effects.every((c) => !c.active && c.parent == null), isTrue);
      expect(game.collectibleLayer.effects, isEmpty);
      expect(game.obstacleLayer.children, isEmpty);
      expect(game.collectibleLayer.children, isEmpty);
      expect(game.energyPickupLayer.children, isEmpty);
      await advance(tester, 1300);
      expect(s.collectedShards, 1);
      expect(s.collectibles.reservationCount, 0);
      expect(s.energyPickups.reservationCount, 0);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Game Over after portal uses RUN AGAIN to restore the initial era',
    (tester) async {
      final game = await mountPortal(tester);
      await enterPortal(tester, game);
      await advance(tester, 1300);
      expect(game.session.era.current, EraType.modern);
      final s = game.session;
      // Arrange contact beyond the protected interval without waiting for a wave.
      s.distance = s.portals.safeUntilDistance + 1;
      s.timeline.add(
        TimelineObstacleSet(primary: [barrier(1, 0.3)], alternate: []),
      );
      await advance(tester, 16);
      expect(s.state, RunState.gameOver);
      expect(s.result!.distance, greaterThan(30));
      final oldEnvironment = game.environment.children;
      await tester.tap(find.text('RUN AGAIN'));
      expect(s.era.current, EraType.prehistoric);
      expect(s.distance, 0);
      expect(s.score, 0);
      expect(s.portals.nextPortalDistance, 0);
      expect(s.portals.entries, 0);
      expect(s.transition.titleOpacity, 0);
      expect(s.result, isNull);
      await advance(tester, 32);
      expect(
        oldEnvironment.every((c) => !c.enabled && c.parent == null),
        isTrue,
      );
      expect(
        game.environment.children.every(
          (c) => c.loadedEra == EraType.prehistoric,
        ),
        isTrue,
      );
      expect(find.text('RUN AGAIN'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'repeated scene transitions keep components bounded and restart restores selected era',
    (tester) async {
      final game = await mountPortal(
        tester,
        initialEra: EraType.modern,
        config: const PortalConfig(
          firstPortalDistance: 0,
          minDistanceBetweenPortals: 1,
          maxDistanceBetweenPortals: 1,
          safetyDistanceAfterPortal: 0,
          transitionDuration: 0.12,
        ),
      );
      var peak = 0;
      for (var i = 0; i < 30; i++) {
        await advance(tester, 120);
        final old = game.environment.children;
        final portal = game.portalLayer.component!;
        await enterPortal(tester, game);
        await advance(tester, 144);
        expect(game.session.state, RunState.playing);
        expect(old.every((c) => !c.enabled && c.parent == null), isTrue);
        expect(portal.parent, isNull);
        expect(game.children.whereType<EnvironmentComponent>(), hasLength(3));
        expect(
          game.children.whereType<PortalComponent>().length,
          lessThanOrEqualTo(1),
        );
        expect(
          game.children.whereType<EraTransitionEffectComponent>(),
          hasLength(1),
        );
        if (game.children.length > peak) peak = game.children.length;
        expect(game.children.length, lessThanOrEqualTo(12));
      }
      expect(game.session.portals.entries, 30);
      await advance(tester, 120);
      await enterPortal(tester, game);
      await advance(tester, 80);
      expect(game.session.era.current, EraType.cyber);
      game.setPaused(true);
      game.runAgain();
      expect(game.session.era.current, EraType.modern);
      expect(game.session.distance, 0);
      expect(game.session.portals.entries, 0);
      expect(game.session.portals.nextPortalDistance, 0);
      expect(game.session.transition.active, isFalse);
      expect(game.session.energy.value, 100);
      expect(game.session.timeline.state, TimelineState.primary);
      await advance(tester, 32);
      expect(
        game.environment.children.every((c) => c.loadedEra == EraType.modern),
        isTrue,
      );
      expect(tester.takeException(), isNull);
      // ignore: avoid_print
      print('Portal scene: 30 transitions, peak $peak root components');
    },
  );
}
