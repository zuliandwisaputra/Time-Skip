import 'dart:math' as math;
import 'dart:ui';

import '../models/era_type.dart';
import '../polish/visual_quality.dart';
import '../world/render_view.dart';
import '../world/runner_projection.dart';
import 'cyber_city_art.dart';
import 'modern_city_art.dart';
import 'phase_a_art.dart';
import 'soft_sprites.dart';

/// Sky gradient, painted backdrop aligned to the vanishing point, drifting
/// clouds, sun glow, birds and the horizon haze band.
abstract final class SkyRenderer {
  static final _paint = Paint()..filterQuality = FilterQuality.medium;
  static final _plain = Paint();

  /// Fraction of the backdrop height that sits on the road's horizon line.
  static double _horizonRow(EraType era) => switch (era) {
    EraType.prehistoric => .56,
    EraType.modern => .80,
    EraType.cyber => .74,
  };

  static Image? _backdrop(EraType era) => switch (era) {
    EraType.prehistoric => PhaseAArt.distance,
    EraType.modern => ModernCityArt.skyline,
    EraType.cyber => CyberCityArt.skyline,
  };

  static void paint(
    Canvas canvas,
    Size size, {
    required EraType era,
    required bool alternate,
    required double clock,
    VisualQuality quality = const VisualQuality(),
  }) {
    final p = RunnerProjection(size);
    final horizon = p.horizon;
    final atmosphere = RenderView.atmosphere;
    canvas.drawRect(
      Offset.zero & size,
      _plain
        ..shader = Gradient.linear(Offset.zero, Offset(0, horizon), [
          atmosphere.skyTop,
          atmosphere.fog,
        ]),
    );
    _plain.shader = null;
    final image = _backdrop(era);
    if (image != null) {
      final width = size.width * 1.3;
      final height = width * image.height / image.width;
      // Far backdrop barely moves with the camera: strong depth cue.
      final x =
          (size.width - width) / 2 - RenderView.cameraLane * size.width * .025;
      final y = horizon - height * _horizonRow(era);
      _paint.colorFilter = alternate
          ? ColorFilter.mode(
              era == EraType.cyber
                  ? const Color(0x887D39BD)
                  : const Color(0x55724ACD),
              BlendMode.srcATop,
            )
          : null;
      canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        Rect.fromLTWH(x, y, width, height),
        _paint,
      );
    }
    if (era != EraType.cyber) _sun(canvas, size, era, atmosphere);
    _clouds(canvas, size, horizon, clock, era, quality);
    _birds(canvas, size, horizon, clock, era, quality);
    // Haze band: the backdrop melts into the same fog as the far road.
    canvas.drawRect(
      Rect.fromLTRB(0, horizon - size.height * .085, size.width, horizon + 2),
      _plain
        ..shader = Gradient.linear(
          Offset(0, horizon - size.height * .085),
          Offset(0, horizon),
          [
            atmosphere.fog.withValues(alpha: 0),
            atmosphere.fog.withValues(alpha: .55),
            atmosphere.fog.withValues(alpha: .92),
          ],
          const [0, .65, 1],
        ),
    );
    _plain.shader = null;
  }

  static void _sun(Canvas c, Size s, EraType era, Atmosphere atmosphere) {
    final glow = SoftSprites.glow;
    if (glow == null) return;
    final center = Offset(
      s.width * (era == EraType.modern ? .08 : .86),
      s.height * .02,
    );
    c.drawImageRect(
      glow,
      SoftSprites.glowRect,
      Rect.fromCenter(
        center: center,
        width: s.width * .9,
        height: s.width * .9,
      ),
      _plain..color = const Color(0x66FFF4D6),
    );
  }

  static void _clouds(
    Canvas c,
    Size s,
    double horizon,
    double clock,
    EraType era,
    VisualQuality quality,
  ) {
    final cloud = SoftSprites.cloud;
    if (cloud == null) return;
    final count = 3 + (quality.decorations ~/ 4);
    final tint = era == EraType.cyber
        ? const Color(0xB0FFD8F4)
        : const Color(0xC8FFFFFF);
    for (var i = 0; i < count; i++) {
      final band = (i * .37) % 1;
      final y = horizon * (.12 + band * .62);
      final scale = .55 + (1 - band) * .7;
      final w = s.width * .62 * scale;
      final speed = 3.5 + band * 5;
      final span = s.width + w;
      final x = ((i * .61 * span + clock * speed * quality.motion) % span) - w;
      c.drawImageRect(
        cloud,
        SoftSprites.cloudRect,
        Rect.fromLTWH(
          x - RenderView.cameraLane * s.width * .01,
          y,
          w,
          w * .375,
        ),
        _plain..color = tint.withValues(alpha: tint.a * (.55 + band * .45)),
      );
    }
  }

  static final _wing = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  static void _birds(
    Canvas c,
    Size s,
    double horizon,
    double clock,
    EraType era,
    VisualQuality quality,
  ) {
    if (era == EraType.cyber || quality.motion == 0) return;
    final prehistoric = era == EraType.prehistoric;
    final flock = prehistoric ? 2 : 5;
    final cycle = prehistoric ? 26.0 : 19.0;
    final t = (clock % cycle) / cycle;
    final baseX = -s.width * .15 + t * s.width * 1.3;
    final baseY = horizon * (prehistoric ? .42 : .3) + math.sin(t * 6) * 8;
    final size = s.width * (prehistoric ? .05 : .018);
    _wing
      ..color = prehistoric ? const Color(0xCC6B4433) : const Color(0x99303A48)
      ..strokeWidth = math.max(1.2, size * .12);
    for (var i = 0; i < flock; i++) {
      final flap = math.sin(clock * (prehistoric ? 5 : 11) + i * 1.7);
      final o = Offset(
        baseX - i * size * 2.2,
        baseY + (i.isOdd ? 1 : -1) * i * size * .55,
      );
      final wing = size * (.55 + .35 * flap);
      c.drawPath(
        Path()
          ..moveTo(o.dx - size, o.dy - wing * .6)
          ..quadraticBezierTo(o.dx - size * .4, o.dy - wing * .2, o.dx, o.dy)
          ..quadraticBezierTo(
            o.dx + size * .4,
            o.dy - wing * .2,
            o.dx + size,
            o.dy - wing * .6,
          ),
        _wing,
      );
    }
  }
}
