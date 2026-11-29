import 'dart:math' as math;
import 'dart:ui';
import 'package:flame/components.dart';
import '../models/power_up_pickup_data.dart';
import '../models/power_up_type.dart';
import '../models/movement_config.dart';
import '../models/power_up_config.dart';
import '../world/depth_presented.dart';
import '../world/runner_projection.dart';

Color powerUpColor(PowerUpType type) => switch (type) {
  PowerUpType.magnet => const Color(0xFF64EBF7),
  PowerUpType.boost => const Color(0xFFFFF2A0),
  PowerUpType.rewind => const Color(0xFFC5A0FF),
};

/// Hexagonal badges with distinct symbols, separate from shard/orb/portal shapes.
class PowerUpPickupComponent extends PositionComponent
    with HasGameReference, DepthPresented {
  PowerUpPickupComponent(this.data, this.config, this.movement)
    : super(anchor: Anchor.center);
  final PowerUpPickupData data;
  final PowerUpConfig config;
  final MovementConfig movement;
  double phase = 0;
  @override
  double get presentedDistance => data.distanceAhead;
  @override
  double get spawnDistance => config.spawnDistance;
  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    _sync(size);
  }

  void _sync(Vector2 viewport) {
    final p = RunnerProjection(
      Size(viewport.x, viewport.y),
      laneWidth: movement.laneWidth,
    );
    final depth = p.obstacleDepth(data.distanceAhead, config.spawnDistance);
    final point = p.project(data.lane.toDouble(), depth);
    final unit = p.unitsAtDepth(depth);
    position.setValues(
      point.dx,
      point.dy - data.elevation * p.verticalAtDepth(depth),
    );
    size.setAll(data.halfExtent * unit * 2);
    priority = data.distanceAhead >= 0 ? 2 + (depth * 8).floor() : 12;
  }

  @override
  void update(double dt) {
    super.update(dt);
    phase = (phase + dt * 3) % (2 * math.pi);
    _sync(game.size);
  }

  @override
  void render(Canvas canvas) {
    if (!data.active || size.x <= 0) return;
    final r = size.x / 2, center = Offset(size.x / 2, size.y / 2);
    final color = powerUpColor(data.powerUp);
    canvas.drawCircle(
      center,
      r * (1.7 + .1 * math.sin(phase)),
      Paint()..color = color.withValues(alpha: .12),
    );
    final hex = Path();
    for (var i = 0; i < 6; i++) {
      final p =
          center +
          Offset(math.cos(i * math.pi / 3), math.sin(i * math.pi / 3)) *
              r *
              1.2;
      i == 0 ? hex.moveTo(p.dx, p.dy) : hex.lineTo(p.dx, p.dy);
    }
    hex.close();
    canvas.drawPath(hex, Paint()..color = const Color(0xFF17243A));
    canvas.drawPath(
      hex,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.5, r * .15),
    );
    final symbol = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.5, r * .2)
      ..strokeCap = StrokeCap.round;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    switch (data.powerUp) {
      case PowerUpType.magnet:
        canvas.drawPath(
          Path()
            ..moveTo(-r * .5, -r * .5)
            ..lineTo(-r * .5, r * .15)
            ..quadraticBezierTo(0, r, r * .5, r * .15)
            ..lineTo(r * .5, -r * .5),
          symbol,
        );
      case PowerUpType.boost:
        for (final y in [-.25, .3]) {
          canvas.drawPath(
            Path()
              ..moveTo(-r * .5, r * (y + .25))
              ..lineTo(0, r * (y - .25))
              ..lineTo(r * .5, r * (y + .25)),
            symbol,
          );
        }
      case PowerUpType.rewind:
        canvas.drawArc(
          Rect.fromCircle(center: Offset.zero, radius: r * .6),
          -.8,
          5.3,
          false,
          symbol,
        );
        canvas.drawPath(
          Path()
            ..moveTo(-r * .7, -r * .1)
            ..lineTo(-r * .6, -r * .65)
            ..lineTo(-r * .1, -r * .5),
          symbol,
        );
        canvas.drawLine(Offset.zero, Offset(0, -r * .35), symbol);
        canvas.drawLine(Offset.zero, Offset(r * .25, 0), symbol);
    }
    canvas.restore();
  }
}

class PowerUpPickupLayer {
  PowerUpPickupLayer(this.parent, this.config, this.movement);
  final Component parent;
  final PowerUpConfig config;
  final MovementConfig movement;
  final Map<int, PowerUpPickupComponent> _children = {};
  Iterable<PowerUpPickupComponent> get children => _children.values;
  void sync(List<PowerUpPickupData> items) {
    final ids = items.map((p) => p.id).toSet();
    for (final id in _children.keys.toList()) {
      if (!ids.contains(id)) _children.remove(id)!.removeFromParent();
    }
    for (final p in items) {
      if (_children.containsKey(p.id)) continue;
      final c = PowerUpPickupComponent(p, config, movement);
      _children[p.id] = c;
      parent.add(c);
    }
  }

  void clear() {
    for (final c in _children.values) {
      c.data.active = false;
      c.removeFromParent();
    }
    _children.clear();
  }
}
