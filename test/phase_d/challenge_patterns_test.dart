import 'package:time_skip/features/game/models/obstacle_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_skip/config/game_balance.dart';
import 'package:time_skip/features/game/challenges/challenge_config.dart';
import 'package:time_skip/features/game/challenges/challenge_director.dart';
import 'package:time_skip/features/game/challenges/challenge_pattern.dart';
import 'package:time_skip/features/game/challenges/route_validator.dart';
import 'package:time_skip/features/game/challenges/challenge_obstacles.dart';
import 'package:time_skip/features/game/models/era_type.dart';
import 'package:time_skip/features/game/models/obstacle_type.dart';
import 'package:time_skip/features/game/models/movement_config.dart';
import 'package:time_skip/features/game/models/runner_config.dart';
import 'package:time_skip/features/game/models/prehistoric_hazard_motion.dart';
import 'package:time_skip/features/game/models/city_hazard_motion.dart';
import 'package:time_skip/features/game/systems/collision_manager.dart';
import 'package:time_skip/features/game/systems/difficulty_manager.dart';
import 'package:time_skip/features/game/systems/runner_movement.dart';

void main() {
  test(
    'five distance bands retain old speeds and smoothly blend complexity',
    () {
      const difficulty = DifficultyManager(RunnerConfig(), 12);
      expect(
        [0, 500, 1500, 3000, 5000].map((d) => difficulty.at(d.toDouble()).band),
        DifficultyBand.values,
      );
      for (final boundary in [500.0, 1500.0, 3000.0, 5000.0]) {
        final a = GameBalance.challenges.at(boundary - .001),
            b = GameBalance.challenges.at(boundary + .001);
        expect((a.advanced - b.advanced).abs(), lessThan(.001));
        expect((a.dynamic - b.dynamic).abs(), lessThan(.001));
      }
      expect(difficulty.at(5000).speed, 24);
    },
  );
  for (final kind in ChallengePattern.values) {
    test(
      '$kind produces reachable A and B with energy-independent alternatives',
      () {
        for (final era in EraType.values) {
          final d = ChallengeDirector(
            GameBalance.challenges,
            const RunnerConfig(),
          );
          final p = RunnerMovement(const MovementConfig())..runSpeed = 24;
          d.pattern = kind;
          d.nextTime = 0;
          final count = ChallengePatterns.catalog[kind]!.length;
          var distance = 2000.0, time = 100.0;
          for (var row = 0; row < count; row++) {
            final plan = d.update(
              time: time,
              distance: distance,
              era: era,
              player: p,
              primary: [],
              alternate: [],
              shiftReady: false,
              broken: false,
              portalDistance: double.infinity,
              blocked: false,
              admit: (_) => true,
            );
            expect(plan, isNotNull, reason: '$kind $era row $row');
            expect(d.primaryRoute, isNotNull);
            expect(d.alternateRoute, isNotNull);
            expect(plan!.alternate!.map((o) => o.id), everyElement(isNegative));
            expect(plan.pattern, kind.name);
            distance += d.rowGap(p) + 1;
            time += 6;
          }
        }
      },
    );
  }
  test(
    'empty lane alone is insufficient with partial lane/action and late contact',
    () {
      const validator = RouteValidator(
        ChallengeConfig(enabled: true),
        RunnerConfig(),
      );
      final p = RunnerMovement(const MovementConfig())
        ..moveRight()
        ..update(.05)
        ..jump();
      final obstacles = [
        for (final lane in [1, 2])
          ChallengeObstacles.make(
            era: EraType.modern,
            type: ObstacleType.lane,
            id: lane,
            lane: lane,
            safeLane: 0,
            z: 3,
            runner: const RunnerConfig(),
            pattern: 'test',
          ),
      ];
      expect(validator.validate(p, obstacles), isNull);
      for (final o in obstacles) {
        o.distanceAhead = 55;
      }
      expect(validator.validate(p, obstacles), isNotNull);
    },
  );
  test(
    'moving dinosaur and falling rock sweep their actual lanes and heights after telegraph',
    () {
      final dino = PrehistoricHazardMotion(
        kind: PrehistoricHazardKind.dinosaur,
        sourceLane: 1,
        targetLane: 2,
      );
      expect(dino.warning, true);
      dino.step(1.6);
      expect(dino.progress, 0);
      dino.step(.325);
      expect(dino.lane, closeTo(1.5, 1e-9));
      final o = ChallengeObstacles.make(
        era: EraType.prehistoric,
        type: ObstacleType.lane,
        id: 1,
        lane: 2,
        safeLane: 0,
        z: 0,
        runner: const RunnerConfig(),
        pattern: 'moving',
        moving: true,
      );
      const collisions = CollisionManager(RunnerConfig(), 2);
      o.prehistoricMotion!.elapsed = 1.2;
      final x = o.visualLane;
      o.prehistoricMotion!.step(.65);
      const pose = PlayerCollisionPose(3, 0, 1.5, .52);
      expect(collisions.collides(o, pose, pose, 0, previousLane: x), true);
      const jumping = PlayerCollisionPose(4, 1.35, 2.85, .52);
      expect(collisions.collides(o, jumping, jumping, 0), false);
      final rock = ChallengeObstacles.make(
        era: EraType.prehistoric,
        type: ObstacleType.lane,
        id: 2,
        lane: 1,
        safeLane: 0,
        z: 0,
        runner: const RunnerConfig(),
        pattern: 'rock',
        moving: true,
        event: ChallengeEvent.fallingRocks,
      );
      const ground = PlayerCollisionPose(2, 0, 1.5, .52);
      expect(collisions.collides(rock, ground, ground, 0), false);
      final y = rock.lift;
      rock.prehistoricMotion!.step(2);
      expect(
        collisions.collides(rock, ground, ground, 0, previousLift: y),
        true,
      );
    },
  );
  test(
    'future moving corridor and jump-slide recovery reject superficially open patterns',
    () {
      const rules = RunnerConfig();
      const validator = RouteValidator(ChallengeConfig(enabled: true), rules);
      final p = RunnerMovement(const MovementConfig())..runSpeed = 24;
      final moving = ChallengeObstacles.make(
        era: EraType.modern,
        type: ObstacleType.lane,
        id: 1,
        lane: 1,
        safeLane: 2,
        z: 12,
        runner: rules,
        pattern: 'moving',
        moving: true,
      );
      // Source lane is zero; the centre looks empty until the car merges there.
      expect(moving.visualLane, 0);
      expect(validator.validate(p, [moving]), isNull);
      List row(ObstacleType action, double z, int serial) => [
        for (var lane = 0; lane < 3; lane++)
          ChallengeObstacles.make(
            era: EraType.cyber,
            type: lane == 1 ? action : ObstacleType.lane,
            id: serial + lane,
            lane: lane,
            safeLane: 1,
            z: z,
            runner: rules,
            pattern: 'chain',
          ),
      ];
      final a = row(ObstacleType.jump, 35, 10).cast<ObstacleData>();
      final b = row(ObstacleType.slide, 50, 20).cast<ObstacleData>();
      expect(validator.validate(p, [...a, ...b]), isNull);
      for (final o in b) {
        o.distanceAhead = 90;
      }
      expect(validator.validate(p, [...a, ...b]), isNotNull);
    },
  );
  test('Modern timed gantry repeatedly warns, lowers, rests and lifts', () {
    final m = CityHazardMotion(
      kind: CityObstacleKind.movingGate,
      sourceLane: 1,
      targetLane: 1,
      cycling: true,
    );
    expect(m.lift, 3);
    m.step(1.2 + .65 + .1);
    expect(m.lift, 0);
    m.step(.9 + .65);
    expect(m.lift, closeTo(3, 1e-8));
    m.step(1);
    expect(m.warning, true);
    final copy = m.copy();
    m.step(.3);
    expect(copy.elapsed, isNot(m.elapsed));
  });
}
