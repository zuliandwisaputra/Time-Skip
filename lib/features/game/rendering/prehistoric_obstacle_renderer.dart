import 'dart:math' as math;
import 'dart:ui';
import '../models/obstacle_data.dart';
import '../models/prehistoric_hazard_motion.dart';
import 'prehistoric_hazard_art.dart';
import 'phase_a_art.dart';

abstract final class PrehistoricObstacleRenderer {
  static void paint(Canvas c, ObstacleData data, Size size, double unit) {
    final foot = Offset(size.width / 2, size.height),
        ground = foot + Offset(0, data.lift * unit);
    final motion = data.prehistoricMotion;
    c.drawOval(
      Rect.fromCenter(
        center: ground,
        width: size.width * 1.12,
        height: unit * .18,
      ),
      Paint()..color = const Color(0x70352C1B),
    );
    if (motion != null && motion.progress < 1) {
      final target =
          ground + Offset((data.lane - data.visualLane) * 2 * unit / 1.7, 0);
      final pen = Paint()
        ..color = const Color(0xFFFFC44D)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.5, unit * .04);
      c.drawOval(
        Rect.fromCenter(
          center: target,
          width: size.width * 1.15,
          height: unit * .3,
        ),
        pen,
      );
      c.drawLine(ground, target, pen);
      final tip = target - Offset(0, unit * .7);
      c.drawPath(
        Path()
          ..moveTo(tip.dx, tip.dy)
          ..lineTo(tip.dx - unit * .22, tip.dy + unit * .36)
          ..lineTo(tip.dx + unit * .22, tip.dy + unit * .36)
          ..close(),
        pen,
      );
      c.drawLine(tip + Offset(0, unit * .1), tip + Offset(0, unit * .24), pen);
    }
    final kind = data.definition!.prehistoricKind!;
    final atlas = PrehistoricHazardArt.atlas!;
    if (kind == PrehistoricHazardKind.overheadLog) {
      for (final x in [size.width * .03, size.width * .97]) {
        c.drawLine(
          Offset(x, ground.dy),
          Offset(x, foot.dy - unit * 1.9),
          Paint()
            ..color = const Color(0xFF715335)
            ..strokeWidth = unit * .07,
        );
      }
      PhaseAArt.prop(
        c,
        3,
        foot - Offset(0, data.hitbox.bottom * unit),
        size.width,
        height: unit * 1.1,
      );
      return;
    }
    final index = switch (kind) {
      PrehistoricHazardKind.dinosaur =>
        motion == null || motion.warning ? 0 : (motion.elapsed * 8).floor() % 4,
      PrehistoricHazardKind.lava => 4,
      PrehistoricHazardKind.fallingTree => 5,
      PrehistoricHazardKind.plant => 6,
      PrehistoricHazardKind.fallingRock => 7,
      PrehistoricHazardKind.overheadLog => 5,
    };
    atlas.paint(c, index, foot, size.width, height: size.height);
  }
}
