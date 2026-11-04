import '../objectives/objective_models.dart';

enum MissionType {
  runDistance,
  collectShards,
  timeShift,
  eraTraveler,
  survivor,
  portalRunner,
  powerUser,
  rewindMaster,
  highScore,
  brokenSurvivor,
}

class MissionConfig {
  const MissionConfig(
    this.type,
    this.title,
    this.description,
    this.metric,
    this.scope,
    this.target,
    this.reward,
  ) : assert(target > 0),
      assert(reward >= 0);
  final MissionType type;
  final String title, description;
  final ObjectiveMetric metric;
  final ObjectiveScope scope;
  final double target;
  final int reward;
  static const defaults = [
    MissionConfig(
      MissionType.runDistance,
      'RUN DISTANCE',
      'Run 1,000 m in one run',
      ObjectiveMetric.distance,
      ObjectiveScope.run,
      1000,
      200,
    ),
    MissionConfig(
      MissionType.collectShards,
      'COLLECT SHARDS',
      'Collect 200 Chrono Shards',
      ObjectiveMetric.shards,
      ObjectiveScope.lifetime,
      200,
      250,
    ),
    MissionConfig(
      MissionType.timeShift,
      'TIME SHIFT',
      'Use Time Shift 10 times',
      ObjectiveMetric.shifts,
      ObjectiveScope.lifetime,
      10,
      200,
    ),
    MissionConfig(
      MissionType.eraTraveler,
      'ERA TRAVELER',
      'Visit all three eras in one run',
      ObjectiveMetric.eras,
      ObjectiveScope.run,
      3,
      400,
    ),
    MissionConfig(
      MissionType.survivor,
      'SURVIVOR',
      'Survive 5 minutes in one run',
      ObjectiveMetric.seconds,
      ObjectiveScope.run,
      300,
      500,
    ),
    MissionConfig(
      MissionType.portalRunner,
      'PORTAL RUNNER',
      'Enter 5 portals',
      ObjectiveMetric.portals,
      ObjectiveScope.lifetime,
      5,
      300,
    ),
    MissionConfig(
      MissionType.powerUser,
      'POWER USER',
      'Use all three power-ups in one run',
      ObjectiveMetric.powers,
      ObjectiveScope.run,
      3,
      400,
    ),
    MissionConfig(
      MissionType.rewindMaster,
      'REWIND MASTER',
      'Use Rewind',
      ObjectiveMetric.rewinds,
      ObjectiveScope.lifetime,
      1,
      250,
    ),
    MissionConfig(
      MissionType.highScore,
      'HIGH SCORE',
      'Reach 50,000 score in one run',
      ObjectiveMetric.score,
      ObjectiveScope.run,
      50000,
      600,
    ),
    MissionConfig(
      MissionType.brokenSurvivor,
      'BROKEN SURVIVOR',
      'Run 1,000 m in Broken Timeline',
      ObjectiveMetric.brokenDistance,
      ObjectiveScope.run,
      1000,
      800,
    ),
  ];
}
