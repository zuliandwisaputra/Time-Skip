import 'repeating_texture_paint.dart';
import 'dart:ui';
import '../world/runner_projection.dart';
import 'track_surface_renderer.dart';
import 'cyber_city_art.dart';

abstract final class CyberTrackRenderer {
  static final _texture = RepeatingTexturePaint();
  static void paint(Canvas c, Size s, double phase, bool alternate) {
    final p = RunnerProjection(s), image = CyberCityArt.surface!;
    Path strip(double left, double right, double near, double far) => Path()
      ..moveTo(p.project(left, far).dx, p.project(left, far).dy)
      ..lineTo(p.project(right, far).dx, p.project(right, far).dy)
      ..lineTo(p.project(right, near).dx, p.project(right, near).dy)
      ..lineTo(p.project(left, near).dx, p.project(left, near).dy)
      ..close();
    for (final pair in [(-1.15, -.5), (2.5, 3.15)]) {
      c.drawPath(
        strip(pair.$1, pair.$2, 1, -.45),
        Paint()
          ..color = alternate
              ? const Color(0xFF35305E)
              : const Color(0xFF223751),
      );
      for (var i = 0; i < 27; i++) {
        final z = i * 3.0 - phase;
        final depth = p.obstacleDepth(z, 55);
        c.drawLine(
          p.project(pair.$1, depth),
          p.project(pair.$2, depth),
          Paint()
            ..color = const Color(0x666095C1)
            ..strokeWidth = p.scaleAtDepth(depth),
        );
      }
    }
    final points = <Offset>[], uv = <Offset>[];
    for (var i = 0; i <= 64; i++) {
      final d = -.45 + i / 64 * 1.45,
          z = (1 - d / RunnerProjection.playerDepth) * 55;
      for (final lane in [-.5, 2.5]) {
        points.add(p.project(lane, d));
        uv.add(
          Offset(
            lane < 0 ? 0 : image.width.toDouble(),
            TrackSurfaceRenderer.surfaceV(z, phase, image.height),
          ),
        );
      }
    }
    final mesh = Vertices(
      VertexMode.triangleStrip,
      points,
      textureCoordinates: uv,
    );
    c.drawVertices(mesh, BlendMode.srcOver, _texture.forImage(image));
    mesh.dispose();
    c.drawPath(
      strip(-.5, 2.5, 1, -.45),
      Paint()..color = const Color(0x18303949),
    );
    if (alternate) {
      c.drawPath(
        strip(-.5, 2.5, 1, -.45),
        Paint()..color = const Color(0x666E289B),
      );
    }
    for (final edge in [-.5, 2.5]) {
      c.drawLine(
        p.project(edge, -.45),
        p.project(edge, 1),
        Paint()
          ..color = const Color(0xFF354776)
          ..strokeWidth = 7,
      );
      c.drawLine(
        p.project(edge, -.45),
        p.project(edge, 1),
        Paint()
          ..color = alternate
              ? const Color(0xFFFF68EF)
              : const Color(0xFF55F3FF)
          ..strokeWidth = 2,
      );
    }
    // Narrow energy conduits retain readable lane divisions. These cracks are
    // decorative on the roadside, never masquerading as fatal floor holes.
    if (alternate) {
      for (var i = 0; i < 9; i++) {
        final depth = p.obstacleDepth(i * 6.0 - phase, 55);
        for (final edge in [-.8, 2.8]) {
          final point = p.project(edge, depth), u = p.unitsAtDepth(depth);
          c.drawPath(
            Path()
              ..moveTo(point.dx - u * .15, point.dy - u * .2)
              ..lineTo(point.dx + u * .07, point.dy - u * .08)
              ..lineTo(point.dx - u * .03, point.dy)
              ..lineTo(point.dx + u * .18, point.dy + u * .12),
            Paint()
              ..color = const Color(0xCCFD6CF9)
              ..style = PaintingStyle.stroke
              ..strokeWidth = (u * .03).clamp(1, 3),
          );
        }
      }
    }
    for (final lane in [.5, 1.5]) {
      for (var i = 0; i < 13; i++) {
        final z = i * 6.0 - phase;
        if (z > 55) continue;
        final a = p.obstacleDepth(z, 55), b = p.obstacleDepth(z + 2.8, 55);
        c.drawLine(
          p.project(lane, a),
          p.project(lane, b),
          Paint()
            ..color = alternate
                ? const Color(0xFFFF9EF2)
                : const Color(0xFF83FAFF)
            ..strokeWidth = (p.scaleAtDepth(a) * 3).clamp(.5, 6),
        );
      }
    }
  }
}
