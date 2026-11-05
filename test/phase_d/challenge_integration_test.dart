import 'package:time_skip/features/game/challenges/challenge_obstacles.dart';
import 'package:time_skip/features/game/models/timeline_variant.dart';
import 'package:time_skip/features/game/models/obstacle_type.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_skip/config/game_balance.dart';
import 'package:time_skip/features/game/challenges/challenge_config.dart';
import 'package:time_skip/features/game/challenges/challenge_director.dart';
import 'package:time_skip/features/game/challenges/challenge_pattern.dart';
import 'package:time_skip/features/game/models/era_type.dart';
import 'package:time_skip/features/game/models/movement_config.dart';
import 'package:time_skip/features/game/models/portal_config.dart';
import 'package:time_skip/features/game/models/power_up_type.dart';
import 'package:time_skip/features/game/models/run_state.dart';
import 'package:time_skip/features/game/models/runner_config.dart';
import 'package:time_skip/features/game/systems/runner_session.dart';
import 'package:time_skip/features/game/systems/runner_movement.dart';
import '../game/power_up_system_test.dart' show grant, tick, fatal;
import 'reactive_driver.dart';

void main() {
  test(
    'local playtest metrics retain actual fatal cause and mean Game Over distance',
    () {
      final s = RunnerSession(
        challengeConfig: GameBalance.challenges,
        config: const RunnerConfig(initialGrace: 10000),
        portalConfig: const PortalConfig(enabled: false),
      );
      final o = ChallengeObstacles.make(
        era: EraType.prehistoric,
        type: ObstacleType.lane,
        id: 1,
        lane: 1,
        safeLane: 0,
        z: .3,
        runner: s.config,
        pattern: 'doubleBlock',
      );
      s.timeline.add(TimelineObstacleSet(primary: [o], alternate: []));
      s.update(1 / 120);
      expect(s.state, RunState.gameOver);
      final report = s.playtest.report(
        seconds: s.timeAlive,
        shards: s.collectedShards,
        shifts: s.totalTimeShifts,
      );
      expect(report['gameOvers'], 1);
      expect(report['meanDistanceBeforeGameOver'], s.distance);
      expect(s.playtest.failedPatterns['doubleBlock'], 1);
      expect(s.playtest.collisions[o.definition!.id], 1);
    },
  );
  for (final event in ChallengeEvent.values) {
    test(
      '$event has warning, bounded duration, recovery, cooldown and restorable clocks',
      () {
        const config = ChallengeConfig(
          enabled: true,
          eventCooldown: 20,
          profiles: [ChallengeProfile(0, 1, 1, 1, 1, 1, 3.6)],
        );
        final d = ChallengeDirector(
          config,
          const RunnerConfig(initialGrace: 0),
        );
        final p = RunnerMovement(const MovementConfig())..runSpeed = 24;
        final era = EraType.values[event.index ~/ 2];
        var time = 30.0, distance = 1600.0;
        // Deterministic catalogue fixture for each authored event, not a gameplay bypass.
        d.event = event;
        d.pattern = ChallengePattern.chain;
        d.eventStart = time;
        d.eventEnd = time + 20;
        d.nextTime = time + config.eventWarning;
        expect(d.banner(time), contains('WARNING'));
        expect(
          d.update(
            time: time,
            distance: distance,
            era: era,
            player: p,
            primary: [],
            alternate: [],
            shiftReady: false,
            broken: false,
            portalDistance: 99999,
            blocked: false,
            admit: (_) => true,
          ),
          isNull,
        );
        final saved = d.capture();
        d.boundary(time);
        expect(d.banner(time), isEmpty);
        d.restore(saved);
        for (var row = 0; row < 3; row++) {
          time += 4;
          distance += d.rowGap(p) + 1;
          final plan = d.update(
            time: time,
            distance: distance,
            era: era,
            player: p,
            primary: [],
            alternate: [],
            shiftReady: false,
            broken: false,
            portalDistance: 99999,
            blocked: false,
            admit: (_) => true,
          );
          expect(plan, isNotNull);
          expect(d.event, event);
        }
        expect(d.pattern, isNull);
        expect(
          d.nextEvent,
          greaterThanOrEqualTo(d.eventEnd + config.eventCooldown),
        );
        expect(d.nextDistance - distance, greaterThan(d.rowGap(p)));
        d.boundary(time);
        expect(d.pattern, isNull);
        expect(d.event, isNull);
      },
    );
  }
  test(
    'portal lookahead prevents special event admission and keeps distance-based difficulty',
    () {
      const c = ChallengeConfig(
        enabled: true,
        eventCooldown: 3,
        profiles: [ChallengeProfile(0, 1, 1, 1, 1, 1, 3)],
      );
      final d = ChallengeDirector(c, const RunnerConfig());
      final p = RunnerMovement(const MovementConfig())..runSpeed = 24;
      d.update(
        time: 10,
        distance: 3000,
        era: EraType.cyber,
        player: p,
        primary: [],
        alternate: [],
        shiftReady: true,
        broken: false,
        portalDistance: 3100,
        blocked: false,
        admit: (_) => true,
      );
      expect(d.event, isNull);
      d.update(
        time: 11,
        distance: 3001,
        era: EraType.cyber,
        player: p,
        primary: [],
        alternate: [],
        shiftReady: false,
        broken: false,
        portalDistance: 3100,
        blocked: true,
        admit: (_) => true,
      );
      expect(d.pattern, isNull);
    },
  );
  test(
    'actual pause, Boost, Rewind and restart restore or clear challenge scheduling without duplicate reward',
    () {
      final s = RunnerSession(
        challengeConfig: GameBalance.challenges,
        initialEra: EraType.prehistoric,
        collectibleConfig: GameBalance.collectibles,
        portalConfig: const PortalConfig(enabled: false),
      );
      final bot = ReactiveDriver();
      grant(s, PowerUpType.rewind);
      for (var i = 0; i < 600; i++) {
        bot.update(s);
        s.update(1 / 120);
      }
      final saved = s.challenge.capture();
      s.pause();
      tick(s, 1);
      expect(s.challenge.capture().random, saved.random);
      expect(s.challenge.capture().nextTime, saved.nextTime);
      s.resume();
      fatal(s);
      expect(s.rewind.revision, 1);
      expect(s.state, RunState.playing);
      expect(s.challenge.serial, lessThanOrEqualTo(saved.serial));
      grant(s, PowerUpType.boost, id: 9100);
      final count = s.challenge.spawned;
      tick(s, 1);
      expect(s.challenge.spawned, count);
      expect(s.state, RunState.playing);
      expect(s.challenge.pattern, isNull);
      s.reset();
      expect(s.challenge.serial, 1000000);
      expect(s.challenge.pattern, isNull);
      expect(s.timeline.allObstacles, isEmpty);
      expect(s.collectibles.shards, isEmpty);
      expect(s.challenge.tokens, GameBalance.challenges.shardBurst);
    },
  );
  test(
    'challenge RNG and wave identity replay exactly from detached snapshot',
    () {
      final a = ChallengeDirector(GameBalance.challenges, const RunnerConfig());
      final p = RunnerMovement(const MovementConfig())..runSpeed = 24;
      a.pattern = ChallengePattern.switchJumpSlide;
      a.nextTime = 0;
      a.update(
        time: 1,
        distance: 1600,
        era: EraType.cyber,
        player: p,
        primary: [],
        alternate: [],
        shiftReady: true,
        broken: false,
        portalDistance: 99999,
        blocked: false,
        admit: (_) => true,
      );
      final saved = a.capture();
      final b = ChallengeDirector(GameBalance.challenges, const RunnerConfig())
        ..restore(saved);
      String stream(ChallengeDirector d) {
        final result = <String>[];
        for (var i = 1; i < 30; i++) {
          final plan = d.update(
            time: 1 + i * 6,
            distance: 1600 + i * 80,
            era: EraType.cyber,
            player: p,
            primary: [],
            alternate: [],
            shiftReady: true,
            broken: i > 20,
            portalDistance: 99999,
            blocked: false,
            admit: (_) => true,
          );
          result.add(
            '${plan?.pattern}:${plan?.obstacles.map((o) => "${o.id}:${o.lane}:${o.definition?.id}").join(",")}',
          );
        }
        return result.join('|');
      }

      expect(stream(a), stream(b));
      expect(saved.serial, 1000002);
    },
  );
  test(
    'default Phase D run crosses actual portals while reactive driver continues and events cancel',
    () {
      final s = RunnerSession(
        challengeConfig: GameBalance.challenges,
        collectibleConfig: GameBalance.collectibles,
        portalConfig: const PortalConfig(
          firstPortalDistance: 200,
          minDistanceBetweenPortals: 300,
          maxDistanceBetweenPortals: 300,
        ),
      );
      final bot = ReactiveDriver(useShift: true);
      var previous = 0;
      for (var i = 0; i < 120 * 120; i++) {
        bot.update(s);
        s.update(1 / 120);
        expect(s.state, isNot(RunState.gameOver));
        if (s.state == RunState.transitioning) {
          expect(s.challenge.event, isNull);
          expect(s.timeline.allObstacles, isEmpty);
        }
        if (s.portals.entries > previous) {
          previous = s.portals.entries;
          expect(s.distance, greaterThan(200));
        }
      }
      expect(s.portals.entries, greaterThanOrEqualTo(4));
      expect(s.distance, greaterThan(1500));
      expect(s.movement.runSpeed, 24);
    },
  );
}
