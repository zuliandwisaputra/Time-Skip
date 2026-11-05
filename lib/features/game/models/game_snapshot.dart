import '../challenges/challenge_director.dart';
import 'broken_timeline_state.dart';
import 'collectible_data.dart';
import 'era_type.dart';
import 'power_up_state.dart';
import 'simulation_snapshots.dart';

/// Deep detached world copies. Score and difficulty are pure functions of distance.
class GameSnapshot {
  const GameSnapshot({
    required this.simulationTime,
    required this.distance,
    required this.baseScore,
    required this.era,
    required this.movement,
    required this.spawner,
    required this.timeline,
    required this.shards,
    required this.energyPickups,
    required this.energy,
    required this.shift,
    required this.portal,
    required this.transition,
    required this.powers,
    required this.powerPickups,
    required this.collectedIds,
    required this.safe,
    this.challenge,
    this.broken = const BrokenTimelineState(),
  });
  final ChallengeSnapshot? challenge;
  final BrokenTimelineState broken;
  final double simulationTime, distance, energy;
  final int baseScore;
  final EraType era;
  final MovementSnapshot movement;
  final SpawnSnapshot spawner;
  final TimelineSnapshot timeline;
  final CollectiblesSnapshot shards;
  final EnergyPickupsSnapshot energyPickups;
  final ShiftSnapshot shift;
  final PortalSnapshot portal;
  final TransitionSnapshot transition;
  final PowerUpState powers;
  final PowerPickupsSnapshot powerPickups;
  final Set<(CollectibleType, int)> collectedIds;
  final bool safe;
  Map<CollectibleType, int> get minimumSerials => {
    CollectibleType.chronoShard: shards.items.fold(
      shards.nextId,
      (n, p) => p.id < n ? p.id : n,
    ),
    CollectibleType.chronoEnergy: energyPickups.items.fold(
      energyPickups.nextId,
      (n, p) => -p.id - 1 < n ? -p.id - 1 : n,
    ),
    CollectibleType.powerUp: powerPickups.items.fold(
      powerPickups.nextId,
      (n, p) => p.id < n ? p.id : n,
    ),
  };
}
