import 'dart:math' as math;
import '../models/portal_data.dart';
import 'collision_manager.dart';

/// Swept intersection in world space; target lane alone never triggers entry.
class PortalTrigger {
  const PortalTrigger(this.playerDepth, this.laneWidth);
  final double playerDepth, laneWidth;
  bool intersects(
    PortalData portal,
    PlayerCollisionPose before,
    PlayerCollisionPose after,
    double previousDistance,
  ) {
    if (!portal.active || portal.triggered) return false;
    var enter = 0.0;
    var exit = 1.0;
    bool axis(double start, double end, double low, double high) {
      final delta = end - start;
      if (delta.abs() < 1e-12) return start >= low && start <= high;
      final a = (low - start) / delta;
      final b = (high - start) / delta;
      enter = math.max(enter, math.min(a, b));
      exit = math.min(exit, math.max(a, b));
      return enter <= exit;
    }

    final z = (playerDepth + portal.triggerSize.depth) / 2;
    final x = (before.width + portal.triggerSize.width) / 2;
    return axis(previousDistance, portal.distanceAhead, -z, z) &&
        axis(
          before.x - portal.lane * laneWidth,
          after.x - portal.lane * laneWidth,
          -x,
          x,
        ) &&
        axis(before.top, after.top, 0, double.infinity) &&
        axis(
          before.bottom,
          after.bottom,
          double.negativeInfinity,
          portal.triggerSize.height,
        );
  }
}
