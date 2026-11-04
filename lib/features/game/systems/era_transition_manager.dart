import '../models/simulation_snapshots.dart';
import 'dart:math' as math;
import '../models/era_type.dart';
import '../models/portal_config.dart';

/// One clock for world effect, atomic midpoint commit, title, and pause handling.
class EraTransitionManager {
  EraTransitionManager(this.config);
  final PortalConfig config;
  EraType? source, target;
  int entryLane = 1;
  bool active = false;
  bool committed = false;
  double elapsed = 0;
  double titleRemaining = 0;
  double get progress => (elapsed / config.transitionDuration).clamp(0, 1);
  double get flash => active ? math.sin(progress * math.pi) : 0;
  double get titleOpacity => active
      ? (committed ? (progress - 0.5) * 2 : 0)
      : math.min(1, titleRemaining / math.min(0.5, config.titleDuration));

  bool begin(EraType from, EraType to, int lane) {
    if (active) return false;
    source = from;
    target = to;
    entryLane = lane;
    active = true;
    committed = false;
    elapsed = 0;
    titleRemaining = 0;
    return true;
  }

  ({bool commit, bool finished}) step(double dt) {
    if (!active) return (commit: false, finished: false);
    elapsed = math.min(config.transitionDuration, elapsed + dt);
    final commit = !committed && progress >= 0.5 - 1e-9;
    if (commit) committed = true;
    final finished = elapsed >= config.transitionDuration - 1e-9;
    if (finished) {
      active = false;
      titleRemaining = config.titleDuration;
    }
    return (commit: commit, finished: finished);
  }

  void advanceTitle(double dt) =>
      titleRemaining = math.max(0, titleRemaining - dt);
  void reset() {
    source = null;
    target = null;
    active = false;
    committed = false;
    elapsed = 0;
    titleRemaining = 0;
    entryLane = 1;
  }

  TransitionSnapshot capture() => (
    source: source,
    target: target,
    lane: entryLane,
    active: active,
    committed: committed,
    elapsed: elapsed,
    titleRemaining: titleRemaining,
  );
  void restore(TransitionSnapshot s) {
    source = s.source;
    target = s.target;
    entryLane = s.lane;
    active = s.active;
    committed = s.committed;
    elapsed = s.elapsed;
    titleRemaining = s.titleRemaining;
  }
}
