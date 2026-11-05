import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_skip/config/game_balance.dart';
import 'package:time_skip/features/game/challenges/challenge_pattern.dart';
import 'package:time_skip/features/game/challenges/challenge_obstacles.dart';
import 'package:time_skip/features/game/models/era_type.dart';
import 'package:time_skip/features/game/models/obstacle_type.dart';
import 'package:time_skip/features/game/models/portal_config.dart';
import 'package:time_skip/features/game/models/power_up_config.dart';
import 'package:time_skip/features/game/models/power_up_type.dart';
import 'package:time_skip/features/game/models/runner_config.dart';
import 'package:time_skip/features/game/models/run_state.dart';
import 'package:time_skip/features/game/models/spawn_plan.dart';
import 'package:time_skip/features/game/time_skip_game.dart';
import 'package:time_skip/models/game_settings.dart';
import 'package:time_skip/models/character_config.dart';
import '../polish/visual_polish_test.dart' show mount, picture;
import '../game_smoke_test.dart' show advance;
import '../game/power_up_system_test.dart' show grant, fatal;
import 'reactive_driver.dart';

void main() {
  for (final event in ChallengeEvent.values) {
    testWidgets(
      '${event.name} renders real warnings and hazards; pause, resize and restart clean the scene',
      (tester) async {
        final era = EraType.values[event.index ~/ 2];
        final g = TimeSkipGame(
          initialEra: era,
          character: event.index.isEven
              ? CharacterCatalog.julian
              : CharacterCatalog.salsa,
          settings: GameSettings(
            graphics: GraphicsQuality.values[event.index % 3],
          ),
          runnerConfig: const RunnerConfig(initialGrace: 10000),
          portalConfig: const PortalConfig(enabled: false),
        );
        if (const bool.fromEnvironment('CAPTURE_STAGE10')) {
          await tester.runAsync(() async {
            final bytes = await File(
              '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
            ).readAsBytes();
            await (FontLoader(
              'Roboto',
            )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
          });
        }
        await mount(tester, g);
        final s = g.session;
        s.distance = 1800;
        s.challenge.event = event;
        s.challenge.eventStart = s.timeAlive;
        s.challenge.eventEnd = s.timeAlive + 10;
        final type = event == ChallengeEvent.laserGrid
            ? ObstacleType.slide
            : ObstacleType.lane;
        final o = ChallengeObstacles.make(
          era: era,
          type: type,
          id: 500,
          lane: 2,
          safeLane: 0,
          z: 46,
          runner: s.config,
          pattern: 'preview-${event.name}',
          moving: true,
          event: event,
        );
        final plan = SpawnPlan([o], 0, 3, 1.2, pattern: 'preview', riskLane: 2);
        s.timeline.add(s.timeline.pair(plan));
        s.collectibles.spawnChallengeTrail(
          plan,
          s.movement,
          s.timeline.allObstacles,
          budget: 18,
          density: 1.2,
          riskMultiplier: 1.5,
        );
        await advance(tester, 32);
        expect(s.challenge.banner(s.timeAlive), contains('WARNING'));
        await picture(tester, 'phase-d-${event.name}-warning');
        g.setPaused(true);
        final age =
            o.prehistoricMotion?.elapsed ??
            o.motion?.elapsed ??
            o.cyberMotion?.elapsed;
        tester.view.physicalSize = const Size(320, 568);
        await advance(tester, 500);
        expect(
          o.prehistoricMotion?.elapsed ??
              o.motion?.elapsed ??
              o.cyberMotion?.elapsed,
          age,
        );
        g.setPaused(false);
        tester.view.physicalSize = const Size(390, 844);
        await advance(tester, 1500);
        await picture(tester, 'phase-d-${event.name}-active');
        expect(tester.takeException(), isNull);
        final old = g.obstacleLayer.children.toList();
        g.runAgain();
        await advance(tester, 32);
        expect(old.every((c) => c.parent == null), true);
        expect(s.challenge.event, isNull);
        expect(g.obstacleLayer.children, isEmpty);
        expect(g.environment.children, hasLength(3));
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }
  testWidgets(
    'Phase D 600-second live Flame runs bound models, snapshots, ledger and event lifecycle at 30/60/120 Hz',
    (tester) async {
      final reports = <Map<String, Object>>[];
      for (final fps in [30, 60, 120]) {
        final g = TimeSkipGame(
          initialEra: EraType.prehistoric,
          powerUpConfig: const PowerUpConfig(spawnChance: 0),
          portalConfig: const PortalConfig(
            firstPortalDistance: 5100,
            minDistanceBetweenPortals: 1200,
            maxDistanceBetweenPortals: 1500,
          ),
        );
        await mount(tester, g);
        g.runAgain();
        final s = g.session;
        s.distance = 4900;
        var bot = ReactiveDriver(useShift: true), rewound = false;
        var peakRoots = 0, peakModels = 0, peakLedger = 0, peakSnapshots = 0;
        final eras = <EraType>{},
            events = <ChallengeEvent>{},
            patterns = <String>{};
        for (var frame = 0; frame < fps * 600; frame++) {
          bot.update(s);
          if (!rewound &&
              s.timeAlive > 80 &&
              !s.movement.isChangingLane &&
              !s.powerUps.protected &&
              s.state == RunState.playing &&
              !s.portals.protects(s.distance) &&
              s.rewind.buffer.select(s.timeAlive, s.era.current) != null) {
            grant(s, PowerUpType.rewind, id: 900000);
            fatal(s);
            expect(s.rewind.revision, 1);
            rewound = true;
            bot = ReactiveDriver(useShift: true);
          }
          if (frame % (fps * 90) == 0 && s.state == RunState.playing) {
            s.powerUps.activate(PowerUpType.magnet);
            s.powerUps.activate(PowerUpType.boost);
          }
          g.update(1 / fps);
          if (frame % fps == 0) await tester.pump();
          expect(
            s.state,
            isNot(RunState.gameOver),
            reason: 'fps=$fps frame=$frame distance=${s.distance}',
          );
          for (final o in s.timeline.allObstacles) {
            if (o.definition != null) eras.add(o.definition!.era);
          }
          if (s.challenge.event case final e?) events.add(e);
          if (s.challenge.lastPlan?.pattern case final p?) patterns.add(p);
          peakRoots = math.max(peakRoots, g.children.length);
          peakModels = math.max(
            peakModels,
            s.timeline.allObstacles.length + s.collectibles.shards.length,
          );
          peakLedger = math.max(peakLedger, s.rewards.snapshot.length);
          peakSnapshots = math.max(peakSnapshots, s.rewind.buffer.length);
        }
        expect(eras, EraType.values.toSet());
        expect(rewound, true);
        expect(s.portals.entries, greaterThan(7));
        expect(events, isNotEmpty);
        expect(peakRoots, lessThan(80));
        expect(peakModels, lessThan(70));
        expect(peakLedger, lessThan(100));
        expect(peakSnapshots, lessThanOrEqualTo(52));
        expect(
          s.collectedShards,
          lessThanOrEqualTo(
            (GameBalance.challenges.shardBurst +
                    s.timeAlive * GameBalance.challenges.shardsPerMinute / 60)
                .ceil(),
          ),
        );
        reports.add({
          'fps': fps,
          'distance': s.distance,
          'shards': s.collectedShards,
          'portals': s.portals.entries,
          'shifts': s.totalTimeShifts,
          'rewinds': s.rewind.revision,
          'peakRoots': peakRoots,
          'peakModels': peakModels,
          'peakLedger': peakLedger,
          'peakSnapshots': peakSnapshots,
          'patterns': patterns.length,
          'events': events.length,
          'metrics': s.playtest.report(
            seconds: s.timeAlive,
            shards: s.collectedShards,
            shifts: s.totalTimeShifts,
          ),
        });
        await tester.pumpWidget(const SizedBox.shrink());
      }
      File(
        '/tmp/phase-d-long-run.json',
      ).writeAsStringSync(const JsonEncoder.withIndent('  ').convert(reports));
      // ignore: avoid_print
      print('Phase D 600s: $reports');
    },
  );
}
