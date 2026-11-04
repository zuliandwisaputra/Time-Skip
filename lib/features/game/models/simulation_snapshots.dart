import 'collectible_data.dart';
import 'portal_data.dart';
import 'power_up_pickup_data.dart';
import 'run_state.dart';
import 'timeline_state.dart';
import 'timeline_variant.dart';
import 'era_type.dart';
import 'spawn_plan.dart';

typedef MovementSnapshot = ({
  MovementState state,
  int targetLane,
  double lanePosition,
  double laneStart,
  double laneElapsed,
  double actionElapsed,
  double speed,
});
typedef SpawnSnapshot = ({
  int random,
  int nextId,
  int pattern,
  double remaining,
  SpawnPlan? lastPlan,
});
typedef TimelineSnapshot = ({
  TimelineState state,
  List<TimelineObstacleSet> groups,
});
typedef CollectiblesSnapshot = ({
  int nextId,
  int pattern,
  int count,
  List<CollectibleData> items,
  List<CollectibleRouteSegment> routes,
});
typedef EnergyPickupsSnapshot = ({
  int random,
  int nextId,
  List<CollectibleData> items,
  List<CollectibleRouteSegment> routes,
});
typedef ShiftSnapshot = ({
  double cooldown,
  double effect,
  double age,
  int activations,
});
typedef PortalSnapshot = ({
  int random,
  int nextId,
  int entries,
  double nextDistance,
  double safeUntil,
  PortalData? portal,
});
typedef TransitionSnapshot = ({
  EraType? source,
  EraType? target,
  int lane,
  bool active,
  bool committed,
  double elapsed,
  double titleRemaining,
});
typedef PowerPickupsSnapshot = ({
  int random,
  int nextId,
  double nextDistance,
  List<PowerUpPickupData> items,
  List<CollectibleRouteSegment> routes,
});
