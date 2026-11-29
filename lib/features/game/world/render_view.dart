import 'dart:math' as math;
import 'dart:ui';

import '../models/era_type.dart';

/// Per-era aerial perspective. Distances are metres ahead of the runner.
class Atmosphere {
  const Atmosphere({
    required this.fog,
    required this.skyTop,
    required this.fogStart,
    required this.fogEnd,
    required this.ambient,
    this.sunlight = const Color(0x00FFFFFF),
  });
  final Color fog, skyTop, ambient, sunlight;
  final double fogStart, fogEnd;

  static const prehistoric = Atmosphere(
    fog: Color(0xFFA4D3D9),
    skyTop: Color(0xFF3E9BEA),
    fogStart: 24,
    fogEnd: 260,
    ambient: Color(0xFFE9F3D2),
    sunlight: Color(0x33FFE7A8),
  );
  static const modern = Atmosphere(
    fog: Color(0xFFA9CBEA),
    skyTop: Color(0xFF3D98EC),
    fogStart: 30,
    fogEnd: 300,
    ambient: Color(0xFFF2F1EA),
    sunlight: Color(0x2EFFF1C4),
  );
  static const cyber = Atmosphere(
    fog: Color(0xFF8E9FE4),
    skyTop: Color(0xFF6D74D8),
    fogStart: 22,
    fogEnd: 240,
    ambient: Color(0xFFD9D6FF),
    sunlight: Color(0x22B8F2FF),
  );
  static Atmosphere of(EraType era, {bool alternate = false}) {
    final base = switch (era) {
      EraType.prehistoric => prehistoric,
      EraType.modern => modern,
      EraType.cyber => cyber,
    };
    return alternate ? (_alternates[era] ??= base._shifted()) : base;
  }

  static final _alternates = <EraType, Atmosphere>{};

  /// Timeline B: a violet temporal haze over the same era.
  Atmosphere _shifted() => Atmosphere(
    fog: Color.lerp(fog, const Color(0xFFB49AF0), .45)!,
    skyTop: Color.lerp(skyTop, const Color(0xFF6A4FC8), .4)!,
    fogStart: fogStart * .8,
    fogEnd: fogEnd * .85,
    ambient: Color.lerp(ambient, const Color(0xFFE2D4FF), .5)!,
    sunlight: sunlight,
  );

  /// 0 = clear, 1 = fully dissolved into the horizon haze.
  double fogAt(double distanceAhead) {
    final x = (distanceAhead - fogStart) / (fogEnd - fogStart);
    if (x <= 0) return 0;
    return 1 - math.exp(-2.7 * x);
  }
}

/// Presentation-only state published while the game tree renders.
///
/// Simulation and component layout never read it outside a render pass: the
/// game sets it at the start of `renderTree` and restores defaults afterwards.
abstract final class RenderView {
  static double cameraLane = 0;
  static Atmosphere atmosphere = Atmosphere.prehistoric;

  /// Minimum haze on scenery while Timeline B recolours the air.
  static double timelineHaze = 0;

  /// Objects materialise out of the haze over the last metres before spawn.
  static double fogFor(double distanceAhead, {double spawn = 55}) {
    final haze = atmosphere.fogAt(distanceAhead);
    final t = ((distanceAhead - (spawn - 9)) / 9).clamp(0.0, 1.0);
    return math.max(haze, t * t * (3 - 2 * t));
  }

  static const _levels = 32;
  static Color? _paintFog;
  static final List<Paint?> _fogPaints = List.filled(_levels * 2, null);

  /// Cached paints that pull artwork toward the fog colour (alpha preserved).
  static Paint fogPaint(double amount, {bool smooth = true}) {
    if (_paintFog != atmosphere.fog) {
      _paintFog = atmosphere.fog;
      _fogPaints.fillRange(0, _fogPaints.length, null);
    }
    final level = (amount.clamp(0.0, 1.0) * (_levels - 1)).round();
    final slot = level * 2 + (smooth ? 1 : 0);
    return _fogPaints[slot] ??= () {
      final paint = Paint()
        ..filterQuality = smooth ? FilterQuality.medium : FilterQuality.low;
      if (level > 0) {
        paint.colorFilter = ColorFilter.mode(
          atmosphere.fog.withValues(alpha: level / (_levels - 1)),
          BlendMode.srcATop,
        );
      }
      return paint;
    }();
  }

  static void reset() {
    cameraLane = 0;
    timelineHaze = 0;
  }
}
