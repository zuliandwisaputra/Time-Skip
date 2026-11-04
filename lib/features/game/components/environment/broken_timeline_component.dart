import '../../polish/visual_quality.dart';
import 'dart:ui';
import 'dart:math' as math;
import 'package:flame/components.dart';
import '../../systems/runner_session.dart';

/// One fixed vector layer: never allocates decorative Flame children.
class BrokenTimelineComponent extends Component with HasGameReference {
  BrokenTimelineComponent(
    this.session, {
    required this.reducedMotion,
    this.visuals = const VisualQuality(),
  }) : super(priority: -15);
  final RunnerSession session;
  final bool reducedMotion;
  final VisualQuality visuals;
  final Paint _paint = Paint();
  @override
  void render(Canvas canvas) {
    if (!session.broken.active) return;
    final w = game.size.x,
        h = game.size.y,
        intensity = session.broken.config.visualIntensity;
    void polygon(List<Offset> points, Color color) {
      final path = Path()..addPolygon(points, true);
      canvas.drawPath(path, _paint..color = color.withValues(alpha: intensity));
    }

    // Volcanic silhouette behind modern towers and a neon cyber skyline.
    polygon([
      Offset(0, h * .31),
      Offset(w * .12, h * .13),
      Offset(w * .18, h * .19),
      Offset(w * .24, h * .29),
    ], const Color(0xFF69426B));
    for (var i = 0; i < 5; i++) {
      final x = w * (.65 + i * .075), height = h * (.06 + (i % 3) * .025);
      canvas.drawRect(
        Rect.fromLTWH(x, h * .30 - height, w * .045, height),
        _paint..color = const Color(0xFF352E5B).withValues(alpha: intensity),
      );
      canvas.drawLine(
        Offset(x, h * .30 - height),
        Offset(x + w * .045, h * .30 - height),
        _paint
          ..color = const Color(0xFF65E6F6).withValues(alpha: intensity)
          ..strokeWidth = 2,
      );
    }
    final scroll = reducedMotion ? 0.0 : (session.broken.distance / 50) % 1;
    for (var i = 0; i < visuals.particles; i++) {
      final depth = (i / visuals.particles + scroll) % 1,
          y = h * (.29 + .58 * depth * depth),
          side = i.isEven ? -1 : 1;
      final x = w / 2 + side * w * (.12 + .38 * depth),
          r = w * (.014 + .035 * depth);
      // Prehistoric trees alternate with floating holograms/portal fragments.
      if (i % 3 == 0) {
        canvas.drawRect(
          Rect.fromLTWH(x - r * .13, y - r, r * .26, r * 1.8),
          _paint..color = const Color(0xFF86604D).withValues(alpha: intensity),
        );
        polygon([
          Offset(x - r, y),
          Offset(x, y - r * 2.5),
          Offset(x + r, y),
        ], const Color(0xFF438D7B));
      } else {
        polygon([
          Offset(x, y - r),
          Offset(x + r * .65, y),
          Offset(x, y + r),
          Offset(x - r * .65, y),
        ], i.isEven ? const Color(0xFF66E9FA) : const Color(0xFFDB9AF6));
        canvas.drawLine(
          Offset(x - r * 1.4, y + r * 1.4),
          Offset(x + r * 1.4, y + r * 1.4),
          _paint
            ..color = const Color(0xFFDB9AF6).withValues(alpha: intensity * .4)
            ..strokeWidth = 1,
        );
      }
    }
    // Thin temporal fractures stay outside the central runner corridor.
    for (final side in [0.0, 1.0]) {
      final x = w * (side == 0 ? .08 : .92),
          glitch = reducedMotion ? 0.0 : math.sin(session.timeAlive * 2) * 3;
      final crack = Path()
        ..moveTo(x, h * .28)
        ..lineTo(x + glitch + 12, h * .4)
        ..lineTo(x - 7, h * .44)
        ..lineTo(x + 9, h * .56);
      canvas.drawPath(
        crack,
        _paint
          ..color = const Color(
            0xFFD9B4FF,
          ).withValues(alpha: intensity * visuals.distortion * .6)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
      _paint.style = PaintingStyle.fill;
    }
  }
}
