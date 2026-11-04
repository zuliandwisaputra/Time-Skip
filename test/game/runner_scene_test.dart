import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_skip/features/game/components/obstacle_component.dart';
import 'package:time_skip/features/game/input/swipe_input.dart';
import 'package:time_skip/features/game/models/run_state.dart';
import 'package:time_skip/features/game/presentation/runner_hud.dart';
import 'package:time_skip/features/game/time_skip_game.dart';

import '../game_smoke_test.dart' show mount, advance, swipe, captureKey;

Future<void> collideWithFirst(WidgetTester tester, TimeSkipGame game) async {
  await advance(tester, 1200);
  final obstacle = game.session.obstacles.first;
  while (game.movement.targetLane < obstacle.lane) {
    game.handleSwipe(SwipeDirection.right);
  }
  while (game.movement.targetLane > obstacle.lane) {
    game.handleSwipe(SwipeDirection.left);
  }
  await advance(tester, 240);
  obstacle.distanceAhead = 0.7;
  await advance(tester, 64);
  await tester.pump();
  expect(game.runState.value, RunState.gameOver);
}

Future<void> capture(WidgetTester tester, String name) async {
  if (!const bool.fromEnvironment('CAPTURE_RUNNER')) return;
  await tester.runAsync(() async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(captureKey),
    );
    final image = await boundary.toImage();
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    await File(
      '/tmp/time-skip-$name.png',
    ).writeAsBytes(data!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  testWidgets(
    'obstacle presenter spawns, moves toward player and scales with perspective',
    (tester) async {
      final game = await mount(tester);
      await advance(tester, 1200);
      final component = game.obstacleLayer.children
          .whereType<ObstacleComponent>()
          .first;
      final beforeY = component.position.y;
      final beforeWidth = component.size.x;
      final beforeZ = component.data.distanceAhead;
      await advance(tester, 1500);
      expect(component.data.active, isTrue);
      expect(component.data.distanceAhead, lessThan(beforeZ));
      expect(component.position.y, greaterThan(beforeY));
      expect(component.size.x, greaterThan(beforeWidth));
      expect(component.localHitbox.width, greaterThan(0));
      expect(game.session.distance, greaterThan(20));
      expect(game.session.score, greaterThan(200));
      final hudDistance = tester.widget<Text>(
        find.byKey(const ValueKey('hud-distance')),
      );
      expect(
        hudDistance.data,
        '${formatRunNumber(game.session.distance.floor())} m',
      );
      final hudScore = tester.widget<Text>(
        find.byKey(const ValueKey('hud-score')),
      );
      expect(hudScore.data, formatRunNumber(game.session.score));
      await capture(tester, 'runner');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'fatal collision shows final results and blocks movement and resume',
    (tester) async {
      final game = await mount(tester);
      await collideWithFirst(tester, game);
      final result = game.session.result!;
      final lane = game.movement.targetLane;
      expect(find.text("TIME'S UP"), findsOneWidget);
      expect(find.text('RUN AGAIN'), findsOneWidget);
      expect(find.text('HOME'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('result-distance'))).data,
        '${formatRunNumber(result.distance.floor())} m',
      );
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('result-score'))).data,
        formatRunNumber(result.score),
      );
      await swipe(tester, const Offset(100, 0));
      game.handleSwipe(SwipeDirection.up);
      game.setPaused(false);
      await advance(tester, 500);
      expect(game.runState.value, RunState.gameOver);
      expect(game.session.distance, result.distance);
      expect(game.movement.targetLane, lane);
      expect(game.movement.state, MovementState.running);
      await capture(tester, 'game-over');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Run Again works repeatedly in the same game and removes old components',
    (tester) async {
      final game = await mount(tester);
      for (var run = 0; run < 3; run++) {
        await collideWithFirst(tester, game);
        final oldComponents = game.obstacleLayer.children
            .whereType<ObstacleComponent>()
            .toList();
        expect(oldComponents, isNotEmpty);
        await tester.tap(find.text('RUN AGAIN'));
        // Callback resets immediately before the next simulation frame.
        expect(game.session.distance, 0);
        expect(game.session.score, 0);
        expect(game.movement.lanePosition, 1);
        expect(game.movement.state, MovementState.running);
        expect(game.movement.runSpeed, game.movement.config.runSpeed);
        expect(game.session.result, isNull);
        expect(game.session.obstacles, isEmpty);
        await tester.pump();
        expect(game.runState.value, RunState.playing);
        expect(
          game.obstacleLayer.children.whereType<ObstacleComponent>(),
          isEmpty,
        );
        expect(oldComponents.every((c) => !c.data.active), isTrue);
        expect(oldComponents.every((c) => c.parent == null), isTrue);
        expect(find.text("TIME'S UP"), findsNothing);
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets('Home is a stopped menu and RUN starts a clean new session', (
    tester,
  ) async {
    final game = await mount(tester);
    await collideWithFirst(tester, game);
    await tester.tap(find.text('HOME'));
    await tester.pump();
    expect(game.runState.value, RunState.menu);
    expect(find.text('RUN'), findsOneWidget);
    await advance(tester, 1000);
    expect(game.session.distance, 0);
    expect(game.session.obstacles, isEmpty);
    await tester.tap(find.text('RUN'));
    await tester.pump();
    await advance(tester, 200);
    expect(game.runState.value, RunState.playing);
    expect(game.session.distance, greaterThan(0));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Pause freezes visible hazards, HUD and spawner without a resume jump',
    (tester) async {
      final game = await mount(tester);
      await advance(tester, 1200);
      await tester.tap(find.byTooltip('Pause'));
      await tester.pump();
      final component = game.obstacleLayer.children
          .whereType<ObstacleComponent>()
          .first;
      final position = component.position.clone();
      final distance = game.session.distance;
      final score = game.session.score;
      final timer = game.session.spawner.timeUntilSpawn;
      await tester.pump(const Duration(seconds: 30));
      expect(component.position, position);
      expect(game.session.distance, distance);
      expect(game.session.score, score);
      expect(game.session.spawner.timeUntilSpawn, timer);
      await tester.tap(find.text('RESUME'));
      await tester.pump();
      await advance(tester, 32);
      expect(component.position.y, greaterThan(position.y));
      expect(game.session.distance - distance, lessThan(1));
    },
  );

  testWidgets(
    'small phone layout and resizing preserve logical hazard geometry',
    (tester) async {
      final game = await mount(tester, viewport: const Size(320, 568));
      await advance(tester, 1200);
      final component = game.obstacleLayer.children
          .whereType<ObstacleComponent>()
          .first;
      final hitbox = component.data.hitbox;
      final width = component.size.x;
      tester.view.physicalSize = const Size(800, 1280);
      await tester.pump();
      expect(component.size.x, greaterThan(width));
      expect(component.data.hitbox, same(hitbox));
      expect(tester.takeException(), isNull);
      tester.view.physicalSize = const Size(320, 568);
      await tester.pump();
      await collideWithFirst(tester, game);
      expect(find.text('RUN AGAIN'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
