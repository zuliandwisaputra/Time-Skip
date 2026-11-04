import 'dart:math' as math;
import 'dart:ui';
import '../models/era_config.dart';
import 'visual_quality.dart';

/// Bounded vector details behind the track; no dynamic components or assets.
class SceneryDetails {
  static void paint(
    Canvas canvas,
    Size s,
    double phase,
    SceneryStyle style,
    EraPalette palette,
    VisualQuality quality,
  ) {
    final ink = Paint(), w = s.width, h = s.height, t = phase * quality.motion;
    final horizon = h * .23;
    void line(Offset a, Offset b, Color c, double width) {
      canvas.drawLine(
        a,
        b,
        ink
          ..color = c
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round,
      );
      ink.style = PaintingStyle.fill;
    }

    if (style == SceneryStyle.jungle) {
      // Long-neck dinosaur in the far valley; never in an obstacle lane.
      final x = w * .19 + math.sin(t * 5) * w * .01, y = horizon * .85;
      canvas.drawOval(
        Rect.fromLTWH(x - 20, y, 38, 13),
        ink..color = palette.silhouette,
      );
      final neck = Path()
        ..moveTo(x + 11, y + 4)
        ..quadraticBezierTo(x + 22, y - 5, x + 18, y - 24)
        ..lineTo(x + 24, y - 25)
        ..quadraticBezierTo(x + 30, y, x + 15, y + 10)
        ..close();
      canvas.drawPath(neck, ink);
      canvas.drawOval(Rect.fromLTWH(x + 17, y - 30, 15, 8), ink);
      for (final dx in [-12.0, 9.0]) {
        line(
          Offset(x + dx, y + 8),
          Offset(x + dx - 2, y + 22),
          palette.silhouette,
          4,
        );
      }
      line(Offset(x - 16, y + 5), Offset(x - 37, y - 1), palette.silhouette, 4);
      // Fog follows the horizon and leaves remain at the edges.
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(w * .5, horizon + 18),
          width: w * 1.2,
          height: 30,
        ),
        ink..color = const Color(0x22E9FFF0),
      );
      for (var i = 0; i < quality.particles; i++) {
        final side = i.isEven ? .08 : .92,
            x = w * side + math.sin(t * 12 + i) * 10,
            y = h * (.30 + (i / quality.particles) * .55);
        canvas.drawOval(
          Rect.fromCenter(center: Offset(x, y), width: 5, height: 2),
          ink..color = const Color(0xAAFFD17F),
        );
      }
    } else if (style == SceneryStyle.city) {
      // Elevated background road, compact cars and a construction crane.
      line(
        Offset(0, horizon + 23),
        Offset(w, horizon + 23),
        const Color(0xFF8FACC1),
        3,
      );
      for (var i = 0; i < quality.decorations ~/ 3; i++) {
        final x = ((i * .32 + t * .1) % 1) * w;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, horizon + 11, 24, 9),
            const Radius.circular(3),
          ),
          ink
            ..color = i.isEven
                ? const Color(0xFFFFBE75)
                : const Color(0xFF6DE5EE),
        );
        canvas.drawRect(
          Rect.fromLTWH(x + 7, horizon + 7, 12, 5),
          ink..color = const Color(0xFFCEE6F1),
        );
        for (final dx in [4.0, 19.0]) {
          canvas.drawCircle(
            Offset(x + dx, horizon + 21),
            2,
            ink..color = const Color(0xFF263D59),
          );
        }
      }
      line(
        Offset(w * .83, horizon + 10),
        Offset(w * .83, horizon - 60),
        const Color(0xFFE8B064),
        2,
      );
      line(
        Offset(w * .72, horizon - 58),
        Offset(w * .94, horizon - 58),
        const Color(0xFFE8B064),
        3,
      );
      line(
        Offset(w * .74, horizon - 58),
        Offset(w * .74, horizon - 29),
        const Color(0xFFE8B064),
        1,
      );
    } else {
      // Drones and hover traffic, away from the play corridor.
      for (var i = 0; i < quality.decorations ~/ 3; i++) {
        final x = w * (.12 + i * .24) + math.sin(t * 8 + i) * 8,
            y = horizon * (.64 + (i % 2) * .2);
        final color = i.isEven
            ? const Color(0xFF6FEFFF)
            : const Color(0xFFFF99D6);
        canvas.drawOval(
          Rect.fromCenter(center: Offset(x, y), width: 20, height: 6),
          ink..color = color.withValues(alpha: .65),
        );
        for (final side in [-1.0, 1.0]) {
          line(Offset(x + side * 10, y), Offset(x + side * 18, y), color, 2);
        }
        line(
          Offset(x - 7, y + 7),
          Offset(x + 7, y + 7),
          color.withValues(alpha: .2),
          3,
        );
      }
      for (var i = 0; i < quality.particles; i++) {
        final x = w * (i + .5) / quality.particles,
            y = horizon + math.sin(t * 10 + i) * 12;
        canvas.drawRect(
          Rect.fromCenter(center: Offset(x, y), width: 3, height: 3),
          ink..color = palette.accent.withValues(alpha: .45),
        );
      }
    }
    if (palette.alternateDecor) {
      for (var i = 0; i < quality.particles ~/ 2; i++) {
        final x = w * (i + .3) / (quality.particles / 2),
            y = horizon * (.8 + (i % 2) * .2);
        line(
          Offset(x, y),
          Offset(x + 12, y),
          palette.flash.withValues(alpha: .35 * quality.distortion),
          2,
        );
      }
    }
  }
}
