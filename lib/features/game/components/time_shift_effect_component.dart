import '../polish/visual_quality.dart';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

import '../systems/era_manager.dart';
import '../systems/time_shift_manager.dart';

/// Flash and six expanding rays use simulation time, including pause/reset.
class TimeShiftEffectComponent extends Component with HasGameReference {
  TimeShiftEffectComponent(
    this.shift, {
    this.era,
    this.visuals = const VisualQuality(),
  }) : super(priority: 40);
  final TimeShiftManager shift;
  final EraManager? era;
  final VisualQuality visuals;
  @override
  void render(Canvas canvas) {
    final strength = shift.effectStrength;
    if (strength <= 0) return;
    final color =
        era?.visualFor(shift.timeline.state).flash ?? const Color(0xFFB1BEFF);
    final rect = Rect.fromLTWH(0, 0, game.size.x, game.size.y);
    canvas.drawRect(
      rect,
      Paint()
        ..color = color.withValues(
          alpha: strength * (visuals.reducedMotion ? .06 : .12),
        ),
    );
    final center = Offset(game.size.x / 2, game.size.y * 0.6);
    final radius = game.size.x * (1 - strength) * .7 * visuals.motion;
    final paint = Paint()
      ..color = color.withValues(alpha: strength * 0.65)
      ..strokeWidth = 2;
    for (var i = 0; i < visuals.particles; i++) {
      final direction = Offset(
        math.cos(i * math.pi * 2 / visuals.particles),
        math.sin(i * math.pi * 2 / visuals.particles),
      );
      canvas.drawLine(
        center + direction * radius,
        center + direction * (radius + 24),
        paint,
      );
    }
    if (!visuals.reducedMotion) {
      for (var i = 0; i < visuals.particles; i++) {
        final y = game.size.y * (i + .5) / visuals.particles;
        for (final side in [0.0, 1.0]) {
          canvas.drawRect(
            Rect.fromLTWH(
              side * game.size.x - (side == 1 ? 24 : 0),
              y,
              24 * strength,
              2,
            ),
            Paint()
              ..color =
                  (i.isEven ? const Color(0xFF79F4FF) : const Color(0xFFFCA4E8))
                      .withValues(alpha: strength * visuals.distortion),
          );
        }
      }
    }
  }
}
