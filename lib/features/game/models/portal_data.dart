import 'era_type.dart';
import 'portal_config.dart';

/// Nonfatal world trigger. Its identity and entry flag are independent of render.
class PortalData {
  PortalData({
    required this.id,
    required this.lane,
    required this.distanceAhead,
    required this.targetEra,
    required this.triggerSize,
  });
  final int id, lane;
  final EraType targetEra;
  final PortalTriggerSize triggerSize;
  double distanceAhead;
  PortalData copy() =>
      PortalData(
          id: id,
          lane: lane,
          targetEra: targetEra,
          triggerSize: triggerSize,
          distanceAhead: distanceAhead,
        )
        ..active = active
        ..triggered = triggered;
  bool active = true;
  bool triggered = false;
}
