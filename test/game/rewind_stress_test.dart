import 'package:flutter_test/flutter_test.dart';
import 'package:time_skip/features/game/models/era_type.dart';
import 'package:time_skip/features/game/models/power_up_config.dart';
import 'package:time_skip/features/game/models/power_up_type.dart';
import 'package:time_skip/features/game/models/run_state.dart';
import 'package:time_skip/features/game/models/timeline_variant.dart';
import 'package:time_skip/features/game/systems/runner_session.dart';
import 'power_up_system_test.dart' show quiet, grant, tick, fatal, trail;
import 'portal_system_test.dart' show barrier;

typedef Outcome = ({
  double distance,
  double energy,
  int score,
  int shards,
  int lane,
  int timeline,
  double cooldown,
  double magnet,
  int ledger,
  int entities,
});

(List<Outcome>, int, int, int) stressRewind(int fps) {
  final results = <Outcome>[];
  var peakBuffer = 0, peakLedger = 0, peakModels = 0;
  for (var scenario = 0; scenario < 100; scenario++) {
    final s = quiet(
      era: EraType.values[scenario % 3],
      powers: const PowerUpConfig(
        spawnChance: 0,
        boostDuration: .6,
        magnetDuration: 8,
      ),
    );
    grant(s, PowerUpType.rewind);
    grant(s, PowerUpType.magnet, id: 9001);
    if (scenario.isEven) grant(s, PowerUpType.boost, id: 9002);
    final shards = trail(s);
    s.energyPickups.spawnForTrail(shards, s.movement, [], shards);
    final far = barrier(scenario % 3, 220);
    s.timeline.add(
      TimelineObstacleSet(primary: [far], alternate: [far.copy()]),
    );
    for (var frame = 0; frame < fps * 6; frame++) {
      if (frame == (fps * 2.8).round()) {
        if (scenario % 3 == 0) s.movement.jump();
        if (scenario % 3 == 1) s.movement.slide();
        scenario.isEven ? s.movement.moveLeft() : s.movement.moveRight();
        s.requestTimeShift();
      }
      if (frame == fps * 4) {
        final frozen = (
          s.timeAlive,
          s.distance,
          s.powerUps.state,
          s.rewind.buffer.length,
        );
        s.pause();
        s.update(60);
        s.resume();
        expect((
          s.timeAlive,
          s.distance,
          s.powerUps.state,
          s.rewind.buffer.length,
        ), frozen);
      }
      s.update(1 / fps);
      expect(s.state, RunState.playing);
      peakBuffer = s.rewind.buffer.length > peakBuffer
          ? s.rewind.buffer.length
          : peakBuffer;
      peakLedger = s.rewards.length > peakLedger
          ? s.rewards.length
          : peakLedger;
      final models =
          s.timeline.allObstacles.length +
          s.collectibles.shards.length +
          s.energyPickups.pickups.length +
          s.powerUpPickups.pickups.length;
      peakModels = models > peakModels ? models : peakModels;
    }
    final before = s.timeAlive, banked = s.collectedShards;
    final old = s.timeline.allObstacles.toList();
    final snapshot = s.rewind.buffer.select(
      s.timeAlive + 1 / 120,
      s.era.current,
    )!;
    fatal(s);
    expect(s.rewind.revision, 1);
    expect(s.powerUps.rewindsUsed, 1);
    expect(before - s.timeAlive, closeTo(3, .11));
    expect(s.distance, snapshot.distance);
    expect(s.movement.capture(), snapshot.movement);
    expect(s.timeline.state, snapshot.timeline.state);
    expect(s.energy.value, snapshot.energy);
    expect(s.collectedShards, banked);
    expect(s.result, isNull);
    expect(old.every((o) => !o.active), isTrue);
    expect(s.rewind.buffer.length, 0);
    tick(s, 2, fps: fps);
    expect(s.state, RunState.playing);
    expect(s.collectedShards, banked);
    results.add((
      distance: s.distance,
      energy: s.energy.value,
      score: s.score,
      shards: s.collectedShards,
      lane: s.movement.targetLane,
      timeline: s.timeline.state.index,
      cooldown: s.timeShift.cooldownRemaining,
      magnet: s.powerUps.magnetRemaining,
      ledger: s.rewards.length,
      entities:
          s.timeline.allObstacles.length +
          s.collectibles.shards.length +
          s.energyPickups.pickups.length,
    ));
    fatal(s);
    expect(s.state, RunState.gameOver);
    expect(s.rewind.buffer.length, 0);
    expect(s.rewards.length, 0);
    s.reset();
    expect(s.rewind.buffer.length, 0);
    expect(s.powerUps.rewindsUsed, 0);
  }
  expect(peakBuffer, lessThanOrEqualTo(51));
  expect(peakLedger, lessThanOrEqualTo(12));
  expect(peakModels, lessThanOrEqualTo(10));
  return (results, peakBuffer, peakLedger, peakModels);
}

void main() {
  test(
    '100 snapshot/restore scenarios per FPS stay deterministic with bounded state',
    () {
      final runs = [
        for (final fps in [30, 60, 120]) stressRewind(fps),
      ];
      for (final run in runs.skip(1)) {
        for (var i = 0; i < 100; i++) {
          final a = runs.first.$1[i], b = run.$1[i];
          expect(b.distance, closeTo(a.distance, 1e-8));
          expect(b.energy, a.energy);
          expect(b.score, a.score);
          expect(b.shards, a.shards);
          expect(b.lane, a.lane);
          expect(b.timeline, a.timeline);
          expect(b.cooldown, closeTo(a.cooldown, 1e-8));
          expect(b.magnet, closeTo(a.magnet, 1e-8));
          expect(b.ledger, a.ledger);
          expect(b.entities, a.entities);
        }
      }
      for (var i = 0; i < runs.length; i++) {
        final run = runs[i];
        // ignore: avoid_print
        print(
          'Rewind ${[30, 60, 120][i]} FPS: scenarios=100, restores=100, peakSnapshots=${run.$2}, peakLedger=${run.$3}, peakModels=${run.$4}, totalDistance=${run.$1.fold(0.0, (sum, s) => sum + s.distance)}, totalShards=${run.$1.fold(0, (sum, s) => sum + s.shards)}',
        );
      }
    },
  );
  test('reward tombstones stay bounded over a long real spawn run', () {
    final s = RunnerSession();
    var peak = 0, count = 0;
    for (var frame = 0; frame < 120 * 300; frame++) {
      if (frame % 4 == 0) {
        final groups = s.timeline.groups
            .where((g) => g.primary.first.distanceAhead >= -1)
            .toList();
        final lane =
            s.portals.portal?.lane ??
            (groups.isEmpty
                ? null
                : [0, 1, 2].firstWhere(
                    (l) => !groups.first.all.any((o) => o.lane == l),
                  ));
        if (lane != null && !s.movement.isChangingLane) {
          if (s.movement.targetLane < lane) s.movement.moveRight();
          if (s.movement.targetLane > lane) s.movement.moveLeft();
        }
      }
      s.update(1 / 120);
      expect(s.state, isNot(RunState.gameOver));
      if (s.rewards.length > peak) peak = s.rewards.length;
      count = s.collectedShards;
      expect(s.rewind.buffer.length, lessThanOrEqualTo(51));
    }
    expect(count, greaterThan(100));
    expect(s.powerUpPickups.capture().nextId, greaterThan(0));
    expect(peak, lessThan(40));
    // ignore: avoid_print
    print(
      'Long-run ledger: 300 seconds, shards=$count, peakTombstones=$peak, snapshots=${s.rewind.buffer.length}, spawnedPowers=${s.powerUpPickups.capture().nextId}',
    );
  });
}
