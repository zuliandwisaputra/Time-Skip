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

class BackgroundComponent extends EnvironmentComponent {
  BackgroundComponent(super.era, super.timeline, {super.visuals})
    : super(priority: -30);
  @override
  void render(Canvas canvas) {
    if (!enabled || viewport.isEmpty) return;
    if (era.current == EraType.cyber && CyberCityArt.ready) {
      CyberCityScenery.far(canvas, viewport, phase, palette.alternateDecor);
      return;
    }
    if (era.current == EraType.modern && ModernCityArt.ready) {
      ModernCityScenery.far(canvas, viewport, phase, palette.alternateDecor);
      return;
    }
    if (era.current == EraType.prehistoric && PhaseAArt.ready) {
      PrehistoricScenery.far(canvas, viewport, phase, palette.alternateDecor);
      return;
    }
    final s = viewport;
    final p = palette;
    final h = projection.horizon;
    canvas.drawRect(
      Offset.zero & s,
      Paint()
        ..shader = Gradient.linear(Offset.zero, Offset(0, s.height), [
          p.sky,
          p.ground,
        ]),
    );
    final style = era.config.background.style;
    if (style == SceneryStyle.jungle) {
      // Two distant ridges and a volcano, with alternate cracked summit.
      for (var i = 0; i < 3; i++) {
        final x =
            (i * 0.48 - 0.18 + math.sin(phase * 2 * math.pi) * 0.025) * s.width;
        final mountain = Path()
          ..moveTo(x, h + 30)
          ..lineTo(x + s.width * 0.24, h - s.height * (i == 1 ? 0.105 : 0.065))
          ..lineTo(x + s.width * 0.48, h + 30)
          ..close();
        canvas.drawPath(mountain, Paint()..color = p.silhouette);
      }
      final peak = Offset(
        s.width * (0.54 + math.sin(phase * 2 * math.pi) * 0.025),
        h - s.height * 0.105,
      );
      canvas.drawLine(
        peak,
        peak + Offset(s.width * 0.035, s.height * 0.04),
        Paint()
          ..color = p.alternateDecor ? const Color(0xFFDC8B6F) : p.ground
          ..strokeWidth = 3,
      );
      for (var i = 0; i < 3; i++) {
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(s.width * (0.2 + i * 0.3), h + i * 12),
            width: s.width * 0.7,
            height: 25,
          ),
          Paint()..color = const Color(0x123BD7B9),
        );
      }
    } else {
      final moon = Offset(s.width * 0.78, h * 0.63);
      canvas.drawCircle(
        moon,
        s.width * (style == SceneryStyle.neon ? 0.065 : 0.04),
        Paint()..color = p.accent.withValues(alpha: 0.16),
      );
      for (var i = 0; i < visuals.decorations + 5; i++) {
        final width = s.width / 11;
        final x = ((i / 12 + phase * 1.16) % 1.16 - 0.08) * s.width;
        final top = h - s.height * (0.035 + (i * 7 % 5) * 0.015);
        canvas.drawRect(
          Rect.fromLTWH(x, top, width, h + 22 - top),
          Paint()..color = p.silhouette,
        );
        if (style == SceneryStyle.neon) {
          canvas.drawLine(
            Offset(x + width * 0.7, top),
            Offset(x + width * 0.7, h + 16),
            Paint()
              ..color = p.accent.withValues(alpha: 0.24)
              ..strokeWidth = 1,
          );
          if (p.alternateDecor && i.isEven) {
            canvas.drawRect(
              Rect.fromLTWH(x - 4, top + 8, width + 8, 3),
              Paint()..color = p.accent.withValues(alpha: 0.35),
            );
          }
        }
      }
    }
  }
}
