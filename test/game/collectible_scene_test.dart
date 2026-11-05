import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_skip/features/game/components/chrono_shard_component.dart';
import 'package:time_skip/features/game/input/swipe_input.dart';
import 'package:time_skip/features/game/models/run_state.dart';
import 'package:time_skip/features/game/presentation/format_run_number.dart';
import 'package:time_skip/features/game/time_skip_game.dart';

import '../game_smoke_test.dart' show mount, advance, captureKey;
import 'runner_scene_test.dart' show collideWithFirst;

Future<ChronoShardComponent> collectOne(
  WidgetTester tester,
  TimeSkipGame game,
) async {
  final component = game.collectibleLayer.children.first;
  while (game.movement.targetLane < component.data.lane) {
    game.handleSwipe(SwipeDirection.right);
  }
  while (game.movement.targetLane > component.data.lane) {
    game.handleSwipe(SwipeDirection.left);
  }
  await advance(tester, 240);
  component.data.distanceAhead = 0.4;
  await advance(tester, 16);
  return component;
}

Future<void> captureShards(WidgetTester tester, String name) async {
  if (!const bool.fromEnvironment('CAPTURE_SHARDS')) return;
  await tester.runAsync(() async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(captureKey),
    );
    final image = await boundary.toImage();
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    await File(
      '/tmp/time-skip-shards-$name.png',
    ).writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  testWidgets('shards render in perspective and HUD shows a run-only counter', (
    tester,
  ) async {
    final game = await mount(tester);
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('hud-shards'))).data,
      '0',
    );
    await advance(tester, 1200);
    expect(game.collectibleLayer.children.length, greaterThanOrEqualTo(6));
    expect(
      game.collectibleLayer.children,
      hasLength(game.session.collectibles.shards.length),
    );
    final component = game.collectibleLayer.children.first;
    final startPosition = component.position.clone();
    final startSize = component.size.x;
    await advance(tester, 1500);
    expect(component.position.y, greaterThan(startPosition.y));
    expect(component.size.x, greaterThan(startSize));
    expect(component.localHitbox.width, greaterThan(0));
    expect(component.parent, same(game));
    expect(game.session.collectedShards, 0);
    await captureShards(tester, 'runner');
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'pickup removes crystal, updates HUD once, and expires lightweight effect',
    (tester) async {
      final game = await mount(tester);
      await advance(tester, 1200);
      final beforeCount = game.collectibleLayer.children.length;
      final collected = await collectOne(tester, game);
      expect(game.session.state, RunState.playing);
      expect(game.session.collectedShards, 1);
      expect(collected.data.active, isFalse);
      expect(game.collectibleLayer.children, hasLength(beforeCount - 1));
      expect(game.collectibleLayer.effects, hasLength(1));
      final effect = game.collectibleLayer.effects.single;
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('hud-shards'))).data,
        '1',
      );
      game.update(0);
      game.update(0);
      expect(game.collectibleLayer.effects, hasLength(1));
      await advance(tester, 320);
      expect(game.session.collectedShards, 1);
      expect(collected.parent, isNull);
      expect(game.collectibleLayer.effects, isEmpty);
      expect(effect.parent, isNull);
      expect(game.children.whereType<ShardPickupEffect>(), isEmpty);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'pause freezes shard positions and pickup effect until explicit resume',
    (tester) async {
      final game = await mount(tester);
      await advance(tester, 1200);
      await collectOne(tester, game);
      game.lifecycleStateChange(AppLifecycleState.inactive);
      await tester.pump();
      final component = game.collectibleLayer.children.first;
      final position = component.position.clone();
      final distance = component.data.distanceAhead;
      final effect = game.collectibleLayer.effects.single;
      final age = effect.age;
      await advance(tester, 1000);
      expect(game.runState.value, RunState.paused);
      expect(component.position, position);
      expect(component.data.distanceAhead, distance);
      expect(effect.age, age);
      expect(game.session.collectedShards, 1);
      game.lifecycleStateChange(AppLifecycleState.resumed);
      expect(game.runState.value, RunState.paused);
      game.setPaused(false);
      await advance(tester, 64);
      expect(component.data.distanceAhead, lessThan(distance));
      expect(effect.age, greaterThan(age));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'results include shard bonus and repeated Run Again clears every old shard',
    (tester) async {
      final game = await mount(tester);
      for (var run = 0; run < 3; run++) {
        await advance(tester, 1200);
        await collectOne(tester, game);
        await collideWithFirst(tester, game);
        final oldComponents = game.collectibleLayer.children.toList();
        expect(oldComponents, isNotEmpty);
        final result = game.session.result!;
        expect(result.collectedShards, 1);
        expect(result.score, result.baseScore + 50);
        expect(
          tester.widget<Text>(find.byKey(const ValueKey('result-shards'))).data,
          '+1',
        );
        expect(
          tester.widget<Text>(find.byKey(const ValueKey('result-score'))).data,
          formatRunNumber(result.score),
        );
        expect(
          tester
              .widget<Text>(find.byKey(const ValueKey('result-shard-bonus')))
              .data,
          '+50 SHARD BONUS',
        );
        await captureShards(tester, 'result');
        await tester.tap(find.text('RUN AGAIN'));
        expect(game.session.collectedShards, 0);
        expect(game.session.collectibles.shards, isEmpty);
        expect(game.session.collectibles.reservationCount, 0);
        expect(game.collectibleLayer.effects, isEmpty);
        await tester.pump();
        expect(game.collectibleLayer.children, isEmpty);
        expect(game.children.whereType<ChronoShardComponent>(), isEmpty);
        expect(game.children.whereType<ShardPickupEffect>(), isEmpty);
        expect(
          oldComponents.every((c) => c.parent == null && !c.data.active),
          isTrue,
        );
        expect(
          tester.widget<Text>(find.byKey(const ValueKey('hud-shards'))).data,
          '0',
        );
        expect(game.runState.value, RunState.playing);
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'Home clears pending feedback and rewards without keeping a wallet',
    (tester) async {
      final game = await mount(tester);
      await advance(tester, 1200);
      await collectOne(tester, game);
      final oldEffect = game.collectibleLayer.effects.single;
      final oldShards = game.collectibleLayer.children.toList();
      game.goHome();
      await tester.pump();
      expect(game.runState.value, RunState.menu);
      expect(game.session.collectedShards, 0);
      expect(game.session.collectibles.shards, isEmpty);
      expect(game.collectibleLayer.effects, isEmpty);
      expect(oldEffect.active, isFalse);
      expect(oldEffect.parent, isNull);
      expect(oldShards.every((s) => s.parent == null), isTrue);
      await tester.tap(find.text('RUN'));
      await advance(tester, 200);
      expect(game.session.collectedShards, 0);
      expect(game.collectibleLayer.children, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('missed shards detach from Flame after passing the player', (
    tester,
  ) async {
    final game = await mount(tester);
    await advance(tester, 1200);
    final old = game.collectibleLayer.children.toList();
    for (final shard in old) {
      shard.data.distanceAhead = -game.session.config.despawnDistance - 1;
    }
    await advance(tester, 32);
    expect(game.session.collectedShards, 0);
    expect(game.session.collectibles.shards, isEmpty);
    expect(game.collectibleLayer.children, isEmpty);
    expect(old.every((s) => !s.data.active && s.parent == null), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'resize preserves world hitboxes and reprojects shards on a small phone',
    (tester) async {
      final game = await mount(tester);
      await advance(tester, 1200);
      game.setPaused(true);
      await tester.pump();
      final shard = game.collectibleLayer.children.first;
      final distance = shard.data.distanceAhead;
      final extent = shard.data.halfExtent;
      final lane = shard.data.lane;
      final width = shard.size.x;
      tester.view.physicalSize = const Size(320, 568);
      await tester.pump();
      await tester.pump();
      expect(shard.data.distanceAhead, distance);
      expect(shard.data.halfExtent, extent);
      expect(shard.data.lane, lane);
      expect(shard.size.x, lessThan(width));
      expect(shard.position.x, inInclusiveRange(0, 320));
      game.setPaused(false);
      await advance(tester, 32);
      await collectOne(tester, game);
      expect(game.session.collectedShards, 1);
      await collideWithFirst(tester, game);
      expect(find.byKey(const ValueKey('result-shards')), findsOneWidget);
      await tester.ensureVisible(find.text('RUN AGAIN'));
      await tester.tap(find.text('RUN AGAIN'));
      await tester.pump();
      expect(game.runState.value, RunState.playing);
      expect(game.session.collectedShards, 0);
      expect(tester.takeException(), isNull);
    },
  );
}
