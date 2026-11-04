import 'dart:math' as math;
import 'dart:ui';
import '../models/character_config.dart';

enum AvatarPose {
  idle,
  running,
  laneSwitch,
  jumping,
  falling,
  sliding,
  boost,
  hit,
  rewind,
  portal,
  timeShift,
}

/// Shared vector model for menus and the runner. All variation is cosmetic.
class RunnerAvatar {
  static void paint(
    Canvas canvas,
    Size size,
    CharacterConfig character, {
    AvatarPose pose = AvatarPose.idle,
    double phase = 0,
    double lean = 0,
  }) {
    if (size.isEmpty) return;
    canvas.save();
    canvas.scale(size.width / 100, size.height / 180);
    canvas.translate(50, 170);
    canvas.rotate(lean);
    canvas.translate(-50, -170);
    final accent = character.accent;
    final ink = Paint();
    void rounded(Rect rect, double r, Color color) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(r)),
        ink
          ..color = color
          ..shader = null
          ..style = PaintingStyle.fill,
      );
    }

    void line(Offset a, Offset b, double width, Color color) {
      canvas.drawLine(
        a,
        b,
        ink
          ..shader = null
          ..style = PaintingStyle.stroke
          ..color = color
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round,
      );
    }

    final dark = const Color(0xFF20304D), light = const Color(0xFFEDF8FF);
    if (pose == AvatarPose.sliding) {
      rounded(const Rect.fromLTWH(5, 55, 90, 105), 25, dark);
      rounded(const Rect.fromLTWH(12, 60, 75, 65), 22, accent);
      rounded(const Rect.fromLTWH(27, 15, 48, 56), 18, light);
      rounded(const Rect.fromLTWH(32, 27, 38, 19), 9, const Color(0xFF284466));
      line(const Offset(12, 147), const Offset(86, 147), 12, accent);
      canvas.restore();
      return;
    }
    final running = [
      AvatarPose.running,
      AvatarPose.laneSwitch,
      AvatarPose.boost,
    ].contains(pose);
    final stride = running
        ? math.sin(phase) * 12
        : pose == AvatarPose.jumping
        ? -8.0
        : pose == AvatarPose.falling
        ? 7.0
        : 0.0;
    final bob = pose == AvatarPose.idle
        ? math.sin(phase) * 2
        : running
        ? math.cos(phase * 2) * 1.8
        : 0.0;
    canvas.translate(0, bob);
    // Articulated boots, knee guards and gloves, readable from behind.
    for (final side in [-1.0, 1.0]) {
      final x = 50 + side * 17,
          knee = 131 + side * stride,
          foot = 165 + side * stride * .6;
      line(Offset(x, 107), Offset(x + side * 3, knee), 15, dark);
      line(Offset(x + side * 3, knee), Offset(x, foot), 12, dark);
      rounded(
        Rect.fromCenter(
          center: Offset(x + side * 3, knee),
          width: 17,
          height: 17,
        ),
        5,
        accent,
      );
      rounded(Rect.fromLTWH(x - 12, foot - 4, 25, 11), 4, light);
      final armLift = pose == AvatarPose.jumping
          ? -15.0
          : pose == AvatarPose.falling
          ? -5.0
          : 0.0;
      line(
        Offset(50 + side * 32, 61),
        Offset(50 + side * 39, 86 + side * stride * .7 + armLift),
        12,
        accent,
      );
      line(
        Offset(50 + side * 39, 86 + side * stride * .7 + armLift),
        Offset(50 + side * 36, 107 + side * stride + armLift),
        10,
        dark,
      );
      rounded(
        Rect.fromCenter(
          center: Offset(50 + side * 36, 107 + side * stride + armLift),
          width: 12,
          height: 12,
        ),
        4,
        light,
      );
    }
    final torso = const Rect.fromLTWH(21, 47, 58, 66);
    canvas.drawRRect(
      RRect.fromRectAndRadius(torso, const Radius.circular(17)),
      ink
        ..style = PaintingStyle.fill
        ..shader = Gradient.linear(
          torso.topLeft,
          torso.bottomRight,
          [
            Color.lerp(accent, light, .3)!,
            accent,
            Color.lerp(accent, dark, .35)!,
          ],
          const [0, .5, 1],
        ),
    );
    ink.shader = null;
    rounded(const Rect.fromLTWH(25, 103, 50, 10), 4, dark);
    rounded(const Rect.fromLTWH(32, 55, 36, 45), 10, dark);
    canvas.drawCircle(
      const Offset(50, 77),
      12,
      ink..color = accent.withValues(alpha: .35),
    );
    canvas.drawCircle(const Offset(50, 77), 7, ink..color = light);
    line(const Offset(50, 67), const Offset(50, 87), 3, accent);
    // Helmet rim and glowing seam unify the sci-fi direction.
    rounded(const Rect.fromLTWH(26, 3, 48, 44), 17, dark);
    rounded(const Rect.fromLTWH(29, 6, 42, 31), 14, accent);
    rounded(const Rect.fromLTWH(34, 17, 32, 12), 5, const Color(0xFF1A2F4F));
    line(const Offset(36, 31), const Offset(64, 31), 3, light);
    switch (character.trail) {
      case CharacterTrail.dash:
        line(const Offset(50, 8), const Offset(50, 18), 5, light);
      case CharacterTrail.orbit:
        final fin = Path()
          ..moveTo(64, 12)
          ..lineTo(84, 2)
          ..lineTo(72, 29)
          ..close();
        canvas.drawPath(fin, ink..color = light);
        canvas.drawCircle(const Offset(25, 25), 6, ink..color = accent);
      case CharacterTrail.split:
        final hood = Path()
          ..moveTo(23, 35)
          ..lineTo(25, 12)
          ..quadraticBezierTo(50, -8, 75, 12)
          ..lineTo(77, 35);
        canvas.drawPath(
          hood,
          ink
            ..color = light
            ..style = PaintingStyle.stroke
            ..strokeWidth = 5,
        );
        ink.style = PaintingStyle.fill;
        line(const Offset(39, 60), const Offset(39, 91), 3, accent);
        line(const Offset(61, 60), const Offset(61, 91), 3, accent);
      case CharacterTrail.ember:
        rounded(const Rect.fromLTWH(10, 49, 23, 24), 6, light);
        rounded(const Rect.fromLTWH(67, 49, 23, 24), 6, light);
        rounded(const Rect.fromLTWH(35, 3, 30, 9), 3, accent);
      case CharacterTrail.star:
        for (final side in [-1.0, 1.0]) {
          final wing = Path()
            ..moveTo(50 + side * 24, 52)
            ..lineTo(50 + side * 42, 40)
            ..lineTo(50 + side * 32, 82)
            ..close();
          canvas.drawPath(wing, ink..color = light);
        }
        canvas.drawCircle(const Offset(50, 10), 4, ink..color = light);
    }
    if ([
      AvatarPose.boost,
      AvatarPose.timeShift,
      AvatarPose.rewind,
      AvatarPose.portal,
    ].contains(pose)) {
      final color = pose == AvatarPose.rewind
          ? const Color(0xFFD6A4FF)
          : accent;
      canvas.drawOval(
        const Rect.fromLTWH(0, 30, 100, 100),
        ink
          ..color = color.withValues(alpha: .65)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
    if (pose == AvatarPose.hit) {
      line(
        const Offset(30, 60),
        const Offset(70, 100),
        5,
        const Color(0xFFFF886E),
      );
      line(
        const Offset(70, 60),
        const Offset(30, 100),
        5,
        const Color(0xFFFF886E),
      );
    }
    canvas.restore();
  }
}
