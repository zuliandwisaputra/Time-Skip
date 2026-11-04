import 'package:time_skip/features/game/models/broken_timeline_config.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_skip/features/game/models/collectible_data.dart';
import 'package:time_skip/features/game/models/era_type.dart';
import 'package:time_skip/features/game/models/portal_config.dart';
import 'package:time_skip/features/game/models/run_state.dart';
import 'package:time_skip/features/game/models/timeline_state.dart';
import 'package:time_skip/features/game/models/timeline_variant.dart';
import 'package:time_skip/features/game/systems/runner_session.dart';

({
  double distance,
  int score,
  int shards,
  double energy,
  int entries,
  int shifts,
  int peakGroups,
  int peakShards,
  int peakOrbs,
  List<EraType> sequence,
})
portalStress(int fps) {
  const config = PortalConfig(
    firstPortalDistance: 40,
    minDistanceBetweenPortals: 90,
    maxDistanceBetweenPortals: 130,
  );
  final s = RunnerSession(
    portalConfig: config,
    brokenConfig: const BrokenTimelineConfig(enabled: false),
  );
  TimelineObstacleSet? approaching;
  var reaction = 0.0;
  final sequence = <EraType>[];
  final identities = <String, CollectibleData>{};
  var revision = s.era.revision;
  var peakGroups = 0;
  var peakShards = 0;
  var peakOrbs = 0;
  (double, int, double)? frozen;
  for (var frame = 0; frame < fps * 1200; frame++) {
    if (frame % (fps ~/ 30) == 0 && s.state == RunState.playing) {
      final pending = s.timeline.groups
          .where((g) => g.primary.first.distanceAhead >= -1)
          .toList();
      final nearest = pending.isEmpty ? null : pending.first;
      if (!identical(nearest, approaching)) {
        approaching = nearest;
        reaction = 0.45;
      }
      reaction -= 1 / 30;
      int? lane = s.portals.portal?.lane;
      if (lane == null && approaching != null && reaction <= 0) {
        final blocked = approaching.all.map((o) => o.lane).toSet();
        lane = [0, 1, 2].firstWhere((l) => !blocked.contains(l));
      }
      if (lane != null && !s.movement.isChangingLane) {
        if (s.movement.targetLane < lane) s.movement.moveRight();
        if (s.movement.targetLane > lane) s.movement.moveLeft();
      }
    }
    if (frame % (fps * 2) == 0 && s.state == RunState.playing) {
      // Controlled refill funds long stress; production still has no regeneration.
      while (!s.energy.canShift) {
        s.energy.restorePickup();
      }
      s.requestTimeShift();
    }
    if (frame % (fps * 30) == 0) {
      final state = s.state;
      final snapshot = (
        s.distance,
        s.transition.elapsed,
        s.portals.nextPortalDistance,
        s.energy.value,
      );
      s.pause();
      s.update(60);
      s.resume();
      expect(s.state, state);
      expect((
        s.distance,
        s.transition.elapsed,
        s.portals.nextPortalDistance,
        s.energy.value,
      ), snapshot);
    }
    s.update(1 / fps);
    expect(s.state, isNot(RunState.gameOver), reason: '$fps FPS frame $frame');
    if (s.state == RunState.transitioning) {
      frozen ??= (s.distance, s.collectedShards, s.energy.value);
      expect((s.distance, s.collectedShards, s.energy.value), frozen);
      expect(s.timeline.groups, isEmpty);
      expect(s.requestTimeShift(), isFalse);
    } else {
      frozen = null;
    }
    if (s.era.revision != revision) {
      revision = s.era.revision;
      sequence.add(s.era.current);
      expect(s.era.current, config.eraSequence[sequence.length % 3]);
      expect(s.timeline.state, TimelineState.primary);
    }
    for (final o in s.timeline.allObstacles) {
      expect(o.definition!.era, s.era.current);
    }
    for (final item in [...s.collectibles.shards, ...s.energyPickups.pickups]) {
      final key = '${item.type.name}:${item.id}';
      if (identities.containsKey(key)) {
        expect(identities[key], same(item));
      } else {
        identities[key] = item;
      }
      expect(item.active && !item.collected, isTrue);
    }
    if (s.timeline.groups.length > peakGroups) {
      peakGroups = s.timeline.groups.length;
    }
    if (s.collectibles.shards.length > peakShards) {
      peakShards = s.collectibles.shards.length;
    }
    if (s.energyPickups.pickups.length > peakOrbs) {
      peakOrbs = s.energyPickups.pickups.length;
    }
    expect(s.energy.value, inInclusiveRange(0, 100));
    expect(s.score, s.scoreManager.calculate(s.distance));
  }
  expect(s.portals.entries, greaterThanOrEqualTo(100));
  expect(sequence.length, greaterThanOrEqualTo(100));
  expect(s.collectedShards, greaterThan(0));
  expect(s.timeShift.activationCount, greaterThan(100));
  expect(peakGroups, lessThanOrEqualTo(4));
  expect(peakShards, lessThanOrEqualTo(15));
  expect(peakOrbs, lessThanOrEqualTo(3));
  expect(s.era.selected, EraType.prehistoric);
  return (
    distance: s.distance,
    score: s.score,
    shards: s.collectedShards,
    energy: s.energy.value,
    entries: s.portals.entries,
    shifts: s.timeShift.activationCount,
    peakGroups: peakGroups,
    peakShards: peakShards,
    peakOrbs: peakOrbs,
    sequence: sequence,
  );
}

void main() {
  test(
    'hundreds of seamless era transitions are deterministic at 30/60/120 FPS',
    () {
      final results = [
        for (final fps in [30, 60, 120]) portalStress(fps),
      ];
      for (final result in results.skip(1)) {
        expect(result.distance, closeTo(results.first.distance, 1e-7));
        expect(result.score, results.first.score);
        expect(result.shards, results.first.shards);
        expect(result.energy, results.first.energy);
        expect(result.entries, results.first.entries);
        expect(result.shifts, results.first.shifts);
        expect(result.sequence, results.first.sequence);
      }
      for (var i = 0; i < results.length; i++) {
        final r = results[i];
        // ignore: avoid_print
        print(
          'Portal ${[30, 60, 120][i]} FPS: entries=${r.entries}, commits=${r.sequence.length}, distance=${r.distance}, score=${r.score}, shards=${r.shards}, energy=${r.energy}, shifts=${r.shifts}, peak=${r.peakGroups}/${r.peakShards}/${r.peakOrbs}',
        );
      }
    },
  );
}
