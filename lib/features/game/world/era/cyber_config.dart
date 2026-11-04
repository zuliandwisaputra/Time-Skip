import 'dart:ui';

import '../../models/era_config.dart';
import '../../models/era_obstacle.dart';
import '../../models/era_type.dart';
import '../../models/obstacle_type.dart';

const cyberEra = EraConfig(
  type: EraType.cyber,
  displayName: 'Cyber City',
  title: 'CYBER CITY',
  subtitle: 'YEAR 2187',
  background: EraBackgroundConfig(
    SceneryStyle.neon,
    farParallax: 0.025,
    midParallax: 0.085,
    roadsideSpacing: 10,
  ),
  track: EraTrackConfig(TrackStyle.energy, edgeWidth: 3, markingLength: 0.04),
  primary: EraPalette(
    sky: Color(0xFF263A68),
    ground: Color(0xFF25234D),
    silhouette: Color(0xFF202E50),
    road: Color(0xFF202D49),
    accent: Color(0xFF58E7ED),
    marking: Color(0xFF98D9FA),
    flash: Color(0xFF9EF7FF),
  ),
  alternate: EraPalette(
    sky: Color(0xFF301734),
    ground: Color(0xFF432751),
    silhouette: Color(0xFF352340),
    road: Color(0xFF342642),
    accent: Color(0xFFF58BE4),
    marking: Color(0xFFCCB4FF),
    flash: Color(0xFFFFA1DE),
    alternateDecor: true,
  ),
  collectibles: EraCollectibleAppearance(
    shardGlow: Color(0xAA77BFFF),
    energyGlow: Color(0xAAFFCE68),
    glowScale: 2.6,
  ),
  ambience: EraAmbienceConfig('digital_hum_placeholder'),
  obstaclePool: [
    EraObstacle(
      EraType.cyber,
      ObstacleAppearance.securityDrone,
      ObstacleType.slide,
      Color(0xFF96DDE8),
    ),
    EraObstacle(
      EraType.cyber,
      ObstacleAppearance.laserGate,
      ObstacleType.slide,
      Color(0xFFF5A0D8),
    ),
    EraObstacle(
      EraType.cyber,
      ObstacleAppearance.energyBarrier,
      ObstacleType.jump,
      Color(0xFF72EBDF),
    ),
    EraObstacle(
      EraType.cyber,
      ObstacleAppearance.robot,
      ObstacleType.lane,
      Color(0xFFB5A0DF),
    ),
    EraObstacle(
      EraType.cyber,
      ObstacleAppearance.hoverVehicle,
      ObstacleType.lane,
      Color(0xFF83B7F4),
    ),
  ],
  patterns: [
    EraSpawnPattern(ObstacleType.jump),
    EraSpawnPattern(ObstacleType.lane),
    EraSpawnPattern(ObstacleType.slide),
    EraSpawnPattern(ObstacleType.lane, blockedLanes: 2),
  ],
);
