import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/game.dart';

import 'render_view.dart';
import 'runner_projection.dart';

/// Render-time placement for world objects laid out without the camera.
///
/// Component positions stay camera-free (layout, hit boxes and tests); while
/// rendering, the object is shifted by the lateral camera offset with depth
/// parallax and, when [presentFog] is set, faded in from the haze at spawn and
/// tinted by aerial perspective.
mixin DepthPresented on PositionComponent, HasGameReference<FlameGame> {
  /// Distance ahead of the runner in metres (negative = passed).
  double get presentedDistance;
  bool get presentFog => true;
  double get spawnDistance => RunnerProjection.referenceDistance;

  static final _layer = Paint();

  @override
  void renderTree(Canvas canvas) {
    final shift = RenderView.cameraLane == 0
        ? 0.0
        : RunnerProjection(Size(game.size.x, game.size.y)).cameraShift(
            (RunnerProjection.playerDepth *
                    (1 - presentedDistance / spawnDistance))
                .clamp(0.0, 1.1),
          );
    var fog = 0.0, opacity = 1.0;
    if (presentFog && presentedDistance > 0) {
      fog = RenderView.atmosphere.fogAt(presentedDistance);
      final t = ((spawnDistance - presentedDistance) / 8).clamp(0.0, 1.0);
      opacity = t * t * (3 - 2 * t);
    }
    final layered = fog > .03 || opacity < .99;
    if (shift == 0 && !layered) {
      super.renderTree(canvas);
      return;
    }
    canvas.save();
    if (shift != 0) canvas.translate(shift, 0);
    if (layered) {
      if (opacity <= .01) {
        canvas.restore();
        return;
      }
      final reach = size.x * 2.5 + size.y * 2 + 24;
      _layer
        ..color = Color.fromRGBO(255, 255, 255, opacity)
        ..colorFilter = fog > .03
            ? ColorFilter.mode(
                RenderView.atmosphere.fog.withValues(alpha: fog),
                BlendMode.srcATop,
              )
            : null;
      canvas.saveLayer(
        Rect.fromLTRB(
          position.x - reach,
          position.y - reach * 1.4,
          position.x + reach,
          position.y + reach * .6,
        ),
        _layer,
      );
    }
    super.renderTree(canvas);
    if (layered) canvas.restore();
    canvas.restore();
  }
}
