import 'obstacle_data.dart';
import 'timeline_state.dart';

/// Both variants travel together. Suppression lasts until this group despawns.
class TimelineObstacleSet {
  TimelineObstacleSet({required this.primary, required this.alternate});
  final List<ObstacleData> primary, alternate;
  final Set<int> _suppressed = {};
  Iterable<ObstacleData> get all sync* {
    yield* primary;
    yield* alternate;
  }

  List<ObstacleData> variant(TimelineState state) =>
      state == TimelineState.primary ? primary : alternate;
  Iterable<ObstacleData> enabled(TimelineState state) =>
      variant(state).where((o) => o.active && !_suppressed.contains(o.id));
  TimelineObstacleSet copy() => TimelineObstacleSet(
    primary: primary.map((o) => o.copy()).toList(),
    alternate: alternate.map((o) => o.copy()).toList(),
  ).._suppressed.addAll(_suppressed);
  bool isSuppressed(ObstacleData obstacle) => _suppressed.contains(obstacle.id);
  void suppressNear(TimelineState state, double safetyDistance) {
    for (final obstacle in variant(state)) {
      if (obstacle.distanceAhead <= safetyDistance) {
        _suppressed.add(obstacle.id);
      }
    }
  }
}
