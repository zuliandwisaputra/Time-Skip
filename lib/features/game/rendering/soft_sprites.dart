import 'dart:math' as math;
import 'dart:ui';

/// Small procedurally generated soft sprites (shadows, clouds, motes).
///
/// Rendered once into images so per-frame drawing needs no gradient shaders
/// or blur filters, which are costly on mobile GPUs.
abstract final class SoftSprites {
  static Image? shadow, cloud, mote, glow, ray;
  static const shadowRect = Rect.fromLTWH(0, 0, 128, 64);
  static const cloudRect = Rect.fromLTWH(0, 0, 512, 192);
  static const moteRect = Rect.fromLTWH(0, 0, 32, 32);
  static const glowRect = Rect.fromLTWH(0, 0, 64, 64);
  static const rayRect = Rect.fromLTWH(0, 0, 64, 256);

  static bool get ready => shadow != null;
  static final _shadowPaint = Paint()..filterQuality = FilterQuality.low;

  /// Soft contact shadow; falls back to a flat ellipse before sprites exist.
  static void contactShadow(
    Canvas canvas,
    Offset center,
    double width,
    double height, {
    double opacity = .5,
  }) {
    final image = shadow;
    final rect = Rect.fromCenter(
      center: center,
      width: width * 1.35,
      height: height * 2.2,
    );
    if (image == null) {
      canvas.drawOval(
        rect,
        _shadowPaint..color = Color.fromRGBO(0, 0, 0, opacity * .6),
      );
      return;
    }
    _shadowPaint.color = Color.fromRGBO(0, 0, 0, opacity);
    canvas.drawImageRect(image, shadowRect, rect, _shadowPaint);
  }

  static void ensure() {
    if (ready) return;
    shadow = _render(shadowRect.size, (c, s) {
      c.scale(1, s.height / s.width);
      final center = Offset(s.width / 2, s.width / 2);
      c.drawCircle(
        center,
        s.width / 2,
        Paint()
          ..shader = Gradient.radial(
            center,
            s.width / 2,
            const [Color(0xFF000000), Color(0x99000000), Color(0x00000000)],
            const [0, .45, 1],
          ),
      );
    });
    mote = _radial(moteRect.size, const Color(0xFFFFFFFF));
    glow = _radial(glowRect.size, const Color(0xFFFFFFFF));
    cloud = _render(cloudRect.size, (c, s) {
      final random = math.Random(7);
      for (var i = 0; i < 26; i++) {
        final t = i / 25;
        final x = s.width * (.16 + .68 * t) + random.nextDouble() * 22 - 11;
        final bump = math.sin(t * math.pi);
        final y = s.height * (.70 - .32 * bump) + random.nextDouble() * 14;
        final r =
            s.height * (.16 + .2 * bump) * (.8 + random.nextDouble() * .4);
        c.drawCircle(
          Offset(x, y),
          r,
          Paint()
            ..shader = Gradient.radial(
              Offset(x, y - r * .3),
              r,
              const [Color(0x66FFFFFF), Color(0x40F2F6FF), Color(0x00E6EEFA)],
              const [0, .55, 1],
            ),
        );
      }
    });
    ray = _render(rayRect.size, (c, s) {
      c.drawRect(
        Offset.zero & s,
        Paint()
          ..shader = Gradient.linear(
            Offset.zero,
            Offset(s.width, 0),
            const [Color(0x00FFFFFF), Color(0xFFFFFFFF), Color(0x00FFFFFF)],
            const [0, .5, 1],
          ),
      );
      c.drawRect(
        Offset.zero & s,
        Paint()
          ..blendMode = BlendMode.dstIn
          ..shader = Gradient.linear(Offset.zero, Offset(0, s.height), const [
            Color(0xFFFFFFFF),
            Color(0x00FFFFFF),
          ]),
      );
    });
  }

  static Image _radial(Size size, Color color) => _render(size, (c, s) {
    c.drawCircle(
      s.center(Offset.zero),
      s.width / 2,
      Paint()
        ..shader = Gradient.radial(
          s.center(Offset.zero),
          s.width / 2,
          [color, color.withValues(alpha: .35), color.withValues(alpha: 0)],
          const [0, .35, 1],
        ),
    );
  });

  static Image _render(Size size, void Function(Canvas, Size) draw) {
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder, Offset.zero & size);
    draw(canvas, size);
    final picture = recorder.endRecording();
    final image = picture.toImageSync(size.width.toInt(), size.height.toInt());
    picture.dispose();
    return image;
  }
}
