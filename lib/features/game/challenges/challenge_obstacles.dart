import 'dart:ui';
import '../models/obstacle_data.dart';
import '../models/obstacle_type.dart';
import '../models/era_type.dart';
import '../models/era_obstacle.dart';
import '../models/runner_config.dart';
import '../models/prehistoric_hazard_motion.dart';
import '../models/city_hazard_motion.dart';
import '../models/cyber_hazard_motion.dart';
import '../world/era/era_catalog.dart';
import 'challenge_pattern.dart';

abstract final class ChallengeObstacles {
  static ObstacleData make({
    required EraType era,
    required ObstacleType type,
    required int id,
    required int lane,
    required int safeLane,
    required double z,
    required RunnerConfig runner,
    required String pattern,
    bool moving = false,
    bool timed = false,
    ChallengeEvent? event,
    int variant = 0,
    double warning = 1.2,
  }) {
    EraObstacle def;
    PrehistoricHazardMotion? prehistoric;
    if (era == EraType.prehistoric) {
      final kind = type == ObstacleType.slide
          ? PrehistoricHazardKind.overheadLog
          : type == ObstacleType.jump
          ? (variant.isEven
                ? PrehistoricHazardKind.lava
                : PrehistoricHazardKind.fallingTree)
          : moving
          ? (event == ChallengeEvent.fallingRocks
                ? PrehistoricHazardKind.fallingRock
                : PrehistoricHazardKind.dinosaur)
          : variant.isEven
          ? PrehistoricHazardKind.plant
          : PrehistoricHazardKind.fallingRock;
      final appearance = switch (kind) {
        PrehistoricHazardKind.dinosaur => ObstacleAppearance.dinosaurFoot,
        PrehistoricHazardKind.fallingRock => ObstacleAppearance.largeRock,
        PrehistoricHazardKind.fallingTree ||
        PrehistoricHazardKind.overheadLog => ObstacleAppearance.fallenTree,
        PrehistoricHazardKind.lava => ObstacleAppearance.lavaCrack,
        PrehistoricHazardKind.plant => ObstacleAppearance.prehistoricPlant,
      };
      def = EraObstacle(
        era,
        appearance,
        type,
        const Color(0xFF82AC65),
        prehistoricKind: kind,
      );
      if (moving) {
        final source = kind == PrehistoricHazardKind.dinosaur
            ? (safeLane == 1
                  ? (lane == 0 ? -.7 : 2.7)
                  : [
                      0,
                      1,
                      2,
                    ].firstWhere((v) => v != lane && v != safeLane).toDouble())
            : lane.toDouble();
        prehistoric = PrehistoricHazardMotion(
          kind: kind,
          sourceLane: source,
          targetLane: lane.toDouble(),
          warningDuration: warning,
        );
      }
    } else {
      final pool = EraCatalog.configFor(
        era,
      ).obstaclePool.where((d) => d.behavior == type).toList();
      final desired = pool.where((d) {
        if (era == EraType.modern) {
          if (event == ChallengeEvent.constructionChaos &&
              type == ObstacleType.lane &&
              moving) {
            return d.cityKind == CityObstacleKind.craneDrop;
          }
          if (type == ObstacleType.slide && timed) {
            return d.cityKind == CityObstacleKind.movingGate;
          }
          return (d.cityKind?.moving ?? false) == moving;
        }
        if (timed) {
          return d.cyberKind == CyberObstacleKind.pulsingGate ||
              d.cyberKind == CyberObstacleKind.shutterPlatform;
        }
        if (event == ChallengeEvent.dronePatrol &&
            moving &&
            type == ObstacleType.lane) {
          return d.cyberKind == CyberObstacleKind.securityDrone;
        }
        if (event == ChallengeEvent.laserGrid &&
            moving &&
            type == ObstacleType.slide) {
          return d.cyberKind == CyberObstacleKind.sweepingLaser;
        }
        return (d.cyberKind?.dynamic ?? false) == moving &&
            !(d.cyberKind?.timed ?? false);
      }).toList();
      def = (desired.isEmpty
          ? pool
          : desired)[variant.abs() % (desired.isEmpty ? pool : desired).length];
    }
    return ObstacleData.fromConfig(
      id: id,
      lane: lane,
      distanceAhead: z,
      type: type,
      config: runner,
      definition: def,
      challengePattern: pattern,
      prehistoricMotion: prehistoric,
      motion: CityHazardMotion.forSpawn(
        def.cityKind,
        lane,
        safeLane,
        warningDuration: warning,
        cycling: timed,
      ),
      cyberMotion: CyberHazardMotion.forSpawn(
        def.cyberKind,
        lane,
        safeLane,
        warningDuration: warning,
      ),
    );
  }
}
