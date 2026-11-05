import 'dart:math' as math;
import 'dart:ui';
import '../world/runner_projection.dart';
import '../polish/visual_quality.dart';
import 'modern_city_art.dart';

abstract final class ModernCityScenery {
  static void far(Canvas c, Size s, double phase, bool alternate) {
    c.drawRect(Offset.zero & s, Paint()..color = const Color(0xFFB9CCD6));
    final image = ModernCityArt.skyline!;
    c.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      Rect.fromLTWH(
        -s.width * .18 + math.sin(phase * 6.28) * s.width * .02,
        -s.height * .06,
        s.width * 1.36,
        s.height * .49,
      ),
      Paint()
        ..filterQuality = FilterQuality.medium
        ..colorFilter = alternate
            ? const ColorFilter.mode(Color(0x55724ACD), BlendMode.srcATop)
            : null,
    );
  }

  static void mid(
    Canvas c,
    Size s,
    double phase,
    bool alternate,
    VisualQuality q,
  ) {
    final atlas = ModernCityArt.props!;
    for (var i = 0; i < q.decorations; i++) {
      final side = i.isEven ? -1 : 1;
      final x =
          s.width / 2 +
          side * s.width * (.13 + (i ~/ 2) * .09) +
          math.sin(phase * 6.28) * 3;
      atlas.paint(
        c,
        i % 2,
        Offset(x, s.height * .365),
        s.width * (.12 + (i % 3) * .02),
        alternate: alternate,
      );
    }
    atlas.paint(
      c,
      5,
      Offset(s.width / 2, s.height * .395),
      s.width * .47,
      alternate: alternate,
    );
  }

  static void near(
    Canvas c,
    Size s,
    double phase,
    double period,
    bool alternate,
    VisualQuality q,
  ) {
    final p = RunnerProjection(s), atlas = ModernCityArt.props!;
    final n = q.decorations + 4;
    final entries = [
      for (var i = 0; i < n; i++) (id: i, depth: (i / n + phase / period) % 1),
    ]..sort((a, b) => a.depth.compareTo(b.depth));
    for (final entry in entries) {
      final i = entry.id, d = entry.depth, unit = p.unitsAtDepth(d);
      for (final side in [-1.0, 1.0]) {
        final alternateSide = side < 0 ? 0 : 1;
        final id = (i + alternateSide) % 8;
        // Building footprints and construction equipment remain outside the road.
        final index = switch (id) {
          0 || 1 => id,
          2 => 2,
          3 => 3,
          4 => 4,
          5 => 6,
          _ => 7,
        };
        final width =
            unit *
            (index < 2
                ? 4.3
                : index == 6
                ? 3.6
                : index == 2
                ? 2.3
                : index == 3
                ? 1.1
                : 2.0);
        final lateral = index < 2
            ? 3.1
            : index == 6
            ? 3.0
            : 2.25;
        final foot = p.project(1 + side * lateral, d);
        c.drawOval(
          Rect.fromCenter(center: foot, width: width * .85, height: unit * .28),
          Paint()..color = const Color(0x33425263),
        );
        atlas.paint(c, index, foot, width, alternate: alternate);
        if (alternate && (index == 4 || index < 2)) {
          // Billboard content changes to animated cyan temporal scan bands.
          for (var band = 0; band < 3; band++) {
            final y = foot.dy - width * (.25 + band * .3);
            c.drawLine(
              Offset(foot.dx - width * .32, y),
              Offset(foot.dx + width * .32, y),
              Paint()
                ..color = const Color(0xAA79FFFF)
                ..strokeWidth = math.max(1, unit * .035),
            );
          }
          if (index == 4) {
            atlas.paint(
              c,
              4,
              foot + Offset(math.sin(phase * 7) * unit * .12, 0),
              width,
              alternate: true,
              opacity: .22,
            );
          }
        }
      }
    }
  }
}
