import '../collectibles/patterns/shard_pattern_planner.dart';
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
    bool richEra = true,
  }) {
    if (config.richPatterns && richEra) {
      return _spawnRich(plan, player, obstacles, otherCollectibles);
    }
    const legacy = [
      ShardPattern.line,
      ShardPattern.laneChange,
      ShardPattern.afterObstacle,
    ];
    final desired = legacy[_nextPattern++ % legacy.length];
    final candidates = [
      desired,
      if (desired != ShardPattern.line) ShardPattern.line,
    ];
    for (final pattern in candidates) {
      final List<(int, double)> points = switch (pattern) {
        ShardPattern.line ||
        ShardPattern.zigzag ||
        ShardPattern.doubleLane ||
        ShardPattern.threeLaneWave ||
        ShardPattern.jumpArc ||
        ShardPattern.snake => [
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

  List<CollectibleData> _spawnRich(
    SpawnPlan plan,
    RunnerMovement player,
    List<ObstacleData> obstacles,
    List<CollectibleData> other,
  ) {
    final pattern = ShardPatternPlanner
        .sequence[_nextPattern++ % ShardPatternPlanner.sequence.length];
    final planner = ShardPatternPlanner(config, runner, safety);
    final accepted = <CollectibleData>[];
    for (final candidate in [
      pattern,
      if (pattern != ShardPattern.line) ShardPattern.line,
    ]) {
      final branches = planner.candidates(
        candidate,
        plan.safeLane,
        player,
        _nextId,
      );
      // Reserve serials for every candidate, including rejected siblings: stable identity.
      _nextId += branches.fold<int>(0, (n, b) => n + b.length);
      for (final branch in branches) {
        if (_shards.length + branch.length > config.maxActiveShards) continue;
        final route = planner.validate(branch, player, obstacles);
        if (route == null) continue;
        final visible = branch
            .where(
              (p) =>
                  !(ledger?.contains(p) ?? false) &&
                  ![..._shards, ...other].any(
                    (q) =>
                        q.active &&
                        q.lane == p.lane &&
                        (q.distanceAhead - p.distanceAhead).abs() <
                            config.halfExtent * 3,
                  ),
            )
            .toList();
        if (visible.isEmpty) continue;
        _shards.addAll(visible);
        accepted.addAll(visible);
        _reservations.addAll(route);
      }
      if (accepted.isNotEmpty) break;
    }
    // Energy orb planner sees the furthest waypoint, not the last branch's first point.
    accepted.sort((a, b) => a.distanceAhead.compareTo(b.distanceAhead));
    return accepted;
  }

  /// Bounded production reward branches: one shard still equals one wallet unit.
  /// A risk lane gets more candidates, never a collision exemption.
  List<CollectibleData> spawnChallengeTrail(
    SpawnPlan plan,
    RunnerMovement player,
    List<ObstacleData> obstacles, {
    required int budget,
    required double density,
    required double riskMultiplier,
    double reactionTime = .55,
    double recoveryTime = .25,
    List<CollectibleData> other = const [],
  }) {
    if (budget <= 0) return const [];
    final pattern = ShardPatternPlanner
        .sequence[_nextPattern++ % ShardPatternPlanner.sequence.length];
    final planner = ShardPatternPlanner(config, runner, safety);
    final branches = planner.candidates(
      pattern,
      plan.safeLane,
      player,
      _nextId,
    );
    _nextId += branches.fold<int>(0, (n, b) => n + b.length);
    // Extra short branches stop before the row, leaving time to jump, slide or
    // move away. They remain optional and must pass the same corridor validator.
    final lead = math.max(
      30.0,
      math.max(runner.maxSpeed, player.runSpeed) *
              (runner.reactionTime +
                  runner.safetyMargin +
                  player.actionRemaining +
                  2 * player.config.laneChangeDuration) +
          2,
    );
    for (var lane = 0; lane < 3; lane++) {
      final count = ((lane == plan.riskLane ? 3 * riskMultiplier : 3) * density)
          .round()
          .clamp(2, 6);
      branches.add([
        for (var i = 0; i < count; i++)
          CollectibleData(
            id: _nextId++,
            lane: lane,
            distanceAhead: lead + i * 2.6,
            elevation: config.elevation,
            halfExtent: config.halfExtent,
            pattern: pattern,
          ),
      ]);
    }
    final accepted = <CollectibleData>[];
    // Prioritize safe and risk choice in alternating order, avoiding starvation
    // of optional branches under the shared rate budget.
    if (plan.riskLane != null && _nextPattern.isEven) {
      branches.sort(
        (a, b) => (a.first.lane == plan.riskLane ? 0 : 1).compareTo(
          b.first.lane == plan.riskLane ? 0 : 1,
        ),
      );
    }
    for (final branch in branches) {
      final first = branch.first;
      final requiredLead =
          math.max(runner.maxSpeed, player.runSpeed) *
              (reactionTime +
                  recoveryTime +
                  player.actionRemaining +
                  ((first.lane - player.lanePosition).abs().ceil() +
                          (player.isChangingLane ? 1 : 0)) *
                      player.config.laneChangeDuration) +
          1;
      final shift = math.max(0.0, requiredLead - first.distanceAhead);
      for (final shard in branch) {
        shard.distanceAhead += shift;
      }
      final capacity = math.min(
        budget - accepted.length,
        config.maxActiveShards - _shards.length,
      );
      if (capacity < 2) break;
      final bounded = branch.take(capacity).toList();
      final route = planner.validate(bounded, player, obstacles);
      if (route == null) continue;
      final visible = bounded
          .where(
            (p) =>
                !(ledger?.contains(p) ?? false) &&
                ![..._shards, ...other].any(
                  (q) =>
                      q.active &&
                      q.lane == p.lane &&
                      (q.distanceAhead - p.distanceAhead).abs() <
                          config.halfExtent * 3,
                ),
          )
          .toList();
      if (visible.isEmpty) continue;
      _shards.addAll(visible);
      accepted.addAll(visible);
      _reservations.addAll(route);
    }
    accepted.sort((a, b) => a.distanceAhead.compareTo(b.distanceAhead));
    return accepted;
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
