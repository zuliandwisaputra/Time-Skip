import 'dart:ui';

import 'character_art.dart';
import 'world_art.dart';

/// Layout of `assets/art/world/runner_motion.png` (see tools/build_runner_atlas.py).
///
/// Every pose keeps the source cell coordinates, so all frames share a single
/// scale: a jump tuck is genuinely smaller than an upright stride and a slide
/// is genuinely low, instead of each pose being stretched to the same box.
abstract final class RunnerMotionArt {
  static const cell = 313.0;
  static const columns = 6, rowsPerCharacter = 3;
  static const runFrames = 12;
  static const idle = 12, rise = 13, tuck = 14, fall = 15, slide = 16;

  /// Cell-pixel height of the upright body (crown to sole) in a stride.
  static const bodyPixels = 300.0;

  /// Shared baseline for upright/airborne poses; slide uses its own contact.
  static const baseline = 306.0;
  static const centreX = 156.5;
  static const _slideGround = {'kai': 287.0, 'salsa': 291.0};

  /// Julian and Salsa live in the shared atlas; derived runners use their own.
  static bool supports(String id) =>
      id == 'kai' || id == 'salsa' || CharacterArt.motion(id) != null;
  static bool get ready => WorldArt.runners != null;

  static Image? imageFor(String id) =>
      CharacterArt.isDerived(id) ? CharacterArt.motion(id) : WorldArt.runners;

  static Rect source(String id, int frame) {
    final row = (id == 'salsa' ? rowsPerCharacter : 0) + frame ~/ columns;
    return Rect.fromLTWH((frame % columns) * cell, row * cell, cell, cell);
  }

  static double groundLine(String id, int frame) => frame == slide
      ? _slideGround[CharacterArt.seedOf(id)] ?? baseline
      : baseline;

  /// Draws [frame] with its ground line at the canvas origin.
  static void draw(
    Canvas canvas,
    String id,
    int frame,
    double scale,
    Paint paint,
  ) {
    final image = imageFor(id);
    if (image == null) return;
    final ground = groundLine(id, frame);
    canvas.drawImageRect(
      image,
      source(id, frame),
      Rect.fromLTWH(
        -centreX * scale,
        -ground * scale,
        cell * scale,
        cell * scale,
      ),
      paint,
    );
  }
}
