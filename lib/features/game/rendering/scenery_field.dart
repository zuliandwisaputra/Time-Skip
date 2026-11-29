import 'dart:math' as math;
import 'dart:ui';

import '../models/era_type.dart';
import '../polish/visual_quality.dart';
import '../world/render_view.dart';
import '../world/runner_projection.dart';
import 'cyber_city_art.dart';
import 'modern_city_art.dart';
import 'phase_a_art.dart';
import 'prehistoric_hazard_art.dart';
import 'soft_sprites.dart';

/// Atlas image plus measured sprite bounds.
class SpriteSheet {
  const SpriteSheet(this.image, this.bounds);
  final Image image;
  final List<Rect> bounds;
}

/// One kind of decoration a row may place.
class SceneryItem {
  const SceneryItem(
    this.sheet,
    this.sprite,
    this.width, {
    this.weight = 1,
    this.sway = 0,
    this.shadow = true,
    this.flip = FlipRule.random,
    this.offset = 0,
    this.overhang = 0,
  });

  /// 0 = era props, 1 = era hazards/fauna sheet.
  final int sheet;
  final int sprite;

  /// Width in metres.
  final double width;
  final double weight, sway;
  final bool shadow;
  final FlipRule flip;

  /// Extra lateral offset in metres, pushed away from the road.
  final double offset;

  /// Fraction of the width allowed to reach past the row's inner edge
  /// (high tree canopies may overhang the path; kerb-side props may not).
  final double overhang;
}

enum FlipRule { random, faceRoad, never }

/// A band of decorations at a lateral distance from the road centre line.
class SceneryRow {
  const SceneryRow({
    required this.items,
    required this.spacing,
    required this.near,
    required this.far,
    required this.maxDistance,
    this.density = 1,
    this.jitter = .45,
    this.seed = 0,
    this.centred = false,
    this.scalesWithQuality = false,
  });
  final List<SceneryItem> items;

  /// Metres between slots; [near, far] bounds the inner edge of each item,
  /// in metres from the road centre line (the road edge is at 3 m).
  final double spacing, near, far, maxDistance, density, jitter;
  final int seed;

  /// Landmarks spanning the road (bridges) instead of one per side.
  final bool centred;
  final bool scalesWithQuality;
}

/// Moving fauna/traffic: positions advance with time as well as travel.
class SceneryMover {
  const SceneryMover({
    required this.item,
    required this.period,
    required this.lateral,
    required this.height,
    required this.speed,
    this.frames = 1,
    this.frameRate = 0,
    this.seed = 0,
  });
  final SceneryItem item;
  final double period, lateral, height, speed, frameRate;
  final int frames, seed;
}

class SceneryInstance {
  double distance = 0, lateral = 0, width = 0, height = 0, sway = 0;
  bool flip = false, shadow = false;
  int sheet = 0, sprite = 0;
}

/// Deterministic, world-anchored roadside scenery.
///
/// Every decoration has a fixed world position derived from a hash of its
/// slot index, so it approaches the camera at exactly the ground speed and
/// never pops or slides. Rows extend toward the horizon and fade into fog.
class SceneryField {
  SceneryField(this.era, {this.quality = const VisualQuality()})
    : layout = SceneryLayout.of(era);
  final EraType era;
  final VisualQuality quality;
  final SceneryLayout layout;

  /// Total metres travelled in this era; positions are relative to it.
  double travel = 0;
  double clock = 0;
  static const splitDistance = 26.0;
  static const _nearest = -9.0;

  final List<SceneryInstance> _pool = [];
  final List<SceneryInstance> visible = [];
  int _used = 0;

  void advance(double metres) => travel += metres;
  void tick(double dt) => clock += dt;

  List<SpriteSheet?>? _sheets;
  List<SpriteSheet?> get sheets {
    final cached = _sheets;
    if (cached != null) return cached;
    final resolved = layout.sheets();
    if (!resolved.contains(null)) _sheets = resolved;
    return resolved;
  }

  SceneryInstance _next() {
    if (_used == _pool.length) _pool.add(SceneryInstance());
    return _pool[_used++];
  }

  static double _rand(int k, int seed, int channel) {
    var h = k * 374761393 + seed * 668265263 + channel * 2246822519;
    h = (h ^ (h >> 13)) * 1274126177;
    h = h ^ (h >> 16);
    return (h & 0xFFFFFF) / 0x1000000;
  }

  /// Rebuilds the visible list, sorted far to near.
  void collect() {
    _used = 0;
    visible.clear();
    final budget = quality.decorations / 8;
    for (var r = 0; r < layout.rows.length; r++) {
      final row = layout.rows[r];
      final reach = row.scalesWithQuality
          ? row.maxDistance * (.55 + .45 * budget.clamp(.5, 1.5))
          : row.maxDistance;
      final density = row.scalesWithQuality
          ? row.density * (budget * 1.25).clamp(.55, 1.0)
          : row.density;
      final first = ((travel + _nearest) / row.spacing).floor();
      final last = ((travel + reach) / row.spacing).ceil();
      for (final side in row.centred ? const [0] : const [-1, 1]) {
        final seed = row.seed * 7 + side + 3;
        for (var k = first; k <= last; k++) {
          if (_rand(k, seed, 0) > density) continue;
          final distance =
              (k + (row.centred ? .5 : 0)) * row.spacing +
              (_rand(k, seed, 1) - .5) * row.spacing * row.jitter -
              travel;
          if (distance < _nearest || distance > reach) continue;
          final item = _pick(row.items, _rand(k, seed, 2));
          final width = item.width * (.86 + .28 * _rand(k, seed, 3));
          final edge =
              row.near + (row.far - row.near) * _rand(k, seed, 4) + item.offset;
          final instance = _next()
            ..distance = distance
            ..sheet = item.sheet
            ..sprite = item.sprite
            ..width = width
            ..shadow = item.shadow
            ..lateral = side == 0
                ? 0
                : side * (edge + width * (.5 - item.overhang))
            ..flip = switch (item.flip) {
              FlipRule.random => _rand(k, seed, 5) > .5,
              FlipRule.faceRoad => side < 0,
              FlipRule.never => false,
            }
            ..sway = item.sway == 0 || quality.reducedMotion
                ? 0
                : item.sway *
                      math.sin(clock * 1.35 + _rand(k, seed, 6) * 6.283);
          instance.height = 0;
          visible.add(instance);
        }
      }
    }
    for (final mover in layout.movers) {
      _collectMover(mover);
    }
    visible.sort((a, b) => b.distance.compareTo(a.distance));
  }

  void _collectMover(SceneryMover mover) {
    if (quality.reducedMotion && mover.speed != 0) return;
    // Movers travel along the road; slot k starts at k * period.
    final drift = clock * mover.speed;
    final first = ((travel - drift - 40) / mover.period).floor();
    final last = ((travel - drift + 700) / mover.period).ceil();
    for (var k = first; k <= last; k++) {
      final r = _rand(k, mover.seed, 0);
      if (r > .8) continue;
      final distance = k * mover.period + drift - travel;
      if (distance < _nearest || distance > 700) continue;
      final side = _rand(k, mover.seed, 1) > .5 ? 1 : -1;
      final frame = mover.frames <= 1
          ? 0
          : ((clock * mover.frameRate + r * 10).floor() % mover.frames);
      visible.add(
        _next()
          ..distance = distance
          ..sheet = mover.item.sheet
          ..sprite = mover.item.sprite + frame
          ..width = mover.item.width
          ..shadow = mover.height == 0
          ..lateral = side * (mover.lateral + _rand(k, mover.seed, 2) * 6)
          ..height = mover.height + _rand(k, mover.seed, 3) * mover.height * .6
          ..flip = mover.speed > 0 ? side > 0 : side < 0
          ..sway = 0,
      );
    }
  }

  static SceneryItem _pick(List<SceneryItem> items, double r) {
    var total = 0.0;
    for (final item in items) {
      total += item.weight;
    }
    var at = r * total;
    for (final item in items) {
      at -= item.weight;
      if (at <= 0) return item;
    }
    return items.last;
  }

  static final _shadowPaint = Paint()..filterQuality = FilterQuality.low;

  /// Draws instances whose distance lies in (minDistance, maxDistance].
  void paint(Canvas canvas, Size size, double minDistance, double maxDistance) {
    final sheets = this.sheets;
    final p = RunnerProjection(size);
    final atmosphere = RenderView.atmosphere;
    final shadow = SoftSprites.shadow;
    for (final s in visible) {
      if (s.distance <= minDistance || s.distance > maxDistance) continue;
      final sheet = sheets[s.sheet];
      if (sheet == null || s.sprite >= sheet.bounds.length) continue;
      final fog = atmosphere.fogAt(s.distance);
      if (fog > .985) continue;
      final depth = RunnerProjection.depthFor(s.distance);
      final unit = p.unitsAtDepth(depth);
      final foot = p.project(1 + s.lateral / p.laneWidth, depth);
      final source = sheet.bounds[s.sprite];
      final w = s.width * unit;
      if (w < 1.2) continue;
      final h = w * source.height / source.width;
      final lift = s.height * p.verticalAtDepth(depth);
      final left = foot.dx - w / 2, top = foot.dy - lift - h;
      if (left > size.width || left + w < 0 || top > size.height) continue;
      if (foot.dy - lift < -h) continue;
      if (s.shadow && shadow != null && s.distance < 160) {
        _shadowPaint.color = Color.fromRGBO(0, 0, 0, .38 * (1 - fog));
        canvas.drawImageRect(
          shadow,
          SoftSprites.shadowRect,
          Rect.fromCenter(
            center: foot.translate(0, -w * .02),
            width: w * .95,
            height: w * .22,
          ),
          _shadowPaint,
        );
      }
      final paint = RenderView.fogPaint(math.max(fog, RenderView.timelineHaze));
      if (!s.flip && s.sway == 0) {
        canvas.drawImageRect(
          sheet.image,
          source,
          Rect.fromLTWH(left, top, w, h),
          paint,
        );
        continue;
      }
      canvas.save();
      canvas.translate(foot.dx, foot.dy - lift);
      if (s.sway != 0) canvas.rotate(s.sway);
      if (s.flip) canvas.scale(-1, 1);
      canvas.drawImageRect(
        sheet.image,
        source,
        Rect.fromLTWH(-w / 2, -h, w, h),
        paint,
      );
      canvas.restore();
    }
  }
}

/// Era-specific decoration rows. Widths are metres; the road edge is at 3 m.
class SceneryLayout {
  const SceneryLayout(this.rows, this.movers, this.sheets);
  final List<SceneryRow> rows;
  final List<SceneryMover> movers;
  final List<SpriteSheet?> Function() sheets;

  static SceneryLayout of(EraType era) => switch (era) {
    EraType.prehistoric => prehistoric,
    EraType.modern => modern,
    EraType.cyber => cyber,
  };

  static List<SpriteSheet?> _prehistoricSheets() => [
    PhaseAArt.propSheet,
    switch (PrehistoricHazardArt.atlas) {
      final atlas? => SpriteSheet(atlas.image, atlas.bounds),
      null => null,
    },
  ];
  static List<SpriteSheet?> _modernSheets() => [
    switch (ModernCityArt.props) {
      final atlas? => SpriteSheet(atlas.image, atlas.bounds),
      null => null,
    },
  ];
  static List<SpriteSheet?> _cyberSheets() => [
    switch (CyberCityArt.props) {
      final atlas? => SpriteSheet(atlas.image, atlas.bounds),
      null => null,
    },
  ];

  static const prehistoric = SceneryLayout(
    [
      // Verge: ferns, flowers and mossy stones right beside the path.
      SceneryRow(
        seed: 1,
        spacing: 3.2,
        near: 3.15,
        far: 3.7,
        maxDistance: 95,
        items: [
          SceneryItem(0, 4, 2.1, weight: 5, sway: .035, overhang: .12),
          SceneryItem(1, 6, 1.5, weight: 1.2, sway: .03, overhang: .1),
          SceneryItem(0, 2, 1.6, weight: 1),
          SceneryItem(1, 7, 1.4, weight: .7),
        ],
      ),
      // First tree line overhanging the path.
      SceneryRow(
        seed: 2,
        spacing: 7.5,
        near: 3.8,
        far: 5.8,
        maxDistance: 300,
        items: [
          SceneryItem(0, 0, 8.5, weight: 3, sway: .012, overhang: .3),
          SceneryItem(0, 1, 7.2, weight: 3, sway: .018, overhang: .3),
          SceneryItem(0, 5, 1.9, weight: .45, flip: FlipRule.never),
          SceneryItem(0, 4, 3.2, weight: 1.2, sway: .03, overhang: .1),
        ],
      ),
      SceneryRow(
        seed: 3,
        spacing: 8,
        near: 7,
        far: 12,
        maxDistance: 420,
        scalesWithQuality: true,
        items: [
          SceneryItem(0, 0, 10, weight: 3, sway: .01),
          SceneryItem(0, 1, 9, weight: 3, sway: .014),
          SceneryItem(0, 2, 3.4, weight: .6),
        ],
      ),
      // Distant canopy silhouettes that thicken into haze.
      SceneryRow(
        seed: 4,
        spacing: 12,
        near: 13,
        far: 30,
        maxDistance: 650,
        density: .95,
        scalesWithQuality: true,
        items: [
          SceneryItem(0, 0, 15, weight: 3, shadow: false),
          SceneryItem(0, 1, 13, weight: 2, shadow: false),
        ],
      ),
    ],
    [
      // A wandering triceratops herd far off the path.
      SceneryMover(
        item: SceneryItem(1, 0, 4.6),
        period: 230,
        lateral: 14,
        height: 0,
        speed: -2.2,
        frames: 4,
        frameRate: 6,
        seed: 11,
      ),
    ],
    _prehistoricSheets,
  );

  static const modern = SceneryLayout(
    [
      // Street furniture on the sidewalk.
      SceneryRow(
        seed: 1,
        spacing: 9,
        near: 3.35,
        far: 3.6,
        maxDistance: 220,
        items: [
          SceneryItem(0, 3, 1.5, weight: 2, flip: FlipRule.faceRoad),
          SceneryItem(0, 2, 2.8, weight: 2.4, sway: .008),
          SceneryItem(
            0,
            7,
            3.0,
            weight: 1,
            offset: 1.4,
            flip: FlipRule.faceRoad,
          ),
        ],
      ),
      // Continuous facades lining the street.
      SceneryRow(
        seed: 2,
        spacing: 12,
        near: 6.2,
        far: 6.6,
        maxDistance: 420,
        jitter: .15,
        items: [
          SceneryItem(0, 1, 11.5, weight: 3, flip: FlipRule.faceRoad),
          SceneryItem(0, 0, 9.5, weight: 2.2, flip: FlipRule.faceRoad),
          SceneryItem(0, 6, 12, weight: .45, flip: FlipRule.faceRoad),
          SceneryItem(
            0,
            4,
            7.5,
            weight: .3,
            offset: -2,
            flip: FlipRule.faceRoad,
          ),
        ],
      ),
      SceneryRow(
        seed: 3,
        spacing: 15,
        near: 15,
        far: 21,
        maxDistance: 620,
        scalesWithQuality: true,
        items: [
          SceneryItem(0, 0, 13, weight: 3, flip: FlipRule.faceRoad),
          SceneryItem(0, 1, 13, weight: 1.5, flip: FlipRule.faceRoad),
        ],
      ),
      SceneryRow(
        seed: 4,
        spacing: 24,
        near: 26,
        far: 56,
        maxDistance: 900,
        density: .9,
        scalesWithQuality: true,
        items: [SceneryItem(0, 0, 19, shadow: false)],
      ),
      // Glass skybridges spanning the avenue.
      SceneryRow(
        seed: 5,
        spacing: 330,
        near: 0,
        far: 0,
        maxDistance: 900,
        jitter: 0,
        centred: true,
        items: [SceneryItem(0, 5, 25, flip: FlipRule.never, shadow: false)],
      ),
    ],
    [],
    _modernSheets,
  );

  static const cyber = SceneryLayout(
    [
      SceneryRow(
        seed: 1,
        spacing: 7,
        near: 3.3,
        far: 3.6,
        maxDistance: 200,
        items: [
          SceneryItem(0, 3, 4.2, weight: 2, flip: FlipRule.faceRoad),
          SceneryItem(0, 4, 2.4, weight: 1.6, sway: .01),
          SceneryItem(
            0,
            2,
            3.8,
            weight: .7,
            offset: 1.2,
            flip: FlipRule.faceRoad,
          ),
        ],
      ),
      SceneryRow(
        seed: 2,
        spacing: 12,
        near: 6.4,
        far: 7.4,
        maxDistance: 420,
        jitter: .2,
        items: [
          SceneryItem(0, 0, 9.5, weight: 2, flip: FlipRule.faceRoad),
          SceneryItem(0, 1, 10.5, weight: 2, flip: FlipRule.faceRoad),
        ],
      ),
      SceneryRow(
        seed: 3,
        spacing: 15,
        near: 14,
        far: 21,
        maxDistance: 620,
        scalesWithQuality: true,
        items: [
          SceneryItem(0, 0, 13, weight: 2, flip: FlipRule.faceRoad),
          SceneryItem(0, 1, 12, weight: 1, flip: FlipRule.faceRoad),
        ],
      ),
      SceneryRow(
        seed: 4,
        spacing: 22,
        near: 24,
        far: 56,
        maxDistance: 900,
        density: .9,
        scalesWithQuality: true,
        items: [SceneryItem(0, 0, 19, shadow: false)],
      ),
      SceneryRow(
        seed: 5,
        spacing: 290,
        near: 0,
        far: 0,
        maxDistance: 900,
        jitter: 0,
        centred: true,
        items: [SceneryItem(0, 5, 22, flip: FlipRule.never, shadow: false)],
      ),
    ],
    [
      // Hover traffic and drones in the sky lanes above the avenue.
      SceneryMover(
        item: SceneryItem(0, 6, 4.2, shadow: false),
        period: 70,
        lateral: 4,
        height: 9,
        speed: -26,
        seed: 21,
      ),
      SceneryMover(
        item: SceneryItem(0, 6, 4.2, shadow: false),
        period: 95,
        lateral: 9,
        height: 14,
        speed: 16,
        seed: 22,
      ),
      SceneryMover(
        item: SceneryItem(0, 7, 1.6, shadow: false),
        period: 80,
        lateral: 6,
        height: 6,
        speed: 6,
        seed: 23,
      ),
    ],
    _cyberSheets,
  );
}
