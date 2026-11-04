import 'package:time_skip/features/game/models/power_up_config.dart';
import 'package:time_skip/features/game/models/portal_config.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_skip/features/game/models/collectible_data.dart';
import 'package:time_skip/features/game/models/run_state.dart';
import 'package:time_skip/features/game/models/era_type.dart';
import 'package:time_skip/features/game/models/timeline_state.dart';
import 'package:time_skip/features/game/models/timeline_variant.dart';
import 'package:time_skip/features/game/systems/runner_session.dart';

({
  double distance,
  int shifts,
  int shards,
  double energy,
  int peakGroups,
  int peakShards,
  int peakEnergy,
})
stress(int fps, {EraType initialEra = EraType.prehistoric}) {
  final session = RunnerSession(
    initialEra: initialEra,
    portalConfig: const PortalConfig(enabled: false),
    powerUpConfig: const PowerUpConfig(enabled: false),
  );
  TimelineObstacleSet? approaching;
  var reaction = 0.0;
  var peakGroups = 0;
  var peakShards = 0;
  var peakEnergy = 0;
  final identities = <String, CollectibleData>{};
  final interval = (fps * 1.6).round();
  for (var frame = 0; frame < interval * 300; frame++) {
    // Identical input timestamps across render rates: decisions at 30 Hz,
    // while the session independently runs its 120 Hz simulation substeps.
    if (frame % (fps ~/ 30) == 0) {
      final pending = session.timeline.groups
          .where((g) => g.primary.first.distanceAhead >= -1)
          .toList();
      final nearest = pending.isEmpty ? null : pending.first;
      if (!identical(nearest, approaching)) {
        approaching = nearest;
        reaction = 0.45;
      }
      if (approaching != null) {
        reaction -= 1 / 30;
        final occupied = approaching.all.map((o) => o.lane).toSet();
        final safeLane = [
          0,
          1,
          2,
        ].firstWhere((lane) => !occupied.contains(lane));
        if (reaction <= 0 && !session.movement.isChangingLane) {
          if (session.movement.targetLane < safeLane) {
            session.movement.moveRight();
          }
          if (session.movement.targetLane > safeLane) {
            session.movement.moveLeft();
          }
        }
      }
    }
    if (frame % interval == 0) {
      // Controlled resource refill funds stress coverage at the default cost.
      // Production has no regeneration; real world pickups are tested separately.
      while (!session.energy.canShift) {
        session.energy.restorePickup();
      }
      final before = session.energy.value;
      expect(
        session.requestTimeShift(),
        isTrue,
        reason: '$fps FPS, frame $frame',
      );
      expect(session.requestTimeShift(), isFalse);
      expect(session.energy.value, before); // Input has not committed yet.
    }
    session.update(1 / fps);
    expect(session.state, RunState.playing, reason: '$fps FPS, frame $frame');
    expect(session.energy.value, inInclusiveRange(0, 100));
    if (session.timeline.groups.length > peakGroups) {
      peakGroups = session.timeline.groups.length;
    }
    if (session.collectibles.shards.length > peakShards) {
      peakShards = session.collectibles.shards.length;
    }
    if (session.energyPickups.pickups.length > peakEnergy) {
      peakEnergy = session.energyPickups.pickups.length;
    }
    for (final item in [
      ...session.collectibles.shards,
      ...session.energyPickups.pickups,
    ]) {
      final key = '${item.type.name}:${item.id}';
      if (identities.containsKey(key)) {
        expect(identical(identities[key], item), isTrue);
      } else {
        identities[key] = item;
      }
      expect(item.active && !item.collected, isTrue);
      for (final obstacle in session.timeline.allObstacles) {
        if (obstacle.active && obstacle.lane == item.lane) {
          expect(
            (obstacle.distanceAhead - item.distanceAhead).abs(),
            greaterThan(obstacle.hitbox.depth / 2 + item.halfExtent),
          );
        }
      }
    }
    if (frame % (interval * 50) == 0) {
      session.pause();
      final cooldown = session.timeShift.cooldownRemaining;
      final energy = session.energy.value;
      final timeline = session.timeline.state;
      expect(session.requestTimeShift(), isFalse);
      session.update(30);
      expect(session.timeShift.cooldownRemaining, cooldown);
      expect(session.energy.value, energy);
      expect(session.timeline.state, timeline);
      session.resume();
    }
  }
  expect(session.timeShift.activationCount, 300);
  expect(session.timeline.state, TimelineState.primary);
  expect(session.movement.runSpeed, 24);
  expect(session.collectedShards, greaterThan(0));
  expect(peakGroups, lessThanOrEqualTo(4));
  expect(peakShards, lessThanOrEqualTo(15));
  expect(peakEnergy, lessThanOrEqualTo(3));
  return (
    distance: session.distance,
    shifts: session.timeShift.activationCount,
    shards: session.collectedShards,
    energy: session.energy.value,
    peakGroups: peakGroups,
    peakShards: peakShards,
    peakEnergy: peakEnergy,
  );
}

void main() {
  test(
    '900 shifts across 30/60/120 FPS preserve simulation and bounded objects',
    () {
      final results = [
        for (final fps in [30, 60, 120]) stress(fps),
      ];
      for (final result in results.skip(1)) {
        expect(result.distance, closeTo(results.first.distance, 1e-7));
        expect(result.shifts, results.first.shifts);
        expect(result.shards, results.first.shards);
        expect(result.energy, results.first.energy);
      }
      // Recorded by the expanded test reporter for the implementation report.
      for (var i = 0; i < results.length; i++) {
        // ignore: avoid_print
        print('Stress ${[30, 60, 120][i]} FPS: ${results[i]}');
      }
    },
  );
}
