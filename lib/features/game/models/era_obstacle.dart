import 'prehistoric_hazard_motion.dart';
import 'cyber_hazard_motion.dart';
import 'city_hazard_motion.dart';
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
  const EraObstacle(
    this.era,
    this.appearance,
    this.behavior,
    this.color, {
    this.prehistoricKind,
    this.cityKind,
    this.cyberKind,
  });
  final PrehistoricHazardKind? prehistoricKind;
  final CityObstacleKind? cityKind;
  final CyberObstacleKind? cyberKind;
  final EraType era;
  final ObstacleAppearance appearance;
  final ObstacleType behavior;
  final Color color;
  String get id =>
      '${era.name}.${prehistoricKind?.name ?? cyberKind?.name ?? cityKind?.name ?? appearance.name}';
}

class EraSpawnPattern {
  const EraSpawnPattern(this.behavior, {this.blockedLanes = 1})
    : assert(blockedLanes >= 1 && blockedLanes <= 2);
  final ObstacleType behavior;
  final int blockedLanes;
}
