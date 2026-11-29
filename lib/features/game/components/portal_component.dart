import '../polish/visual_quality.dart';
import 'dart:math' as math;
import 'dart:ui';
import 'package:flame/components.dart';
import '../models/movement_config.dart';
import '../models/portal_config.dart';
import '../models/portal_data.dart';
import '../models/timeline_state.dart';
import '../world/era/era_catalog.dart';
import '../world/depth_presented.dart';
import '../world/runner_projection.dart';

class PortalComponent extends PositionComponent
    with HasGameReference, DepthPresented {
  PortalComponent(
    this.data,
    this.config,
    this.movement, {
    this.visuals = const VisualQuality(),
  }) : super(anchor: Anchor.bottomCenter);
  final PortalData data;
  final PortalConfig config;
  final VisualQuality visuals;
  final MovementConfig movement;
  double rotationPhase = 0;
  @override
  double get presentedDistance => data.distanceAhead;
  @override
  double get spawnDistance => config.spawnDistance;
  Rect get localTrigger => Offset.zero & Size(size.x, size.y);
  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    _sync(size);
  }

  @override
  void update(double dt) {
    super.update(dt);
    rotationPhase =
        (rotationPhase + dt * 1.8 * (visuals.reducedMotion ? .2 : 1)) %
        (2 * math.pi);
    _sync(game.size);
  }

  void _sync(Vector2 viewport) {
    final p = RunnerProjection(
      Size(viewport.x, viewport.y),
      laneWidth: movement.laneWidth,
    );
    final depth = p.obstacleDepth(data.distanceAhead, config.spawnDistance);
    final point = p.project(data.lane.toDouble(), depth);
    final unit = p.unitsAtDepth(depth);
    position.setValues(point.dx, point.dy);
    size.setValues(
      data.triggerSize.width * unit,
      data.triggerSize.height * unit,
    );
    priority = 2 + (depth * 8).floor();
  }

  @override
  void render(Canvas canvas) {
    if (!data.active || size.x <= 0) return;
    final color = EraCatalog.configFor(
      data.targetEra,
    ).palette(TimelineState.primary).accent;
    final rect = localTrigger;
    final stroke = (size.x * 0.08).clamp(2.0, 12.0);
    canvas.drawOval(
      rect.inflate(stroke),
      Paint()
        ..color = color.withValues(alpha: 0.14)
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke * 2,
    );
    canvas.drawOval(rect, Paint()..color = color.withValues(alpha: 0.13));
    canvas.drawOval(
      rect,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke * 0.5,
    );
    for (var i = 0; i < 6; i++) {
      canvas.drawArc(
        rect,
        rotationPhase + i * math.pi / 3,
        math.pi / 5,
        false,
        Paint()
          ..color = const Color(0xFFE4F9FF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke,
      );
    }
    for (var i = 0; i < visuals.particles; i++) {
      final angle = rotationPhase + i * math.pi * 2 / visuals.particles;
      canvas.drawCircle(
        rect.center +
            Offset(
              math.cos(angle) * rect.width * .58,
              math.sin(angle) * rect.height * .58,
            ),
        stroke * .18,
        Paint()..color = color,
      );
    }
    canvas.drawOval(
      rect.deflate(stroke * 1.5),
      Paint()
        ..shader = Gradient.radial(rect.center, rect.height * .5, [
          color.withValues(alpha: .25),
          const Color(0x00102035),
        ]),
    );
    canvas.drawArc(
      rect.deflate(stroke),
      -rotationPhase,
      .9 * math.pi,
      false,
      Paint()
        ..color = color.withValues(alpha: .7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke * .2,
    );
    final center = rect.center;
    final arrow = Path()
      ..moveTo(center.dx - size.x * 0.15, center.dy - size.y * 0.07)
      ..lineTo(center.dx + size.x * 0.12, center.dy)
      ..lineTo(center.dx - size.x * 0.15, center.dy + size.y * 0.07);
    canvas.drawPath(
      arrow,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke * 0.6,
    );
  }
}

class PortalLayer {
  PortalLayer(
    this.parent,
    this.config,
    this.movement, {
    this.visuals = const VisualQuality(),
  });
  final Component parent;
  final PortalConfig config;
  final VisualQuality visuals;
  final MovementConfig movement;
  PortalComponent? component;
  void sync(PortalData? data) {
    if (identical(component?.data, data)) return;
    component?.removeFromParent();
    component = null;
    if (data != null && data.active) {
      component = PortalComponent(data, config, movement, visuals: visuals);
      parent.add(component!);
    }
  }

  void clear() {
    component?.data.active = false;
    component?.removeFromParent();
    component = null;
  }
}
