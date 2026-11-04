import 'dart:math' as math;
import '../models/power_up_config.dart';
import '../models/power_up_state.dart';
import '../models/power_up_type.dart';

/// Timed powers may coexist; the one-run emergency budget is never rewound.
class PowerUpManager {
  PowerUpManager(this.config);
  final PowerUpConfig config;
  void Function(PowerUpType)? onActivated;
  int activationRevision = 0;
  PowerUpType? lastActivated;
  double magnetRemaining = 0, boostRemaining = 0, exitSafetyRemaining = 0;
  bool rewindReady = false;
  int rewindsUsed = 0;
  PowerUpState get state => PowerUpState(
    magnetRemaining: magnetRemaining,
    boostRemaining: boostRemaining,
    exitSafetyRemaining: exitSafetyRemaining,
    rewindReady: rewindReady,
    rewindsUsed: rewindsUsed,
  );
  bool get magnetActive => magnetRemaining > 1e-9;
  bool get boostActive => boostRemaining > 1e-9;
  bool get protected => boostActive || exitSafetyRemaining > 1e-9;
  bool get canRewind => rewindReady && rewindsUsed < config.maxRewindPerRun;
  double _stack(double remaining, double duration) =>
      config.stackingBehavior == StackingBehavior.refresh
      ? duration
      : math.min(remaining + duration, duration * config.maxStackMultiplier);
  void activate(PowerUpType type) {
    activationRevision++;
    lastActivated = type;
    onActivated?.call(type);
    switch (type) {
      case PowerUpType.magnet:
        magnetRemaining = _stack(magnetRemaining, config.magnetDuration);
      case PowerUpType.boost:
        boostRemaining = _stack(boostRemaining, config.boostDuration);
      case PowerUpType.rewind:
        if (rewindsUsed < config.maxRewindPerRun) rewindReady = true;
    }
  }

  /// Returns true on boost exit so nearby hazards can be suppressed safely.
  bool step(double dt) {
    final boosted = boostActive;
    magnetRemaining = math.max(0, magnetRemaining - dt);
    boostRemaining = math.max(0, boostRemaining - dt);
    exitSafetyRemaining = math.max(0, exitSafetyRemaining - dt);
    if (boosted && !boostActive) {
      exitSafetyRemaining = config.boostExitSafetyDuration;
      return true;
    }
    return false;
  }

  bool consumeRewind() {
    if (!canRewind) return false;
    rewindReady = false;
    rewindsUsed++;
    return true;
  }

  void restore(PowerUpState s) {
    magnetRemaining = s.magnetRemaining;
    boostRemaining = s.boostRemaining;
    exitSafetyRemaining = s.exitSafetyRemaining;
    // A consumed charge must never be resurrected by an earlier snapshot.
    rewindReady = rewindsUsed < config.maxRewindPerRun && s.rewindReady;
  }

  void reset() {
    activationRevision = 0;
    lastActivated = null;
    magnetRemaining = 0;
    boostRemaining = 0;
    exitSafetyRemaining = 0;
    rewindReady = false;
    rewindsUsed = 0;
  }
}
