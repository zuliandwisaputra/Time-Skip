import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_skip/features/game/models/broken_timeline_config.dart';
import 'package:time_skip/features/game/models/era_type.dart';
import 'package:time_skip/features/game/models/portal_config.dart';
import 'package:time_skip/features/game/models/runner_config.dart';
import 'package:time_skip/features/game/presentation/game_screen.dart';
import 'package:time_skip/features/game/time_skip_game.dart';
import 'package:time_skip/models/character_config.dart';

import '../phase_d/reactive_driver.dart';

/// Developer-only scene capture. Disabled unless run with
/// `--dart-define=CAPTURE_PREVIEW=true --dart-define=PREVIEW_DIR=<dir>`.
const _enabled = bool.fromEnvironment('CAPTURE_PREVIEW');
const _dir = String.fromEnvironment('PREVIEW_DIR', defaultValue: '/tmp');
const _only = String.fromEnvironment('PREVIEW_ONLY');

Future<void> _shot(WidgetTester tester, String name) async {
  await tester.runAsync(() async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('preview-capture')),
    );
    final image = await boundary.toImage();
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    await File('$_dir/$name.png').writeAsBytes(data!.buffer.asUint8List());
    image.dispose();
  });
}

Future<void> _frames(WidgetTester tester, int count, {int ms = 16}) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(Duration(milliseconds: ms));
  }
}

Future<void> _mount(WidgetTester tester, TimeSkipGame game) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.runAsync(() async {
    final font = File('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf');
    if (font.existsSync()) {
      await (FontLoader('PreviewFont')..addFont(
            Future.value(ByteData.sublistView(font.readAsBytesSync())),
          ))
          .load();
    }
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        textTheme: ThemeData.dark().textTheme.apply(fontFamily: 'PreviewFont'),
      ),
      home: RepaintBoundary(
        key: const ValueKey('preview-capture'),
        child: GameScreen(game: game),
      ),
    ),
  );
  await tester.pump();
  await tester.runAsync(() => game.loaded);
  await _frames(tester, 2);
}

TimeSkipGame _game(EraType era, {String character = 'kai', double grace = 1}) =>
    TimeSkipGame(
      initialEra: era,
      character: CharacterCatalog.defaults.firstWhere((c) => c.id == character),
      runnerConfig: RunnerConfig(initialGrace: grace),
      portalConfig: const PortalConfig(enabled: false),
    );

bool _wants(String name) => _only.isEmpty || _only.split(',').contains(name);

void main() {
  if (!_enabled) {
    test('scene preview capture disabled', () {});
    return;
  }
  for (final era in EraType.values) {
    if (!_wants('scene-${era.name}')) continue;
    testWidgets('scene ${era.name}', (tester) async {
      final game = _game(era);
      await _mount(tester, game);
      await _frames(tester, 60);
      await _shot(tester, 'scene-${era.name}-a');
      await _frames(tester, 150);
      await _shot(tester, 'scene-${era.name}-b');
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
  for (final era in EraType.values) {
    if (!_wants('obstacles-${era.name}')) continue;
    testWidgets('obstacles ${era.name}', (tester) async {
      final game = _game(era);
      await _mount(tester, game);
      final bot = ReactiveDriver();
      for (var i = 0; i < 10; i++) {
        for (var f = 0; f < 45; f++) {
          bot.update(game.session);
          await tester.pump(const Duration(milliseconds: 16));
        }
        await _shot(tester, 'obstacles-${era.name}-$i');
      }
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
  for (final era in EraType.values) {
    if (!_wants('video-${era.name}')) continue;
    testWidgets('video ${era.name}', (tester) async {
      final game = _game(
        era,
        character: era == EraType.modern ? 'salsa' : 'kai',
      );
      await _mount(tester, game);
      final bot = ReactiveDriver();
      const seconds = int.fromEnvironment('PREVIEW_SECONDS', defaultValue: 8);
      for (var i = 0; i < seconds * 30; i++) {
        for (var f = 0; f < 2; f++) {
          bot.update(game.session);
          await tester.pump(const Duration(microseconds: 16667));
        }
        await _shot(
          tester,
          'video-${era.name}-${i.toString().padLeft(4, '0')}',
        );
      }
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
  if (_wants('portal')) {
    testWidgets('portal transition', (tester) async {
      final game = TimeSkipGame(
        initialEra: EraType.prehistoric,
        runnerConfig: const RunnerConfig(initialGrace: 10000),
        portalConfig: const PortalConfig(
          firstPortalDistance: 0,
          minDistanceBetweenPortals: 400,
          maxDistanceBetweenPortals: 400,
        ),
      );
      await _mount(tester, game);
      for (var i = 0; i < 18; i++) {
        final portal = game.session.portals.portal;
        if (portal != null) {
          final lane = portal.lane;
          if (game.movement.targetLane < lane) game.movement.moveRight();
          if (game.movement.targetLane > lane) game.movement.moveLeft();
        }
        await _frames(tester, 12);
        await _shot(tester, 'portal-${i.toString().padLeft(2, '0')}');
      }
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
  if (_wants('broken')) {
    testWidgets('broken timeline', (tester) async {
      final game = TimeSkipGame(
        initialEra: EraType.modern,
        runnerConfig: const RunnerConfig(initialGrace: 10000),
        portalConfig: const PortalConfig(enabled: false),
        brokenConfig: const BrokenTimelineConfig(activationDistance: 0),
      );
      await _mount(tester, game);
      await _frames(tester, 90);
      await _shot(tester, 'broken');
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
  if (_wants('shift')) {
    testWidgets('time shift and boost', (tester) async {
      final game = _game(EraType.prehistoric, grace: 10000);
      await _mount(tester, game);
      await _frames(tester, 40);
      game.requestTimeShift();
      for (var i = 0; i < 4; i++) {
        await _frames(tester, 6);
        await _shot(tester, 'shift-$i');
      }
      await _frames(tester, 60);
      await _shot(tester, 'shift-alternate');
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
  if (_wants('run')) {
    testWidgets('run cycle', (tester) async {
      final game = _game(EraType.prehistoric, grace: 10000);
      await _mount(tester, game);
      await _frames(tester, 30);
      for (var i = 0; i < 12; i++) {
        await _frames(tester, 1);
        await _shot(tester, 'run-${i.toString().padLeft(2, '0')}');
      }
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
  if (_wants('jump')) {
    testWidgets('jump arc', (tester) async {
      final game = _game(EraType.prehistoric, grace: 10000);
      await _mount(tester, game);
      await _frames(tester, 30);
      game.movement.jump();
      for (var i = 0; i < 16; i++) {
        await _frames(tester, 4);
        await _shot(tester, 'jump-${i.toString().padLeft(2, '0')}');
      }
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
  if (_wants('slide')) {
    testWidgets('slide', (tester) async {
      final game = _game(EraType.modern, grace: 10000);
      await _mount(tester, game);
      await _frames(tester, 30);
      game.movement.slide();
      for (var i = 0; i < 14; i++) {
        await _frames(tester, 4);
        await _shot(tester, 'slide-${i.toString().padLeft(2, '0')}');
      }
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
  if (_wants('lane')) {
    testWidgets('lane change', (tester) async {
      final game = _game(EraType.cyber, character: 'salsa', grace: 10000);
      await _mount(tester, game);
      await _frames(tester, 30);
      game.movement.moveLeft();
      for (var i = 0; i < 10; i++) {
        await _frames(tester, 3);
        await _shot(tester, 'lane-${i.toString().padLeft(2, '0')}');
      }
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
