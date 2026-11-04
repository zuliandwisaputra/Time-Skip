import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_skip/features/game/components/chrono_energy_pickup_component.dart';
import 'package:time_skip/features/game/components/obstacle_component.dart';
import 'package:time_skip/features/game/input/swipe_input.dart';
import 'package:time_skip/features/game/models/chrono_energy_config.dart';
import 'package:time_skip/features/game/models/run_state.dart';
import 'package:time_skip/features/game/models/timeline_state.dart';
import 'package:time_skip/features/game/presentation/game_screen.dart';
import 'package:time_skip/features/game/time_skip_game.dart';

import '../game_smoke_test.dart' show advance;

const captureKey = ValueKey('shift-capture');
final shiftButton = find.byKey(const ValueKey('time-shift-button'));

Future<TimeSkipGame> mountChrono(
  WidgetTester tester, {
  ChronoEnergyConfig energy = const ChronoEnergyConfig(pickupSpawnChance: 1),
  Size viewport = const Size(390, 844),
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = viewport;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  final game = TimeSkipGame(energyConfig: energy);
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

Future<void> alignGame(WidgetTester tester, TimeSkipGame game, int lane) async {
  while (game.movement.targetLane < lane) {
    game.handleSwipe(SwipeDirection.right);
  }
  while (game.movement.targetLane > lane) {
    game.handleSwipe(SwipeDirection.left);
  }
  await advance(tester, 240);
}

Future<void> capture(WidgetTester tester, String name) async {
  if (!const bool.fromEnvironment('CAPTURE_SHIFT')) return;
  await tester.runAsync(() async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(captureKey),
    );
    final image = await boundary.toImage();
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    await File(
      '/tmp/time-skip-shift-$name.png',
    ).writeAsBytes(data!.buffer.asUint8List());
    image.dispose();
  });
}

String textAt(WidgetTester tester, String key) =>
    tester.widget<Text>(find.byKey(ValueKey(key))).data!;

void main() {
  testWidgets('HUD exposes energy and a bottom-right READY tap button', (
    tester,
  ) async {
    final game = await mountChrono(tester);
    expect(textAt(tester, 'hud-energy'), '100');
    expect(textAt(tester, 'hud-timeline'), 'TIMELINE A');
    expect(textAt(tester, 'time-shift-status'), 'READY');
    final rect = tester.getRect(shiftButton);
    expect(rect.right, closeTo(374, 0.1));
    expect(rect.bottom, closeTo(824, 0.1));
    expect(rect.height, greaterThanOrEqualTo(48));
    expect(tester.widget<FilledButton>(shiftButton).onPressed, isNotNull);
    final lane = game.movement.lanePosition;
    await tester.tap(shiftButton);
    expect(game.session.energy.value, 100);
    await advance(tester, 16);
    expect(textAt(tester, 'hud-energy'), '75');
    expect(textAt(tester, 'hud-timeline'), 'TIMELINE B');
    expect(game.movement.lanePosition, lane);
    expect(textAt(tester, 'time-shift-status'), 'COOLDOWN');
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'visible obstacle set matches colliders on the frame of a shift',
    (tester) async {
      final game = await mountChrono(tester);
      await advance(tester, 1500);
      final old = game.obstacleLayer.children.toList();
      final originalLanes = old.map((c) => c.data.lane).toSet();
      final shards = game.session.collectibles.shards;
      final orbs = game.session.energyPickups.pickups;
      await capture(tester, 'a');
      await tester.tap(shiftButton);
      await advance(tester, 16);
      final displayed = game.obstacleLayer.children.map((c) => c.data).toSet();
      expect(displayed, game.session.obstacles.toSet());
      expect(displayed.map((o) => o.lane).toSet(), isNot(originalLanes));
      expect(old.every((c) => !c.presented && c.parent == null), isTrue);
      expect(game.track.timeline, TimelineState.alternate);
      expect(game.session.timeShift.effectStrength, greaterThan(0));
      expect(game.session.collectibles.shards, shards);
      expect(game.session.energyPickups.pickups, orbs);
      await capture(tester, 'flash');
      await advance(tester, 320);
      expect(game.session.timeShift.effectStrength, 0);
      await capture(tester, 'b');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'cooldown rejects taps and background freezes the flash and timers',
    (tester) async {
      final game = await mountChrono(tester);
      await tester.tap(shiftButton);
      await advance(tester, 32);
      await tester.tap(shiftButton);
      expect(game.session.timeShift.activationCount, 1);
      expect(game.session.energy.value, 75);
      game.lifecycleStateChange(AppLifecycleState.inactive);
      await tester.pump();
      final snapshot = game.chronoHud.value;
      final effect = game.session.timeShift.effectRemaining;
      expect(game.requestTimeShift(), isFalse);
      await advance(tester, 1600);
      expect(game.chronoHud.value, snapshot);
      expect(game.session.timeShift.effectRemaining, effect);
      game.lifecycleStateChange(AppLifecycleState.resumed);
      expect(game.session.state, RunState.paused);
      await tester.tap(find.text('RESUME'));
      await advance(tester, 1600);
      expect(textAt(tester, 'time-shift-status'), 'READY');
      expect(game.session.energy.value, 75);
      await tester.tap(shiftButton);
      await advance(tester, 16);
      expect(game.session.energy.value, 50);
      expect(game.session.timeline.state, TimelineState.primary);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'amber orb restores energy and disappears without rewarding shards',
    (tester) async {
      final game = await mountChrono(tester);
      await advance(tester, 1200);
      expect(game.energyPickupLayer.children, hasLength(1));
      final orb = game.energyPickupLayer.children.single;
      expect(orb.size.x, greaterThan(0));
      await tester.tap(shiftButton);
      await advance(tester, 16);
      await alignGame(tester, game, orb.data.lane);
      orb.data.distanceAhead = 0.3;
      await advance(tester, 16);
      expect(game.session.energy.value, 95);
      expect(textAt(tester, 'hud-energy'), '95');
      expect(textAt(tester, 'hud-shards'), '0');
      expect(game.session.collectedShards, 0);
      expect(orb.data.active, isFalse);
      expect(orb.data.collected, isTrue);
      expect(game.energyPickupLayer.children, isEmpty);
      expect(orb.parent, isNull);
      await advance(tester, 1400);
      await tester.tap(shiftButton);
      await advance(tester, 16);
      expect(game.session.energy.value, 70);
      expect(game.session.energyPickups.pickups.contains(orb.data), isFalse);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'NOT ENOUGH ENERGY disables taps and becomes ready after restore',
    (tester) async {
      final game = await mountChrono(
        tester,
        energy: const ChronoEnergyConfig(initial: 20),
      );
      expect(textAt(tester, 'time-shift-status'), 'NOT ENOUGH ENERGY');
      expect(tester.widget<FilledButton>(shiftButton).onPressed, isNull);
      await tester.tap(shiftButton);
      await advance(tester, 16);
      expect(game.session.energy.value, 20);
      expect(game.session.timeShift.activationCount, 0);
      final lane = game.movement.targetLane;
      final pointer = await tester.startGesture(tester.getCenter(shiftButton));
      await pointer.moveBy(const Offset(-90, 0));
      await pointer.up();
      expect(
        game.movement.targetLane,
        lane,
      ); // Button surface cannot swipe the world.
      game.session.energy.restorePickup();
      game.update(0);
      await tester.pump();
      expect(textAt(tester, 'hud-energy'), '40');
      expect(textAt(tester, 'time-shift-status'), 'READY');
      await tester.tap(shiftButton);
      await advance(tester, 16);
      expect(game.session.energy.value, 15);
      await advance(tester, 1600);
      expect(textAt(tester, 'time-shift-status'), 'NOT ENOUGH ENERGY');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'repeated Game Over and Run Again reset variants, orbs, cooldown and tint',
    (tester) async {
      final game = await mountChrono(tester);
      for (var run = 0; run < 3; run++) {
        await advance(tester, 1200);
        await tester.tap(shiftButton);
        await advance(tester, 16);
        final oldOrbs = game.energyPickupLayer.children.toList();
        final oldObstacles = game.obstacleLayer.children.toList();
        final allVariants = game.session.timeline.allObstacles;
        final hazard = game.session.obstacles.first;
        await alignGame(tester, game, hazard.lane);
        hazard.distanceAhead = 0.3;
        await advance(tester, 16);
        expect(game.session.state, RunState.gameOver);
        expect(game.requestTimeShift(), isFalse);
        await tester.tap(find.text('RUN AGAIN'));
        await tester.pump();
        expect(game.session.energy.value, 100);
        expect(game.session.timeline.state, TimelineState.primary);
        expect(game.track.timeline, TimelineState.primary);
        expect(game.session.timeShift.cooldownRemaining, 0);
        expect(game.session.timeShift.effectRemaining, 0);
        expect(game.session.timeline.groups, isEmpty);
        expect(game.session.energyPickups.pickups, isEmpty);
        expect(game.energyPickupLayer.children, isEmpty);
        expect(game.children.whereType<ChronoEnergyPickupComponent>(), isEmpty);
        expect(game.children.whereType<ObstacleComponent>(), isEmpty);
        expect(
          oldOrbs.every((c) => c.parent == null && !c.data.active),
          isTrue,
        );
        expect(oldObstacles.every((c) => c.parent == null), isTrue);
        expect(allVariants.every((o) => !o.active), isTrue);
        expect(textAt(tester, 'time-shift-status'), 'READY');
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'Home clears pending shift and active effect; RUN starts timeline A',
    (tester) async {
      final game = await mountChrono(tester);
      game.requestTimeShift();
      await advance(tester, 16);
      expect(game.session.timeShift.effectRemaining, greaterThan(0));
      game.goHome();
      await tester.pump();
      expect(game.session.state, RunState.menu);
      expect(game.session.timeShift.effectRemaining, 0);
      expect(game.session.timeShift.pending, isFalse);
      expect(game.session.energy.value, 100);
      expect(game.requestTimeShift(), isFalse);
      await tester.tap(find.text('RUN'));
      await advance(tester, 16);
      expect(game.session.timeline.state, TimelineState.primary);
      expect(textAt(tester, 'hud-energy'), '100');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'small portrait resize keeps energy HUD, button and world state consistent',
    (tester) async {
      final game = await mountChrono(tester);
      await advance(tester, 1200);
      await tester.tap(shiftButton);
      await advance(tester, 16);
      game.setPaused(true);
      await tester.pump();
      final orb = game.energyPickupLayer.children.single;
      final width = orb.size.x;
      final distance = orb.data.distanceAhead;
      final snapshot = game.chronoHud.value;
      tester.view.physicalSize = const Size(320, 568);
      await tester.pump();
      await tester.pump();
      expect(orb.size.x, lessThan(width));
      expect(orb.data.distanceAhead, distance);
      expect(game.chronoHud.value, snapshot);
      expect(tester.getRect(shiftButton).right, lessThanOrEqualTo(320));
      expect(tester.getRect(shiftButton).bottom, lessThanOrEqualTo(568));
      await tester.tap(find.text('RESUME'));
      await advance(tester, 1600);
      await tester.tap(shiftButton);
      await advance(tester, 16);
      expect(game.session.timeline.state, TimelineState.primary);
      expect(textAt(tester, 'hud-energy'), '50');
      expect(tester.takeException(), isNull);
    },
  );
}
