import 'dart:math' as math;
import '../models/power_up_config.dart';
import 'rewind_buffer.dart';

class RewindManager {
  RewindManager(this.config) : buffer = RewindBuffer(config);
  final PowerUpConfig config;
  final RewindBuffer buffer;
  double nextSnapshotTime = 0;
  double safetyRemaining = 0, effectRemaining = 0;
  int revision = 0;
  double get strength =>
      (effectRemaining / config.rewindEffectDuration).clamp(0, 1);
  void step(double dt) {
    safetyRemaining = math.max(0, safetyRemaining - dt);
    effectRemaining = math.max(0, effectRemaining - dt);
  }

  void restored(double time) {
    boundary(time);
    revision++;
    safetyRemaining = config.rewindSafetyDuration;
    effectRemaining = config.rewindEffectDuration;
  }

  void boundary(double time) {
    buffer.clear();
    nextSnapshotTime = time;
  }

  void reset() {
    boundary(0);
    revision = 0;
    safetyRemaining = 0;
    effectRemaining = 0;
  }
}
