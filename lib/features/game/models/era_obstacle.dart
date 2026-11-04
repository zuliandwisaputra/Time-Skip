import 'dart:ui';

import 'era_type.dart';
import 'obstacle_type.dart';

enum ObstacleAppearance {
  largeRock,
  fallenTree,
  lavaCrack,
  prehistoricPlant,
  dinosaurFoot,
  trafficBarrier,
  parkedVehicle,
  constructionCone,
  roadSign,
  constructionEquipment,
  securityDrone,
  laserGate,
  energyBarrier,
  robot,
  hoverVehicle,
}

/// Appearance and pool membership; collision remains classified by behavior.
class EraObstacle {
  const EraObstacle(this.era, this.appearance, this.behavior, this.color);
  final EraType era;
  final ObstacleAppearance appearance;
  final ObstacleType behavior;
  final Color color;
  String get id => '${era.name}.${appearance.name}';
}

class EraSpawnPattern {
  const EraSpawnPattern(this.behavior, {this.blockedLanes = 1})
    : assert(blockedLanes >= 1 && blockedLanes <= 2);
  final ObstacleType behavior;
  final int blockedLanes;
}
