import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

import '../models/collectible_data.dart';
import '../models/movement_config.dart';
import '../models/runner_config.dart';
import '../systems/era_manager.dart';
import '../world/depth_presented.dart';
import '../world/runner_projection.dart';

/// Amber orb and lightning bolt distinguish energy from cyan shard diamonds.
class ChronoEnergyPickupComponent extends PositionComponent
    with HasGameReference, DepthPresented {
  ChronoEnergyPickupComponent(this.data, this.runner, this.movement, {this.era})
    : super(anchor: Anchor.center);
  final CollectibleData data;
  final EraManager? era;
  final RunnerConfig runner;
  final MovementConfig movement;
  double pulse = 0;
  bool _visible = false;
  @override
  double get presentedDistance => data.distanceAhead;
  @override
  double get spawnDistance => runner.spawnDistance;
  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    _sync(size);
  }

  @override
  void update(double dt) {
    super.update(dt);
    pulse = (pulse + dt * 3) % (math.pi * 2);
    _sync(game.size);
  }

  void _sync(Vector2 viewport) {
    final p = RunnerProjection(
      Size(viewport.x, viewport.y),
      laneWidth: movement.laneWidth,
    );
    final depth = p.obstacleDepth(data.distanceAhead, runner.spawnDistance);
    final ground = p.project(data.lane.toDouble(), depth);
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
    if (!data.active || !_visible || size.x <= 0) return;
    final r = size.x / 2;
    final center = Offset(r, r);
    canvas.drawCircle(
      center,
      r * (1.8 + 0.1 * math.sin(pulse)),
      Paint()
        ..shader = Gradient.radial(center, r * 2, [
          era?.config.collectibles.energyGlow ?? const Color(0x99FFC85A),
          const Color(0x00FFC85A),
        ]),
    );
    canvas.drawCircle(center, r, Paint()..color = const Color(0xFFFFCA64));
    final bolt = Path()
      ..moveTo(r * 1.15, r * 0.25)
      ..lineTo(r * 0.48, r * 1.08)
      ..lineTo(r, r * 1.08)
      ..lineTo(r * 0.8, r * 1.75)
      ..lineTo(r * 1.52, r * 0.83)
      ..lineTo(r, r * 0.83)
      ..close();
    canvas.drawPath(bolt, Paint()..color = const Color(0xFF513D28));
  }
}

class EnergyPickupLayer {
  EnergyPickupLayer(this.parent, this.runner, this.movement, {this.era});
  final EraManager? era;
  final Component parent;
  final RunnerConfig runner;
  final MovementConfig movement;
  final Map<int, ChronoEnergyPickupComponent> _presenters = {};
  Iterable<ChronoEnergyPickupComponent> get children => _presenters.values;
  void sync(List<CollectibleData> pickups) {
    final ids = pickups.map((p) => p.id).toSet();
    for (final id in _presenters.keys.toList()) {
      if (!ids.contains(id)) _presenters.remove(id)!.removeFromParent();
    }
    for (final data in pickups) {
      if (_presenters.containsKey(data.id)) continue;
      final component = ChronoEnergyPickupComponent(
        data,
        runner,
        movement,
        era: era,
      );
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
