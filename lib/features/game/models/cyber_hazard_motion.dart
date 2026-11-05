import 'dart:math' as math;

enum CyberObstacleKind {
  energyBarrier,
  guardRobot,
  laserGate,
  cargoContainer,
  holographicRoadblock,
  brokenPanel,
  securityTerminal,
  damagedHover,
  securityDrone,
  hoverTraffic,
  pulsingGate,
  patrolRobot,
  movingWall,
  shutterPlatform,
  sweepingLaser;

  bool get dynamic => index >= securityDrone.index;
  CyberObstacleKind get counterpart => switch (this) {
    energyBarrier => securityDrone,
    securityDrone => energyBarrier,
    guardRobot => patrolRobot,
    patrolRobot => guardRobot,
    laserGate => sweepingLaser,
    sweepingLaser => laserGate,
    cargoContainer => shutterPlatform,
    shutterPlatform => cargoContainer,
    holographicRoadblock => brokenPanel,
    brokenPanel => holographicRoadblock,
    securityTerminal => pulsingGate,
    pulsingGate => securityTerminal,
    damagedHover => hoverTraffic,
    hoverTraffic => damagedHover,
    movingWall => energyBarrier,
  };
  bool get timed => this == pulsingGate || this == shutterPlatform;
}

/// Deterministic obstacle clock, copied with the world snapshot. Danger windows
/// are separate from lifecycle `active`: an open gate remains a live model.
class CyberHazardMotion {
  CyberHazardMotion({
    required this.kind,
    required this.sourceLane,
    required this.targetLane,
    this.warningDuration = 1.2,
    this.moveDuration = .65,
    this.activeDuration = .9,
    this.inactiveDuration = 1,
    this.elapsed = 0,
  }) : assert(kind.dynamic),
       assert(warningDuration > 0),
       assert(moveDuration > 0),
       assert(activeDuration > 0),
       assert(inactiveDuration > 0);
  final CyberObstacleKind kind;
  final double sourceLane,
      targetLane,
      warningDuration,
      moveDuration,
      activeDuration,
      inactiveDuration;
  double elapsed;
  double get cycle => warningDuration + activeDuration + inactiveDuration;
  double _phaseAt(double time) {
    if (!kind.timed) return time;
    final value = time % cycle;
    // Floating-point remainder at an exact cycle boundary can be cycle-epsilon.
    return cycle - value < 1e-9 ? 0 : value;
  }

  double get phase => _phaseAt(elapsed);
  double get progress =>
      ((elapsed - warningDuration) / moveDuration).clamp(0, 1);
  bool warningAt(double time) => _phaseAt(time) < warningDuration;
  bool dangerousAt(double time) {
    final t = _phaseAt(time);
    return t >= warningDuration &&
        (!kind.timed || t < warningDuration + activeDuration);
  }

  bool get warning => warningAt(elapsed);
  bool get dangerous => dangerousAt(elapsed);
  double get charge => warning
      ? (phase / warningDuration).clamp(0, 1)
      : dangerous
      ? 1
      : 0;
  double get lane => sourceLane + (targetLane - sourceLane) * progress;
  double get lift => kind == CyberObstacleKind.securityDrone
      ? .8 + 4 * (1 - progress)
      : kind == CyberObstacleKind.hoverTraffic
      ? .15
      : 0;
  double get minimumLane => math.min(sourceLane, targetLane);
  double get maximumLane => math.max(sourceLane, targetLane);
  void step(double dt) {
    elapsed += dt;
  }

  CyberHazardMotion copy() => CyberHazardMotion(
    kind: kind,
    sourceLane: sourceLane,
    targetLane: targetLane,
    warningDuration: warningDuration,
    moveDuration: moveDuration,
    activeDuration: activeDuration,
    inactiveDuration: inactiveDuration,
    elapsed: elapsed,
  );
  static CyberHazardMotion? forSpawn(
    CyberObstacleKind? kind,
    int lane,
    int safeLane, {
    double warningDuration = 1.2,
  }) {
    if (kind == null || !kind.dynamic) return null;
    final source = kind.timed
        ? lane.toDouble()
        : safeLane == 1
        ? (lane == 0 ? -.7 : 2.7)
        : [0, 1, 2].firstWhere((v) => v != lane && v != safeLane).toDouble();
    return CyberHazardMotion(
      kind: kind,
      sourceLane: source,
      targetLane: lane.toDouble(),
      warningDuration: warningDuration,
    );
  }

  /// Exact active fractions of a simulation step, including a gate changing
  /// state partway through a swept collision. Never test an entire off frame.
  Iterable<(double, double)> dangerWindows(double from, double to) sync* {
    if (to <= from) {
      if (dangerousAt(to)) yield (0, 1);
      return;
    }
    var cursor = from;
    while (cursor < to - 1e-12) {
      double boundary;
      if (!kind.timed) {
        boundary = cursor < warningDuration ? warningDuration : to;
      } else {
        final start = (cursor / cycle).floor() * cycle;
        boundary =
            [
              start + warningDuration,
              start + warningDuration + activeDuration,
              start + cycle,
            ].firstWhere(
              (t) => t > cursor + 1e-10,
              orElse: () => start + cycle + warningDuration,
            );
      }
      final end = math.min(to, boundary);
      if (dangerousAt((cursor + end) / 2)) {
        yield ((cursor - from) / (to - from), (end - from) / (to - from));
      }
      cursor = end;
    }
  }
}
