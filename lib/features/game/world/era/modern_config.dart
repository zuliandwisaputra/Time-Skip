import '../../models/city_hazard_motion.dart';
import 'dart:ui';

import '../../models/era_config.dart';
import '../../models/era_obstacle.dart';
import '../../models/era_type.dart';
import '../../models/obstacle_type.dart';

const modernEra = EraConfig(
  type: EraType.modern,
  displayName: 'Modern City',
  title: 'MODERN CITY',
  subtitle: 'PRESENT DAY',
  background: EraBackgroundConfig(
    SceneryStyle.city,
    farParallax: 0.012,
    midParallax: 0.055,
    roadsideSpacing: 14,
  ),
  track: EraTrackConfig(TrackStyle.asphalt, edgeWidth: 3),
  primary: EraPalette(
    sky: Color(0xFF648AAA),
    ground: Color(0xFF586471),
    silhouette: Color(0xFF39596E),
    road: Color(0xFF303741),
    accent: Color(0xFFCFD4D5),
    marking: Color(0xFFE8D79D),
    flash: Color(0xFFFFD6A1),
  ),
  alternate: EraPalette(
    sky: Color(0xFF382D4F),
    ground: Color(0xFF4A415D),
    silhouette: Color(0xFF2A2946),
    road: Color(0xFF393244),
    accent: Color(0xFFBFA3F2),
    marking: Color(0xFFC2B8EB),
    flash: Color(0xFFC4AAFF),
    alternateDecor: true,
  ),
  collectibles: EraCollectibleAppearance(
    shardGlow: Color(0x8848DFFF),
    energyGlow: Color(0x99FFC85A),
    glowScale: 2,
  ),
  ambience: EraAmbienceConfig('city_air_placeholder'),
  obstaclePool: [
    EraObstacle(
      EraType.modern,
      ObstacleAppearance.trafficBarrier,
      ObstacleType.jump,
      Color(0xFFFFBD60),
      cityKind: CityObstacleKind.barrier,
    ),
    EraObstacle(
      EraType.modern,
      ObstacleAppearance.parkedVehicle,
      ObstacleType.lane,
      Color(0xFFFFBD60),
      cityKind: CityObstacleKind.parkedCar,
    ),
    EraObstacle(
      EraType.modern,
      ObstacleAppearance.constructionCone,
      ObstacleType.jump,
      Color(0xFFFFBD60),
      cityKind: CityObstacleKind.cone,
    ),
    EraObstacle(
      EraType.modern,
      ObstacleAppearance.constructionEquipment,
      ObstacleType.lane,
      Color(0xFFFFBD60),
      cityKind: CityObstacleKind.crates,
    ),
    EraObstacle(
      EraType.modern,
      ObstacleAppearance.roadSign,
      ObstacleType.lane,
      Color(0xFFFFBD60),
      cityKind: CityObstacleKind.roadSign,
    ),
    EraObstacle(
      EraType.modern,
      ObstacleAppearance.roadSign,
      ObstacleType.slide,
      Color(0xFFFFBD60),
      cityKind: CityObstacleKind.gate,
    ),
    EraObstacle(
      EraType.modern,
      ObstacleAppearance.constructionEquipment,
      ObstacleType.jump,
      Color(0xFFFFBD60),
      cityKind: CityObstacleKind.materials,
    ),
    EraObstacle(
      EraType.modern,
      ObstacleAppearance.trafficBarrier,
      ObstacleType.jump,
      Color(0xFFFFBD60),
      cityKind: CityObstacleKind.tyres,
    ),
    EraObstacle(
      EraType.modern,
      ObstacleAppearance.parkedVehicle,
      ObstacleType.lane,
      Color(0xFFFFBD60),
      cityKind: CityObstacleKind.crossingCar,
    ),
    EraObstacle(
      EraType.modern,
      ObstacleAppearance.parkedVehicle,
      ObstacleType.lane,
      Color(0xFFFFBD60),
      cityKind: CityObstacleKind.mergingBus,
    ),
    EraObstacle(
      EraType.modern,
      ObstacleAppearance.constructionEquipment,
      ObstacleType.lane,
      Color(0xFFFFBD60),
      cityKind: CityObstacleKind.craneDrop,
    ),
    EraObstacle(
      EraType.modern,
      ObstacleAppearance.roadSign,
      ObstacleType.slide,
      Color(0xFFFFBD60),
      cityKind: CityObstacleKind.movingGate,
    ),
    EraObstacle(
      EraType.modern,
      ObstacleAppearance.constructionEquipment,
      ObstacleType.lane,
      Color(0xFFFFBD60),
      cityKind: CityObstacleKind.constructionVehicle,
    ),
  ],
  // Safe row cadence and global distance curve are unchanged. Repeated action
  // sequences add city variety without a speed spike at the portal.
  patterns: [
    EraSpawnPattern(ObstacleType.lane),
    EraSpawnPattern(ObstacleType.slide),
    EraSpawnPattern(ObstacleType.jump),
    EraSpawnPattern(ObstacleType.lane, blockedLanes: 2),
    EraSpawnPattern(ObstacleType.jump, blockedLanes: 2),
    EraSpawnPattern(ObstacleType.slide),
    EraSpawnPattern(ObstacleType.jump),
  ],
);
