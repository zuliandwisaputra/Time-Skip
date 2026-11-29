import 'dart:math' as math;
import 'dart:ui';

import '../models/era_type.dart';
import '../polish/visual_quality.dart';
import '../world/render_view.dart';
import '../world/runner_projection.dart';
import 'cyber_city_art.dart';
import 'mesh_builder.dart';
import 'modern_city_art.dart';
import 'phase_a_art.dart';
import 'repeating_texture_paint.dart';
import 'track_surface_renderer.dart';
import 'world_art.dart';

/// Ground plane, road surface and road markings in true perspective.
///
/// Everything is laid out in metres ahead of the runner and runs all the way to
/// the vanishing point, where aerial-perspective fog dissolves it into the sky
/// haze. There is no visible "end" of the road any more.
abstract final class WorldGroundRenderer {
  /// Distance of the farthest ground row; it projects within a pixel of the horizon.
  static const farDistance = 2400.0;
  static const nearDistance = -7.0;

  /// Ground texture phases repeat on this period (all tile sizes divide it).
  static const phasePeriod = 120.0;

  static final _ground = RepeatingTexturePaint();
  static final _mesh = MeshBuilder();
  static final _plain = Paint();
  static final _rows = <double>[];
  static Size _rowsFor = Size.zero;

  static List<double> rows(RunnerProjection p) {
    if (_rowsFor == p.canvasSize && _rows.isNotEmpty) return _rows;
    _rowsFor = p.canvasSize;
    _rows.clear();
    // Uniform in projected scale, i.e. roughly uniform in screen rows, with a
    // bias toward the horizon where the distance per pixel grows quickly.
    double scale(double z) =>
        1 / (1 + 3.2 * z / RunnerProjection.referenceDistance);
    final near = scale(nearDistance), far = scale(farDistance);
    const count = 60;
    for (var i = 0; i <= count; i++) {
      final t = math.pow(i / count, 1.35).toDouble();
      final s = near + (far - near) * t;
      _rows.add(RunnerProjection.referenceDistance / 3.2 * (1 / s - 1));
    }
    return _rows;
  }

  static void paint(
    Canvas canvas,
    Size size, {
    required EraType era,
    required double travel,
    required bool alternate,
    VisualQuality quality = const VisualQuality(),
  }) {
    final p = RunnerProjection(size);
    final z = rows(p);
    final phase = travel % phasePeriod;
    final atmosphere = RenderView.atmosphere;
    canvas.drawRect(
      Rect.fromLTRB(0, p.horizon - 2, size.width, size.height),
      _plain..color = atmosphere.fog,
    );
    _groundPlane(canvas, p, z, era, phase, alternate);
    _roadSurface(canvas, p, z, era, phase, alternate);
    switch (era) {
      case EraType.prehistoric:
        _prehistoricDetails(canvas, p, z, phase, alternate);
      case EraType.modern:
        _modernDetails(canvas, p, z, phase, alternate);
      case EraType.cyber:
        _cyberDetails(canvas, p, z, phase, travel, alternate, quality);
    }
    _fog(canvas, p, z, -60, 62);
  }

  static Image? _groundImage(EraType era) => switch (era) {
    EraType.prehistoric => WorldArt.jungleGround,
    EraType.modern => WorldArt.cityGround,
    EraType.cyber => WorldArt.cyberGround,
  };

  static double _groundTile(EraType era) => switch (era) {
    EraType.prehistoric => 6,
    EraType.modern => 4,
    EraType.cyber => 8,
  };

  static void _groundPlane(
    Canvas canvas,
    RunnerProjection p,
    List<double> z,
    EraType era,
    double phase,
    bool alternate,
  ) {
    final image = _groundImage(era);
    if (image == null) return;
    const columns = [-60.0, -30.0, -14.0, -6.0, -2.0, -0.5];
    const right = [2.5, 4.0, 8.0, 16.0, 32.0, 62.0];
    final tile = _groundTile(era);
    final w = image.width.toDouble();
    for (final lanes in [columns, right]) {
      _mesh.clear();
      for (var r = 0; r < z.length; r++) {
        for (final lane in lanes) {
          final metres = (lane - 1) * p.laneWidth;
          _mesh.vertex(
            p.projectAhead(lane, z[r]),
            uv: Offset(
              metres / tile * w,
              TrackSurfaceRenderer.surfaceV(
                z[r],
                phase,
                image.height,
                tile: tile,
              ),
            ),
          );
        }
      }
      _indexGrid(z.length, lanes.length);
      _mesh.draw(canvas, _ground.forImage(image));
    }
    if (alternate) {
      _tint(canvas, p, z, -60, 62, const Color(0x2A5C2FA8));
    }
  }

  static final _dirtRoad = RepeatingTexturePaint();
  static final _cityRoad = RepeatingTexturePaint();
  static final _cyberRoad = RepeatingTexturePaint();

  /// The painted dirt is very saturated orange; pull it toward packed earth.
  static const _earthGrade = ColorFilter.matrix([
    0.78, 0.14, 0.02, 0, -6, //
    0.08, 0.74, 0.08, 0, -4, //
    0.06, 0.12, 0.66, 0, 2, //
    0, 0, 0, 1, 0,
  ]);
  static Image? _earth, _earthSource;

  /// Bakes the earth grade into a copy of the dirt texture once.
  ///
  /// Colour filters on `drawVertices` are ignored by Impeller (Android), so
  /// the grade lives in the texture itself and looks the same everywhere.
  static Image earthRoad(Image dirt) {
    final cached = _earth;
    if (cached != null && identical(_earthSource, dirt)) return cached;
    final recorder = PictureRecorder();
    Canvas(
      recorder,
    ).drawImage(dirt, Offset.zero, Paint()..colorFilter = _earthGrade);
    final picture = recorder.endRecording();
    final graded = picture.toImageSync(dirt.width, dirt.height);
    picture.dispose();
    _earth?.dispose();
    _earthSource = dirt;
    return _earth = graded;
  }

  static Paint _roadPaint(EraType era, Image image) => switch (era) {
    EraType.prehistoric => _dirtRoad.forImage(earthRoad(image)),
    EraType.modern => _cityRoad.forImage(image),
    EraType.cyber => _cyberRoad.forImage(image),
  };

  static void _roadSurface(
    Canvas canvas,
    RunnerProjection p,
    List<double> z,
    EraType era,
    double phase,
    bool alternate,
  ) {
    final image = switch (era) {
      EraType.prehistoric => PhaseAArt.dirt,
      EraType.modern => ModernCityArt.asphalt,
      EraType.cyber => CyberCityArt.surface,
    };
    if (image == null) return;
    const lanes = [-0.5, 0.25, 1.0, 1.75, 2.5];
    final w = image.width.toDouble();
    _mesh.clear();
    for (var r = 0; r < z.length; r++) {
      for (final lane in lanes) {
        _mesh.vertex(
          p.projectAhead(lane, z[r]),
          uv: Offset(
            (lane + .5) / 3 * w,
            TrackSurfaceRenderer.surfaceV(z[r], phase, image.height),
          ),
        );
      }
    }
    _indexGrid(z.length, lanes.length);
    _mesh.draw(canvas, _roadPaint(era, image));
    // Ambient occlusion where the surface meets the verge, kerb or rail.
    _mesh.clear();
    for (final edge in [(-0.5, -0.2), (2.5, 2.2)]) {
      for (var r = 0; r + 1 < z.length; r++) {
        if (z[r] > 400) break;
        final a = _mesh.vertex(
              p.projectAhead(edge.$1, z[r]),
              color: const Color(0x66000000),
            ),
            b = _mesh.vertex(
              p.projectAhead(edge.$2, z[r]),
              color: const Color(0x00000000),
            ),
            c = _mesh.vertex(
              p.projectAhead(edge.$2, z[r + 1]),
              color: const Color(0x00000000),
            ),
            d = _mesh.vertex(
              p.projectAhead(edge.$1, z[r + 1]),
              color: const Color(0x66000000),
            );
        _mesh.quad(a, b, c, d);
      }
    }
    _mesh.draw(canvas, _plain..color = const Color(0xFFFFFFFF));
    if (alternate) {
      _tint(
        canvas,
        p,
        z,
        -.5,
        2.5,
        era == EraType.cyber
            ? const Color(0x4A6E289B)
            : const Color(0x305E35AD),
      );
    }
  }

  static void _prehistoricDetails(
    Canvas canvas,
    RunnerProjection p,
    List<double> z,
    double phase,
    bool alternate,
  ) {
    _mesh.clear();
    // Soft grassy verge instead of a hard painted edge.
    for (final edge in [(-0.75, -0.38), (2.75, 2.38)]) {
      for (var r = 0; r + 1 < z.length; r++) {
        if (z[r] > 600) break;
        final grass = alternate
            ? const Color(0xE0463E5E)
            : const Color(0xE8406A2C);
        final a = _mesh.vertex(p.projectAhead(edge.$1, z[r]), color: grass),
            b = _mesh.vertex(
              p.projectAhead(edge.$2, z[r]),
              color: const Color(0x00406A2C),
            ),
            c = _mesh.vertex(
              p.projectAhead(edge.$2, z[r + 1]),
              color: const Color(0x00406A2C),
            ),
            d = _mesh.vertex(p.projectAhead(edge.$1, z[r + 1]), color: grass);
        _mesh.quad(a, b, c, d);
      }
    }
    // Compacted footpaths along each lane and pale worn dividers.
    for (final lane in [0.0, 1.0, 2.0]) {
      for (var r = 0; r + 1 < z.length; r++) {
        if (z[r] > 500) break;
        const worn = Color(0x1C2A1606);
        _mesh.colorQuad(
          p.projectAhead(lane - .22, z[r]),
          p.projectAhead(lane + .22, z[r]),
          p.projectAhead(lane + .22, z[r + 1]),
          p.projectAhead(lane - .22, z[r + 1]),
          worn,
          worn,
        );
      }
    }
    _dashes(p, phase, [.5, 1.5], 5, 1.4, .045, const Color(0x34FFF1C8), 120);
    _mesh.draw(canvas, _plain);
  }

  static void _modernDetails(
    Canvas canvas,
    RunnerProjection p,
    List<double> z,
    double phase,
    bool alternate,
  ) {
    _mesh.clear();
    // Kerb: bright top edge plus a shaded vertical face toward the road.
    for (final kerb in [(-0.58, -0.5), (2.5, 2.58)]) {
      for (var r = 0; r + 1 < z.length; r++) {
        if (z[r] > 900) break;
        const top = Color(0xFFD9D6CF);
        _mesh.colorQuad(
          p.projectAhead(kerb.$1, z[r]),
          p.projectAhead(kerb.$2, z[r]),
          p.projectAhead(kerb.$2, z[r + 1]),
          p.projectAhead(kerb.$1, z[r + 1]),
          top,
          top,
        );
      }
    }
    final edge = alternate ? const Color(0xFFB6F6F3) : const Color(0xFFF2C94C);
    for (final line in [-0.40, 2.40]) {
      for (var r = 0; r + 1 < z.length; r++) {
        if (z[r] > 900) break;
        _mesh.colorQuad(
          p.projectAhead(line - .025, z[r]),
          p.projectAhead(line + .025, z[r]),
          p.projectAhead(line + .025, z[r + 1]),
          p.projectAhead(line - .025, z[r + 1]),
          edge,
          edge,
        );
      }
    }
    final paint = alternate ? const Color(0xEEABF7F3) : const Color(0xF2F1F2EC);
    _dashes(p, phase, [.5, 1.5], 9, 3.2, .06, paint, 260);
    // Zebra crossing every 150 m gives the street a sense of scale and speed.
    const crossing = 150.0;
    final first = ((-phase) / crossing).ceil();
    for (var k = first; k < first + 3; k++) {
      final at = k * crossing - phase;
      if (at < nearDistance || at > 260) continue;
      for (var stripe = 0; stripe < 7; stripe++) {
        final l = -.3 + stripe * .43;
        _mesh.colorQuad(
          p.projectAhead(l, at),
          p.projectAhead(l + .22, at),
          p.projectAhead(l + .22, at + 3.2),
          p.projectAhead(l, at + 3.2),
          const Color(0xD8EEEEE8),
          const Color(0xD8EEEEE8),
        );
      }
    }
    _mesh.draw(canvas, _plain);
  }

  static void _cyberDetails(
    Canvas canvas,
    RunnerProjection p,
    List<double> z,
    double phase,
    double travel,
    bool alternate,
    VisualQuality quality,
  ) {
    final neon = alternate ? const Color(0xFFFF68EF) : const Color(0xFF55F3FF);
    final glow = neon.withValues(alpha: .22);
    _mesh.clear();
    for (final rail in [-0.5, 2.5]) {
      for (var r = 0; r + 1 < z.length; r++) {
        if (z[r] > 1200) break;
        _mesh.colorQuad(
          p.projectAhead(rail - .16, z[r]),
          p.projectAhead(rail + .16, z[r]),
          p.projectAhead(rail + .16, z[r + 1]),
          p.projectAhead(rail - .16, z[r + 1]),
          glow,
          glow,
        );
        _mesh.colorQuad(
          p.projectAhead(rail - .03, z[r]),
          p.projectAhead(rail + .03, z[r]),
          p.projectAhead(rail + .03, z[r + 1]),
          p.projectAhead(rail - .03, z[r + 1]),
          neon,
          neon,
        );
      }
    }
    final lane = alternate ? const Color(0xDDFF9EF2) : const Color(0xDD83FAFF);
    _dashes(p, phase, [.5, 1.5], 6, 2.8, .05, lane, 220);
    // Energy pulses race along the rails faster than the runner.
    if (quality.motion > 0) {
      final pulse = (travel * 2.4) % 24;
      for (final rail in [-0.5, 2.5]) {
        for (var k = 0; k < 9; k++) {
          final at = k * 24 - pulse;
          if (at < nearDistance) continue;
          _mesh.colorQuad(
            p.projectAhead(rail - .1, at),
            p.projectAhead(rail + .1, at),
            p.projectAhead(rail + .1, at + 4),
            p.projectAhead(rail - .1, at + 4),
            Color.lerp(
              neon,
              const Color(0xFFFFFFFF),
              .45,
            )!.withValues(alpha: .75),
            neon.withValues(alpha: 0),
          );
        }
      }
    }
    _mesh.draw(canvas, _plain);
  }

  /// Painted dashes fixed to the ground, scrolling with the travelled distance.
  static void _dashes(
    RunnerProjection p,
    double phase,
    List<double> lanes,
    double spacing,
    double length,
    double halfWidthLanes,
    Color color,
    double maxDistance,
  ) {
    final start = ((nearDistance + phase) / spacing).floor();
    for (var k = start; ; k++) {
      final at = k * spacing - phase;
      if (at > maxDistance) break;
      final end = at + length;
      if (end < nearDistance) continue;
      final fade = 1 - RenderView.atmosphere.fogAt(at) * .9;
      final c = color.withValues(alpha: color.a * fade);
      for (final lane in lanes) {
        _mesh.colorQuad(
          p.projectAhead(lane - halfWidthLanes, at),
          p.projectAhead(lane + halfWidthLanes, at),
          p.projectAhead(lane + halfWidthLanes, end),
          p.projectAhead(lane - halfWidthLanes, end),
          c,
          c,
        );
      }
    }
  }

  static void _tint(
    Canvas canvas,
    RunnerProjection p,
    List<double> z,
    double left,
    double right,
    Color color,
  ) {
    _mesh.clear();
    for (var r = 0; r + 1 < z.length; r++) {
      _mesh.colorQuad(
        p.projectAhead(left, z[r]),
        p.projectAhead(right, z[r]),
        p.projectAhead(right, z[r + 1]),
        p.projectAhead(left, z[r + 1]),
        color,
        color,
      );
    }
    _mesh.draw(canvas, _plain);
  }

  static void _fog(
    Canvas canvas,
    RunnerProjection p,
    List<double> z,
    double left,
    double right,
  ) {
    final atmosphere = RenderView.atmosphere;
    _mesh.clear();
    for (var r = 0; r + 1 < z.length; r++) {
      final near = atmosphere.fog.withValues(alpha: atmosphere.fogAt(z[r]));
      final far = atmosphere.fog.withValues(alpha: atmosphere.fogAt(z[r + 1]));
      if (near.a == 0 && far.a == 0) continue;
      _mesh.colorQuad(
        p.projectAhead(left, z[r]),
        p.projectAhead(right, z[r]),
        p.projectAhead(right, z[r + 1]),
        p.projectAhead(left, z[r + 1]),
        near,
        far,
      );
    }
    _mesh.draw(canvas, _plain);
  }

  static void _indexGrid(int rows, int columns) {
    for (var r = 0; r + 1 < rows; r++) {
      for (var c = 0; c + 1 < columns; c++) {
        final a = r * columns + c;
        _mesh.quad(a, a + 1, a + columns + 1, a + columns);
      }
    }
  }
}
