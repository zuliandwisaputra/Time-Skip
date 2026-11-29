import '../rendering/soft_sprites.dart';
import '../rendering/prehistoric_hazard_art.dart';
import '../rendering/prehistoric_obstacle_renderer.dart';
import '../rendering/cyber_city_art.dart';
import '../rendering/cyber_obstacle_renderer.dart';
import '../rendering/modern_city_art.dart';
import '../rendering/modern_obstacle_renderer.dart';
import '../rendering/phase_a_art.dart';
import '../models/era_type.dart';
import 'dart:math' as math;
import 'dart:ui';

import '../models/cyber_hazard_motion.dart';
import '../models/prehistoric_hazard_motion.dart';

import 'package:flame/components.dart';

import '../models/movement_config.dart';
import '../models/obstacle_data.dart';
import '../models/obstacle_type.dart';
import '../models/runner_config.dart';
import '../world/runner_projection.dart';
import 'obstacles/era_obstacle_painter.dart';
import '../world/depth_presented.dart';

/// A reusable presenter of world-space obstacle data, never a simulation owner.
class ObstacleComponent extends PositionComponent
    with HasGameReference, DepthPresented {
  ObstacleComponent(this.data, this.config, this.movementConfig)
    : super(anchor: Anchor.bottomCenter);
  final ObstacleData data;
  final RunnerConfig config;
  final MovementConfig movementConfig;
  double _unit = 0;
  bool presented = true;

  @override
  double get presentedDistance => data.distanceAhead;
  @override
  double get spawnDistance => config.spawnDistance;

  Rect get localHitbox => Rect.fromLTWH(
    0,
    0,
    size.x,
    (data.hitbox.top - data.hitbox.bottom) * _unit,
  );

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    _sync(size);
  }

  /// Presentation clock for idle motion (hover, stomp, sway); never collision.
  double _life = 0;

  @override
  void update(double dt) {
    super.update(dt);
    _life += dt;
    _sync(game.size);
  }

  /// Small idle motion so living or powered hazards never look frozen.
  /// The amplitude stays a few centimetres; the hit box is untouched.
  void _applyIdle(Canvas canvas) {
    final phase = data.id * 1.7 + _life;
    final cyber = data.definition?.cyberKind;
    if (cyber != null) {
      switch (cyber) {
        case CyberObstacleKind.securityDrone:
        case CyberObstacleKind.hoverTraffic:
        case CyberObstacleKind.damagedHover:
          canvas.translate(0, math.sin(phase * 4.2) * _unit * .05);
        case CyberObstacleKind.guardRobot:
        case CyberObstacleKind.patrolRobot:
          canvas.translate(0, -math.sin(phase * 7).abs() * _unit * .025);
        default:
      }
      return;
    }
    if (data.definition?.prehistoricKind == PrehistoricHazardKind.plant) {
      final foot = Offset(size.x / 2, size.y);
      canvas.translate(foot.dx, foot.dy);
      canvas.rotate(math.sin(phase * 2.1) * .045);
      canvas.translate(-foot.dx, -foot.dy);
    }
  }

  void _sync(Vector2 canvasSize) {
    final p = RunnerProjection(
      Size(canvasSize.x, canvasSize.y),
      laneWidth: movementConfig.laneWidth,
    );
    final depth = p.obstacleDepth(data.distanceAhead, config.spawnDistance);
    final point = p.project(data.visualLane, depth);
    _unit = p.verticalAtDepth(depth);
    position.setValues(point.dx, point.dy - data.lift * _unit);
    size.setValues(
      data.hitbox.width * p.unitsAtDepth(depth),
      data.hitbox.top * _unit,
    );
    // All far obstacles are behind the player; passed obstacles are in front.
    priority = data.distanceAhead >= 0 ? 1 + (depth * 8).floor() : 11;
  }

  @override
  void render(Canvas canvas) {
    if (!data.active || !presented) return;
    canvas.save();
    _applyIdle(canvas);
    _render(canvas);
    canvas.restore();
  }

  void _render(Canvas canvas) {
    if (data.definition?.prehistoricKind != null &&
        PrehistoricHazardArt.atlas != null) {
      PrehistoricObstacleRenderer.paint(
        canvas,
        data,
        Size(size.x, size.y),
        _unit,
      );
      return;
    }
    if (data.definition?.cyberKind != null && CyberCityArt.ready) {
      CyberObstacleRenderer.paint(canvas, data, Size(size.x, size.y), _unit);
      return;
    }
    if (data.definition?.era == EraType.modern && ModernCityArt.ready) {
      ModernObstacleRenderer.paint(canvas, data, Size(size.x, size.y), _unit);
      return;
    }
    if (data.definition?.era == EraType.prehistoric && PhaseAArt.ready) {
      _paintPrehistoric(canvas);
      return;
    }
    final rect = localHitbox;
    final color =
        data.definition?.color ??
        switch (data.type) {
          ObstacleType.lane => const Color(0xFFEB8173),
          ObstacleType.jump => const Color(0xFFFFC566),
          ObstacleType.slide => const Color(0xFFAA9DF5),
        };
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.x / 2, size.y),
        width: size.x * 1.08,
        height: _unit * 0.2,
      ),
      Paint()..color = const Color(0x55000000),
    );
    if (data.definition case final definition?) {
      EraObstaclePainter.paint(canvas, rect, definition);
    } else {
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(_unit * 0.08)),
        Paint()..color = color,
      );
    }
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.x, _unit * 0.08),
      Paint()..color = const Color(0x99FFFFFF),
    );
    final paint = Paint()
      ..color = const Color(0xFF27314A)
      ..strokeWidth = (_unit * 0.055).clamp(1.0, 6.0)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final cx = size.x / 2;
    final cy = rect.center.dy;
    final rx = size.x * 0.18;
    final ry = (rect.height * 0.25).clamp(1.0, rx);
    if (data.type == ObstacleType.lane) {
      canvas.drawLine(
        Offset(cx - rx, cy - ry),
        Offset(cx + rx, cy + ry),
        paint,
      );
      canvas.drawLine(
        Offset(cx + rx, cy - ry),
        Offset(cx - rx, cy + ry),
        paint,
      );
    } else {
      final direction = data.type == ObstacleType.jump ? -1 : 1;
      final path = Path()
        ..moveTo(cx - rx, cy - direction * ry)
        ..lineTo(cx, cy + direction * ry)
        ..lineTo(cx + rx, cy - direction * ry);
      canvas.drawPath(path, paint);
    }
    if (data.type == ObstacleType.slide) {
      // Support lines sit outside the central clearance; the hanging slab's
      // lower edge is the same clearance used by the logical collider.
      final post = Paint()
        ..color = color
        ..strokeWidth = (_unit * 0.06).clamp(1.0, 5.0);
      canvas.drawLine(Offset(0, rect.bottom), Offset(0, size.y), post);
      canvas.drawLine(
        Offset(size.x, rect.bottom),
        Offset(size.x, size.y),
        post,
      );
    }
  }

  /// Artwork stays proportional; collision remains the world-space model.
  void _paintPrehistoric(Canvas canvas) {
    final foot = Offset(size.x / 2, size.y);
    SoftSprites.contactShadow(canvas, foot, size.x * 1.15, _unit * .16);
    if (data.type == ObstacleType.lane) {
      // Tall, layered rock barricade: visibly too high for the 1.35-unit jump.
      final height = data.hitbox.top * _unit;
      PhaseAArt.prop(canvas, 2, foot, size.x * 1.08, height: height * .60);
      PhaseAArt.prop(
        canvas,
        2,
        foot - Offset(0, height * .38),
        size.x * .94,
        height: height * .42,
      );
      PhaseAArt.prop(
        canvas,
        2,
        foot - Offset(0, height * .68),
        size.x * .75,
        height: height * .32,
      );
    } else if (data.type == ObstacleType.jump) {
      PhaseAArt.prop(
        canvas,
        3,
        foot,
        size.x * 1.05,
        height: data.hitbox.top * _unit,
      );
    } else {
      final clearance = data.hitbox.bottom * _unit;
      final beam = foot - Offset(0, clearance);
      // Hanging trunk: lower edge exactly matches the tested slide clearance.
      for (final x in [size.x * .04, size.x * .96]) {
        canvas.drawLine(
          Offset(x, size.y),
          Offset(x, beam.dy - _unit * .6),
          Paint()
            ..color = const Color(0xFF6B5136)
            ..strokeWidth = _unit * .07,
        );
      }
      PhaseAArt.prop(canvas, 3, beam, size.x * 1.16, height: _unit * .55);
    }
  }
}

/// Registry of root-level presenters so their priorities interleave with player.
class ObstacleLayer {
  ObstacleLayer(this.parent, this.config, this.movementConfig);
  final Component parent;
  final RunnerConfig config;
  final MovementConfig movementConfig;
  final Map<int, ObstacleComponent> _presenters = {};
  Iterable<ObstacleComponent> get children => _presenters.values;

  void sync(List<ObstacleData> obstacles) {
    final active = {
      for (final data in obstacles.where((o) => o.active)) data.id,
    };
    for (final id in _presenters.keys.toList()) {
      if (!active.contains(id)) {
        final removed = _presenters.remove(id)!;
        removed.presented = false;
        removed.removeFromParent();
      }
    }
    for (final data in obstacles.where((o) => o.active)) {
      if (_presenters.containsKey(data.id)) continue;
      final component = ObstacleComponent(data, config, movementConfig);
      _presenters[data.id] = component;
      parent.add(component);
    }
  }

  void clear() {
    for (final component in _presenters.values) {
      component.data.active = false;
      component.removeFromParent();
    }
    _presenters.clear();
  }
}
