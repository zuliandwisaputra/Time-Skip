enum CollectibleType { chronoShard, chronoEnergy, powerUp }

enum ShardPattern {
  line,
  laneChange,
  afterObstacle,
  zigzag,
  doubleLane,
  threeLaneWave,
  jumpArc,
  snake,
}

/// Pure data; collection state is independent of the Flame presenter.
class CollectibleData {
  CollectibleData({
    required this.id,
    required this.lane,
    required this.distanceAhead,
    required this.elevation,
    required this.halfExtent,
    required this.pattern,
    this.type = CollectibleType.chronoShard,
  }) : assert(lane >= 0 && lane <= 2),
       assert(halfExtent > 0);
  final int id, lane;
  double elevation;
  final double halfExtent;
  double? attractedLane;
  double get visualLane => attractedLane ?? lane.toDouble();
  final ShardPattern pattern;
  final CollectibleType type;
  double distanceAhead;
  bool active = true;
  bool collected = false;
  CollectibleData copy() =>
      CollectibleData(
          id: id,
          lane: lane,
          distanceAhead: distanceAhead,
          elevation: elevation,
          halfExtent: halfExtent,
          pattern: pattern,
          type: type,
        )
        ..active = active
        ..collected = collected
        ..attractedLane = attractedLane;
}

/// Conservative corridor reserved until its recovery window passes the player.
class CollectibleRouteSegment {
  CollectibleRouteSegment(this.near, this.far, this.minLane, this.maxLane);
  double near, far;
  final double minLane, maxLane;
  CollectibleRouteSegment copy() =>
      CollectibleRouteSegment(near, far, minLane, maxLane);
}
