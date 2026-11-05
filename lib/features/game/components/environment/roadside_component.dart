import '../../rendering/cyber_city_art.dart';
import '../../rendering/cyber_city_scenery.dart';
import '../../rendering/modern_city_art.dart';
import '../../rendering/modern_city_scenery.dart';
import '../../rendering/phase_a_art.dart';
import '../../rendering/prehistoric_scenery.dart';
import '../../models/era_type.dart';
import 'dart:math' as math;
import 'dart:ui';

import '../../models/era_config.dart';
import 'environment_component.dart';

class RoadsideComponent extends EnvironmentComponent {
  RoadsideComponent(super.era, super.timeline, {super.visuals})
    : super(priority: 16);
  @override
  void render(Canvas canvas) {
    if (!enabled || viewport.isEmpty) return;
    if (era.current == EraType.cyber && CyberCityArt.ready) {
      CyberCityScenery.near(
        canvas,
        viewport,
        phase,
        era.config.background.roadsideSpacing,
        palette.alternateDecor,
        visuals,
      );
      return;
    }
    if (era.current == EraType.modern && ModernCityArt.ready) {
      ModernCityScenery.near(
        canvas,
        viewport,
        phase,
        era.config.background.roadsideSpacing,
        palette.alternateDecor,
        visuals,
      );
      return;
    }
    if (era.current == EraType.prehistoric && PhaseAArt.ready) {
      PrehistoricScenery.near(
        canvas,
        viewport,
        phase,
        era.config.background.roadsideSpacing,
        visuals,
      );
      return;
    }
    final config = era.config.background;
    final p = palette;
    final projection = this.projection;
    final count = (config.roadsideCount * visuals.decorations / 8).round();
    for (var i = 0; i < count; i++) {
      final decoration = i - cycle;
      final depth = (i + phase / config.roadsideSpacing) / count;
      if (depth > 1) continue;
      final scale = viewport.width * (0.018 + depth * 0.09);
      for (final side in [-1.0, 1.0]) {
        final edge = projection.project(side < 0 ? -0.5 : 2.5, depth);
        final x = edge.dx + side * scale * 1.2;
        final y = edge.dy;
        final paint = Paint()..color = p.silhouette;
        switch (config.style) {
          case SceneryStyle.jungle:
            if (decoration % 3 == 0) {
              canvas.drawOval(
                Rect.fromCenter(
                  center: Offset(x, y),
                  width: scale * 1.6,
                  height: scale * 0.7,
                ),
                Paint()..color = const Color(0xFF647467),
              );
            } else {
              canvas.drawRect(
                Rect.fromLTWH(
                  x - scale * 0.12,
                  y - scale * 2.4,
                  scale * 0.24,
                  scale * 2.4,
                ),
                Paint()..color = const Color(0xFF4D5140),
              );
              if (p.alternateDecor) {
                final branches = Path()
                  ..moveTo(x - scale, y - scale * 2.1)
                  ..lineTo(x, y - scale * 1.7)
                  ..lineTo(x + scale, y - scale * 2.6);
                canvas.drawPath(
                  branches,
                  paint
                    ..color = p.accent.withValues(alpha: 0.55)
                    ..style = PaintingStyle.stroke
                    ..strokeWidth = math.max(1, scale * 0.12),
                );
              } else {
                canvas.drawOval(
                  Rect.fromCenter(
                    center: Offset(x, y - scale * 2.2),
                    width: scale * 2,
                    height: scale * 1.5,
                  ),
                  paint,
                );
                canvas.drawOval(
                  Rect.fromCenter(
                    center: Offset(x - scale * .25, y - scale * 2.5),
                    width: scale * 1.35,
                    height: scale * .65,
                  ),
                  Paint()..color = const Color(0xFF518B69),
                );
                final leaves = Paint()
                  ..color = const Color(0xFF87AE70)
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = math.max(1, scale * .07)
                  ..strokeCap = StrokeCap.round;
                for (var leaf = 0; leaf < 3; leaf++) {
                  final sway =
                      math.sin(phase + leaf) * scale * .08 * visuals.motion;
                  canvas.drawLine(
                    Offset(x, y),
                    Offset(
                      x + scale * (leaf - 1) * .6 + sway,
                      y - scale * (.5 + (leaf % 2) * .3),
                    ),
                    leaves,
                  );
                }
                canvas.drawOval(
                  Rect.fromCenter(
                    center: Offset(x + side * scale * 0.3, y - scale * 0.1),
                    width: scale * 1.4,
                    height: scale * 0.65,
                  ),
                  Paint()..color = p.ground,
                );
              }
            }
          case SceneryStyle.city:
            if (decoration.isEven) {
              final pole = Paint()
                ..color = p.accent.withValues(alpha: 0.7)
                ..strokeWidth = math.max(1, scale * 0.09);
              canvas.drawLine(Offset(x, y), Offset(x, y - scale * 3.2), pole);
              canvas.drawLine(
                Offset(x, y - scale * 3.2),
                Offset(x - side * scale * 0.7, y - scale * 3.2),
                pole,
              );
              canvas.drawCircle(
                Offset(x - side * scale * 0.7, y - scale * 3.2),
                scale * 0.13,
                Paint()
                  ..color = p.alternateDecor
                      ? const Color(0xFFBF99D9)
                      : const Color(0xFFF2D79E),
              );
            } else {
              canvas.drawRect(
                Rect.fromLTWH(x - scale * 0.7, y - scale, scale * 1.4, scale),
                Paint()
                  ..color = p.alternateDecor
                      ? const Color(0xFF89647C)
                      : const Color(0xFFC1925E),
              );
              for (var k = 0; k < 3; k++) {
                canvas.drawLine(
                  Offset(x - scale * 0.6 + k * scale * 0.45, y - scale * 0.1),
                  Offset(x - scale * 0.2 + k * scale * 0.45, y - scale * 0.9),
                  Paint()
                    ..color = const Color(0xFF3A4148)
                    ..strokeWidth = scale * 0.14,
                );
              }
            }
          case SceneryStyle.neon:
            final rect = Rect.fromCenter(
              center: Offset(x, y - scale * 1.7),
              width: scale * 1.4,
              height: scale * 1.8,
            );
            canvas.drawLine(
              Offset(x, y),
              rect.bottomCenter,
              Paint()
                ..color = p.accent.withValues(alpha: 0.45)
                ..strokeWidth = 1,
            );
            final glow = Paint()
              ..color = p.accent.withValues(alpha: 0.5)
              ..style = PaintingStyle.stroke
              ..strokeWidth = math.max(1, scale * 0.06);
            if (p.alternateDecor) {
              canvas.drawOval(rect, glow);
              canvas.drawLine(rect.topLeft, rect.bottomRight, glow);
            } else {
              canvas.drawRect(rect, glow);
              canvas.drawLine(rect.centerLeft, rect.centerRight, glow);
            }
            // Holographic chevrons and scanline give signs readable depth.
            canvas.drawLine(
              rect.topLeft,
              rect.bottomLeft,
              Paint()
                ..color = p.accent.withValues(alpha: .12)
                ..strokeWidth = scale * .18,
            );
            final glyph = Path()
              ..moveTo(rect.center.dx - scale * .2, rect.center.dy - scale * .3)
              ..lineTo(rect.center.dx + scale * .18, rect.center.dy)
              ..lineTo(
                rect.center.dx - scale * .2,
                rect.center.dy + scale * .3,
              );
            canvas.drawPath(glyph, glow);
            final scan =
                rect.top +
                rect.height * ((phase / config.roadsideSpacing + depth) % 1);
            canvas.drawLine(
              Offset(rect.left, scan),
              Offset(rect.right, scan),
              Paint()
                ..color = p.accent.withValues(alpha: .25)
                ..strokeWidth = 1,
            );
            canvas.drawCircle(
              Offset(x + math.sin(depth * 6 + side) * scale, y - scale * 3),
              math.max(1, scale * 0.05),
              Paint()..color = p.accent,
            );
        }
      }
    }
  }
}
