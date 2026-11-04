import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_skip/features/objectives/objective_notifications.dart';
import 'package:time_skip/features/objectives/objective_models.dart';
import 'package:time_skip/features/objectives/objective_state.dart';
import 'package:time_skip/features/objectives/run_objective_tracker.dart';
import 'package:time_skip/features/game/models/game_event.dart';
import 'package:time_skip/features/game/models/broken_timeline_config.dart';
import 'package:time_skip/features/game/models/portal_config.dart';
import 'package:time_skip/features/game/models/runner_config.dart';
import 'package:time_skip/features/game/presentation/game_screen.dart';
import 'package:time_skip/features/game/time_skip_game.dart';
import 'package:time_skip/models/player_progress.dart';
import '../app/application_flow_test.dart'
    show mountApp, home, back, loadedGame;
import '../game_smoke_test.dart' show advance, swipe;
import 'objective_system_test.dart' show all;

Future<void> capture(WidgetTester tester, String name) async {
  if (!const bool.fromEnvironment('CAPTURE_STAGE9')) return;
  await tester.runAsync(() async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('stage9-capture')),
    );
    final picture = await boundary.toImage();
    final bytes = await picture.toByteData(format: ui.ImageByteFormat.png);
    await File(
      '/tmp/time-skip-stage9-$name.png',
    ).writeAsBytes(bytes!.buffer.asUint8List());
    picture.dispose();
  });
}

void main() {
  testWidgets(
    'Home opens missions and achievements, claims persist once through rebuild and navigation',
    (tester) async {
      final tracker = RunObjectiveTracker(ObjectiveState());
      tracker.consume(const GameEvent(1, GameEventType.runCompleted, all));
      final app = await mountApp(
        tester,
        progress: PlayerProgress(objectives: tracker.state),
      );
      await home(tester);
      await tester.ensureVisible(find.text('MISSIONS'));
      await tester.tap(find.text('MISSIONS'));
      await tester.pumpAndSettle();
      expect(find.text('RUN DISTANCE'), findsOneWidget);
      expect(find.textContaining('COMPLETED'), findsWidgets);
      await tester.tap(find.text('CLAIM').first);
      await tester.pumpAndSettle();
      expect(app.controller.progress.chronoShardWallet, 200);
      expect(find.textContaining('CLAIMED'), findsOneWidget);
      await back(tester);
      await tester.ensureVisible(find.text('ACHIEVEMENTS'));
      await tester.tap(find.text('ACHIEVEMENTS'));
      await tester.pumpAndSettle();
      expect(find.text('FIRST SKIP'), findsOneWidget);
      await tester.tap(find.text('CLAIM').first);
      await tester.pumpAndSettle();
      expect(app.controller.progress.chronoShardWallet, 450);
      await back(tester);
      await tester.ensureVisible(find.text('MISSIONS'));
      await tester.tap(find.text('MISSIONS'));
      await tester.pumpAndSettle();
      expect(find.textContaining('CLAIMED'), findsOneWidget);
      expect(app.controller.progress.chronoShardWallet, 450);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      app.controller.dispose();
    },
  );
  testWidgets(
    'completion notices queue, deduplicate, expire and pass through swipes',
    (tester) async {
      final queue = ObjectiveNoticeQueue();
      var taps = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  onTap: () => taps++,
                  child: const ColoredBox(color: Colors.black),
                ),
              ),
              ObjectiveNotifications(queue),
            ],
          ),
        ),
      );
      const a = ObjectiveNotice('a', 'MISSION COMPLETE', 'RUN DISTANCE'),
          b = ObjectiveNotice('b', 'ACHIEVEMENT UNLOCKED', 'RUNNER');
      queue.addAll([a, b, a]);
      await tester.pump();
      expect(find.text('RUN DISTANCE'), findsOneWidget);
      expect(find.text('RUNNER'), findsNothing);
      await tester.tapAt(tester.getCenter(find.text('RUN DISTANCE')));
      expect(taps, 1);
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('RUNNER'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('RUNNER'), findsNothing);
      queue.addAll([a]);
      await tester.pump();
      expect(find.text('RUN DISTANCE'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
      queue.dispose();
    },
  );
  testWidgets(
    'production event integration checkpoints at bounded cadence and saves completions without blocking gameplay',
    (tester) async {
      final app = await mountApp(
        tester,
        progress: PlayerProgress(tutorialCompleted: true),
      );
      await home(tester);
      await tester.tap(find.text('RUN'));
      await tester.pump();
      await loadedGame(tester, app.games.single);
      final game = app.games.single;
      final before = app.store.writes;
      game.session.distance = 999;
      for (var i = 0; i < 120 * 31; i++) {
        game.update(1 / 120);
        if (i % 120 == 0) await tester.pump();
      }
      await tester.pump();
      await app.controller.flush();
      expect(
        app.controller.progress.objectives.missions.first.progress.value,
        1000,
      );
      expect(app.store.writes - before, inInclusiveRange(3, 7));
      expect(find.text('MISSION COMPLETE'), findsOneWidget);
      await swipe(tester, const Offset(100, 0));
      await advance(tester, 300);
      expect(game.movement.targetLane, 2);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      await app.controller.flush();
      expect(game.session.distance, greaterThan(1000));
      expect(tester.takeException(), isNull);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpWidget(const SizedBox.shrink());
      app.controller.dispose();
    },
  );
  testWidgets(
    'Broken warning and mixed vector scene load at compact portrait sizes; Run Again clears HUD',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final game = TimeSkipGame(
        brokenConfig: const BrokenTimelineConfig(
          activationDistance: 36,
          warningDistance: 36,
        ),
        runnerConfig: const RunnerConfig(initialGrace: 10000),
        portalConfig: const PortalConfig(enabled: false),
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: RepaintBoundary(
            key: const ValueKey('stage9-capture'),
            child: GameScreen(game: game),
          ),
        ),
      );
      await tester.pump();
      await tester.runAsync(() => game.loaded);
      await advance(tester, 32);
      expect(find.textContaining('TIMELINE UNSTABLE'), findsOneWidget);
      await advance(tester, 3100);
      expect(find.text('BROKEN TIMELINE'), findsOneWidget);
      await capture(tester, 'broken');
      tester.view.physicalSize = const Size(320, 568);
      await tester.pump();
      await tester.pump();
      expect(tester.takeException(), isNull);
      await capture(tester, 'compact');
      game.runAgain();
      await tester.pump();
      expect(find.text('BROKEN TIMELINE'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
