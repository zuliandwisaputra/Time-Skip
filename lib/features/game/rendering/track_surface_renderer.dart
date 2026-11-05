import 'repeating_texture_paint.dart';
import 'dart:ui';
import '../world/runner_projection.dart';
import 'phase_a_art.dart';

abstract final class TrackSurfaceRenderer {
  /// A fixed ground landmark approaches the runner as travel increases.
  /// Repeating the phase by six world units advances exactly one texture tile.
  static double surfaceV(
    double distanceAhead,
    double travelPhase,
    int height,
  ) => (distanceAhead + travelPhase) / 6 * height;
  static final _texture = RepeatingTexturePaint();
  static void paint(
    Canvas canvas,
    Size size,
    double travelPhase,
    bool alternate,
  ) {
    final image = PhaseAArt.dirt;
    if (image == null) return;
    final p = RunnerProjection(size);
    final positions = <Offset>[], uvs = <Offset>[];
    const strips = 64;
    for (var i = 0; i <= strips; i++) {
      final d = -.45 + i / strips * 1.45;
      final z = (1 - d / RunnerProjection.playerDepth) * 55;
      for (final side in [-.5, 2.5]) {
        positions.add(p.project(side, d));
        uvs.add(
          Offset(
            side < 0 ? 0 : image.width.toDouble(),
            surfaceV(z, travelPhase, image.height),
          ),
        );
      }
    }
    final mesh = Vertices(
      VertexMode.triangleStrip,
      positions,
      textureCoordinates: uvs,
    );
    canvas.drawVertices(mesh, BlendMode.srcOver, _texture.forImage(image));
    mesh.dispose();
    for (final side in [-.5, 2.5]) {
      final path = Path()
        ..moveTo(p.project(side, -.45).dx, p.project(side, -.45).dy)
        ..lineTo(p.project(side, 1).dx, p.project(side, 1).dy);
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0x77533926)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5,
      );
    }
    // Worn lane trails, not a glowing debug grid.
    for (final lane in [.5, 1.5]) {
      for (var i = 0; i < 18; i++) {
        final z = i * 4.0 - travelPhase;
        final d = p.obstacleDepth(z, 55), e = p.obstacleDepth(z + 1.5, 55);
        canvas.drawLine(
          p.project(lane, d),
          p.project(lane, e),
          Paint()
            ..color = const Color(0x65FFF0BB)
            ..strokeWidth = (p.scaleAtDepth(d) * 2).clamp(.4, 3),
        );
      }
    }
    if (alternate) {
      final road = Path()
        ..addPolygon([
          p.project(-.5, -.45),
          p.project(2.5, -.45),
          p.project(2.5, 1),
          p.project(-.5, 1),
        ], true);
      canvas.drawPath(road, Paint()..color = const Color(0x285E35AD));
    }
  }
}
