import '../rendering/cyber_city_art.dart';
import '../rendering/cyber_track_renderer.dart';
import '../rendering/modern_city_art.dart';
import '../rendering/modern_track_renderer.dart';
import '../rendering/phase_a_art.dart';
import '../rendering/track_surface_renderer.dart';
import '../models/era_type.dart';
import 'dart:ui';

import 'package:flame/components.dart';

import '../models/era_config.dart';
import '../models/timeline_state.dart';
import '../systems/era_manager.dart';
import '../systems/runner_movement.dart';
import '../world/runner_projection.dart';

class TrackComponent extends Component with HasGameReference {
  TrackComponent(this.movement, {EraManager? era})
    : era = era ?? EraManager(),
      super(priority: 0);
  final EraManager era;

  final RunnerMovement movement;
  TimelineState timeline = TimelineState.primary;
  // Cyclic visual phase only, not a distance or score counter.
  double scrollPhase = 0;

  void advance(double travel) {
    scrollPhase = (scrollPhase + travel) % movement.config.markerSpacing;
  }

  @override
  void render(Canvas canvas) {
    final size = Size(game.size.x, game.size.y);
    if (size.isEmpty) return;
    if (era.current == EraType.prehistoric && PhaseAArt.ready) {
      TrackSurfaceRenderer.paint(
        canvas,
        size,
        scrollPhase,
        timeline == TimelineState.alternate,
      );
      return;
    }
    if (era.current == EraType.cyber && CyberCityArt.ready) {
      CyberTrackRenderer.paint(
        canvas,
        size,
        scrollPhase,
        timeline == TimelineState.alternate,
      );
      return;
    }
    if (era.current == EraType.modern && ModernCityArt.ready) {
      ModernTrackRenderer.paint(
        canvas,
        size,
        scrollPhase,
        timeline == TimelineState.alternate,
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
