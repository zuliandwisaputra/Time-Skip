import 'package:time_skip/features/game/models/obstacle_data.dart';
import 'package:time_skip/features/game/models/obstacle_type.dart';
import 'package:time_skip/features/game/models/spawn_plan.dart';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_skip/models/game_settings.dart';
import 'package:time_skip/models/character_config.dart';
import 'package:time_skip/presentation/runner_avatar.dart';
import 'package:time_skip/features/game/polish/visual_quality.dart';
import 'package:time_skip/features/game/models/broken_timeline_config.dart';
import 'package:time_skip/features/game/models/era_type.dart';
import 'package:time_skip/features/game/models/portal_config.dart';
import 'package:time_skip/features/game/models/power_up_type.dart';
import 'package:time_skip/features/game/models/runner_config.dart';
import 'package:time_skip/features/game/presentation/game_screen.dart';
import 'package:time_skip/features/game/presentation/format_run_number.dart';
import 'package:time_skip/features/game/time_skip_game.dart';
import '../game_smoke_test.dart' show advance;
import '../game/power_up_system_test.dart' show grant, fatal;
import '../game/portal_system_test.dart' show shard;
import 'package:time_skip/features/game/systems/collision_manager.dart';

const capture = bool.fromEnvironment('CAPTURE_STAGE10');
Future<void> picture(WidgetTester tester, String name) async {
  if (!capture) return;
  await tester.runAsync(() async {
    final b = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('polish-capture')),
    );
    final image = await b.toImage();
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    await File(
      '/tmp/time-skip-stage10-$name.png',
    ).writeAsBytes(data!.buffer.asUint8List());
    image.dispose();
  });
}

Future<void> mount(WidgetTester tester, TimeSkipGame game) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  if (capture) {
    await tester.runAsync(() async {
      final loader = FontLoader('ReviewFont')
        ..addFont(
          Future.value(
            ByteData.sublistView(
              await File(
                '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
              ).readAsBytes(),
            ),
          ),
        );
      await loader.load();
      await (FontLoader(
        'MaterialIcons',
      )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    });
  }
  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData.dark().copyWith(
        textTheme: ThemeData.dark().textTheme.apply(
          fontFamily: capture ? 'ReviewFont' : null,
        ),
      ),
      home: RepaintBoundary(
        key: const ValueKey('polish-capture'),
        child: GameScreen(game: game),
      ),
    ),
  );
  await tester.pump();
  await tester.runAsync(() => game.loaded);
  await advance(tester, 32);
}

TimeSkipGame quietGame({
  GameSettings settings = const GameSettings(),
  EraType era = EraType.prehistoric,
}) => TimeSkipGame(
  settings: settings,
  initialEra: era,
  runnerConfig: const RunnerConfig(initialGrace: 10000),
  portalConfig: const PortalConfig(enabled: false),
);
void main() {
  test('visual quality budgets differ without entering simulation config', () {
    final low = VisualQuality.from(
          const GameSettings(graphics: GraphicsQuality.low),
        ),
        medium = VisualQuality.from(const GameSettings()),
        high = VisualQuality.from(
          const GameSettings(graphics: GraphicsQuality.high),
        );
    expect(low.particles, lessThan(medium.particles));
    expect(high.particles, greaterThan(medium.particles));
    expect(low.decorations, lessThan(high.decorations));
    expect(low.parallax, lessThan(high.parallax));
    final results = [
      for (final quality in GraphicsQuality.values)
        quietGame(settings: GameSettings(graphics: quality)),
    ];
    for (final game in results) {
      for (var i = 0; i < 1200; i++) {
        game.session.update(1 / 120);
      }
    }
    expect(results.map((g) => g.session.distance).toSet(), hasLength(1));
    expect(results.map((g) => g.session.score).toSet(), hasLength(1));
  });
  testWidgets(
    'HUD uses projected total score and equals result including shard and Broken bonus',
    (tester) async {
      final g = TimeSkipGame(
        brokenConfig: const BrokenTimelineConfig(activationDistance: 0),
        runnerConfig: const RunnerConfig(initialGrace: 10000),
        portalConfig: const PortalConfig(enabled: false),
      );
      await mount(tester, g);
      final s = g.session, pose = PlayerCollisionPose.fromMovement(g.movement);
      s.collectibles.tryCollect(shard(id: 990), pose, pose, 0);
      await advance(tester, 250);
      expect(g.hud.value.score, s.score + s.shardBonus + s.broken.scoreBonus);
      fatal(s);
      g.update(0); // Session already ended; publish through pause API.
      g.setPaused(true);
      await tester.pump();
      expect(g.hud.value.score, s.result!.score);
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('result-score'))).data,
        formatRunNumber(g.hud.value.score),
      );
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  testWidgets(
    'avatar visual states follow movement and powers without changing hitbox',
    (tester) async {
      final g = quietGame();
      await mount(tester, g);
      final hitbox = g.player.localHitbox;
      expect(g.player.visualState, AvatarPose.running);
      g.movement.moveRight();
      expect(g.player.visualState, AvatarPose.laneSwitch);
      g.movement.jump();
      expect(g.player.visualState, AvatarPose.jumping);
      await advance(tester, 480);
      expect(g.player.visualState, AvatarPose.falling);
      await advance(tester, 400);
      g.movement.slide();
      await advance(tester, 16);
      expect(g.player.visualState, AvatarPose.sliding);
      expect(g.player.localHitbox.height, lessThan(hitbox.height));
      await advance(tester, 750);
      grant(g.session, PowerUpType.boost);
      await advance(tester, 16);
      expect(g.player.visualState, AvatarPose.boost);
      g.requestTimeShift();
      await advance(tester, 16);
      expect(g.player.visualState, AvatarPose.timeShift);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  testWidgets(
    'reduced motion disables boost zoom and quantized HUD stays bounded',
    (tester) async {
      final g = quietGame(
        settings: const GameSettings(reducedCameraShake: true),
      );
      await mount(tester, g);
      grant(g.session, PowerUpType.boost);
      grant(g.session, PowerUpType.magnet, id: 9001);
      var updates = 0;
      g.powerUpHud.addListener(() => updates++);
      for (var i = 0; i < 120; i++) {
        g.update(1 / 120);
      }
      await tester.pump();
      expect(g.visualZoom, 1);
      expect(g.visuals.motion, 0);
      expect(updates, lessThanOrEqualTo(13));
      expect(g.session.powerUps.boostActive, true);
      expect(g.session.powerUps.magnetActive, true);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  for (final era in EraType.values) {
    testWidgets(
      '$era polished scene remains readable at small portrait and large text',
      (tester) async {
        final g = quietGame(era: era);
        await mount(tester, g);
        await advance(tester, 100);
        await picture(tester, era.name);
        tester.view.physicalSize = const Size(320, 568);
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pump();
        await tester.pump();
        expect(tester.takeException(), isNull);
        await picture(tester, '${era.name}-compact');
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }
  for (final name in ['prehistoric', 'modern', 'cyber', 'broken']) {
    testWidgets('$name composed scene keeps hazards and pickups visible', (
      tester,
    ) async {
      final era = name == 'broken'
          ? EraType.cyber
          : EraType.values.firstWhere((e) => e.name == name);
      final game = TimeSkipGame(
        initialEra: era,
        brokenConfig: BrokenTimelineConfig(
          activationDistance: name == 'broken' ? 0 : 5000,
        ),
        runnerConfig: const RunnerConfig(initialGrace: 10000),
        portalConfig: const PortalConfig(enabled: false),
      );
      await mount(tester, game);
      final s = game.session;
      final obstacles = [
        for (final lane in [0, 2])
          ObstacleData.fromConfig(
            id: 100 + lane,
            lane: lane,
            distanceAhead: 15,
            type: ObstacleType.lane,
            definition: s.era.config.obstacleFor(ObstacleType.lane, lane),
          ),
      ];
      final plan = SpawnPlan(obstacles, 1, 10, 1);
      s.timeline.add(s.timeline.pair(plan));
      final shards = s.collectibles.spawnForPlan(
        const SpawnPlan([], 1, 10, 1),
        s.movement,
        [],
      );
      for (var i = 0; i < shards.length; i++) {
        shards[i].distanceAhead = 8 + i * 2;
      }
      await advance(tester, 32);
      expect(game.obstacleLayer.children.length, 2);
      expect(game.collectibleLayer.children, isNotEmpty);
      expect(tester.takeException(), isNull);
      await picture(tester, 'showcase-$name');
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
  test(
    'all five cosmetic silhouettes render every pose at bounded geometry',
    () {
      for (final c in CharacterCatalog.defaults) {
        for (final pose in AvatarPose.values) {
          final recorder = ui.PictureRecorder();
          final scene = Canvas(recorder);
          RunnerAvatar.paint(
            scene,
            const Size(100, 180),
            c,
            pose: pose,
            phase: 1.2,
            lean: .1,
          );
          final image = recorder.endRecording();
          expect(image.approximateBytesUsed, greaterThan(0));
          image.dispose();
        }
      }
    },
  );
}
