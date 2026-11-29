import '../rendering/phase_a_art.dart';
import '../polish/visual_quality.dart';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

import '../models/collectible_data.dart';
import '../models/movement_config.dart';
import '../models/runner_config.dart';
import '../systems/collectible_manager.dart';
import '../systems/era_manager.dart';
import '../world/depth_presented.dart';
import '../world/runner_projection.dart';

class ChronoShardComponent extends PositionComponent
    with HasGameReference, DepthPresented {
  ChronoShardComponent(this.data, this.runner, this.movement, {this.era})
    : super(anchor: Anchor.center);
  final CollectibleData data;
  final EraManager? era;
  final RunnerConfig runner;
  final MovementConfig movement;
  double _pulse = 0;
  bool _visible = false;
  @override
  double get presentedDistance => data.distanceAhead;
  @override
  bool get presentFog => false;
  Rect get localHitbox => Offset.zero & Size(size.x, size.y);

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    _sync(size);
  }

  @override
  void update(double dt) {
    super.update(dt);
    _pulse = (_pulse + dt * 4) % (2 * math.pi);
    _sync(game.size);
  }

  void _sync(Vector2 viewport) {
    final p = RunnerProjection(
      Size(viewport.x, viewport.y),
      laneWidth: movement.laneWidth,
    );
    final depth = p.obstacleDepth(data.distanceAhead, runner.spawnDistance);
    final ground = p.project(data.visualLane, depth);
    final unit = p.unitsAtDepth(depth);
    position.setValues(
      ground.dx,
      ground.dy - data.elevation * p.verticalAtDepth(depth),
    );
    size.setAll(data.halfExtent * 2 * unit);
    _visible = data.distanceAhead <= runner.spawnDistance;
    priority = data.distanceAhead >= 0 ? 2 + (depth * 8).floor() : 12;
  }

  @override
  void render(Canvas canvas) {
    if (!data.active || !_visible) return;
    if (PhaseAArt.ready) {
      final width = size.x * (1.25 + .12 * math.sin(_pulse));
      canvas.save();
      canvas.translate(size.x / 2, size.y / 2);
      canvas.scale(.85 + .15 * math.cos(_pulse), 1);
      final fade = ((runner.spawnDistance - data.distanceAhead) / 8).clamp(
        0.0,
        1.0,
      );
      PhaseAArt.prop(
        canvas,
        7,
        Offset(0, width * .8),
        width,
        height: width * 1.6,
        opacity: fade,
      );
      canvas.restore();
      return;
    }
    final radius = size.x / 2;
    final center = Offset(radius, radius);
    canvas.drawCircle(
      center,
      radius * (2 + 0.15 * math.sin(_pulse)),
      Paint()
        ..shader = Gradient.radial(
          center,
          radius * (era?.config.collectibles.glowScale ?? 2.3),
          [
            era?.config.collectibles.shardGlow ?? const Color(0x8848E9FF),
            const Color(0x0048E9FF),
          ],
        ),
    );
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(.8 + .2 * math.cos(_pulse), 1);
    canvas.translate(-center.dx, -center.dy);
    final diamond = Path()
      ..moveTo(radius, 0)
      ..lineTo(size.x, radius)
      ..lineTo(radius, size.y)
      ..lineTo(0, radius)
      ..close();
    canvas.drawPath(diamond, Paint()..color = const Color(0xFF58E8FF));
    canvas.drawPath(
      Path()
        ..moveTo(radius, 0)
        ..lineTo(radius, size.y)
        ..lineTo(0, radius)
        ..close(),
      Paint()..color = const Color(0xFFB7FAFF),
    );
    canvas.restore();
  }
}

class ShardPickupEffect extends PositionComponent {
  ShardPickupEffect({
    required Vector2 at,
    required this.radius,
    required this.duration,
    this.particleCount = 6,
    this.depth = RunnerProjection.playerDepth,
    this.viewportWidth = 0,
  }) : super(position: at, priority: 30);
  final int particleCount;
  final double radius, duration;

  /// Depth and canvas width for the render-time camera parallax shift.
  final double depth, viewportWidth;

  @override
  void renderTree(Canvas canvas) {
    final shift = RunnerProjection(Size(viewportWidth, 1)).cameraShift(depth);
    if (shift == 0) return super.renderTree(canvas);
    canvas.save();
    canvas.translate(shift, 0);
    super.renderTree(canvas);
    canvas.restore();
  }

  double age = 0;
  bool active = true;
  @override
  void update(double dt) {
    super.update(dt);
    age += dt;
    if (age >= duration) {
      active = false;
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    if (!active) return;
    final t = (age / duration).clamp(0.0, 1.0);
    final paint = Paint()
      ..color = Color.fromRGBO(100, 237, 255, 1 - t)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < particleCount; i++) {
      final direction = Offset(
        math.cos(i * math.pi * 2 / particleCount),
        math.sin(i * math.pi * 2 / particleCount),
      );
      canvas.drawLine(
        direction * radius * (1 + t * 2),
        direction * radius * (1.7 + t * 2),
        paint,
      );
    }
  }
}

class CollectibleLayer {
  final VisualQuality visuals;
  CollectibleLayer(
    this.parent,
    this.runner,
    this.movement, {
    this.era,
    this.visuals = const VisualQuality(),
  });
  final EraManager? era;
  final Component parent;
  final RunnerConfig runner;
  final MovementConfig movement;
  final Map<int, ChronoShardComponent> _presenters = {};
  final List<ShardPickupEffect> _effects = [];
  Iterable<ChronoShardComponent> get children => _presenters.values;
  Iterable<ShardPickupEffect> get effects =>
      _effects.where((effect) => effect.active);

  void sync(CollectibleManager manager, Vector2 viewport) {
    final ids = manager.shards.map((s) => s.id).toSet();
    for (final id in _presenters.keys.toList()) {
      if (!ids.contains(id)) _presenters.remove(id)!.removeFromParent();
    }
    for (final data in manager.shards) {
      if (_presenters.containsKey(data.id)) continue;
      final component = ChronoShardComponent(data, runner, movement, era: era);
      _presenters[data.id] = component;
      parent.add(component);
    }
    _effects.removeWhere((effect) => !effect.active);
    final p = RunnerProjection(
      Size(viewport.x, viewport.y),
      laneWidth: movement.laneWidth,
    );
    for (final data in manager.takePickupEvents()) {
      if (_effects.length >= visuals.particles * 4) continue;
      final depth = p.obstacleDepth(data.distanceAhead, runner.spawnDistance);
      final ground = p.project(data.visualLane, depth);
      final unit = p.unitsAtDepth(depth);
      final effect = ShardPickupEffect(
        at: Vector2(
          ground.dx,
          ground.dy - data.elevation * p.verticalAtDepth(depth),
        ),
        radius: data.halfExtent * unit,
        duration: manager.config.pickupDuration,
        particleCount: visuals.particles,
        depth: depth,
        viewportWidth: viewport.x,
      );
      _effects.add(effect);
      parent.add(effect);
    }
  }

  void clear() {
    for (final component in _presenters.values) {
      component.data.active = false;
      component.removeFromParent();
    }
    for (final effect in _effects) {
      effect.active = false;
      effect.removeFromParent();
    }
    _presenters.clear();
    _effects.clear();
  }
}
