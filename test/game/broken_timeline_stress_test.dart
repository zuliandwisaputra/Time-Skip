import 'package:time_skip/features/game/challenges/challenge_config.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_skip/features/game/components/environment/broken_timeline_component.dart';
import 'package:time_skip/features/game/components/obstacle_component.dart';
import 'package:time_skip/features/game/models/era_type.dart';
import 'package:time_skip/features/game/models/game_event.dart';
import 'package:time_skip/features/game/models/portal_config.dart';
import 'package:time_skip/features/game/models/power_up_config.dart';
import 'package:time_skip/features/game/models/power_up_type.dart';
import 'package:time_skip/features/game/models/run_state.dart';
import 'package:time_skip/features/game/models/timeline_variant.dart';
import 'package:time_skip/features/game/presentation/game_screen.dart';
import 'package:time_skip/features/game/time_skip_game.dart';
import 'package:time_skip/features/objectives/objective_state.dart';
import 'package:time_skip/features/objectives/run_objective_tracker.dart';
import 'power_up_system_test.dart' show grant, fatal;

typedef Outcome = ({
  double distance,
  double broken,
  int shards,
  int bonus,
  int shifts,
  int portals,
  int rewinds,
  int peakRoots,
  int peakModels,
  int peakLedger,
  int events,
});
const stressSeconds = int.fromEnvironment('STRESS_SECONDS', defaultValue: 600);
void main() {
  testWidgets(
    '$stressSeconds seconds at 30/60/120 FPS: mixed era, shifts, portals, powers, rewind and bounded Flame scene',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final results = <Outcome>[];
      for (final fps in [30, 60, 120]) {
        final game = TimeSkipGame(
          // Preserve the legacy common-empty-lane regression. Phase D has its
          // own reactive multi-action 600-second scene stress test.
          challengeConfig: const ChallengeConfig(),
          portalConfig: const PortalConfig(
            firstPortalDistance: 400,
            minDistanceBetweenPortals: 400,
            maxDistanceBetweenPortals: 600,
          ),
          powerUpConfig: const PowerUpConfig(spawnChance: 0),
        );
        await tester.pumpWidget(
          MaterialApp(
            home: GameScreen(key: ValueKey(fps), game: game),
          ),
        );
        await tester.pump();
        await tester.runAsync(() => game.loaded);
        await tester.pump();
        final s = game.session;
        game.runAgain();
        final tracker = RunObjectiveTracker(ObjectiveState());
        var events = 0, progressTicks = 0;
        s.events.listener = (e) {
          events++;
          if (e.type == GameEventType.progress) progressTicks++;
          tracker.consume(e);
        };
        TimelineObstacleSet? approaching;
        double reaction = 0;
        var rewound = false;
        int? pendingPower;
        var peakRoots = 0, peakModels = 0, peakLedger = 0;
        final mixed = <EraType>{};
        var maxShards = 0;
        for (var frame = 0; frame < fps * stressSeconds; frame++) {
          if (frame % (fps ~/ 30) == 0 && s.state == RunState.playing) {
            final pending = s.timeline.groups
                .where((g) => g.primary.first.distanceAhead >= -1)
                .toList();
            final nearest = pending.isEmpty ? null : pending.first;
            if (!identical(nearest, approaching)) {
              approaching = nearest;
              reaction = .45;
            }
            reaction -= 1 / 30;
            int? lane = s.portals.portal?.lane;
            if (lane == null && approaching != null && reaction <= 0) {
              lane = [
                0,
                1,
                2,
              ].firstWhere((l) => !approaching!.all.any((o) => o.lane == l));
            }
            if (lane != null && !s.movement.isChangingLane) {
              if (s.movement.targetLane < lane) s.movement.moveRight();
              if (s.movement.targetLane > lane) s.movement.moveLeft();
            }
            if (!rewound &&
                frame >= fps * 400 &&
                !s.movement.isChangingLane &&
                !s.powerUps.protected &&
                !s.portals.protects(s.distance) &&
                s.rewind.buffer.select(s.timeAlive + 1 / 120, s.era.current) !=
                    null) {
              grant(s, PowerUpType.rewind, id: 99000);
              final old = s.timeline.allObstacles.toList(),
                  banked = s.collectedShards;
              fatal(s);
              expect(s.rewind.revision, 1);
              expect(s.broken.active, true);
              expect(s.collectedShards, banked);
              expect(old.every((o) => !o.active), true);
              rewound = true;
              approaching = null;
            }
          }
          if (frame % (fps * 2) == 0 && s.state == RunState.playing) {
            while (!s.energy.canShift) {
              s.energy.restorePickup();
            }
            s.requestTimeShift();
          }
          if (frame % (fps * 60) == 0) pendingPower = frame ~/ fps;
          // The fixture uses real pickup collision. Defer grants while crossing
          // lanes, exactly as production pickup placement reserves stable routes.
          if (pendingPower != null &&
              frame % (fps ~/ 30) == 0 &&
              s.state == RunState.playing &&
              !s.movement.isChangingLane) {
            grant(s, PowerUpType.magnet, id: 10000 + pendingPower);
            grant(s, PowerUpType.boost, id: 20000 + pendingPower);
            pendingPower = null;
          }
          game.update(1 / fps);
          expect(
            s.state,
            isNot(RunState.gameOver),
            reason: '$fps FPS frame $frame distance ${s.distance}',
          );
          expect(s.collectedShards, greaterThanOrEqualTo(maxShards));
          maxShards = s.collectedShards;
          for (final group in s.timeline.groups) {
            expect(
              [0, 1, 2].any((l) => !group.all.any((o) => o.lane == l)),
              true,
            );
            for (final o in group.all) {
              expect(o.definition!.behavior, o.type);
              if (s.broken.active) mixed.add(o.definition!.era);
            }
          }
          final plan = s.spawner.lastPlan;
          if (plan != null) {
            expect(
              plan.minimumLeadTime,
              greaterThanOrEqualTo(plan.requiredLeadTime),
            );
          }
          final models =
              s.timeline.allObstacles.length +
              s.collectibles.shards.length +
              s.energyPickups.pickups.length +
              s.powerUpPickups.pickups.length;
          peakModels = math.max(peakModels, models);
          peakLedger = math.max(peakLedger, s.rewards.length);
          peakRoots = math.max(peakRoots, game.children.length);
          expect(s.rewind.buffer.length, lessThanOrEqualTo(51));
          if (frame % fps == 0) {
            await tester.pump();
            expect(
              game.children.whereType<BrokenTimelineComponent>(),
              hasLength(1),
            );
            for (final presenter
                in game.children.whereType<ObstacleComponent>().where(
                  (c) => c.presented && c.data.active,
                )) {
              expect(
                s.obstacles,
                contains(same(presenter.data)),
                reason: 'no stale collider presenter',
              );
            }
          }
        }
        expect(s.distance, greaterThan(10000));
        expect(s.broken.distance, greaterThan(5000));
        expect(mixed, EraType.values.toSet());
        expect(s.totalTimeShifts, greaterThan(200));
        expect(s.portals.entries, greaterThan(15));
        expect(s.powerUps.rewindsUsed, 1);
        expect(s.metrics.powers, {'magnet', 'boost', 'rewind'});
        expect(s.metrics.combo, true);
        expect(s.collectedShards, greaterThan(100));
        expect(s.metrics.brokenEntries, 1);
        expect(s.broken.shardBonus, (s.broken.shards * .25).floor());
        expect(peakModels, lessThan(40));
        expect(peakRoots, lessThan(55));
        expect(peakLedger, lessThan(45));
        expect(progressTicks, lessThanOrEqualTo(stressSeconds));
        expect(events, lessThan(fps * stressSeconds ~/ 10));
        results.add((
          distance: s.distance,
          broken: s.broken.distance,
          shards: s.collectedShards,
          bonus: s.broken.shardBonus,
          shifts: s.totalTimeShifts,
          portals: s.portals.entries,
          rewinds: s.powerUps.rewindsUsed,
          peakRoots: peakRoots,
          peakModels: peakModels,
          peakLedger: peakLedger,
          events: events,
        ));
        // ignore: avoid_print
        print(
          'Broken $fps FPS / $stressSeconds s: ${results.last}; progressEvents=$progressTicks',
        );
        game.session.events.listener = null;
        game.goHome();
        await tester.pump();
        expect(s.broken.active, false);
        expect(s.broken.distance, 0);
        expect(tester.takeException(), isNull);
      }
      for (final r in results.skip(1)) {
        expect(r.distance, closeTo(results.first.distance, 1e-7));
        expect(r.broken, closeTo(results.first.broken, 1e-7));
        expect(
          (r.shards, r.bonus, r.shifts, r.portals, r.rewinds),
          (
            results.first.shards,
            results.first.bonus,
            results.first.shifts,
            results.first.portals,
            results.first.rewinds,
          ),
        );
      }
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    },
  );
}
