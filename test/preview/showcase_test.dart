import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_skip/features/game/models/era_type.dart';
import 'package:time_skip/features/game/models/obstacle_type.dart';
import 'package:time_skip/features/game/models/portal_config.dart';
import 'package:time_skip/features/game/models/run_state.dart';
import 'package:time_skip/features/game/models/runner_config.dart';
import 'package:time_skip/features/game/presentation/game_screen.dart';
import 'package:time_skip/features/game/time_skip_game.dart';
import 'package:time_skip/features/characters/character_preview.dart';
import 'package:time_skip/features/game/rendering/character_art.dart';
import 'package:time_skip/models/character_config.dart';

/// Developer-only, phone-resolution portfolio captures. Disabled unless run with
/// `--dart-define=CAPTURE_SHOWCASE=true --dart-define=SHOWCASE_DIR=<dir>`.
const _enabled = bool.fromEnvironment('CAPTURE_SHOWCASE');
const _dir = String.fromEnvironment('SHOWCASE_DIR', defaultValue: '/tmp');
const _ratio = 3.0;

Future<void> _shot(WidgetTester tester, String name) async {
  await tester.runAsync(() async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('showcase')),
    );
    final image = await boundary.toImage(pixelRatio: _ratio);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    await File('$_dir/$name.png').writeAsBytes(data!.buffer.asUint8List());
    image.dispose();
  });
}

Future<void> _mount(WidgetTester tester, TimeSkipGame game) async {
  tester.view.devicePixelRatio = _ratio;
  tester.view.physicalSize = const Size(390 * _ratio, 844 * _ratio);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.runAsync(() async {
    final loader = FontLoader('ShowcaseFont');
    for (final weight in ['Regular', 'SemiBold', 'Bold']) {
      final file = File('/usr/share/fonts/opentype/inter/Inter-$weight.otf');
      if (file.existsSync()) {
        loader.addFont(
          Future.value(ByteData.sublistView(file.readAsBytesSync())),
        );
      }
    }
    await loader.load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        textTheme: ThemeData.dark().textTheme.apply(fontFamily: 'ShowcaseFont'),
      ),
      home: RepaintBoundary(
        key: const ValueKey('showcase'),
        child: GameScreen(game: game),
      ),
    ),
  );
  await tester.pump();
  await tester.runAsync(() => game.loaded);
  await tester.pump(const Duration(milliseconds: 16));
}

void main() {
  if (!_enabled) {
    test('showcase capture disabled', () {});
    return;
  }
  testWidgets('roster', (tester) async {
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = const Size(900 * 2, 300 * 2);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: RepaintBoundary(
          key: const ValueKey('showcase'),
          child: ColoredBox(
            color: const Color(0xFF17243A),
            child: Row(
              children: [
                for (final c in CharacterCatalog.defaults)
                  Expanded(
                    child: CharacterPreview(
                      character: c,
                      height: 300,
                      motion: false,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pump(const Duration(milliseconds: 50));
    await tester.runAsync(() async {
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const ValueKey('showcase')),
      );
      final image = await boundary.toImage(pixelRatio: 2);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      await File('$_dir/roster.png').writeAsBytes(data!.buffer.asUint8List());
      image.dispose();
    });
  });
  for (final era in EraType.values) {
    for (final character in const String.fromEnvironment(
      'SHOWCASE_CHARACTERS',
      defaultValue: 'kai,salsa',
    ).split(',')) {
      testWidgets('showcase ${era.name} $character', (tester) async {
        final game = TimeSkipGame(
          initialEra: era,
          character: CharacterCatalog.defaults.firstWhere(
            (c) => c.id == character,
          ),
          runnerConfig: const RunnerConfig(initialGrace: 1.5),
          portalConfig: const PortalConfig(enabled: false),
        );
        // Decode outside the fake-async clock, like flutter_test_config does.
        await tester.runAsync(
          () => CharacterArt.loadMotion(character, evictOthers: false),
        );
        await _mount(tester, game);
        final counts = <String, int>{};
        var shifted = false;
        Future<void> take(String kind) async {
          final n = counts[kind] ?? 0;
          if (n >= 3) return;
          counts[kind] = n + 1;
          await _shot(tester, '${era.name}-$character-$kind-$n');
        }

        Future<void> step() async {
          await tester.pump(const Duration(microseconds: 16667));
        }

        String? pending;
        for (var frame = 0; frame < 60 * 55; frame++) {
          final m = game.movement;
          final speed = m.runSpeed;
          // A scripted runner: meets each obstacle with the matching move so
          // the camera catches jumps, slides and dodges at their best moment.
          if (m.state == MovementState.running && !m.isChangingLane) {
            // Seek out jump and slide obstacles so they meet the camera.
            for (final o in game.session.obstacles) {
              if (!o.active ||
                  o.lane == m.targetLane ||
                  (o.lane - m.targetLane).abs() != 1 ||
                  o.type == ObstacleType.lane ||
                  o.distanceAhead < 16 ||
                  o.distanceAhead > 30) {
                continue;
              }
              final clear = !game.session.obstacles.any(
                (x) =>
                    x.active &&
                    x.lane == o.lane &&
                    x.distanceAhead > 0 &&
                    x.distanceAhead < o.distanceAhead - 1,
              );
              if (clear) {
                o.lane < m.targetLane ? m.moveLeft() : m.moveRight();
                break;
              }
            }
          }
          if (m.state == MovementState.running) {
            for (final o in game.session.obstacles) {
              if (!o.active || o.lane != m.targetLane) continue;
              final d = o.distanceAhead;
              final step = speed / 60;
              if (o.type == ObstacleType.jump &&
                  (d - speed * .42).abs() < step) {
                m.jump();
                pending ??= 'jump';
              } else if (o.type == ObstacleType.slide &&
                  (d - speed * .3).abs() < step) {
                m.slide();
                pending ??= 'slide';
              } else if (o.type == ObstacleType.lane &&
                  d < 13 &&
                  d > 4 &&
                  !m.isChangingLane) {
                bool blocked(int lane) => game.session.obstacles.any(
                  (x) =>
                      x.active &&
                      x.lane == lane &&
                      x.type == ObstacleType.lane &&
                      (x.distanceAhead - d).abs() < 6,
                );
                final options = [
                  m.targetLane - 1,
                  m.targetLane + 1,
                ].where((l) => l >= 0 && l <= 2 && !blocked(l)).toList();
                if (options.isNotEmpty) {
                  options.first < m.targetLane ? m.moveLeft() : m.moveRight();
                  pending ??= 'lane';
                }
              }
            }
          }
          await step();
          if (game.session.state != RunState.playing) {
            // ignore: avoid_print
            print('ended ${game.session.state} at ${game.session.distance}');
            break;
          }
          if (pending == 'jump' && m.jumpProgress >= .3) {
            await take('jump');
            pending = null;
          } else if (pending == 'slide' &&
              m.actionRemaining <= m.config.slideDuration * .72) {
            await take('slide');
            pending = null;
          } else if (pending == 'lane' &&
              (m.lanePosition - m.lanePosition.roundToDouble()).abs() > .3) {
            await take('lane');
            pending = null;
          } else if (pending != null &&
              m.state == MovementState.running &&
              !m.isChangingLane) {
            pending = null;
          }
          if (frame == 60 * 3) await take('run');
          if (!shifted && frame > 60 * 12 && game.requestTimeShift()) {
            shifted = true;
            for (var i = 0; i < 9; i++) {
              await step();
            }
            await take('shift');
          }
        }
        // ignore: avoid_print
        print('${era.name} $character $counts d=${game.session.distance}');
        await tester.pumpWidget(const SizedBox.shrink());
      });
    }
  }
}
