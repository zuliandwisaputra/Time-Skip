import 'dart:ui';

import '../../models/era_config.dart';
import '../../models/era_obstacle.dart';
import '../../models/era_type.dart';
import '../../models/obstacle_type.dart';

const prehistoricEra = EraConfig(
  type: EraType.prehistoric,
  displayName: 'Prehistoric',
  title: 'PREHISTORIC',
  subtitle: '65 MILLION YEARS AGO',
  background: EraBackgroundConfig(SceneryStyle.jungle, roadsideSpacing: 11),
  track: EraTrackConfig(TrackStyle.dirt, markingLength: 0.018),
  primary: EraPalette(
    sky: Color(0xFF427E87),
    ground: Color(0xFF356557),
    silhouette: Color(0xFF244F4B),
    road: Color(0xFF65503A),
    accent: Color(0xFF9FC289),
    marking: Color(0xFFB5A787),
    flash: Color(0xFFB7E8AF),
  ),
  alternate: EraPalette(
    sky: Color(0xFF57446D),
    ground: Color(0xFF3C3A46),
    silhouette: Color(0xFF352745),
    road: Color(0xFF504253),
    accent: Color(0xFFE49C74),
    marking: Color(0xFFBA9DBE),
    flash: Color(0xFFE6ABDC),
    alternateDecor: true,
  ),
  collectibles: EraCollectibleAppearance(
    shardGlow: Color(0x884EDFC5),
    energyGlow: Color(0x99FFCE77),
  ),
  ambience: EraAmbienceConfig('jungle_wind_placeholder'),
  obstaclePool: [
    EraObstacle(
      EraType.prehistoric,
      ObstacleAppearance.largeRock,
      ObstacleType.lane,
      Color(0xFF9CA69D),
    ),
    EraObstacle(
      EraType.prehistoric,
      ObstacleAppearance.fallenTree,
      ObstacleType.slide,
      Color(0xFFBF976C),
    ),
    EraObstacle(
      EraType.prehistoric,
      ObstacleAppearance.lavaCrack,
      ObstacleType.jump,
      Color(0xFFFFA363),
    ),
    EraObstacle(
      EraType.prehistoric,
      ObstacleAppearance.prehistoricPlant,
      ObstacleType.lane,
      Color(0xFF94BC71),
    ),
    EraObstacle(
      EraType.prehistoric,
      ObstacleAppearance.dinosaurFoot,
      ObstacleType.lane,
      Color(0xFFB89F81),
    ),
  ],
  patterns: [
    EraSpawnPattern(ObstacleType.lane),
    EraSpawnPattern(ObstacleType.jump),
    EraSpawnPattern(ObstacleType.slide),
    EraSpawnPattern(ObstacleType.lane, blockedLanes: 2),
  ],
);
