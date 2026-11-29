/// World-anchored texture mapping shared by the ground and road meshes.
abstract final class TrackSurfaceRenderer {
  /// A fixed ground landmark approaches the runner as travel increases.
  /// Repeating the phase by one [tile] advances exactly one texture tile.
  static double surfaceV(
    double distanceAhead,
    double travelPhase,
    int height, {
    double tile = 6,
  }) => (distanceAhead + travelPhase) / tile * height;
}
