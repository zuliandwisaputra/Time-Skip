import '../polish/visual_quality.dart';
import '../rendering/world_art.dart';
import '../rendering/world_ground_renderer.dart';
import 'dart:ui';

import 'package:flame/components.dart';

import '../models/era_config.dart';
import '../models/timeline_state.dart';
import '../systems/era_manager.dart';
import '../systems/runner_movement.dart';
import '../world/runner_projection.dart';

class TrackComponent extends Component with HasGameReference {
  TrackComponent(
    this.movement, {
    EraManager? era,
    this.visuals = const VisualQuality(),
  }) : era = era ?? EraManager(),
       super(priority: -25);
  final EraManager era;
  final VisualQuality visuals;

  final RunnerMovement movement;
  TimelineState timeline = TimelineState.primary;
  // Cyclic visual phase only, not a distance or score counter.
  double scrollPhase = 0;

  /// Ground material phase (metres, wraps every [WorldGroundRenderer.phasePeriod]).
  double groundPhase = 0;

  void advance(double travel) {
    scrollPhase = (scrollPhase + travel) % movement.config.markerSpacing;
    groundPhase = (groundPhase + travel) % WorldGroundRenderer.phasePeriod;
  }

  void resetPhase() {
    scrollPhase = 0;
    groundPhase = 0;
  }

  @override
  void render(Canvas canvas) {
    final size = Size(game.size.x, game.size.y);
    if (size.isEmpty) return;
    if (WorldArt.ready) {
      WorldGroundRenderer.paint(
        canvas,
        size,
        era: era.current,
        travel: groundPhase,
        alternate: timeline == TimelineState.alternate,
        quality: visuals,
      );
      return;
    }
    final projection = RunnerProjection(size);
    final palette = era.visualFor(timeline);
    final track = era.config.track;
    final road = Path()
      ..moveTo(projection.project(-0.5, 0).dx, projection.horizon)
      ..lineTo(projection.project(2.5, 0).dx, projection.horizon)
      ..lineTo(projection.project(2.5, 1).dx, projection.bottom)
      ..lineTo(projection.project(-0.5, 1).dx, projection.bottom)
      ..close();
    canvas.drawPath(
      road,
      Paint()
        ..shader = Gradient.linear(
          Offset(0, projection.horizon),
          Offset(0, projection.bottom),
          [Color.lerp(palette.road, palette.accent, .18)!, palette.road],
        ),
    );
    for (final edge in [-0.5, 2.5]) {
      canvas.drawLine(
        projection.project(edge, 0),
        projection.project(edge, 1),
        Paint()
          ..color = palette.accent
          ..strokeWidth = track.edgeWidth,
      );
    }
    // Continuous dividers keep all three lanes readable between dashes.
    for (final lane in [0.5, 1.5]) {
      canvas.drawLine(
        projection.project(lane, 0),
        projection.project(lane, 1),
        Paint()
          ..color = palette.marking.withValues(alpha: 0.2)
          ..strokeWidth = 1,
      );
    }
    if (track.style == TrackStyle.asphalt) {
      for (final side in [-1.0, 1.0]) {
        final edge = side < 0 ? -0.5 : 2.5;
        final sidewalk = Path()
          ..moveTo(projection.project(edge, 0).dx, projection.horizon)
          ..lineTo(
            projection.project(edge + side * 0.18, 0).dx,
            projection.horizon,
          )
          ..lineTo(
            projection.project(edge + side * 0.18, 1).dx,
            projection.bottom,
          )
          ..lineTo(projection.project(edge, 1).dx, projection.bottom)
          ..close();
        canvas.drawPath(
          sidewalk,
          Paint()..color = palette.accent.withValues(alpha: 0.35),
        );
      }
    }
    final config = movement.config;
    final count = (config.trackLength / config.markerSpacing).ceil();
    for (var i = 0; i < count; i++) {
      final depth =
          (i * config.markerSpacing + scrollPhase) / config.trackLength;
      if (depth > 1) continue;
      final end = (depth + track.markingLength).clamp(0.0, 1.0);
      if (track.style == TrackStyle.energy) {
        canvas.drawLine(
          projection.project(-0.5, depth),
          projection.project(2.5, depth),
          Paint()
            ..color = palette.accent.withValues(alpha: 0.12)
            ..strokeWidth = 1 + depth,
        );
      }
      for (final lane in [0.5, 1.5]) {
        canvas.drawLine(
          projection.project(lane, depth),
          projection.project(lane, end),
          Paint()
            ..color = palette.marking
            ..strokeWidth = 1 + depth * 3,
        );
      }
    }
  }
}
