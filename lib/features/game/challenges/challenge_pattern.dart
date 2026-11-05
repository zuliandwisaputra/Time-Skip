import '../models/obstacle_type.dart';
import '../models/era_type.dart';

enum ChallengePattern {
  single,
  doubleBlock,
  jumpSwitch,
  slideSwitch,
  switchJumpSlide,
  movingHazard,
  timedGate,
  riskReward,
  timeShift,
  chain,
}

enum ChallengeEvent {
  dinosaurCrossing,
  fallingRocks,
  trafficRush,
  constructionChaos,
  laserGrid,
  dronePatrol,
}

extension ChallengeEventInfo on ChallengeEvent {
  String get title => switch (this) {
    ChallengeEvent.dinosaurCrossing => 'DINOSAUR CROSSING',
    ChallengeEvent.fallingRocks => 'FALLING ROCKS',
    ChallengeEvent.trafficRush => 'TRAFFIC RUSH',
    ChallengeEvent.constructionChaos => 'CONSTRUCTION CHAOS',
    ChallengeEvent.laserGrid => 'LASER GRID',
    ChallengeEvent.dronePatrol => 'DRONE PATROL',
  };
  static List<ChallengeEvent> forEra(EraType era) => switch (era) {
    EraType.prehistoric => [
      ChallengeEvent.dinosaurCrossing,
      ChallengeEvent.fallingRocks,
    ],
    EraType.modern => [
      ChallengeEvent.trafficRush,
      ChallengeEvent.constructionChaos,
    ],
    EraType.cyber => [ChallengeEvent.laserGrid, ChallengeEvent.dronePatrol],
  };
}

class ChallengeRow {
  const ChallengeRow(
    this.action, {
    this.blocks = 2,
    this.moving = false,
    this.timed = false,
    this.turn = false,
  });
  final ObstacleType action;
  final int blocks;
  final bool moving, timed, turn;
}

/// Data-only sequences. A three-block row has an explicit jump/slide route.
abstract final class ChallengePatterns {
  static const catalog = <ChallengePattern, List<ChallengeRow>>{
    ChallengePattern.single: [ChallengeRow(ObstacleType.jump, blocks: 1)],
    ChallengePattern.doubleBlock: [ChallengeRow(ObstacleType.lane)],
    ChallengePattern.jumpSwitch: [
      ChallengeRow(ObstacleType.jump, blocks: 3),
      ChallengeRow(ObstacleType.lane, turn: true),
    ],
    ChallengePattern.slideSwitch: [
      ChallengeRow(ObstacleType.slide, blocks: 3),
      ChallengeRow(ObstacleType.lane, turn: true),
    ],
    ChallengePattern.switchJumpSlide: [
      ChallengeRow(ObstacleType.lane, turn: true),
      ChallengeRow(ObstacleType.jump, blocks: 3),
      ChallengeRow(ObstacleType.slide, blocks: 3),
    ],
    ChallengePattern.movingHazard: [
      ChallengeRow(ObstacleType.lane, moving: true),
    ],
    ChallengePattern.timedGate: [ChallengeRow(ObstacleType.lane, timed: true)],
    ChallengePattern.riskReward: [
      ChallengeRow(ObstacleType.jump, blocks: 2, moving: true),
      ChallengeRow(ObstacleType.slide, blocks: 2, turn: true),
    ],
    ChallengePattern.timeShift: [
      ChallengeRow(ObstacleType.slide, blocks: 3),
      ChallengeRow(ObstacleType.jump, blocks: 3, turn: true),
    ],
    ChallengePattern.chain: [
      ChallengeRow(ObstacleType.jump, blocks: 3),
      ChallengeRow(ObstacleType.slide, blocks: 3, turn: true),
      ChallengeRow(ObstacleType.lane, moving: true),
    ],
  };
  static List<ChallengeRow> event(ChallengeEvent e) => switch (e) {
    ChallengeEvent.dinosaurCrossing ||
    ChallengeEvent.trafficRush ||
    ChallengeEvent.dronePatrol => const [
      ChallengeRow(ObstacleType.lane, moving: true),
      ChallengeRow(ObstacleType.lane, moving: true, turn: true),
      ChallengeRow(ObstacleType.jump, blocks: 2, moving: true),
    ],
    ChallengeEvent.fallingRocks || ChallengeEvent.constructionChaos => const [
      ChallengeRow(ObstacleType.lane, moving: true),
      ChallengeRow(ObstacleType.slide, blocks: 3, turn: true),
      ChallengeRow(ObstacleType.lane, moving: true),
    ],
    ChallengeEvent.laserGrid => const [
      ChallengeRow(ObstacleType.slide, moving: true),
      ChallengeRow(ObstacleType.lane, timed: true, turn: true),
      ChallengeRow(ObstacleType.slide, moving: true, turn: true),
    ],
  };
}
