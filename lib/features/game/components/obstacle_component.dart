import 'dart:ui';

import 'package:flame/components.dart';

import '../models/movement_config.dart';
import '../models/obstacle_data.dart';
import '../models/obstacle_type.dart';
import '../models/runner_config.dart';
import '../world/runner_projection.dart';
import 'obstacles/era_obstacle_painter.dart';

/// A reusable presenter of world-space obstacle data, never a simulation owner.
class ObstacleComponent extends PositionComponent with HasGameReference {
  ObstacleComponent(this.data, this.config, this.movementConfig)
    : super(anchor: Anchor.bottomCenter);
  final ObstacleData data;
  final RunnerConfig config;
  final MovementConfig movementConfig;
  double _unit = 0;
  bool presented = true;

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

  @override
  void update(double dt) {
    super.update(dt);
    _sync(game.size);
  }

  void _sync(Vector2 canvasSize) {
    final p = RunnerProjection(
      Size(canvasSize.x, canvasSize.y),
      laneWidth: movementConfig.laneWidth,
    );
    final depth = p.obstacleDepth(data.distanceAhead, config.spawnDistance);
    final point = p.project(data.lane.toDouble(), depth);
    _unit = p.unitsAtDepth(depth);
    position.setValues(point.dx, point.dy);
    size.setValues(data.hitbox.width * _unit, data.hitbox.top * _unit);
    // All far obstacles are behind the player; passed obstacles are in front.
    priority = data.distanceAhead >= 0 ? 1 + (depth * 8).floor() : 11;
  }

  @override
  void render(Canvas canvas) {
    if (!data.active || !presented) return;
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
