import '../models/collectible_config.dart';
import '../models/collectible_data.dart';
import '../models/movement_config.dart';
import '../models/obstacle_data.dart';
import '../models/power_up_config.dart';
import '../models/power_up_pickup_data.dart';
import '../models/power_up_type.dart';
import '../models/runner_config.dart';
import '../models/simulation_snapshots.dart';
import 'collectible_safety.dart';
import 'collision_manager.dart';
import 'pickup_collision.dart';
import 'power_up_manager.dart';
import 'reward_ledger.dart';
import 'runner_movement.dart';
import 'simulation_random.dart';
import 'spawn_manager.dart';

/// Rare standalone reserved route. Shared safety checks cover both timelines.
class PowerUpPickupManager {
  PowerUpPickupManager(
    this.config,
    this.runner,
    MovementConfig movement,
    this.powers,
    this.ledger,
  ) : random = SimulationRandom(config.seed),
      nextDistance = config.spawnSpacing,
      collision = PickupCollision(runner.playerDepth, movement.laneWidth),
      safety = CollectibleSafety(
        CollectibleConfig(
          halfExtent: config.pickupRadius,
          safetyPadding: config.safetyMargin,
        ),
        runner,
        movement,
      );
  final PowerUpConfig config;
  final RunnerConfig runner;
  final PowerUpManager powers;
  final RewardLedger ledger;
  final SimulationRandom random;
  final PickupCollision collision;
  final CollectibleSafety safety;
  final List<PowerUpPickupData> _items = [];
  final List<CollectibleRouteSegment> _routes = [];
  List<PowerUpPickupData> get pickups => List.unmodifiable(_items);
  int get reservationCount => _routes.length;
  int _nextId = 0;
  double nextDistance;
  int get minimumSerial => _items.fold(_nextId, (n, p) => p.id < n ? p.id : n);
  bool allowsObstaclePlan(SpawnPlan plan) =>
      !plan.obstacles.any((o) => _routes.any((r) => safety.conflicts(r, o)));
  PowerUpPickupData? trySpawn(
    double distance,
    RunnerMovement player,
    List<ObstacleData> obstacles,
    List<CollectibleData> others, {
    required bool allowed,
  }) {
    if (!config.enabled ||
        !allowed ||
        distance < nextDistance ||
        _items.isNotEmpty ||
        player.actionRemaining > 1e-9 ||
        player.isChangingLane) {
      return null;
    }
    final type = PowerUpType.values[_nextId % PowerUpType.values.length];
    final item = PowerUpPickupData(
      id: _nextId,
      lane: player.targetLane,
      distanceAhead: config.spawnDistance,
      halfExtent: config.pickupRadius,
      powerUp:
          type == PowerUpType.rewind &&
              powers.rewindsUsed >= config.maxRewindPerRun
          ? PowerUpType.magnet
          : type,
    );
    final route = safety.validate([item], player, obstacles, others);
    if (route == null) return null;
    // Roll only when a fair route exists; RNG is not sampled once per frame.
    nextDistance =
        distance +
        config.spawnSpacing +
        random.nextDouble() * (config.maxSpawnSpacing - config.spawnSpacing);
    if (random.nextDouble() >= config.spawnChance) return null;
    _nextId++;
    if (ledger.contains(item)) return null;
    _items.add(item);
    _routes.addAll(route);
    return item;
  }

  bool tryCollect(
    PowerUpPickupData item,
    PlayerCollisionPose before,
    PlayerCollisionPose after,
    double previousDistance,
  ) {
    if (!collision.intersects(item, before, after, previousDistance)) {
      return false;
    }
    item.active = false;
    item.collected = true;
    if (!ledger.claim(item)) return false;
    powers.activate(item.powerUp);
    return true;
  }

  void advance(
    double travel,
    PlayerCollisionPose before,
    PlayerCollisionPose after, {
    bool allowCollection = true,
  }) {
    for (final p in _items) {
      final previous = p.distanceAhead;
      p.distanceAhead -= travel;
      if (allowCollection) tryCollect(p, before, after, previous);
      if (p.distanceAhead < -runner.despawnDistance) p.active = false;
    }
    _items.removeWhere((p) => !p.active);
    for (final r in _routes) {
      r.near -= travel;
      r.far -= travel;
    }
    _routes.removeWhere((r) => r.far < -runner.playerDepth);
  }

  PowerPickupsSnapshot capture() => (
    random: random.state,
    nextId: _nextId,
    nextDistance: nextDistance,
    items: _items.map((p) => p.copy()).toList(),
    routes: _routes.map((r) => r.copy()).toList(),
  );
  void restore(PowerPickupsSnapshot s) {
    clearWorld();
    random.state = s.random;
    _nextId = s.nextId;
    nextDistance = s.nextDistance;
    _items.addAll(
      s.items.where((p) => !ledger.contains(p)).map((p) => p.copy()),
    );
    _routes.addAll(s.routes.map((r) => r.copy()));
  }

  void clearWorld() {
    for (final p in _items) {
      p.active = false;
    }
    _items.clear();
    _routes.clear();
  }

  void reset() {
    clearWorld();
    random.state = config.seed;
    _nextId = 0;
    nextDistance = config.spawnSpacing;
  }
}
