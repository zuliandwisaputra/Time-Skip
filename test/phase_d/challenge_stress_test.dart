import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_skip/config/game_balance.dart';
import 'package:time_skip/features/game/challenges/challenge_pattern.dart';
import 'package:time_skip/features/game/models/era_type.dart';
import 'package:time_skip/features/game/models/portal_config.dart';
import 'package:time_skip/features/game/models/power_up_config.dart';
import 'package:time_skip/features/game/models/run_state.dart';
import 'package:time_skip/features/game/models/runner_config.dart';
import 'package:time_skip/features/game/models/timeline_state.dart';
import 'package:time_skip/features/game/systems/runner_session.dart';
import 'reactive_driver.dart';

void main() {
  test(
    'delayed reactive players survive five bands, seeds, lanes, timelines and empty/cooldown energy at 30/60/120 Hz',
    () {
      final records = <Map<String, Object>>[];
      final kinds = <String>{}, events = <ChallengeEvent>{};
      for (final fps in [30, 60, 120]) {
        for (final seed in [17, 73, 211, 42]) {
          for (final start in [0.0, 500.0, 1500.0, 3000.0, 5000.0]) {
            final era = EraType.values[seed % 3];
            final s = RunnerSession(
              challengeConfig: GameBalance.challenges,
              config: RunnerConfig(spawnSeed: seed),
              initialEra: era,
              collectibleConfig: GameBalance.collectibles,
              powerUpConfig: const PowerUpConfig(spawnChance: 0),
              portalConfig: const PortalConfig(enabled: false),
            );
            s.distance = start;
            if (seed.isOdd) {
              s.timeline.clearWorld(target: TimelineState.alternate);
            }
            if (seed == 73) {
              s.movement.moveLeft();
              s.movement.update(.08);
            }
            if (seed == 211) {
              s.movement.moveRight();
              s.movement.update(.12);
            }
            final bot = ReactiveDriver(
              greedy: seed == 73,
              useShift: seed == 211,
              latency: .6,
            );
            var peak = 0, snapshots = 0;
            for (var frame = 0; frame < fps * 90; frame++) {
              if (seed == 17) s.energy.restore(0);
              if (seed == 73) s.timeShift.cooldownRemaining = 1;
              bot.update(s);
              s.update(1 / fps);
              if (s.challenge.lastPlan?.pattern case final p?) kinds.add(p);
              if (s.challenge.event case final e?) events.add(e);
              peak = peak > s.timeline.allObstacles.length
                  ? peak
                  : s.timeline.allObstacles.length;
              snapshots = snapshots > s.rewind.buffer.length
                  ? snapshots
                  : s.rewind.buffer.length;
              expect(
                s.state,
                RunState.playing,
                reason:
                    'fps=$fps seed=$seed start=$start era=$era t=${s.timeAlive} x=${s.movement.lanePosition} action=${s.movement.state} bot=${bot.target}/${bot.action} hazards=${s.obstacles.map((o) => "${o.challengePattern}:${o.lane}/${o.visualLane.toStringAsFixed(1)}:${o.distanceAhead.toStringAsFixed(1)}:${o.type}").join(",")}',
              );
            }
            expect(s.challenge.spawned, greaterThan(5));
            expect(peak, lessThanOrEqualTo(18));
            expect(snapshots, lessThanOrEqualTo(52));
            expect(s.collectibles.shards.length, lessThanOrEqualTo(96));
            records.add({
              'fps': fps,
              'seed': seed,
              'start': start,
              'distance': s.distance - start,
              'shards': s.collectedShards,
              'rows': s.challenge.spawned,
              'rejected': s.challenge.rejected,
              'peakObstacles': peak,
              'peakSnapshots': snapshots,
            });
          }
        }
      }
      for (final seed in [17, 73, 211, 42]) {
        for (final start in [0.0, 500.0, 1500.0, 3000.0, 5000.0]) {
          final cases = records
              .where((r) => r['seed'] == seed && r['start'] == start)
              .toList();
          expect(cases.map((r) => r['rows']).toSet(), hasLength(1));
          expect(cases.map((r) => r['shards']).toSet(), hasLength(1));
          for (final r in cases) {
            expect(
              r['distance'],
              closeTo(cases.first['distance'] as double, 1e-7),
            );
          }
        }
      }
      expect(kinds.length, greaterThanOrEqualTo(8));
      expect(events, isNotEmpty);
      File('/tmp/phase-d-stress.json').writeAsStringSync(
        const JsonEncoder.withIndent('  ').convert({
          'runs': records,
          'patterns': kinds.toList(),
          'events': events.map((e) => e.name).toList(),
        }),
      );
      // ignore: avoid_print
      print(
        'Phase D: ${records.length} reactive runs, ${kinds.length} patterns, ${events.length} events.',
      );
    },
  );
  test(
    'safe, greedy and effective Magnet reward audit uses live observed choices and finite budget',
    () {
      final audit = <Map<String, Object>>[];
      for (final strategy in ['safe', 'greedy', 'magnet']) {
        for (final seed in [17, 73, 211]) {
          final s = RunnerSession(
            challengeConfig: GameBalance.challenges,
            config: RunnerConfig(spawnSeed: seed),
            initialEra: EraType.cyber,
            collectibleConfig: GameBalance.collectibles,
            powerUpConfig: const PowerUpConfig(spawnChance: 0),
            portalConfig: const PortalConfig(enabled: false),
          );
          s.distance = 1500;
          final bot = ReactiveDriver(
            greedy: strategy != 'safe',
            magnet: strategy == 'magnet',
          );
          for (
            var frame = 0;
            frame < 120 * 180 && s.state == RunState.playing;
            frame++
          ) {
            bot.update(s);
            s.update(1 / 120);
          }
          expect(
            s.state,
            RunState.playing,
            reason: 'audit $strategy seed $seed',
          );
          expect(
            s.collectedShards,
            lessThanOrEqualTo(
              (GameBalance.challenges.shardBurst +
                      GameBalance.challenges.shardsPerMinute * s.timeAlive / 60)
                  .ceil(),
            ),
          );
          audit.add({
            'strategy': strategy,
            'seed': seed,
            'seconds': s.timeAlive,
            'distance': s.distance - 1500,
            'shards': s.collectedShards,
            'perMinute': s.collectedShards * 60 / s.timeAlive,
            'rows': s.challenge.spawned,
          });
        }
      }
      File(
        '/tmp/phase-d-reward-audit.json',
      ).writeAsStringSync(const JsonEncoder.withIndent('  ').convert(audit));
      // ignore: avoid_print
      print('Phase D reward audit: $audit');
    },
  );
}
