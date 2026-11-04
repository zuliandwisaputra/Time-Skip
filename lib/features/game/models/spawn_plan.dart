import 'obstacle_data.dart';

class SpawnPlan {
  const SpawnPlan(
    this.obstacles,
    this.safeLane,
    this.minimumLeadTime,
    this.requiredLeadTime,
  );
  final List<ObstacleData> obstacles;
  final int safeLane;
  final double minimumLeadTime, requiredLeadTime;
  SpawnPlan copy() => SpawnPlan(
    obstacles.map((o) => o.copy()).toList(),
    safeLane,
    minimumLeadTime,
    requiredLeadTime,
  );
}
