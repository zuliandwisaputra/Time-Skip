import 'dart:io';
import 'dart:ui' as ui;

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_skip/features/game/presentation/game_screen.dart';
import 'package:time_skip/features/game/components/player_component.dart';
import 'package:time_skip/features/game/components/track_component.dart';
import 'package:time_skip/features/game/input/swipe_input.dart';
import 'package:time_skip/features/game/models/run_state.dart';
import 'package:time_skip/features/game/time_skip_game.dart';

const captureKey = ValueKey('prototype-capture');

Future<void> advance(WidgetTester tester, int milliseconds) async {
  for (var elapsed = 0; elapsed < milliseconds; elapsed += 16) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

Future<TimeSkipGame> mount(
  WidgetTester tester, {
  Size viewport = const Size(390, 844),
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = viewport;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    const RepaintBoundary(
      key: captureKey,
      child: MaterialApp(home: GameScreen()),
    ),
  );
  await tester.pump();
  final state = tester.state<GameWidgetState<TimeSkipGame>>(
    find.byType(GameWidget<TimeSkipGame>),
  );
  await tester.runAsync(() => state.currentGame.loaded);
  await advance(tester, 32);
  return state.currentGame;
}

Future<void> swipe(WidgetTester tester, Offset delta) async {
  final gesture = await tester.startGesture(const Offset(180, 400));
  await gesture.moveBy(delta);
  await gesture.up();
}

void main() {
  testWidgets('scene renders a runner, perspective track, and controls', (
    tester,
  ) async {
    final game = await mount(tester);
    expect(game.children.whereType<PlayerComponent>(), hasLength(1));
    expect(game.children.whereType<TrackComponent>(), hasLength(1));
    expect(game.movement.targetLane, 1);
    expect(game.player.position.x, closeTo(game.size.x / 2, 0.01));
    expect(game.player.size.x, greaterThan(0));
    expect(find.text('TIME SKIP'), findsOneWidget);
    expect(find.byTooltip('Pause'), findsOneWidget);
    final phase = game.track.scrollPhase;
    await advance(tester, 96);
    expect(game.track.scrollPhase, greaterThan(phase));
    expect(tester.takeException(), isNull);

    if (const bool.fromEnvironment('CAPTURE_PROTOTYPE')) {
      await tester.runAsync(() async {
        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(captureKey),
        );
        final image = await boundary.toImage();
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        await File(
          '/tmp/time-skip-stage1.png',
        ).writeAsBytes(data!.buffer.asUint8List());
        image.dispose();
      });
    }
  });

  testWidgets(
    'real swipes animate one lane at a time and respect outer bounds',
    (tester) async {
      final game = await mount(tester);
      final center = game.player.position.x;
      await swipe(tester, const Offset(-90, 0));
      expect(game.movement.targetLane, 0);
      expect(game.player.position.x, center);
      await advance(tester, 80);
      expect(game.player.position.x, lessThan(center));
      expect(game.movement.lanePosition, greaterThan(0));
      await advance(tester, 160);
      final left = game.player.position.x;
      expect(game.movement.lanePosition, 0);
      await swipe(tester, const Offset(-90, 0));
      await advance(tester, 240);
      expect(game.player.position.x, left);
      for (var i = 0; i < 3; i++) {
        await swipe(tester, const Offset(90, 0));
        await advance(tester, 240);
      }
      expect(game.movement.lanePosition, 2);
      expect(game.player.position.x, lessThan(game.size.x));
    },
  );

  testWidgets('up swipe jumps, repeated up cannot double jump, down slides', (
    tester,
  ) async {
    final game = await mount(tester);
    final ground = game.player.position.y;
    final standingBounds = game.player.localHitbox;
    await swipe(tester, const Offset(0, -100));
    await advance(tester, 320);
    expect(game.movement.state, MovementState.jumping);
    expect(game.player.position.y, lessThan(ground));
    await swipe(tester, const Offset(0, -100));
    await advance(tester, 512);
    expect(game.movement.state, MovementState.running);
    expect(game.player.position.y, closeTo(ground, 0.01));
    await swipe(tester, const Offset(0, 100));
    await advance(tester, 32);
    expect(game.movement.state, MovementState.sliding);
    expect(game.player.localHitbox.height, lessThan(standingBounds.height));
    expect(game.player.position.y, closeTo(ground, 0.01));
    await advance(tester, 672);
    expect(game.movement.state, MovementState.running);
    expect(game.player.localHitbox, standingBounds);
  });

  testWidgets(
    'pause freezes world and airborne action; resume continues them',
    (tester) async {
      final game = await mount(tester);
      await swipe(tester, const Offset(0, -100));
      await advance(tester, 160);
      await tester.tap(find.byTooltip('Pause'));
      await tester.pump();
      expect(game.runState.value, RunState.paused);
      final height = game.movement.elevation;
      final phase = game.track.scrollPhase;
      game.handleSwipe(SwipeDirection.left);
      game.update(2);
      await advance(tester, 200);
      expect(game.movement.elevation, height);
      expect(game.track.scrollPhase, phase);
      expect(game.movement.targetLane, 1);
      expect(find.text('PAUSED'), findsOneWidget);
      await tester.tap(find.text('RESUME'));
      await tester.pump();
      await advance(tester, 96);
      expect(game.runState.value, RunState.playing);
      expect(game.movement.elevation, isNot(height));
      expect(game.track.scrollPhase, isNot(phase));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('background pauses and foreground requires explicit resume', (
    tester,
  ) async {
    final game = await mount(tester);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(game.runState.value, RunState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(game.runState.value, RunState.paused);
    await tester.tap(find.text('RESUME'));
    await tester.pump();
    expect(game.runState.value, RunState.playing);
  });

  testWidgets(
    'resize preserves lane and action while recomputing player geometry',
    (tester) async {
      final game = await mount(tester, viewport: const Size(320, 568));
      game.handleSwipe(SwipeDirection.right);
      await advance(tester, 240);
      game.handleSwipe(SwipeDirection.down);
      await advance(tester, 32);
      final oldX = game.player.position.x;
      tester.view.physicalSize = const Size(800, 1280);
      await tester.pump();
      expect(game.movement.targetLane, 2);
      expect(game.movement.state, MovementState.sliding);
      expect(game.player.position.x, greaterThan(oldX));
      expect(game.player.position.x, lessThan(game.size.x));
      expect(tester.takeException(), isNull);
    },
  );
}
