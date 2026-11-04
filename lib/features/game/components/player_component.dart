import '../../../presentation/runner_avatar.dart';
import '../systems/runner_session.dart';
import '../../../models/character_config.dart';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

import '../models/run_state.dart';
import '../systems/runner_movement.dart';
import '../world/runner_projection.dart';

class PlayerComponent extends PositionComponent with HasGameReference {
  PlayerComponent(
    this.movement, {
    this.character = CharacterCatalog.kai,
    this.session,
  }) : super(anchor: Anchor.bottomCenter, priority: 10);

  final RunnerSession? session;
  AvatarPose get visualState {
    final s = session;
    if (s?.state == RunState.gameOver) return AvatarPose.hit;
    if (s?.state == RunState.transitioning) return AvatarPose.portal;
    if ((s?.rewind.strength ?? 0) > 0) return AvatarPose.rewind;
    if ((s?.timeShift.effectStrength ?? 0) > .1) return AvatarPose.timeShift;
    if (movement.state == MovementState.sliding) return AvatarPose.sliding;
    if (movement.state == MovementState.jumping) {
      return movement.jumpPhase == JumpPhase.falling
          ? AvatarPose.falling
          : AvatarPose.jumping;
    }
    if (s?.powerUps.boostActive ?? false) return AvatarPose.boost;
    if (movement.isChangingLane) return AvatarPose.laneSwitch;
    return AvatarPose.running;
  }

  final CharacterConfig character;
  final RunnerMovement movement;
  double _stride = 0;
  double _screenElevation = 0;

  /// Local bounds for a future collider. Collision gameplay is not registered.
  Rect get localHitbox => Rect.fromLTWH(
    size.x * (1 - movement.config.hitboxWidthFactor) / 2,
    0,
    size.x * movement.config.hitboxWidthFactor,
    size.y,
  );

  void resetVisual() {
    _stride = 0;
    syncLayout(game.size);
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    syncLayout(size);
  }

  void syncLayout(Vector2 canvasSize) {
    final projection = RunnerProjection(
      Size(canvasSize.x, canvasSize.y),
      laneWidth: movement.config.laneWidth,
    );
    final ground = projection.project(
      movement.lanePosition,
      RunnerProjection.playerDepth,
    );
    _screenElevation = movement.elevation * projection.playerUnit;
    position.setValues(ground.dx, ground.dy - _screenElevation);
    size.setValues(
      movement.config.playerWidth * projection.playerUnit,
      movement.bodyHeight * projection.playerUnit,
    );
  }

  @override
  void update(double dt) {
    super.update(dt);
    _stride = (_stride + dt * movement.runSpeed * 0.8) % (2 * math.pi);
    syncLayout(game.size);
  }

  @override
  void render(Canvas canvas) {
    final w = size.x;
    final h = size.y;
    final sliding = movement.state == MovementState.sliding;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w / 2, h + _screenElevation + 2),
        width: w * 1.5,
        height: w * 0.3,
      ),
      Paint()..color = const Color(0x66000000),
    );
    final trailPaint = Paint()
      ..color = character.accent.withValues(alpha: .5)
      ..strokeWidth = 2;
    for (var i = 0; i < 3; i++) {
      final x = w * (.25 + i * .25), y = h + 5 + i * 4.0;
      switch (character.trail) {
        case CharacterTrail.dash:
          canvas.drawLine(Offset(x, y), Offset(x, y + 5), trailPaint);
        case CharacterTrail.orbit:
          canvas.drawCircle(
            Offset(w / 2 + math.sin(_stride + i * 2) * w * .6, y),
            2,
            trailPaint,
          );
        case CharacterTrail.split:
          for (final side in [.2, .8]) {
            canvas.drawLine(
              Offset(w * side, y),
              Offset(w * side, y + 3),
              trailPaint,
            );
          }
        case CharacterTrail.ember:
          canvas.drawPath(
            Path()
              ..moveTo(x, y)
              ..lineTo(x - 2, y + 5)
              ..lineTo(x + 2, y + 4)
              ..close(),
            trailPaint,
          );
        case CharacterTrail.star:
          canvas.drawLine(Offset(x - 2, y), Offset(x + 2, y), trailPaint);
          canvas.drawLine(Offset(x, y - 2), Offset(x, y + 2), trailPaint);
      }
    }
    RunnerAvatar.paint(
      canvas,
      Size(w, h),
      character,
      pose: visualState,
      phase: _stride,
      lean: sliding ? 0 : (movement.targetLane - movement.lanePosition) * .12,
    );
  }
}
