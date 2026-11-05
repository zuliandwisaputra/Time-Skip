import 'obstacle_data.dart';

class SpawnPlan {
  const SpawnPlan(
    this.obstacles,
    this.safeLane,
    this.minimumLeadTime,
    this.requiredLeadTime, {
    this.alternate,
    this.pattern,
    this.riskLane,
  });
  final List<ObstacleData> obstacles;
  final List<ObstacleData>? alternate;
  final String? pattern;
  final int? riskLane;
  final int safeLane;
  final double minimumLeadTime, requiredLeadTime;
  SpawnPlan copy() => SpawnPlan(
    obstacles.map((o) => o.copy()).toList(),
    safeLane,
    minimumLeadTime,
    requiredLeadTime,
    alternate: alternate?.map((o) => o.copy()).toList(),
    pattern: pattern,
    riskLane: riskLane,
  );
}
