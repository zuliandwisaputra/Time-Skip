import '../../rendering/cyber_city_art.dart';
import '../../rendering/cyber_city_scenery.dart';
import '../../rendering/modern_city_art.dart';
import '../../rendering/modern_city_scenery.dart';
import '../../rendering/phase_a_art.dart';
import '../../rendering/prehistoric_scenery.dart';
import '../../models/era_type.dart';
import '../../polish/scenery_details.dart';
import 'dart:ui';

import '../../models/era_config.dart';
import 'environment_component.dart';

class MidgroundComponent extends EnvironmentComponent {
  MidgroundComponent(super.era, super.timeline, {super.visuals})
    : super(priority: -20);
  @override
  void render(Canvas canvas) {
    if (!enabled || viewport.isEmpty) return;
    if (era.current == EraType.cyber && CyberCityArt.ready) {
      CyberCityScenery.mid(
        canvas,
        viewport,
        phase,
        palette.alternateDecor,
        visuals,
      );
      return;
    }
    if (era.current == EraType.modern && ModernCityArt.ready) {
      ModernCityScenery.mid(
        canvas,
        viewport,
        phase,
        palette.alternateDecor,
        visuals,
      );
      return;
    }
    if (era.current == EraType.prehistoric && PhaseAArt.ready) {
      PrehistoricScenery.mid(canvas, viewport, phase, visuals);
      return;
    }
    final s = viewport;
    final p = palette;
    final h = projection.horizon;
    final style = era.config.background.style;
    for (var i = 0; i < visuals.decorations + 2; i++) {
      final x = ((i / 9 + phase * 1.22) % 1.22 - 0.11) * s.width;
      final width = s.width * 0.09;
      final height = s.height * (0.06 + (i % 3) * 0.018);
      final y = h + s.height * 0.055;
      if (style == SceneryStyle.jungle) {
        canvas.drawRect(
          Rect.fromLTWH(x + width * 0.4, y - height, width * 0.18, height),
          Paint()..color = const Color(0xFF3B4634),
        );
        if (p.alternateDecor && i.isEven) {
          final branch = Path()
            ..moveTo(x, y - height * 0.65)
            ..lineTo(x + width * 0.48, y - height * 0.9)
            ..lineTo(x + width, y - height * 0.55);
          canvas.drawPath(
            branch,
            Paint()
              ..color = p.accent.withValues(alpha: 0.45)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3,
          );
        } else {
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset(x + width * 0.5, y - height),
              width: width * 1.8,
              height: height * 0.8,
            ),
            Paint()..color = p.silhouette,
          );
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset(x + width * 0.8, y - height * 0.75),
              width: width * 1.4,
              height: height * 0.6,
            ),
            Paint()..color = p.ground,
          );
        }
      } else {
        canvas.drawRect(
          Rect.fromLTWH(x, y - height, width, height),
          Paint()..color = p.silhouette,
        );
        final lamps = Paint()..color = p.accent.withValues(alpha: 0.45);
        for (var floor = 0; floor < 4; floor++) {
          final wy = y - height + 10 + floor * height / 5;
          for (var col = 0; col < 3; col++) {
            if (p.alternateDecor && (floor + col + i).isOdd) continue;
            canvas.drawRect(
              Rect.fromLTWH(x + 4 + col * width / 3.5, wy, width * 0.1, 3),
              lamps,
            );
          }
        }
        if (style == SceneryStyle.city && (i % 3 == 0)) {
          final sign = Rect.fromLTWH(x - 4, y - height - 14, width + 8, 12);
          canvas.drawRect(
            sign,
            Paint()
              ..color = p.alternateDecor
                  ? const Color(0xFFB78368)
                  : const Color(0xFF6C9CA4),
          );
          canvas.drawLine(
            sign.topLeft + const Offset(4, 4),
            sign.bottomRight - const Offset(4, 4),
            lamps..strokeWidth = 2,
          );
        }
      }
    }
    SceneryDetails.paint(canvas, s, phase, style, p, visuals);
  }
}
