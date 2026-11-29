import 'dart:math' as math;

import '../models/run_state.dart';
import '../systems/runner_movement.dart';

/// Presentation camera: follows lane changes, banks into them, dips on
/// landings and shakes from decaying trauma (game-feel skill). It never feeds
/// back into simulation or collision.

/// Feedback tiers from the game-feel skill; the trauma each one adds.
enum FeelTier {
  small(.14),
  medium(.38),
  large(.75);

  const FeelTier(this.trauma);
  final double trauma;
}

class CameraRig {
  CameraRig({this.reducedMotion = false});
  final bool reducedMotion;

  /// Lateral offset from the centre lane, in lanes.
  double lane = 0;

  /// Roll in radians (positive = clockwise).
  double roll = 0;

  /// Vertical offset as a fraction of the canvas height (positive = down).
  double dip = 0;
  double _dipVelocity = 0;
  double _step = 0, _bobWeight = 0;

  /// Footfall bob as a fraction of the canvas height (lowest at contact).
  double get bob => reducedMotion
      ? 0
      : .0022 * _bobWeight * (.5 + .5 * math.cos(2 * math.pi * _step));
  MovementState _lastState = MovementState.running;

  /// Extra scale that keeps rolled corners covered.
  double get overscan => reducedMotion ? 1 : 1.03;

  /// 0..1; hits add to it, it decays by [traumaDecay] per real second.
  double trauma = 0;
  static const traumaDecay = 1.6;
  double _shakeClock = 0;

  /// Shake is trauma squared, so light events barely move the view.
  double get _shake => reducedMotion ? 0 : trauma * trauma;

  /// Shake offset as fractions of the canvas width/height, and extra roll.
  double get shakeX => _shake * .018 * math.sin(_shakeClock * 1.7);
  double get shakeY => _shake * .010 * math.sin(_shakeClock * 2.3);
  double get shakeRoll => _shake * .02 * math.sin(_shakeClock * 1.1);

  void addTrauma(double amount) {
    trauma = (trauma + amount).clamp(0.0, 1.0);
  }

  void reset() {
    lane = roll = dip = _dipVelocity = _step = _bobWeight = 0;
    trauma = 0;
    _lastState = MovementState.running;
  }

  /// Decays shake in real time, so it settles even while the run is frozen.
  void settle(double realDt) {
    if (!realDt.isFinite || realDt <= 0 || trauma <= 0) return;
    trauma = math.max(0, trauma - traumaDecay * realDt);
    // Summed sines at unrelated rates: smooth, never a per-frame buzz.
    _shakeClock += realDt * 30;
  }

  void update(double dt, RunnerMovement movement) {
    if (!dt.isFinite || dt <= 0) return;
    final follow = 1 - math.exp(-dt * 7.5);
    final targetLane = (movement.lanePosition - 1) * .58;
    lane += (targetLane - lane) * follow;
    if ((targetLane - lane).abs() < 1e-4) lane = targetLane;
    if (reducedMotion) {
      roll = dip = 0;
      return;
    }
    final bank = (movement.targetLane - movement.lanePosition).clamp(-1.0, 1.0);
    roll += (bank * .016 - roll) * (1 - math.exp(-dt * 10));
    final state = movement.state;
    // Two footfalls per stride; the camera mount rises between them.
    _step = (_step + dt * (1.25 + movement.runSpeed * .05) * 2) % 1;
    final grounded = state == MovementState.running ? 1.0 : 0.0;
    _bobWeight += (grounded - _bobWeight) * (1 - math.exp(-dt * 8));
    if (_lastState == MovementState.jumping && state == MovementState.running) {
      _dipVelocity += .11; // landing compresses the camera mount
      addTrauma(FeelTier.small.trauma * .6);
    }
    if (_lastState != MovementState.sliding && state == MovementState.sliding) {
      _dipVelocity += .05;
    }
    if (_lastState != MovementState.jumping && state == MovementState.jumping) {
      _dipVelocity -= .035;
    }
    _lastState = state;
    // Critically damped spring back to rest.
    const stiffness = 160.0, damping = 22.0;
    _dipVelocity += (-stiffness * dip - damping * _dipVelocity) * dt;
    dip += _dipVelocity * dt;
    dip = dip.clamp(-.02, .02);
  }
}
