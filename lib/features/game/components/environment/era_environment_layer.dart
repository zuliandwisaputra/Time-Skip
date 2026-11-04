import '../../polish/visual_quality.dart';
import 'package:flame/components.dart';

import '../../systems/era_manager.dart';
import '../../systems/timeline_manager.dart';
import 'background_component.dart';
import 'environment_component.dart';
import 'midground_component.dart';
import 'roadside_component.dart';

/// Three fixed components, with bounded cyclic decor instead of endless children.
class EraEnvironmentLayer {
  EraEnvironmentLayer(
    this.parent,
    this.era,
    this.timeline, {
    this.visuals = const VisualQuality(),
  });
  final VisualQuality visuals;
  final Component parent;
  final EraManager era;
  final TimelineManager timeline;
  final List<EnvironmentComponent> _children = [];
  List<EnvironmentComponent> get children => List.unmodifiable(_children);
  void mount() {
    assert(_children.isEmpty);
    _children.addAll([
      BackgroundComponent(era, timeline, visuals: visuals),
      MidgroundComponent(era, timeline, visuals: visuals),
      RoadsideComponent(era, timeline, visuals: visuals),
    ]);
    parent.addAll(_children);
  }

  void advance(double travel) {
    if (_children.isEmpty) return;
    final config = era.config.background;
    final parallax = visuals.parallax * (visuals.reducedMotion ? .25 : 1);
    _children[0].advance(travel, config.farParallax / 100 * parallax, 1);
    _children[1].advance(travel, config.midParallax / 100 * parallax, 1);
    _children[2].advance(travel, 1, config.roadsideSpacing);
  }

  void reset() {
    clear();
    mount();
  }

  void clear() {
    for (final child in _children) {
      child.enabled = false;
      child.removeFromParent();
    }
    _children.clear();
  }
}
