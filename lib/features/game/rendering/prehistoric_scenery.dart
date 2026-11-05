import 'dart:math' as math;
import 'dart:ui';
import '../world/runner_projection.dart';
import '../polish/visual_quality.dart';
import 'phase_a_art.dart';

abstract final class PrehistoricScenery {
  static void far(Canvas canvas, Size size, double phase, bool alternate) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = Gradient.linear(
          Offset.zero,
          Offset(0, size.height),
          const [Color(0xFF85D5F1), Color(0xFF538F49), Color(0xFF284A32)],
          const [0, .4, 1],
        ),
    );
    final image = PhaseAArt.distance;
    if (image == null) return;
    final drift = math.sin(phase * 6.28) * size.width * .025;
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      Rect.fromLTWH(
        -size.width * .2 + drift,
        -size.height * .035,
        size.width * 1.4,
        size.height * .43,
      ),
      Paint()..filterQuality = FilterQuality.medium,
    );
    if (alternate) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()..color = const Color(0x285C39AB),
      );
    }
  }

  static void mid(Canvas canvas, Size s, double phase, VisualQuality q) {
    for (var i = 0; i < q.decorations + 4; i++) {
      final x = (i / (q.decorations + 3)) * s.width * 1.25 - s.width * .12;
      PhaseAArt.prop(
        canvas,
        i % 2,
        Offset(x, s.height * (.38 + (i % 3) * .012)),
        s.width * (.21 + (i % 3) * .025),
      );
    }
  }

  static void near(
    Canvas canvas,
    Size s,
    double phase,
    double period,
    VisualQuality q,
  ) {
    final p = RunnerProjection(s);
    final count = q.decorations + 6;
    // Constant-size cyclic scenery, sorted far to near. Phase uses world travel.
    final depths = [
      for (var i = 0; i < count; i++)
        (index: i, depth: (i / count + phase / period) % 1),
    ];
    depths.sort((a, b) => a.depth.compareTo(b.depth));
    for (final entry in depths) {
      final i = entry.index, d = entry.depth, unit = p.unitsAtDepth(d);
      for (final side in [-1.0, 1.0]) {
        final index = i % 5 == 2
            ? 5
            : i % 5 == 3
            ? 4
            : i % 2;
        // The wide canopy stays outside the playable lane silhouettes.
        final lane = 1 + side * ((index < 2 ? 3.1 : 2.3) + (i % 3) * .16);
        final foot = p.project(lane, d);
        PhaseAArt.prop(
          canvas,
          index,
          foot,
          unit *
              (index == 4
                  ? 2.5
                  : index == 5
                  ? 2.1
                  : 5.8),
        );
        if (i.isEven) {
          PhaseAArt.prop(canvas, 4, p.project(1 + side * 1.95, d), unit * 2.2);
        }
      }
    }
  }
}
