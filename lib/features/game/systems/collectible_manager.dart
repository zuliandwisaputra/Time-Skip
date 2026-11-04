import 'dart:math' as math;
import 'reward_ledger.dart';
import '../models/simulation_snapshots.dart';
import '../models/collectible_config.dart';
import '../models/collectible_data.dart';
import '../models/movement_config.dart';
import '../models/obstacle_data.dart';
import '../models/runner_config.dart';
import 'collectible_safety.dart';
import 'collision_manager.dart';
import 'pickup_collision.dart';
import 'runner_movement.dart';
import 'spawn_manager.dart';

/// Owns spawning, non-fatal pickup, and bounded run-only collectible state.
class CollectibleManager {
  CollectibleManager(this.config, this.runner, MovementConfig movement)
    : safety = CollectibleSafety(config, runner, movement);
  RewardLedger? ledger;
  final CollectibleConfig config;
  final RunnerConfig runner;
  final CollectibleSafety safety;
  final List<CollectibleData> _shards = [];
  final List<CollectibleData> _events = [];
  final List<CollectibleRouteSegment> _reservations = [];
  List<CollectibleData> get shards => List.unmodifiable(_shards);
  List<CollectibleData> get pickupEvents => List.unmodifiable(_events);
  int get reservationCount => _reservations.length;
  int _collectedCount = 0;
  int get collectedCount => _collectedCount;
  int _nextId = 0;
  int _nextPattern = 0;

  void beginFrame() => _events.clear();
  List<CollectibleData> takePickupEvents() {
    final events = List<CollectibleData>.of(_events);
    _events.clear();
    return events;
  }

  bool allowsObstaclePlan(SpawnPlan plan) => !plan.obstacles.any(
    (obstacle) =>
        _reservations.any((segment) => safety.conflicts(segment, obstacle)),
  );

  List<CollectibleData> spawnForPlan(
    SpawnPlan plan,
    RunnerMovement player,
    List<ObstacleData> obstacles, {
    List<CollectibleData> otherCollectibles = const [],
  }) {
    final desired =
        ShardPattern.values[_nextPattern++ % ShardPattern.values.length];
    final candidates = [
      desired,
      if (desired != ShardPattern.line) ShardPattern.line,
    ];
    for (final pattern in candidates) {
      final List<(int, double)> points = switch (pattern) {
        ShardPattern.line => [
          for (var i = 0; i < config.lineCount; i++)
            (
              plan.safeLane,
              runner.spawnDistance -
                  (config.lineCount - 1 - i) * config.spacing,
            ),
        ],
        ShardPattern.laneChange => [
          for (var lane = 0; lane < 3; lane++)
            (lane, runner.spawnDistance + (lane - 1) * config.laneStepSpacing),
        ],
        ShardPattern.afterObstacle => [
          for (var i = 0; i < config.rewardCount; i++)
            (
              plan.safeLane,
              runner.spawnDistance + config.rewardOffset + i * config.spacing,
            ),
        ],
      };
      final generated = [
        for (var i = 0; i < points.length; i++)
          CollectibleData(
            id: _nextId + i,
            lane: points[i].$1,
            distanceAhead: points[i].$2,
            elevation: config.elevation,
            halfExtent: config.halfExtent,
            pattern: pattern,
          ),
      ];
      final route = safety.validate(generated, player, obstacles, [
        ..._shards,
        ...otherCollectibles,
      ]);
      if (route == null) {
        continue; // Fall back or omit a trail, never force danger.
      }
      _nextId += generated.length;
      final visible = generated
          .where((p) => !(ledger?.contains(p) ?? false))
          .toList();
      _shards.addAll(visible);
      _reservations.addAll(route);
      return visible;
    }
    return const [];
  }

  /// Pickup uses a swept box around the crystal, separate from fatal collisions.
  bool tryCollect(
    CollectibleData shard,
    PlayerCollisionPose before,
    PlayerCollisionPose after,
    double previousDistance,
  ) {
    if (!shard.active || shard.type != CollectibleType.chronoShard) {
      return false;
    }
    if (!PickupCollision(
      runner.playerDepth,
      safety.movement.laneWidth,
    ).intersects(shard, before, after, previousDistance)) {
      return false;
    }
    shard.active = false;
    shard.collected = true;
    if (!(ledger?.claim(shard) ?? true)) return false;
    _collectedCount++;
    _events.add(shard);
    return true;
  }

  void advance(
    double travel,
    PlayerCollisionPose before,
    PlayerCollisionPose after, {
    bool allowCollection = true,
    double magnetRadius = 0,
    double pullSpeed = 0,
    double dt = 0,
  }) {
    for (final shard in _shards) {
      final previous = shard.distanceAhead;
      shard.distanceAhead -= travel;
      if (allowCollection && magnetRadius > 0 && dt > 0) {
        final x = shard.visualLane * safety.movement.laneWidth;
        final targetY = (after.bottom + after.top) / 2;
        final dx = after.x - x, dy = targetY - shard.elevation;
        final length = math.sqrt(
          dx * dx + dy * dy + shard.distanceAhead * shard.distanceAhead,
        );
        if (shard.attractedLane != null || length <= magnetRadius) {
          // Once captured, fly in player-relative space. Boosted track travel
          // cannot drag a cross-lane shard behind the player faster than it flies.
          shard.distanceAhead = previous;
          final flightLength = math.sqrt(
            dx * dx + dy * dy + previous * previous,
          );
          final t = flightLength < 1e-9
              ? 1.0
              : math.min(1.0, pullSpeed * dt / flightLength);
          shard.attractedLane = (x + dx * t) / safety.movement.laneWidth;
          shard.elevation += dy * t;
          shard.distanceAhead *= 1 - t;
        }
      }
      if (allowCollection) tryCollect(shard, before, after, previous);
      if (shard.distanceAhead < -runner.despawnDistance) shard.active = false;
    }
    _shards.removeWhere((shard) => !shard.active);
    for (final segment in _reservations) {
      segment.near -= travel;
      segment.far -= travel;
    }
    _reservations.removeWhere((segment) => segment.far < -runner.playerDepth);
  }

  void clearWorld() {
    for (final shard in _shards) {
      shard.active = false;
    }
    _shards.clear();
    _events.clear();
    _reservations.clear();
  }

  void reset() {
    clearWorld();
    _collectedCount = 0;
    _nextId = 0;
    _nextPattern = 0;
  }

  CollectiblesSnapshot capture() => (
    nextId: _nextId,
    pattern: _nextPattern,
    count: _collectedCount,
    items: _shards.map((s) => s.copy()).toList(),
    routes: _reservations.map((s) => s.copy()).toList(),
  );
  int get minimumSerial => _shards.fold(_nextId, (n, s) => s.id < n ? s.id : n);
  void restore(CollectiblesSnapshot s) {
    final banked = _collectedCount;
    clearWorld();
    _nextId = s.nextId;
    _nextPattern = s.pattern;
    _collectedCount = banked > s.count ? banked : s.count;
    _shards.addAll(
      s.items
          .where((p) => !(ledger?.contains(p) ?? false))
          .map((p) => p.copy()),
    );
    _reservations.addAll(s.routes.map((r) => r.copy()));
  }
}
