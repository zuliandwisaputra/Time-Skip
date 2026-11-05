import '../models/obstacle_data.dart';

/// Run-local development counters; never sent online or written to save data.
/// Keys come only from bounded catalogs, not arbitrary IDs or per-frame logs.
class PlaytestMetrics {
  int runs = 0, nearMisses = 0, gameOvers = 0;
  double totalDistance = 0, completedDistance = 0;
  void finish(double distance) {
    gameOvers++;
    completedDistance += distance;
  }

  final Map<String, int> collisions = {}, failedPatterns = {}, powers = {};
  void hit(ObstacleData obstacle, double distance) {
    runs++;
    totalDistance += distance;
    final cause = obstacle.definition?.id ?? obstacle.type.name;
    collisions.update(cause, (v) => v + 1, ifAbsent: () => 1);
    final pattern = obstacle.challengePattern ?? 'legacy';
    failedPatterns.update(pattern, (v) => v + 1, ifAbsent: () => 1);
  }

  void power(String type) =>
      powers.update(type, (v) => v + 1, ifAbsent: () => 1);
  Map<String, Object> report({
    required double seconds,
    required int shards,
    required int shifts,
  }) => {
    'gameOvers': gameOvers,
    'meanDistanceBeforeGameOver': gameOvers == 0
        ? 0
        : completedDistance / gameOvers,
    'completedOrRewoundCollisions': runs,
    'meanDistanceAtCollision': runs == 0 ? 0 : totalDistance / runs,
    'causes': Map.of(collisions),
    'failedPatterns': Map.of(failedPatterns),
    'nearMisses': nearMisses,
    'powers': Map.of(powers),
    'shifts': shifts,
    'shardsPerMinute': seconds <= 0 ? 0 : shards * 60 / seconds,
  };
}
