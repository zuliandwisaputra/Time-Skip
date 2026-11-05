import 'dart:math' as math;
import 'dart:ui';
import '../models/obstacle_data.dart';
import '../models/obstacle_type.dart';
import '../models/city_hazard_motion.dart';
import 'modern_city_art.dart';

abstract final class ModernObstacleRenderer {
  static void paint(Canvas c, ObstacleData data, Size size, double unit) {
    final atlas = ModernCityArt.hazards!;
    final kind = data.definition?.cityKind ?? CityObstacleKind.parkedCar;
    final foot = Offset(size.width / 2, size.height);
    final ground = foot + Offset(0, data.lift * unit);
    c.drawOval(
      Rect.fromCenter(
        center: ground,
        width: size.width * 1.15,
        height: unit * .18,
      ),
      Paint()..color = const Color(0x66303940),
    );
    final motion = data.motion;
    if (motion != null && !motion.settled) {
      final horizontal = unit / 1.7;
      final target =
          ground + Offset((data.lane - data.visualLane) * 2 * horizontal, 0);
      final source =
          ground +
          Offset((motion.sourceLane - data.visualLane) * 2 * horizontal, 0);
      final pulse = .7 + .2 * math.sin(motion.elapsed * 14);
      final warning = Paint()
        ..color = Color.fromRGBO(255, 192, 55, pulse)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.5, unit * .045);
      // Persistent footprint and direction arrow, not just a one-frame flash.
      c.drawOval(
        Rect.fromCenter(
          center: target,
          width: size.width * 1.2,
          height: unit * .34,
        ),
        warning,
      );
      c.drawLine(source, target, warning);
      final sign = target - Offset(0, unit * .35);
      c.drawPath(
        Path()
          ..moveTo(sign.dx, sign.dy - unit * .36)
          ..lineTo(sign.dx - unit * .22, sign.dy)
          ..lineTo(sign.dx + unit * .22, sign.dy)
          ..close(),
        warning,
      );
      c.drawLine(
        sign - Offset(0, unit * .26),
        sign - Offset(0, unit * .13),
        warning,
      );
      c.drawCircle(
        sign - Offset(0, unit * .06),
        unit * .015,
        warning..style = PaintingStyle.fill,
      );
      if (kind == CityObstacleKind.craneDrop) {
        for (final side in [-.3, .3]) {
          c.drawLine(
            foot + Offset(size.width * side, -size.height),
            foot + Offset(size.width * side, -size.height - unit * 2),
            Paint()
              ..color = const Color(0xFF67574C)
              ..strokeWidth = math.max(1, unit * .035),
          );
        }
      }
    }
    switch (kind) {
      case CityObstacleKind.parkedCar:
      case CityObstacleKind.crossingCar:
        atlas.paint(c, 0, foot, size.width, height: size.height);
      case CityObstacleKind.mergingBus:
        atlas.paint(c, 1, foot, size.width, height: size.height);
      case CityObstacleKind.barrier:
        atlas.paint(c, 2, foot, size.width, height: size.height);
      case CityObstacleKind.cone:
        atlas.paint(c, 3, foot, size.width, height: size.height);
      case CityObstacleKind.tyres:
        atlas.paint(c, 5, foot, size.width, height: size.height);
      case CityObstacleKind.materials:
        atlas.paint(c, 4, foot, size.width, height: size.height);
      case CityObstacleKind.crates:
      case CityObstacleKind.craneDrop:
        // Stack complete material sprites instead of stretching a small box.
        for (var i = 0; i < 2; i++) {
          atlas.paint(
            c,
            4,
            foot - Offset(0, size.height * i / 2),
            size.width,
            height: size.height / 2,
          );
        }
      case CityObstacleKind.roadSign:
        atlas.paint(c, 7, foot, size.width, height: size.height);
      case CityObstacleKind.constructionVehicle:
        ModernCityArt.props!.paint(c, 6, foot, size.width, height: size.height);
      case CityObstacleKind.gate:
      case CityObstacleKind.movingGate:
        final bottom = data.hitbox.bottom * unit;
        final source = atlas.bounds[6];
        // Slice the textured beam from the atlas and place its lower edge at
        // the exact slide clearance. The beam is higher than maximum jump feet.
        final beam = Rect.fromLTWH(
          source.left + source.width * .12,
          source.top + source.height * .17,
          source.width * .76,
          source.height * .22,
        );
        for (final x in [size.width * .03, size.width * .97]) {
          c.drawLine(
            Offset(x, ground.dy),
            Offset(x, foot.dy - bottom - unit * 1.2),
            Paint()
              ..color = const Color(0xFF929CA5)
              ..strokeWidth = unit * .07,
          );
        }
        c.drawImageRect(
          atlas.image,
          beam,
          Rect.fromLTWH(
            0,
            foot.dy - bottom - unit * 1.1,
            size.width,
            unit * 1.1,
          ),
          Paint()..filterQuality = FilterQuality.medium,
        );
    }
    // Clear action markings on the object, not a replacement for its silhouette.
    if (data.type == ObstacleType.jump) {
      final center = foot - Offset(0, size.height * .55),
          r = math.min(size.width * .12, unit * .16);
      c.drawPath(
        Path()
          ..moveTo(center.dx - r, center.dy + r * .4)
          ..lineTo(center.dx, center.dy - r * .5)
          ..lineTo(center.dx + r, center.dy + r * .4),
        Paint()
          ..color = const Color(0xFFF8F3CF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1, unit * .035),
      );
    }
  }
}
