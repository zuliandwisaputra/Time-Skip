import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:time_skip/features/game/models/movement_config.dart';
import 'package:time_skip/features/game/models/run_state.dart';
import 'package:time_skip/features/game/systems/runner_movement.dart';
import 'package:time_skip/features/game/world/runner_projection.dart';

void main() {
  const config = MovementConfig();
  late RunnerMovement movement;
  setUp(() => movement = RunnerMovement(config));

  test('starts running in the center lane on the ground', () {
    expect(movement.targetLane, 1);
    expect(movement.lanePosition, 1);
    expect(movement.state, MovementState.running);
    expect(movement.elevation, 0);
  });

  test('lane change interpolates and clamps to the three lane bounds', () {
    movement.moveLeft();
    expect(movement.targetLane, 0);
    expect(movement.lanePosition, 1); // Input must not teleport the body.
    movement.update(config.laneChangeDuration / 2);
    expect(movement.lanePosition, closeTo(0.5, 1e-8));
    movement.update(config.laneChangeDuration / 2);
    expect(movement.lanePosition, 0);
    movement.moveLeft();
    movement.update(1);
    expect(movement.lanePosition, 0);
    for (var i = 0; i < 5; i++) {
      movement.moveRight();
      movement.update(config.laneChangeDuration);
    }
    expect(movement.targetLane, 2);
    expect(movement.lanePosition, 2);
  });

  test('rapid direction reversal continues from current visual position', () {
    movement.moveLeft();
    movement.update(0.07);
    final before = movement.lanePosition;
    movement.moveRight();
    expect(movement.lanePosition, before);
    movement.update(0.05);
    expect(movement.lanePosition, greaterThan(before));
    expect(movement.lanePosition, lessThan(1));
    movement.moveRight();
    movement.update(1);
    expect(movement.lanePosition, 2);
  });

  test('jump has rise, apex, fall, and automatic landing', () {
    movement.jump();
    movement.update(config.jumpDuration / 4);
    expect(movement.jumpPhase, JumpPhase.rising);
    final risingHeight = movement.elevation;
    movement.update(config.jumpDuration / 4);
    expect(movement.jumpPhase, JumpPhase.apex);
    expect(movement.elevation, closeTo(config.jumpHeight, 1e-8));
    movement.update(config.jumpDuration / 4);
    expect(movement.jumpPhase, JumpPhase.falling);
    expect(movement.elevation, closeTo(risingHeight, 1e-8));
    movement.update(config.jumpDuration / 4);
    expect(movement.jumpPhase, JumpPhase.grounded);
    expect(movement.state, MovementState.running);
    expect(movement.elevation, 0);
  });

  test('jump spam and slide cannot reset or extend an airborne jump', () {
    movement.jump();
    movement.update(0.3);
    final progress = movement.jumpProgress;
    movement.jump();
    movement.slide();
    expect(movement.jumpProgress, progress);
    expect(movement.state, MovementState.jumping);
    movement.update(0.5);
    expect(movement.state, MovementState.running);
  });

  test(
    'slide lowers body bounds, cannot extend, and restores standing height',
    () {
      movement.slide();
      expect(movement.bodyHeight, config.slidingHeight);
      movement.update(0.4);
      movement.slide();
      movement.jump();
      expect(movement.state, MovementState.sliding);
      movement.update(0.25);
      expect(movement.state, MovementState.running);
      expect(movement.bodyHeight, config.standingHeight);
    },
  );

  test('lane changes remain available during jump and slide', () {
    movement.jump();
    movement.moveRight();
    movement.update(0.2);
    expect(movement.lanePosition, 2);
    expect(movement.state, MovementState.jumping);
    movement.update(0.6);
    movement.slide();
    movement.moveLeft();
    movement.update(0.2);
    expect(movement.lanePosition, 1);
    expect(movement.state, MovementState.sliding);
  });

  test('movement results agree at 30 and 60 simulation updates per second', () {
    final other = RunnerMovement(config);
    movement.jump();
    other.jump();
    movement.moveLeft();
    other.moveLeft();
    for (var i = 0; i < 12; i++) {
      movement.update(1 / 30);
    }
    for (var i = 0; i < 24; i++) {
      other.update(1 / 60);
    }
    expect(movement.elevation, closeTo(other.elevation, 1e-8));
    expect(movement.lanePosition, closeTo(other.lanePosition, 1e-8));
  });

  test('run speed is independent of the lane and action durations', () {
    movement.runSpeed = 24;
    movement.jump();
    movement.moveRight();
    movement.update(config.jumpDuration);
    expect(movement.state, MovementState.running);
    expect(movement.lanePosition, 2);
    expect(movement.runSpeed, 24);
    expect(() => movement.runSpeed = -1, throwsArgumentError);
    expect(() => movement.runSpeed = double.nan, throwsArgumentError);
  });

  for (final size in [
    const Size(320, 568),
    const Size(390, 844),
    const Size(800, 1280),
  ]) {
    test('projection preserves lane order and player bounds at $size', () {
      final p = RunnerProjection(size);
      final points = [
        for (var lane = 0; lane < 3; lane++)
          p.project(lane.toDouble(), RunnerProjection.playerDepth),
      ];
      expect(points[0].dx, lessThan(points[1].dx));
      expect(points[1].dx, lessThan(points[2].dx));
      expect(points[1].dx, size.width / 2);
      expect(p.halfWidth(0), lessThan(p.halfWidth(1)));
      for (final point in points) {
        expect(
          point.dx - config.playerWidth * p.playerUnit / 2,
          greaterThan(0),
        );
        expect(
          point.dx + config.playerWidth * p.playerUnit / 2,
          lessThan(size.width),
        );
        expect(
          point.dy - (config.standingHeight + config.jumpHeight) * p.playerUnit,
          greaterThan(p.horizon),
        );
        expect(point.dy, lessThan(size.height));
      }
    });
  }
}
