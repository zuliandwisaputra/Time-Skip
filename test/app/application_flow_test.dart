import 'package:time_skip/services/audio/feedback_director.dart';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_skip/app/time_skip_app.dart';
import 'package:time_skip/features/characters/characters_screen.dart';
import 'package:time_skip/features/home/home_screen.dart';
import 'package:time_skip/features/home/splash_screen.dart';
import 'package:time_skip/features/settings/settings_screen.dart';
import 'package:time_skip/features/stats/player_stats_screen.dart';
import 'package:time_skip/features/progression/progression_controller.dart';
import 'package:time_skip/features/game/models/collectible_data.dart';
import 'package:time_skip/features/game/models/portal_config.dart';
import 'package:time_skip/features/game/models/power_up_config.dart';
import 'package:time_skip/features/game/models/run_state.dart';
import 'package:time_skip/features/game/models/runner_config.dart';
import 'package:time_skip/features/game/systems/collision_manager.dart';
import 'package:time_skip/features/game/time_skip_game.dart';
import 'package:time_skip/models/player_progress.dart';
import 'package:time_skip/models/game_settings.dart';
import 'package:time_skip/services/save_service.dart';
import '../game_smoke_test.dart' show advance;
import '../game/power_up_scene_test.dart' show hit;
import '../progression/test_storage.dart';

const captureKey = ValueKey('shell-capture');
Future<
  ({
    ProgressionController controller,
    MemoryStorage store,
    List<TimeSkipGame> games,
  })
>
mountApp(
  WidgetTester tester, {
  PlayerProgress? progress,
  MemoryStorage? storage,
  FeedbackDirector? feedback,
  Duration splash = const Duration(milliseconds: 50),
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final store = storage ?? MemoryStorage();
  if (progress != null) store.value = jsonEncode(progress.toJson());
  final controller = ProgressionController(SaveService(store, warning: (_) {}));
  final games = <TimeSkipGame>[];
  await tester.pumpWidget(
    RepaintBoundary(
      key: captureKey,
      child: TimeSkipApp(
        feedback: feedback ?? FeedbackDirector.silent(),
        controller: controller,
        splashDuration: splash,
        gameFactory: (character, settings) {
          final game = TimeSkipGame(
            character: character,
            settings: settings,
            runnerConfig: const RunnerConfig(initialGrace: 10000),
            portalConfig: const PortalConfig(enabled: false),
            powerUpConfig: const PowerUpConfig(spawnChance: 0),
          );
          games.add(game);
          return game;
        },
      ),
    ),
  );
  await tester.pump();
  return (controller: controller, store: store, games: games);
}

Future<void> home(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 60));
  await tester.pump();
}

Future<void> loadedGame(WidgetTester tester, TimeSkipGame game) async {
  await tester.pump();
  await tester.runAsync(() => game.loaded);
  await advance(tester, 32);
}

Future<void> back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pump();
}

Future<void> awardAndDie(WidgetTester tester, TimeSkipGame game) async {
  final s = game.session;
  final pose = PlayerCollisionPose.fromMovement(game.movement);
  s.collectibles.tryCollect(
    CollectibleData(
      id: 9000,
      lane: 1,
      distanceAhead: 0,
      elevation: .8,
      halfExtent: .22,
      pattern: ShardPattern.line,
    ),
    pose,
    pose,
    0,
  );
  s.distance = 550;
  hit(game);
  await advance(tester, 16);
  await tester.pump();
  await tester.pump();
}

Future<void> capture(WidgetTester tester, String name) async {
  if (!const bool.fromEnvironment('CAPTURE_APP')) return;
  await tester.runAsync(() async {
    final b = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(captureKey),
    );
    final i = await b.toImage();
    final bytes = await i.toByteData(format: ui.ImageByteFormat.png);
    await File(
      '/tmp/time-skip-app-$name.png',
    ).writeAsBytes(bytes!.buffer.asUint8List());
    i.dispose();
  });
}

void main() {
  testWidgets(
    'default splash lasts 1.8 seconds and opens Home without creating a game',
    (tester) async {
      final h = await mountApp(
        tester,
        splash: const Duration(milliseconds: 1800),
      );
      expect(find.byType(SplashScreen), findsOneWidget);
      expect(find.text('Run Through Time.'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 1700));
      expect(find.byType(HomeScreen), findsNothing);
      await tester.pump(const Duration(milliseconds: 110));
      await tester.pump();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(h.games, isEmpty);
      expect(find.byKey(const ValueKey('wallet')), findsOneWidget);
      await capture(tester, 'home');
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'Home secondary screens and Android Back reuse a bounded navigation stack',
    (tester) async {
      final h = await mountApp(tester);
      await home(tester);
      for (var repeat = 0; repeat < 4; repeat++) {
        await tester.ensureVisible(find.text('CHARACTERS'));
        await tester.tap(find.text('CHARACTERS'));
        await tester.pump();
        expect(find.byType(CharactersScreen), findsOneWidget);
        await back(tester);
        expect(find.byType(HomeScreen), findsOneWidget);
        await tester.ensureVisible(find.text('PLAYER STATS'));
        await tester.tap(find.text('PLAYER STATS'));
        await tester.pump();
        expect(find.byType(PlayerStatsScreen), findsOneWidget);
        expect(find.text('TOTAL SHARDS'), findsOneWidget);
        await back(tester);
        await tester.ensureVisible(find.text('SETTINGS'));
        await tester.tap(find.text('SETTINGS'));
        await tester.pump();
        expect(find.byType(SettingsScreen), findsOneWidget);
        await back(tester);
      }
      expect(h.games, isEmpty);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'first run tutorial persists completion; double RUN cannot create two games',
    (tester) async {
      final h = await mountApp(tester);
      await home(tester);
      await tester.tap(find.text('RUN'));
      await tester.tap(find.text('RUN'));
      await tester.pump();
      await tester.pump();
      expect(find.text('READY TO RUN?'), findsOneWidget);
      expect(h.games, isEmpty);
      expect(find.text('SWIPE LEFT / RIGHT'), findsOneWidget);
      await tester.tap(find.text('LET’S RUN'));
      await tester.pump();
      await tester.pump();
      expect(h.games, hasLength(1));
      await loadedGame(tester, h.games.single);
      expect(find.byType(GameWidget<TimeSkipGame>), findsOneWidget);
      expect(h.controller.progress.tutorialCompleted, isTrue);
      expect((await SaveService(h.store).load()).tutorialCompleted, isTrue);
      await back(tester);
      expect(h.games.single.session.state, RunState.paused);
      expect(find.text('RESUME'), findsOneWidget);
      await tester.tap(find.text('RESUME'));
      await advance(tester, 32);
      expect(h.games.single.session.state, RunState.playing);
    },
  );
  testWidgets(
    'result commits once, Run Again reuses game, Home disposes it and stats persist',
    (tester) async {
      final h = await mountApp(
        tester,
        progress: PlayerProgress(
          tutorialCompleted: true,
          chronoShardWallet: 100,
        ),
      );
      await home(tester);
      await tester.tap(find.text('RUN'));
      await tester.pump();
      await tester.pump();
      final game = h.games.single;
      await loadedGame(tester, game);
      await awardAndDie(tester, game);
      expect(find.text("TIME'S UP"), findsOneWidget);
      expect(find.text('NEW BEST!'), findsOneWidget);
      expect(h.controller.progress.chronoShardWallet, 101);
      expect(h.controller.progress.totalRuns, 1);
      expect(find.text('WALLET  ◇ 101'), findsOneWidget);
      await capture(tester, 'result');
      for (var i = 0; i < 5; i++) {
        await tester.pump();
      }
      expect(h.controller.progress.chronoShardWallet, 101);
      await tester.tap(find.text('RUN AGAIN'));
      await tester.tap(find.text('RUN AGAIN'));
      await tester.pump();
      await advance(tester, 32);
      expect(h.games, hasLength(1));
      expect(game.session.state, RunState.playing);
      expect(game.session.collectedShards, 0);
      expect(h.controller.progress.chronoShardWallet, 101);
      await awardAndDie(tester, game);
      expect(h.controller.progress.chronoShardWallet, 102);
      expect(h.controller.progress.totalRuns, 2);
      await tester.tap(find.text('HOME'));
      await tester.pump();
      await tester.pump();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(GameWidget<TimeSkipGame>), findsNothing);
      expect(game.session.rewind.buffer.length, 0);
      expect(game.session.powerUpPickups.pickups, isEmpty);
      await tester.ensureVisible(find.text('PLAYER STATS'));
      await tester.tap(find.text('PLAYER STATS'));
      await tester.pump();
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('stat-TOTAL RUNS'))).data,
        '2',
      );
      await capture(tester, 'stats');
      await back(tester);
      expect((await SaveService(h.store).load()).totalRuns, 2);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('Android Back from result goes Home without duplicating reward', (
    tester,
  ) async {
    final h = await mountApp(
      tester,
      progress: PlayerProgress(tutorialCompleted: true),
    );
    await home(tester);
    await tester.tap(find.text('RUN'));
    await tester.pump();
    await tester.pump();
    await loadedGame(tester, h.games.single);
    await awardAndDie(tester, h.games.single);
    await back(tester);
    await tester.pump();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(h.controller.progress.totalRuns, 1);
    expect(h.controller.progress.chronoShardWallet, 1);
    await tester.tap(find.text('RUN'));
    await tester.pump();
    await tester.pump();
    await loadedGame(tester, h.games.last);
    expect(h.games, hasLength(2));
    expect(find.byType(GameWidget<TimeSkipGame>), findsOneWidget);
    expect(h.controller.progress.totalRuns, 1);
  });
  testWidgets(
    'save failure blocks result navigation until retry commits safely',
    (tester) async {
      final h = await mountApp(
        tester,
        progress: PlayerProgress(tutorialCompleted: true),
      );
      await home(tester);
      await tester.tap(find.text('RUN'));
      await tester.pump();
      await tester.pump();
      await loadedGame(tester, h.games.single);
      h.store.failWrite = true;
      await awardAndDie(tester, h.games.single);
      expect(find.text('RETRY'), findsOneWidget);
      expect(h.controller.progress.chronoShardWallet, 0);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'RUN AGAIN'),
            )
            .onPressed,
        isNull,
      );
      await back(tester);
      await tester.pump();
      expect(find.text("TIME'S UP"), findsOneWidget);
      h.store.failWrite = false;
      await tester.tap(find.text('RETRY'));
      await tester.pump();
      await tester.pump();
      expect(h.controller.progress.chronoShardWallet, 1);
      expect(h.controller.progress.totalRuns, 1);
      await tester.tap(find.text('HOME'));
      await tester.pump();
      await tester.pump();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'unlock/select persist and selected cosmetic reaches PlayerComponent',
    (tester) async {
      final h = await mountApp(
        tester,
        progress: PlayerProgress(
          tutorialCompleted: true,
          chronoShardWallet: 2500,
        ),
      );
      await home(tester);
      await tester.ensureVisible(find.text('CHARACTERS'));
      await tester.tap(find.text('CHARACTERS'));
      await tester.pump();
      final button = find.byKey(const ValueKey('unlock-nova'));
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pump();
      await tester.pump();
      expect(h.controller.progress.chronoShardWallet, 0);
      expect(
        h.controller.progress.unlockedCharacterIds.contains('nova'),
        isTrue,
      );
      await tester.ensureVisible(find.byKey(const ValueKey('select-nova')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('select-nova')));
      await tester.pump();
      await tester.pump();
      expect(find.byKey(const ValueKey('selected-nova')), findsOneWidget);
      await capture(tester, 'characters');
      await back(tester);
      await tester.ensureVisible(find.text('RUN'));
      await tester.tap(find.text('RUN'));
      await tester.pump();
      await tester.pump();
      await loadedGame(tester, h.games.single);
      expect(h.games.single.player.character.id, 'nova');
      expect(h.games.single.movement.config.runSpeed, 12);
      expect((await SaveService(h.store).load()).selectedCharacterId, 'nova');
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('settings save, reset requires confirmation and keeps settings', (
    tester,
  ) async {
    final h = await mountApp(
      tester,
      progress: PlayerProgress(
        chronoShardWallet: 500,
        bestScore: 5000,
        totalRuns: 3,
        tutorialCompleted: true,
      ),
    );
    await home(tester);
    await tester.ensureVisible(find.text('SETTINGS'));
    await tester.tap(find.text('SETTINGS'));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('music')));
    await tester.pump();
    await tester.pump();
    expect(h.controller.progress.settings.music, isFalse);
    await tester.tap(find.byKey(const ValueKey('sfx')));
    await tester.pump();
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('vibration')));
    await tester.pump();
    await tester.pump();
    await tester.ensureVisible(find.byKey(const ValueKey('graphics-medium')));
    await tester.tap(find.byKey(const ValueKey('graphics-medium')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('LOW').last);
    await tester.pumpAndSettle();
    expect(h.controller.progress.settings.graphics, GraphicsQuality.low);
    await tester.ensureVisible(find.byKey(const ValueKey('reduced-motion')));
    await tester.tap(find.byKey(const ValueKey('reduced-motion')));
    await tester.pump();
    await tester.pump();
    final settings = h.controller.progress.settings.toJson();
    await capture(tester, 'settings');
    await tester.ensureVisible(find.byKey(const ValueKey('reset-progress')));
    await tester.tap(find.byKey(const ValueKey('reset-progress')));
    await tester.pumpAndSettle();
    expect(find.text('RESET ALL PROGRESS?'), findsOneWidget);
    expect(h.controller.progress.chronoShardWallet, 500);
    await tester.tap(find.text('CANCEL'));
    await tester.pumpAndSettle();
    expect(h.controller.progress.totalRuns, 3);
    await tester.tap(find.byKey(const ValueKey('reset-progress')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('confirm-reset')));
    await tester.pumpAndSettle();
    expect(h.controller.progress.chronoShardWallet, 0);
    expect(h.controller.progress.totalRuns, 0);
    expect(h.controller.progress.settings.toJson(), settings);
    expect(h.controller.progress.unlockedCharacterIds, {'kai', 'salsa'});
    expect((await SaveService(h.store).load()).settings.toJson(), settings);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'game receives settings and lifecycle pause does not autosave per frame',
    (tester) async {
      const settings = GameSettings(
        music: false,
        sfx: false,
        vibration: false,
        graphics: GraphicsQuality.low,
        reducedCameraShake: true,
      );
      final h = await mountApp(
        tester,
        progress: PlayerProgress(tutorialCompleted: true, settings: settings),
      );
      await home(tester);
      await tester.tap(find.text('RUN'));
      await tester.pump();
      await tester.pump();
      final game = h.games.single;
      await loadedGame(tester, game);
      expect(game.settings.toJson(), settings.toJson());
      final writes = h.store.writes;
      await advance(tester, 500);
      expect(h.store.writes, writes);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      final distance = game.session.distance;
      await advance(tester, 1000);
      expect(game.session.distance, distance);
      expect(game.session.state, RunState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(game.session.state, RunState.paused);
      await tester.tap(find.text('RESUME'));
      await advance(tester, 32);
      expect(game.session.distance, greaterThan(distance));
    },
  );
  testWidgets('menus remain usable at compact portrait sizes and larger text', (
    tester,
  ) async {
    await mountApp(tester);
    await home(tester);
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    for (final size in [
      const Size(320, 568),
      const Size(430, 932),
      const Size(768, 1024),
    ]) {
      tester.view.physicalSize = size;
      await tester.pump();
      for (final title in ['CHARACTERS', 'PLAYER STATS', 'SETTINGS']) {
        await tester.scrollUntilVisible(
          find.text(title),
          160,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pump();
        await tester.tap(find.text(title));
        await tester.pump();
        expect(find.byType(HomeScreen), findsNothing);
        expect(tester.takeException(), isNull);
        await back(tester);
        expect(find.byType(HomeScreen), findsOneWidget);
      }
    }
  });
  testWidgets('load errors show retry and recover without discarding storage', (
    tester,
  ) async {
    final store = MemoryStorage()
      ..value = jsonEncode(PlayerProgress(chronoShardWallet: 42).toJson())
      ..failRead = true;
    final h = await mountApp(tester, storage: store);
    await home(tester);
    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.text('RETRY'), findsOneWidget);
    store.failRead = false;
    await tester.tap(find.text('RETRY'));
    await tester.pump();
    await home(tester);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(h.controller.progress.chronoShardWallet, 42);
    expect(store.writes, 0);
  });
}
