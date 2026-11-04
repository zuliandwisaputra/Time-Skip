import '../../models/era_obstacle.dart';
import '../../models/era_type.dart';
import '../../models/obstacle_type.dart';
import 'era_catalog.dart';

class MixedObstaclePool {
  static EraObstacle pick(ObstacleType behavior, int id) =>
      EraCatalog.configFor(
        EraType.values[id % EraType.values.length],
      ).obstacleFor(behavior, id ~/ EraType.values.length);
}
