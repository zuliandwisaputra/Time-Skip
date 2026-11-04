import 'dart:math' as math;
import '../models/broken_timeline_config.dart';
import '../models/broken_timeline_state.dart';

class BrokenTimelineManager {
  BrokenTimelineManager(this.config);
  final BrokenTimelineConfig config;
  BrokenPhase phase = BrokenPhase.normal;
  bool everEntered = false;
  double distance = 0;
  int shards = 0, shifts = 0, warningSeconds = 0;
  bool get active => phase == BrokenPhase.active;
  int get shardBonus => (shards * config.shardBonusRate).floor();
  int get scoreBonus => (distance * config.scoreBonusPerMeter).floor();
  BrokenTimelineState get state => BrokenTimelineState(
    phase: phase,
    distance: distance,
    shards: shards,
    shifts: shifts,
    warningSeconds: warningSeconds,
  );
  void advance(double start, double travel, double speed) {
    if (!config.enabled) return;
    final end = start + travel;
    if (active) {
      distance += travel;
      return;
    }
    if (end >= config.activationDistance - 1e-9) {
      phase = BrokenPhase.active;
      everEntered = true;
      warningSeconds = 0;
      distance += math.max(0, end - math.max(start, config.activationDistance));
    } else if (end >= config.activationDistance - config.warningDistance) {
      phase = BrokenPhase.warning;
      warningSeconds = ((config.activationDistance - end) / math.max(1, speed))
          .ceil()
          .clamp(1, 3);
    }
  }

  void restore(BrokenTimelineState s) {
    // Once broken, a run never returns to normal, even across the threshold rewind.
    everEntered = everEntered || s.phase == BrokenPhase.active;
    phase = everEntered ? BrokenPhase.active : s.phase;
    distance = s.distance;
    shards = math.max(shards, s.shards);
    shifts = math.max(shifts, s.shifts);
    warningSeconds = phase == BrokenPhase.warning ? s.warningSeconds : 0;
  }

  void reset() {
    phase = BrokenPhase.normal;
    everEntered = false;
    distance = 0;
    shards = 0;
    shifts = 0;
    warningSeconds = 0;
  }
}
