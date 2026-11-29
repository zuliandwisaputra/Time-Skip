import 'dart:ui';

import 'render_view.dart';

/// Perspective projection only: world distances, lanes and collision stay unchanged.
///
/// `depth` is the historical linear depth parameter (0 at the obstacle spawn
/// distance, [playerDepth] at the runner). It maps to a true pinhole camera,
/// so any distance can be projected, all the way to the vanishing point on the
/// [horizon]. While the game renders, the lateral camera offset published in
/// [RenderView.cameraLane] shifts the scene with correct depth parallax;
/// outside rendering it is zero, so component layout stays camera-free.
class RunnerProjection {
  RunnerProjection(this.canvasSize, {this.laneWidth = 2});
  final Size canvasSize;
  final double laneWidth;
  static const playerDepth = 0.84;

  /// World distance (m) represented by depth 0; matches the obstacle spawn.
  static const referenceDistance = 55.0;
  double get horizon => canvasSize.height * .20;
  double get bottom => project(1, 1).dy;
  double get playerUnit => unitsAtDepth(playerDepth);
  double scaleAtDepth(double depth) =>
      1 / (1 + (playerDepth - depth) / playerDepth * 3.2).clamp(.32, 1e9);
  double unitsAtDepth(double depth) => halfWidth(depth) * 2 / 3 / laneWidth;
  double verticalAtDepth(double depth) => unitsAtDepth(depth) * 1.7;
  double obstacleDepth(double distanceAhead, double spawnDistance) =>
      (playerDepth * (1 - distanceAhead / spawnDistance)).clamp(0.0, 1.1);
  double halfWidth(double depth) =>
      canvasSize.width * .405 * scaleAtDepth(depth);
  Offset project(double lane, double depth) => Offset(
    canvasSize.width / 2 +
        (lane - 1 - RenderView.cameraLane) * halfWidth(depth) * 2 / 3,
    horizon + canvasSize.height * .60 * scaleAtDepth(depth),
  );

  /// Unclamped depth for any distance ahead of the runner (negative = behind).
  static double depthFor(double distanceAhead) =>
      playerDepth * (1 - distanceAhead / referenceDistance);

  /// Distance ahead whose ground line projects to screen [y] (below horizon).
  double distanceForScreenY(double y) {
    final scale = (y - horizon) / (canvasSize.height * .60);
    return referenceDistance / 3.2 * (1 / scale - 1);
  }

  Offset projectAhead(double lane, double distanceAhead) =>
      project(lane, depthFor(distanceAhead));

  /// Horizontal render offset for something laid out without the camera.
  double cameraShift(double depth) =>
      -RenderView.cameraLane * halfWidth(depth) * 2 / 3;
}
