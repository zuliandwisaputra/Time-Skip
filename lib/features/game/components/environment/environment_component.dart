import '../../polish/visual_quality.dart';
import 'dart:ui';

import 'package:flame/components.dart';

import '../../models/era_config.dart';
import '../../models/era_type.dart';
import '../../systems/era_manager.dart';
import '../../systems/timeline_manager.dart';
import '../../rendering/scenery_field.dart';
import '../../world/runner_projection.dart';

/// Fixed-size reusable layer; phase is advanced by the run's actual travel only.
abstract class EnvironmentComponent extends Component with HasGameReference {
  EnvironmentComponent(
    this.era,
    this.timeline, {
    required super.priority,
    this.visuals = const VisualQuality(),
    SceneryField? scenery,
  }) : loadedEra = era.current,
       scenery = scenery ?? SceneryField(era.current, quality: visuals);
  final VisualQuality visuals;
  final EraManager era;
  final TimelineManager timeline;
  final EraType loadedEra;
  bool enabled = true;
  double phase = 0;
  int cycle = 0;

  /// World-anchored decorations shared by the mid and near layers.
  final SceneryField scenery;
  EraPalette get palette => era.visualFor(timeline.state);
  Size get viewport => Size(game.size.x, game.size.y);
  RunnerProjection get projection => RunnerProjection(viewport);
  void advance(double travel, double factor, double period) {
    final total = phase + travel * factor;
    cycle += (total / period).floor();
    phase = total % period;
  }
}
