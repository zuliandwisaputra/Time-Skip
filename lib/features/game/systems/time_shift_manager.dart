import '../models/simulation_snapshots.dart';
import 'dart:math' as math;

import '../models/time_shift_config.dart';
import 'chrono_energy_manager.dart';
import 'runner_movement.dart';
import 'timeline_manager.dart';

enum TimeShiftStatus { ready, cooldown, insufficientEnergy }

/// Queued input is committed before movement/collision in one simulation step.
class TimeShiftManager {
  TimeShiftManager(this.config, this.energy, this.timeline);
  final TimeShiftConfig config;
  final ChronoEnergyManager energy;
  final TimelineManager timeline;
  double cooldownRemaining = 0;
  double effectRemaining = 0;
  bool _pending = false;
  bool get pending => _pending;
  int activationCount = 0;
  double timeSinceActivation = double.infinity;
  TimeShiftStatus get status => _pending || cooldownRemaining > 1e-9
      ? TimeShiftStatus.cooldown
      : energy.canShift
      ? TimeShiftStatus.ready
      : TimeShiftStatus.insufficientEnergy;
  double get cooldownProgress =>
      _pending ? 0 : (1 - cooldownRemaining / config.cooldown).clamp(0, 1);
  double get effectStrength =>
      (effectRemaining / config.effectDuration).clamp(0, 1);

  bool request() {
    if (status != TimeShiftStatus.ready) return false;
    _pending = true;
    return true;
  }

  void cancelPending() => _pending = false;

  void step(double dt, RunnerMovement player) {
    timeSinceActivation += dt;
    cooldownRemaining = math.max(0, cooldownRemaining - dt);
    effectRemaining = math.max(0, effectRemaining - dt);
    if (!_pending) return;
    _pending = false;
    if (cooldownRemaining > 1e-9 || !energy.spendForShift()) return;
    timeline.switchTimeline(player);
    cooldownRemaining = config.cooldown;
    effectRemaining = config.effectDuration;
    activationCount++;
    timeSinceActivation = 0;
  }

  void prepareEraTransition({required bool resetCooldown}) {
    _pending = false;
    effectRemaining = 0;
    if (resetCooldown) cooldownRemaining = 0;
  }

  void reset() {
    timeSinceActivation = double.infinity;
    cooldownRemaining = 0;
    effectRemaining = 0;
    _pending = false;
    activationCount = 0;
  }

  ShiftSnapshot capture() => (
    cooldown: cooldownRemaining,
    effect: effectRemaining,
    age: timeSinceActivation,
    activations: activationCount,
  );
  void restore(ShiftSnapshot s) {
    _pending = false;
    cooldownRemaining = s.cooldown;
    effectRemaining = s.effect;
    timeSinceActivation = s.age;
    activationCount = s.activations;
  }
}
