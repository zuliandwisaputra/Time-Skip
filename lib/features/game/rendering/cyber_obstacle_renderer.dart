import 'dart:math' as math;
import 'dart:ui';
import '../models/cyber_hazard_motion.dart';
import '../models/obstacle_data.dart';
import '../models/obstacle_type.dart';
import 'cyber_city_art.dart';

/// Presentation consumes the same clock, lane, lift and danger state as collision.
/// Warning footprints remain visible even while the physical emitter is off.
abstract final class CyberObstacleRenderer {
  static void paint(Canvas c, ObstacleData data, Size size, double unit) {
    final atlas = CyberCityArt.hazards!;
    final kind = data.definition!.cyberKind!;
    final motion = data.cyberMotion;
    final foot = Offset(size.width / 2, size.height);
    final ground = foot + Offset(0, data.lift * unit);
    final enabled = data.dangerous;
    final opacity = enabled
        ? 1.0
        : motion!.warning
        ? .35 + motion.charge * .3
        : .25;
    c.drawOval(
      Rect.fromCenter(
        center: ground,
        width: size.width * 1.12,
        height: unit * .18,
      ),
      Paint()..color = const Color(0x80202B45),
    );
    if (motion != null && motion.warning) {
      final target =
          ground + Offset((data.lane - data.visualLane) * 2 * unit / 1.7, 0);
      final source =
          ground +
          Offset((motion.sourceLane - data.visualLane) * 2 * unit / 1.7, 0);
      final pen = Paint()
        ..color = const Color(0xFFFFCA56)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.5, unit * .035);
      c.drawOval(
        Rect.fromCenter(
          center: target,
          width: size.width * 1.2,
          height: unit * .32,
        ),
        pen,
      );
      c.drawLine(source, target, pen);
      final sign = target - Offset(0, unit * .28);
      c.drawPath(
        Path()
          ..moveTo(sign.dx, sign.dy - unit * .38)
          ..lineTo(sign.dx - unit * .24, sign.dy)
          ..lineTo(sign.dx + unit * .24, sign.dy)
          ..close(),
        pen,
      );
      c.drawLine(
        sign - Offset(0, unit * .28),
        sign - Offset(0, unit * .12),
        pen,
      );
      c.drawCircle(
        sign - Offset(0, unit * .055),
        unit * .017,
        pen..style = PaintingStyle.fill,
      );
      // Charge arc communicates timing without relying solely on color or audio.
      c.drawArc(
        Rect.fromCenter(
          center: target,
          width: size.width * 1.3,
          height: unit * .4,
        ),
        -math.pi / 2,
        math.pi * 2 * motion.charge,
        false,
        pen..style = PaintingStyle.stroke,
      );
    }
    void sprite(int i, {double? height, double? width, Offset? at}) =>
        atlas.paint(
          c,
          i,
          at ?? foot,
          width ?? size.width,
          height: height ?? size.height,
          opacity: opacity,
        );
    switch (kind) {
      case CyberObstacleKind.guardRobot:
      case CyberObstacleKind.patrolRobot:
        sprite(0);
      case CyberObstacleKind.securityTerminal:
        sprite(5);
      case CyberObstacleKind.energyBarrier:
      case CyberObstacleKind.pulsingGate:
      case CyberObstacleKind.movingWall:
        sprite(1);
      case CyberObstacleKind.cargoContainer:
        sprite(3);
      case CyberObstacleKind.brokenPanel:
        sprite(4);
      case CyberObstacleKind.shutterPlatform:
        sprite(4, height: size.height * (enabled ? 1 : .18));
      case CyberObstacleKind.holographicRoadblock:
        sprite(1);
      case CyberObstacleKind.securityDrone:
        // Compact drone body plus an energized column, with matching bottom lift.
        sprite(7, height: unit * .72, at: foot - Offset(0, unit * .88));
        _field(c, foot, size.width, unit * .95, opacity);
      case CyberObstacleKind.damagedHover:
      case CyberObstacleKind.hoverTraffic:
        sprite(6, height: unit * .72);
        // The tall plasma/cargo field makes this lane blocker visibly higher
        // than jump apex; it is not an invisible tall hitbox on a low car.
        _field(
          c,
          foot - Offset(0, unit * .55),
          size.width * .9,
          unit * 1.05,
          opacity,
        );
      case CyberObstacleKind.laserGate:
      case CyberObstacleKind.sweepingLaser:
        final source = atlas.bounds[2];
        // Use the authored emitter/beam, remapped to the exact .8–1.9 opening.
        final beam = Rect.fromLTWH(
          source.left + source.width * .08,
          source.top + source.height * .07,
          source.width * .84,
          source.height * .29,
        );
        for (final x in [size.width * .03, size.width * .97]) {
          c.drawLine(
            Offset(x, ground.dy),
            Offset(x, foot.dy - unit * 1.9),
            Paint()
              ..color = const Color(0xFF899FBA)
              ..strokeWidth = unit * .07,
          );
        }
        c.drawImageRect(
          atlas.image,
          beam,
          Rect.fromLTWH(0, foot.dy - unit * 1.9, size.width, unit * 1.1),
          Paint()
            ..filterQuality = FilterQuality.medium
            ..color = Color.fromRGBO(255, 255, 255, opacity),
        );
    }
    if (data.type == ObstacleType.jump && enabled) {
      final center = foot - Offset(0, size.height * .55),
          r = math.min(size.width * .12, unit * .16);
      c.drawPath(
        Path()
          ..moveTo(center.dx - r, center.dy + r * .4)
          ..lineTo(center.dx, center.dy - r * .5)
          ..lineTo(center.dx + r, center.dy + r * .4),
        Paint()
          ..color = const Color(0xFFFFF5C8)
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1, unit * .035),
      );
    }
  }

  static void _field(
    Canvas c,
    Offset foot,
    double width,
    double height,
    double opacity,
  ) {
    final rect = Rect.fromLTWH(
      foot.dx - width / 2,
      foot.dy - height,
      width,
      height,
    );
    c.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(width * .15)),
      Paint()
        ..shader = Gradient.linear(rect.bottomCenter, rect.topCenter, [
          Color.fromRGBO(74, 245, 255, .55 * opacity),
          Color.fromRGBO(203, 89, 255, .3 * opacity),
        ]),
    );
    for (var i = 0; i < 4; i++) {
      final y = rect.top + (i + .5) * rect.height / 4;
      c.drawLine(
        Offset(rect.left, y),
        Offset(rect.right, y),
        Paint()
          ..color = Color.fromRGBO(151, 255, 255, .8 * opacity)
          ..strokeWidth = math.max(1, width * .02),
      );
    }
  }
}
