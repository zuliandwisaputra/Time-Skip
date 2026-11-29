import 'dart:math' as math;
import 'dart:ui';

import '../models/era_type.dart';
import '../polish/visual_quality.dart';
import '../world/render_view.dart';
import '../world/runner_projection.dart';
import 'soft_sprites.dart';

class _Mote {
  double lateral = 0, height = 0, distance = 0, phase = 0, size = 0;
  bool leaf = false;
}

/// Air between the camera and the world: drifting pollen, dust or data motes
/// anchored in world space (so they rush past at running speed), sun shafts,
/// a lens vignette and boost speed lines. Presentation only.
class AtmosphereRenderer {
  AtmosphereRenderer(this.visuals)
    : _motes = List.generate(
        visuals.reducedMotion ? 0 : visuals.particles * 3,
        (_) => _Mote(),
      ) {
    reset();
  }

  final VisualQuality visuals;
  final List<_Mote> _motes;
  final _random = math.Random(41);
  double clock = 0;
  static const _far = 62.0, _near = -6.0;

  void reset() {
    for (final mote in _motes) {
      _spawn(mote, _near + _random.nextDouble() * (_far - _near));
    }
  }

  void _spawn(_Mote mote, double distance) {
    mote
      ..distance = distance
      ..lateral = (_random.nextDouble() * 2 - 1) * 9
      ..height = .25 + _random.nextDouble() * 4.5
      ..phase = _random.nextDouble() * 6.283
      ..size = .05 + _random.nextDouble() * .08
      ..leaf = _random.nextDouble() < .3;
  }

  void update(double dt, double travel) {
    if (!dt.isFinite || dt <= 0) return;
    clock += dt;
    for (final mote in _motes) {
      mote.distance -= travel;
      mote.lateral += math.sin(clock * .7 + mote.phase) * dt * .6;
      mote.height += math.cos(clock * .9 + mote.phase) * dt * .25;
      if (mote.distance < _near) _spawn(mote, _far - _random.nextDouble() * 6);
      if (mote.distance > _far) _spawn(mote, _near + _random.nextDouble() * 4);
    }
  }

  static final _motePaint = Paint()..filterQuality = FilterQuality.low;
  static final _leafPaint = Paint();

  /// World-space motes; call while the camera transform is applied.
  void paintWorld(Canvas canvas, Size size, EraType era) {
    final mote = SoftSprites.mote;
    if (mote == null || _motes.isEmpty) return;
    final p = RunnerProjection(size);
    final color = switch (era) {
      EraType.prehistoric => const Color(0xFFFFF1B0),
      EraType.modern => const Color(0xFFFFFFFF),
      EraType.cyber => const Color(0xFF9AF8FF),
    };
    _motePaint.colorFilter = ColorFilter.mode(color, BlendMode.srcIn);
    for (final m in _motes) {
      final depth = RunnerProjection.depthFor(m.distance);
      final unit = p.unitsAtDepth(depth);
      final ground = p.project(1 + m.lateral / p.laneWidth, depth);
      final at = ground.translate(0, -m.height * p.verticalAtDepth(depth));
      final fade =
          (1 - RenderView.atmosphere.fogAt(m.distance)) *
          ((m.distance - _near) / 6).clamp(0.0, 1.0) *
          ((_far - m.distance) / 10).clamp(0.0, 1.0);
      if (fade <= .02) continue;
      final r = m.size * unit;
      if (era == EraType.prehistoric && m.leaf) {
        canvas.save();
        canvas.translate(at.dx, at.dy);
        canvas.rotate(clock * 2.2 + m.phase);
        _leafPaint.color = Color.fromRGBO(118, 150, 58, .85 * fade);
        canvas.drawOval(
          Rect.fromCenter(center: Offset.zero, width: r * 3.2, height: r * 1.3),
          _leafPaint,
        );
        canvas.restore();
        continue;
      }
      final twinkle = era == EraType.modern
          ? .35
          : .55 + .45 * math.sin(clock * 3 + m.phase);
      _motePaint.color = Color.fromRGBO(0, 0, 0, fade * twinkle);
      canvas.drawImageRect(
        mote,
        SoftSprites.moteRect,
        Rect.fromCenter(center: at, width: r * 4, height: r * 4),
        _motePaint,
      );
    }
  }

  Size _vignetteFor = Size.zero;
  final _vignette = Paint();
  Path _vignetteRing = Path();
  static final _ray = Paint()..filterQuality = FilterQuality.low;
  static final _streak = Paint()..strokeCap = StrokeCap.round;

  /// Screen-space lens effects; call after the camera transform is removed.
  void paintScreen(
    Canvas canvas,
    Size size,
    EraType era, {
    required double speed,
    required bool boosting,
  }) {
    if (size.isEmpty) return;
    final ray = SoftSprites.ray;
    if (ray != null && era != EraType.cyber && visuals.decorations > 4) {
      final warm = era == EraType.prehistoric;
      final origin = Offset(
        size.width * (warm ? .92 : .06),
        -size.height * .04,
      );
      for (var i = 0; i < 3; i++) {
        final breathe =
            .5 + .5 * math.sin(clock * .45 + i * 2.1) * visuals.motion;
        final angle = (warm ? 1 : -1) * (.38 + i * .16);
        canvas.save();
        canvas.translate(origin.dx, origin.dy);
        canvas.rotate(angle);
        _ray.color = Color.fromRGBO(
          255,
          warm ? 244 : 250,
          warm ? 200 : 235,
          .05 + .05 * breathe,
        );
        canvas.drawImageRect(
          ray,
          SoftSprites.rayRect,
          Rect.fromLTWH(
            -size.width * (.08 + i * .03),
            0,
            size.width * (.16 + i * .06),
            size.height * (.62 - i * .08),
          ),
          _ray,
        );
        canvas.restore();
      }
    }
    final rush = boosting ? 1.0 : ((speed - 19) / 5).clamp(0.0, 1.0) * .4;
    if (rush > 0 && visuals.motion > 0) {
      final vanishing = Offset(size.width / 2, size.height * .2);
      final diagonal = size.longestSide;
      for (var i = 0; i < 18; i++) {
        final angle = i / 18 * math.pi * 2 + math.sin(clock * 9 + i) * .05;
        final flicker = (math.sin(clock * 23 + i * 3.7) + 1) / 2;
        if (flicker < .35) continue;
        final dir = Offset(math.cos(angle), math.sin(angle));
        final start = .42 + ((clock * 2.6 + i * .37) % 1) * .3;
        _streak
          ..color = Color.fromRGBO(255, 255, 255, .22 * rush * flicker)
          ..strokeWidth = 1.2 + 1.6 * flicker;
        canvas.drawLine(
          vanishing + dir * diagonal * start,
          vanishing + dir * diagonal * (start + .16),
          _streak,
        );
      }
    }
    if (_vignetteFor != size) {
      _vignetteFor = size;
      final centre = Offset(size.width / 2, size.height * .46);
      final radius = size.longestSide * .68;
      _vignette.shader = Gradient.radial(
        centre,
        radius,
        const [Color(0x00000000), Color(0x00000000), Color(0x52000000)],
        const [0, .55, 1],
      );
      // Measured as the single largest raster cost (performance-optimization
      // skill): the gradient ran for every pixel although its inner 55 % is
      // fully transparent. Fill only the ring where it is visible.
      _vignetteRing = Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(Offset.zero & size)
        ..addOval(Rect.fromCircle(center: centre, radius: radius * .55));
    }
    canvas.drawPath(_vignetteRing, _vignette);
  }
}
