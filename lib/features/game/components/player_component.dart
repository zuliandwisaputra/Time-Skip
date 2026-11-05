import '../rendering/phase_a_art.dart';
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

  /// Projected body bounds; gameplay uses PlayerCollisionPose in world units.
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
    _screenElevation =
        movement.elevation *
        projection.verticalAtDepth(RunnerProjection.playerDepth);
    position.setValues(ground.dx, ground.dy - _screenElevation);
    size.setValues(
      movement.config.playerWidth * projection.playerUnit,
      movement.bodyHeight *
          projection.verticalAtDepth(RunnerProjection.playerDepth),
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
    // Keep the shadow on the road; elevation changes its size/opacity only.
    final airborne = (movement.elevation / movement.config.jumpHeight).clamp(
      0.0,
      1.0,
    );
    final shadowScale = 1 - airborne * .28;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w / 2, h + _screenElevation + 2),
        width: w * 1.5 * shadowScale,
        height: w * 0.3 * shadowScale,
      ),
      Paint()
        ..color = const Color(
          0xFF000000,
        ).withValues(alpha: .4 - airborne * .16),
    );
    if (PhaseAArt.ready && (character.id == 'kai' || character.id == 'salsa')) {
      final standing = movement.config.standingHeight / movement.bodyHeight * h;
      // Power effects must not replace a simultaneous jump/slide body pose.
      var frame = movement.state == MovementState.sliding
          ? 6
          : movement.state == MovementState.jumping
          ? 5
          : ((_stride / (2 * math.pi) * 4).floor() % 4);
      if (visualState == AvatarPose.hit) frame = 6;
      if (visualState == AvatarPose.rewind && frame < 4) frame = 3 - frame;
      final lean = (movement.targetLane - movement.lanePosition) * .12;
      canvas.save();
      canvas.translate(w / 2, h);
      canvas.rotate(lean);
      final rect = Rect.fromLTWH(-standing / 2, -h, standing, h);
      if (visualState == AvatarPose.boost ||
          visualState == AvatarPose.rewind ||
          visualState == AvatarPose.timeShift) {
        final direction = visualState == AvatarPose.rewind ? -1.0 : 1.0;
        for (var i = 2; i >= 1; i--) {
          PhaseAArt.character(
            canvas,
            rect.shift(Offset(direction * i * 4, i * 7)),
            character.id,
            frame,
            opacity: .12 / i,
          );
        }
      }
      // Atlas alpha bounds keep feet grounded and the slide head below clearance.
      PhaseAArt.character(canvas, rect, character.id, frame);
      canvas.restore();
      return;
    }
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
