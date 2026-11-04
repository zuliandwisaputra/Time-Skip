import '../polish/visual_quality.dart';
import 'dart:math' as math;
import 'dart:ui';
import 'package:flame/components.dart';
import '../systems/era_transition_manager.dart';
import '../models/timeline_state.dart';
import '../world/era/era_catalog.dart';
import '../world/runner_projection.dart';

/// Cheap radial segments and a color fade hide the atomic environment handoff.
class EraTransitionEffectComponent extends Component with HasGameReference {
  EraTransitionEffectComponent(
    this.transition, {
    this.visuals = const VisualQuality(),
  }) : super(priority: 50);
  final EraTransitionManager transition;
  final VisualQuality visuals;
  @override
  void render(Canvas canvas) {
    if (!transition.active ||
        transition.source == null ||
        transition.target == null) {
      return;
    }
    final size = Size(game.size.x, game.size.y);
    final from = EraCatalog.configFor(
      transition.source!,
    ).palette(TimelineState.primary).accent;
    final to = EraCatalog.configFor(
      transition.target!,
    ).palette(TimelineState.primary).accent;
    final color = Color.lerp(from, to, transition.progress)!;
    final p = RunnerProjection(size);
    final ground = p.project(
      transition.entryLane.toDouble(),
      RunnerProjection.playerDepth,
    );
    final center = Offset(ground.dx, ground.dy - size.height * 0.09);
    final radius =
        size.longestSide *
        transition.progress *
        (visuals.reducedMotion ? .1 : 1);
    final paint = Paint()
      ..color = color.withValues(alpha: 1 - transition.progress)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawCircle(center, radius, paint);
    for (var i = 0; i < visuals.particles; i++) {
      final direction = Offset(
        math.cos(i * math.pi * 2 / visuals.particles),
        math.sin(i * math.pi * 2 / visuals.particles),
      );
      canvas.drawLine(
        center + direction * radius * 0.9,
        center + direction * (radius + 35),
        paint,
      );
    }
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..color = color.withValues(
          alpha: transition.flash * (visuals.reducedMotion ? .18 : .6),
        ),
    );
  }
}
