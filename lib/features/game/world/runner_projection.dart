import 'dart:ui';

/// Lane coordinates remain in simulation space, independent of screen size.
class RunnerProjection {
  RunnerProjection(this.canvasSize, {this.laneWidth = 2});

  final Size canvasSize;
  final double laneWidth;
  static const playerDepth = 0.84;
  double get horizon => canvasSize.height * 0.23;
  double get bottom => canvasSize.height * 0.98;
  double get playerUnit => unitsAtDepth(playerDepth);

  double unitsAtDepth(double depth) => halfWidth(depth) * 2 / 3 / laneWidth;

  double obstacleDepth(double distanceAhead, double spawnDistance) =>
      (playerDepth * (1 - distanceAhead / spawnDistance)).clamp(0.0, 1.1);

  double halfWidth(double depth) =>
      canvasSize.width * (0.065 + 0.425 * depth * depth);

  /// Lane centers are 0, 1, 2; road edges are -0.5 and 2.5.
  Offset project(double lane, double depth) => Offset(
    canvasSize.width / 2 + (lane - 1) * halfWidth(depth) * 2 / 3,
    horizon + (bottom - horizon) * depth * depth,
  );
}
