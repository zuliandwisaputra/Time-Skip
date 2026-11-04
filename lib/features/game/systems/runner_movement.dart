import '../models/simulation_snapshots.dart';
import '../models/movement_config.dart';
import '../models/run_state.dart';

/// Simulation only: no pixels, sprites, widgets, or device size dependencies.
class RunnerMovement {
  RunnerMovement(this.config) : _runSpeed = config.runSpeed;

  final MovementConfig config;
  MovementState _state = MovementState.running;
  int _targetLane = 1;
  double _lanePosition = 1;
  double _laneStart = 1;
  double _laneElapsed = 0;
  double _actionElapsed = 0;
  double _runSpeed;

  MovementState get state => _state;
  int get targetLane => _targetLane;
  double get lanePosition => _lanePosition;
  bool get isChangingLane => (_lanePosition - _targetLane).abs() > 0.00001;
  double get runSpeed => _runSpeed;

  set runSpeed(double value) {
    if (!value.isFinite || value < 0) {
      throw ArgumentError.value(value, 'runSpeed', 'Must be finite and >= 0');
    }
    _runSpeed = value;
  }

  double get jumpProgress => _state == MovementState.jumping
      ? (_actionElapsed / config.jumpDuration).clamp(0, 1)
      : 0;

  double get elevation {
    final t = jumpProgress;
    return 4 * config.jumpHeight * t * (1 - t);
  }

  JumpPhase get jumpPhase {
    if (_state != MovementState.jumping) return JumpPhase.grounded;
    if ((jumpProgress - 0.5).abs() < 0.025) return JumpPhase.apex;
    return jumpProgress < 0.5 ? JumpPhase.rising : JumpPhase.falling;
  }

  double get bodyHeight => _state == MovementState.sliding
      ? config.slidingHeight
      : config.standingHeight;

  double get actionRemaining => switch (_state) {
    MovementState.running => 0,
    MovementState.jumping => config.jumpDuration - _actionElapsed,
    MovementState.sliding => config.slideDuration - _actionElapsed,
  };

  void reset() {
    _state = MovementState.running;
    _targetLane = 1;
    _lanePosition = 1;
    _laneStart = 1;
    _laneElapsed = 0;
    _actionElapsed = 0;
    _runSpeed = config.runSpeed;
  }

  void moveLeft() => _changeLane(-1);
  void moveRight() => _changeLane(1);

  void _changeLane(int direction) {
    final next = (_targetLane + direction).clamp(0, 2);
    if (next == _targetLane) return;
    _laneStart = _lanePosition;
    _targetLane = next;
    _laneElapsed = 0;
  }

  void jump() {
    if (_state != MovementState.running) return;
    _state = MovementState.jumping;
    _actionElapsed = 0;
  }

  void slide() {
    if (_state != MovementState.running) return;
    _state = MovementState.sliding;
    _actionElapsed = 0;
  }

  void update(double dt) {
    if (!dt.isFinite || dt <= 0) return;
    if (isChangingLane) {
      _laneElapsed += dt;
      final t = (_laneElapsed / config.laneChangeDuration).clamp(0.0, 1.0);
      final eased = t * t * (3 - 2 * t);
      _lanePosition = _laneStart + (_targetLane - _laneStart) * eased;
      if (t == 1) _lanePosition = _targetLane.toDouble();
    }
    if (_state == MovementState.running) return;
    _actionElapsed += dt;
    final duration = _state == MovementState.jumping
        ? config.jumpDuration
        : config.slideDuration;
    if (_actionElapsed >= duration - 1e-9) {
      _state = MovementState.running;
      _actionElapsed = 0;
    }
  }

  MovementSnapshot capture() => (
    state: _state,
    targetLane: _targetLane,
    lanePosition: _lanePosition,
    laneStart: _laneStart,
    laneElapsed: _laneElapsed,
    actionElapsed: _actionElapsed,
    speed: _runSpeed,
  );
  void restore(MovementSnapshot s) {
    _state = s.state;
    _targetLane = s.targetLane;
    _lanePosition = s.lanePosition;
    _laneStart = s.laneStart;
    _laneElapsed = s.laneElapsed;
    _actionElapsed = s.actionElapsed;
    _runSpeed = s.speed;
  }
}
