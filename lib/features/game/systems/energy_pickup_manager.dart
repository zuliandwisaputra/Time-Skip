import 'dart:math' as math;
import 'reward_ledger.dart';
import '../models/simulation_snapshots.dart';

import '../models/chrono_energy_config.dart';
import '../models/collectible_config.dart';
import '../models/collectible_data.dart';
import '../models/movement_config.dart';
import '../models/obstacle_data.dart';
import '../models/runner_config.dart';
import 'chrono_energy_manager.dart';
import 'collectible_safety.dart';
import 'collision_manager.dart';
import 'pickup_collision.dart';
import 'runner_movement.dart';
import 'spawn_manager.dart';

/// At most one orb after an accepted shard trail; both timelines share it.
class EnergyPickupManager {
  EnergyPickupManager(
    this.config,
    this.runner,
    MovementConfig movement,
    this.energy,
  ) : _random = math.Random(config.pickupSeed),
      collision = PickupCollision(runner.playerDepth, movement.laneWidth),
      safety = CollectibleSafety(
        CollectibleConfig(
          halfExtent: config.pickupHalfExtent,
          safetyPadding: config.pickupSafetyMargin,
        ),
        runner,
        movement,
      );
  RewardLedger? ledger;
  final ChronoEnergyConfig config;
  final RunnerConfig runner;
  final ChronoEnergyManager energy;
  final CollectibleSafety safety;
  final PickupCollision collision;
  math.Random _random;
  int _randomCalls = 0;
  int _nextId = 0;
  int totalCollected = 0;
  final List<CollectibleData> _pickups = [];
  final List<CollectibleRouteSegment> _reservations = [];
  List<CollectibleData> get pickups => List.unmodifiable(_pickups);
  int get reservationCount => _reservations.length;
  bool allowsObstaclePlan(SpawnPlan plan) => !plan.obstacles.any(
    (o) => _reservations.any((segment) => safety.conflicts(segment, o)),
  );

  CollectibleData? spawnForTrail(
    List<CollectibleData> trail,
    RunnerMovement player,
    List<ObstacleData> obstacles,
    List<CollectibleData> shards,
  ) {
    if (trail.isEmpty || _nextRandom() >= config.pickupSpawnChance) {
      return null;
    }
    final last = trail.last;
    final pickup = CollectibleData(
      id: -_nextId - 1,
      lane: last.lane,
      distanceAhead: last.distanceAhead + config.pickupTrailOffset,
      elevation: config.pickupElevation,
      halfExtent: config.pickupHalfExtent,
      pattern: last.pattern,
      type: CollectibleType.chronoEnergy,
    );
    final route = safety.validate(
      [pickup],
      player,
      obstacles,
      [...shards, ..._pickups],
    );
    if (route == null) return null;
    _nextId++;
    if (ledger?.contains(pickup) ?? false) return null;
    _pickups.add(pickup);
    _reservations.addAll(route);
    return pickup;
  }

  bool tryCollect(
    CollectibleData pickup,
    PlayerCollisionPose before,
    PlayerCollisionPose after,
    double previousDistance,
  ) {
    if (pickup.type != CollectibleType.chronoEnergy ||
        !collision.intersects(pickup, before, after, previousDistance)) {
      return false;
    }
    pickup.active = false;
    pickup.collected = true;
    if (!(ledger?.claim(pickup) ?? true)) return false;
    totalCollected++;
    energy.restorePickup();
    return true;
  }

  void advance(
    double travel,
    PlayerCollisionPose before,
    PlayerCollisionPose after, {
    bool allowCollection = true,
  }) {
    for (final pickup in _pickups) {
      final previous = pickup.distanceAhead;
      pickup.distanceAhead -= travel;
      if (allowCollection) tryCollect(pickup, before, after, previous);
      if (pickup.distanceAhead < -runner.despawnDistance) pickup.active = false;
    }
    _pickups.removeWhere((p) => !p.active);
    for (final segment in _reservations) {
      segment.near -= travel;
      segment.far -= travel;
    }
    _reservations.removeWhere((s) => s.far < -runner.playerDepth);
  }

  void clearWorld() {
    for (final pickup in _pickups) {
      pickup.active = false;
    }
    _pickups.clear();
    _reservations.clear();
  }

  void reset() {
    clearWorld();
    _nextId = 0;
    totalCollected = 0;
    _random = math.Random(config.pickupSeed);
    _randomCalls = 0;
  }

  EnergyPickupsSnapshot capture() => (
    random: _randomCalls,
    nextId: _nextId,
    items: _pickups.map((s) => s.copy()).toList(),
    routes: _reservations.map((s) => s.copy()).toList(),
  );
  int get minimumSerial =>
      _pickups.fold(_nextId, (n, s) => -s.id - 1 < n ? -s.id - 1 : n);
  void restore(EnergyPickupsSnapshot s) {
    clearWorld();
    _random = math.Random(config.pickupSeed);
    _randomCalls = s.random;
    for (var i = 0; i < _randomCalls; i++) {
      _random.nextDouble();
    }
    _nextId = s.nextId;
    _pickups.addAll(
      s.items
          .where((p) => !(ledger?.contains(p) ?? false))
          .map((p) => p.copy()),
    );
    _reservations.addAll(s.routes.map((r) => r.copy()));
  }

  double _nextRandom() {
    _randomCalls++;
    return _random.nextDouble();
  }
}
