import 'collectible_data.dart';
import 'power_up_type.dart';

class PowerUpPickupData extends CollectibleData {
  PowerUpPickupData({
    required super.id,
    required super.lane,
    required super.distanceAhead,
    required super.halfExtent,
    required this.powerUp,
  }) : super(
         elevation: 0.8,
         pattern: ShardPattern.line,
         type: CollectibleType.powerUp,
       );
  final PowerUpType powerUp;
  @override
  PowerUpPickupData copy() =>
      PowerUpPickupData(
          id: id,
          lane: lane,
          distanceAhead: distanceAhead,
          halfExtent: halfExtent,
          powerUp: powerUp,
        )
        ..active = active
        ..collected = collected;
}
