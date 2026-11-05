import 'dart:ui';

/// Perspective projection only: world distances, lanes and collision stay unchanged.
class RunnerProjection {
  RunnerProjection(this.canvasSize, {this.laneWidth = 2});
  final Size canvasSize;
  final double laneWidth;
  static const playerDepth = 0.84;
  double get horizon => canvasSize.height * .20;
  double get bottom => project(1, 1).dy;
  double get playerUnit => unitsAtDepth(playerDepth);
  double scaleAtDepth(double depth) =>
      1 / (1 + (playerDepth - depth) / playerDepth * 3.2).clamp(.32, 12);
  double unitsAtDepth(double depth) => halfWidth(depth) * 2 / 3 / laneWidth;
  double verticalAtDepth(double depth) => unitsAtDepth(depth) * 1.7;
  double obstacleDepth(double distanceAhead, double spawnDistance) =>
      (playerDepth * (1 - distanceAhead / spawnDistance)).clamp(0.0, 1.1);
  double halfWidth(double depth) =>
      canvasSize.width * .405 * scaleAtDepth(depth);
  Offset project(double lane, double depth) => Offset(
    canvasSize.width / 2 + (lane - 1) * halfWidth(depth) * 2 / 3,
    horizon + canvasSize.height * .60 * scaleAtDepth(depth),
  );
}
